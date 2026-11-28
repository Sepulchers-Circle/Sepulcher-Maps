local _, S = ...
local pins, records = {}, {}
local cachedMap, cachedSettings
local function safe(v) return not issecretvalue or not issecretvalue(v) end
local function invoke(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d=pcall(fn,...)
    if ok and safe(a) and safe(b) and safe(c) and safe(d) then return a,b,c,d end
end
local function xy(p)
    if not p or not safe(p) then return end
    local x,y=invoke(p.GetXY,p)
    if S.Point(x,y) then return x,y end
end
local continentMaps={[0]=1415,[1]=1414,[2991]=2521}
local function mapType(id)
    if not C_Map then return end
    local info=invoke(C_Map.GetMapInfo,id)
    if type(info)=="table" and S.Number(info.mapType) then return info.mapType end
end
local function rectProject(from,id,x,y)
    if from==id then return x,y end
    local l,r,t,b=invoke(C_Map.GetMapRectOnMap,from,id)
    if S.Point(l,t) and S.Point(r,b) and r>l and b>t then
        return l+(r-l)*x,t+(b-t)*y
    end
end
function S.TravelProject(id,continent,x,y,sourceMap)
    if not S.Number(id) or not C_Map or not CreateVector2D then return end
    local ty=mapType(id)
    if ty~=1 and ty~=2 and ty~=3 then return end
    if sourceMap then
        if not S.Point(x,y) then return end
        if id==sourceMap then return x,y end
        -- City/zone-local landmarks must not depend on the client's world-
        -- position APIs. Walk only the actual public parent hierarchy.
        local current=sourceMap
        local u,v=x,y
        local seen={[current]=true}
        for _=1,12 do
            local inf=invoke(C_Map.GetMapInfo,current)
            local parent=type(inf)=="table" and inf.parentMapID
            if not S.Number(parent) or parent<=0 or seen[parent] then break end
            local a,b=rectProject(current,parent,u,v)
            if not S.Point(a,b) then break end
            if parent==id then return a,b end
            seen[parent]=true; current,u,v=parent,a,b
        end
        -- A direct rectangle is also valid for a public ancestor when
        -- intermediate rectangles are absent (e.g. city on continent).
        current=sourceMap; seen={[current]=true}
        for _=1,12 do
            local inf=invoke(C_Map.GetMapInfo,current)
            local parent=type(inf)=="table" and inf.parentMapID
            if not S.Number(parent) or parent<=0 or seen[parent] then break end
            if parent==id then
                local a,b=rectProject(sourceMap,id,x,y)
                if S.Point(a,b) then return a,b end
                break
            end
            seen[parent]=true; current=parent
        end
        local c,p=invoke(C_Map.GetWorldPosFromMapPos,sourceMap,CreateVector2D(x,y))
        if not S.Number(c) or not p then return end
        local target=ty==1 and continentMaps[c] or id
        if not target then return end
        local mapped,q=invoke(C_Map.GetMapPosFromWorldPos,c,p,target)
        if mapped~=target then return end
        local a,b=xy(q); if not a then return end
        return rectProject(target,id,a,b)
    end
    if not S.Number(continent) or not S.Number(x) or not S.Number(y) then return end
    local target=ty==1 and continentMaps[continent] or id
    if not target then return end
    -- Verify the displayed map belongs to the static landmark's continent.
    local c=invoke(C_Map.GetWorldPosFromMapPos,target,CreateVector2D(.5,.5))
    if c~=continent then return end
    local mapped,p=invoke(C_Map.GetMapPosFromWorldPos,continent,CreateVector2D(x,y),target)
    if mapped~=target then return end
    local a,b=xy(p); if not a then return end
    return rectProject(target,id,a,b)
end
local labels={boat="Boat",zeppelin="Zeppelin",airship="Airship",tram="Tram",dungeon="Dungeon",raid="Raid"}
local atlases={boat="Ships_CargoShip-Map",zeppelin="vehicle-air-horde",airship="Ships_CargoShip-Map",tram="TaxiNode_Neutral",dungeon="Dungeon",raid="Raid"}
local fallback={boat="B",zeppelin="Z",airship="A",tram="T",dungeon="D",raid="R",cluster="+"}
local function hide(pin)
    if GameTooltip and GameTooltip:IsOwned(pin) then GameTooltip:Hide() end
    pin:Hide(); pin.group=nil
end
function S.HideTravelPins()
    for _,p in ipairs(pins) do hide(p) end
    cachedMap,cachedSettings=nil,nil; records={}
end
local function add(kind,x,y,title,detail,dungeons)
    if S.Point(x,y) then records[#records+1]={kind=kind,x=x,y=y,title=title,detail=detail,dungeons=dungeons} end
end
local nativeHooks=setmetatable({}, {__mode="k"})
local function journal(id)
    return C_EncounterJournal and invoke(C_EncounterJournal.GetInstanceForGameMap,id)
end
local function nativeEntrance(map,entries)
    -- Never suppress a dungeon simply because some unrelated marker is nearby.
    -- Match the journal identity of a single dungeon, not distance.
    if #entries~=1 or not map.EnumeratePinsByTemplate then return false end
    local j=journal(entries[1][1])
    if not S.Number(j) or j<=0 then return false end
    for pin in map:EnumeratePinsByTemplate("DungeonEntrancePinTemplate") do
        if pin:IsShown() and S.Number(pin.journalInstanceID) and pin.journalInstanceID==j and type(pin.OnMouseClickAction)=="function" then
            if not nativeHooks[pin] then
                local ok=pcall(hooksecurefunc,pin,"OnMouseClickAction",function(self,button)
                    if button~="LeftButton" or S.Blocked() or not S.db.entrancePins or not S.map:IsShown() or not self:IsShown() then return end
                    -- Native pins are pooled: resolve their current journal
                    -- identity instead of capturing the initial dungeon.
                    local gameID,name,raid=S.DungeonFromJournal(self.journalInstanceID)
                    if gameID then S.OpenDungeonFromEntrance(gameID,raid,name) end
                end)
                if ok then nativeHooks[pin]=true end
            end
            if nativeHooks[pin] then return true end
        end
    end
    return false
end
function S.TravelDungeonChoices(group)
    local result,seen={},{}
    for _,record in ipairs(group.items or {}) do
        for _,d in ipairs(record.dungeons or {}) do
            if not seen[d[2]] then seen[d[2]]=true; result[#result+1]=d end
        end
    end
    return result
end
function S.OpenTravelGroup(group,owner)
    if S.Blocked() or not S.db.entrancePins or not S.map:IsShown() or S.InstanceFloorVisible() then return end
    local list=S.TravelDungeonChoices(group)
    if #list==0 then return end
    local function open(d)
        if not S.Blocked() and S.db.entrancePins and S.map:IsShown() and not S.InstanceFloorVisible() then
            S.OpenDungeonFromEntrance(d[1],d[3],d[2])
        end
    end
    if #list==1 then open(list[1]); return end
    if MenuUtil and MenuUtil.CreateContextMenu then
        local origin=S.map:GetMapID()
        MenuUtil.CreateContextMenu(owner,function(_,root)
            root:CreateTitle("Choose a dungeon")
            for _,d in ipairs(list) do
                local choice=d
                root:CreateButton(d[2],function()
                    if S.map:GetMapID()==origin then open(choice) end
                end)
            end
        end)
    else
        S.Print("Several dungeons share this marker; zoom in to separate nearby entrances.")
    end
end
local function collect(id)
    records={}
    if S.db.transportPins then
        for _,v in ipairs(S.TravelStops) do
            local x,y=S.TravelProject(id,v[5],v[6],v[7],v.map)
            if x then add(v[1],x,y,labels[v[1]]..": "..v[2],"Goes to: "..v[3].."\nIntended faction: "..v[4]) end
        end
    end
    if S.db.entrancePins then
        for _,v in ipairs(S.TravelInstances) do
            local x,y=S.TravelProject(id,v[1],v[2],v[3],v.map)
            if x and not nativeEntrance(S.map,v[4]) then
                local list,raid={},true
                for _,d in ipairs(v[4]) do
                    if not d[3] then raid=false end
                    list[#list+1]=d[2]..(d[3] and " (raid)" or " (dungeon)")
                end
                add(raid and "raid" or "dungeon",x,y,list[1],(#list>1 and table.concat(list,"\n").."\n" or "").."Reference entrance area; exact portal may differ.",v[4])
            end
        end
    end
end
-- Screen-space grouping avoids overlapping markers while zoomed out. A group
-- keeps all destination rows in its tooltip rather than discarding stops.
function S.GroupTravelRecords(items,w,h,spacing)
    local groups={}
    for _,r in ipairs(items) do
        local target
        for _,g in ipairs(groups) do
            if ((r.x-g.x)*w)^2+((r.y-g.y)*h)^2<spacing^2 then target=g; break end
        end
        if not target then target={x=r.x,y=r.y,items={}}; groups[#groups+1]=target end
        target.items[#target.items+1]=r
    end
    return groups
end
local function acquire(index)
    if pins[index] then return pins[index] end
    local canvas=S.map:GetCanvas()
    local pin=CreateFrame("Button",nil,canvas)
    pin:SetSize(22,22); pin:SetFrameLevel(canvas:GetFrameLevel()+18)
    pin:EnableMouse(true)
    pin:RegisterForClicks("LeftButtonUp")
    pin:SetScript("OnClick",function(self,button)
        if button=="LeftButton" and self.group then
            if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
            S.OpenTravelGroup(self.group,self)
        end
    end)
    if pin.SetPropagateMouseMotion then pin:SetPropagateMouseMotion(true) end
    local bg=pin:CreateTexture(nil,"BACKGROUND"); bg:SetAllPoints(); bg:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder"); bg:SetAlpha(.9)
    local tex=pin:CreateTexture(nil,"ARTWORK"); tex:SetPoint("CENTER"); tex:SetSize(18,18); pin.icon=tex
    local letter=pin:CreateFontString(nil,"OVERLAY","GameFontNormalSmall"); letter:SetPoint("CENTER"); pin.letter=letter
    pin:SetScript("OnEnter",function(self)
        if S.Blocked() or not self.group then return end
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        for i,r in ipairs(self.group.items) do
            if i>1 then GameTooltip:AddLine(" ") end
            GameTooltip:AddLine(r.title,1,.82,.35,true)
            for line in r.detail:gmatch("[^\n]+") do GameTooltip:AddLine(line,.95,.95,.95,true) end
        end
        if #S.TravelDungeonChoices(self.group)>0 then GameTooltip:AddLine("Left-click: open dungeon map",.9,.82,.52) end
        GameTooltip:Show()
    end)
    pin:SetScript("OnLeave",function(self) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
    pins[index]=pin
    return pin
end
local function paint()
    local m=S.map
    if not m or not m:IsShown() or S.Blocked() or (S.InstanceFloorVisible and S.InstanceFloorVisible()) then S.HideTravelPins(); return end
    local canvas=m:GetCanvas(); local z=m:GetCanvasScale()
    local w,h=canvas:GetSize()
    if not S.Number(z) or z<=0 or not S.Number(w) or not S.Number(h) or w<=0 or h<=0 then S.HideTravelPins(); return end
    local groups=S.GroupTravelRecords(records,w*z,h*z,25)
    for i,g in ipairs(groups) do
        local pin=acquire(i); pin.group=g
        if pin.SetPropagateMouseClicks then
            -- Transport-only pins remain passive; dungeon clicks must not
            -- also navigate the underlying outdoor canvas.
            pin:SetPropagateMouseClicks(#S.TravelDungeonChoices(g)==0)
        end
        local kind=#g.items>1 and "cluster" or g.items[1].kind
        pin.icon:SetTexture(nil); pin.icon:Hide(); pin.letter:Hide()
        local atlas=atlases[kind]
        if atlas and C_Texture and invoke(C_Texture.GetAtlasInfo,atlas) then
            local ok=pcall(pin.icon.SetAtlas,pin.icon,atlas)
            if ok then pin.icon:Show() else pin.letter:SetText(fallback[kind]); pin.letter:Show() end
        else
            pin.letter:SetText(kind=="cluster" and tostring(#g.items) or fallback[kind]); pin.letter:Show()
        end
        local s=1/z
        pin:SetScale(s); pin:ClearAllPoints()
        pin:SetPoint("CENTER",canvas,"TOPLEFT",w*g.x/s,-h*g.y/s)
        pin:Show()
    end
    for i=#groups+1,#pins do hide(pins[i]) end
end
function S.RefreshTravelPins(force)
    if not S.map or not S.db or not S.map:IsShown() or S.Blocked() or (S.InstanceFloorVisible and S.InstanceFloorVisible()) or (not S.db.transportPins and not S.db.entrancePins) then S.HideTravelPins(); return end
    local id=S.map:GetMapID()
    if not S.Number(id) then S.HideTravelPins(); return end
    local settings=tostring(S.db.transportPins)..tostring(S.db.entrancePins)
    if force or id~=cachedMap or settings~=cachedSettings then
        collect(id); cachedMap,cachedSettings=id,settings
    end
    paint()
end
function S.InitTravelPins()
    local m=S.map
    m:HookScript("OnHide",S.HideTravelPins)
    if m.OnMapChanged then hooksecurefunc(m,"OnMapChanged",function() S.RefreshTravelPins(true) end) end
    if m.OnCanvasScaleChanged then hooksecurefunc(m,"OnCanvasScaleChanged",function() S.RefreshTravelPins() end) end
    if m.OnCanvasSizeChanged then hooksecurefunc(m,"OnCanvasSizeChanged",function() S.RefreshTravelPins() end) end
end
