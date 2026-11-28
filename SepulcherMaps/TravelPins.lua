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
local function rect(from,to)
    local l,r,t,b=invoke(C_Map.GetMapRectOnMap,from,to)
    if S.Number(l) and S.Number(r) and S.Number(t) and S.Number(b) and r>l and b>t then
        return l,r,t,b
    end
end
local function step(child,parent,x,y,down)
    if child==parent then return x,y end
    local l,r,t,b=rect(child,parent)
    if not l then return end
    if down then return (x-l)/(r-l),(y-t)/(b-t) end
    return l+(r-l)*x,t+(b-t)*y
end
local function ancestry(id)
    local list,seen={id},{[id]=true}
    for _=1,12 do
        local inf=invoke(C_Map.GetMapInfo,id)
        local parent=type(inf)=="table" and inf.parentMapID
        if not S.Number(parent) or parent<=0 or seen[parent] then break end
        list[#list+1]=parent; seen[parent]=true; id=parent
    end
    return list,seen
end
local function ascend(chain,index,x,y)
    if index==1 then return x,y end
    local u,v=x,y
    for i=1,index-1 do
        u,v=step(chain[i],chain[i+1],u,v,false)
        if not S.Number(u) or not S.Number(v) then
            return step(chain[1],chain[index],x,y,false)
        end
    end
    return u,v
end
local function descend(chain,index,x,y)
    if index==1 then return x,y end
    local u,v=x,y
    for i=index,2,-1 do
        u,v=step(chain[i-1],chain[i],u,v,true)
        if not S.Number(u) or not S.Number(v) then
            return step(chain[1],chain[index],x,y,true)
        end
    end
    return u,v
end
-- Transform only static landmark coordinates through public map rectangles.
-- A common world map is not enough to relate two different continents.
function S.ProjectTravelBetweenMaps(from,to,x,y)
    if not S.Number(from) or not S.Number(to) or not S.Point(x,y) then return end
    if from==to then return x,y end
    local src,srcSet=ancestry(from)
    local dst,dstSet=ancestry(to)
    local di={}
    for i,id in ipairs(dst) do di[id]=i end
    for i,id in ipairs(src) do
        local j=di[id]
        if j and (i==1 or j==1 or mapType(id)==2 or mapType(id)==3) then
            local u,v=ascend(src,i,x,y)
            if S.Number(u) and S.Number(v) then
                u,v=descend(dst,j,u,v)
                if S.Point(u,v) then return u,v end
            end
            -- A real common ancestor exists, but missing rectangles or
            -- out-of-bounds results must not create guessed coordinates.
            return
        end
    end
end
local function knownContinent(id)
    local chain=ancestry(id)
    for _,m in ipairs(chain) do
        for c,root in pairs(continentMaps) do if m==root then return c end end
    end
end
local function worldProject(id,continent,world)
    local ty=mapType(id)
    local root=continentMaps[continent]
    local target=ty==1 and root or id
    if not target then return end
    local known=knownContinent(target)
    if known~=nil and known~=continent then return end
    -- Prefer the native direct result. Some client builds return an ancestor
    -- map even with overrideUiMapID; transform its normalized point instead.
    local c=invoke(C_Map.GetWorldPosFromMapPos,target,CreateVector2D(.5,.5))
    if S.Number(c) and c~=continent then return end
    local mapped,p=invoke(C_Map.GetMapPosFromWorldPos,continent,world,target)
    local u,v=xy(p)
    if u and S.Number(mapped) then
        if mapped==target and (c==continent or known==continent) then
            if target==id then return u,v end
            local x,y=S.ProjectTravelBetweenMaps(target,id,u,v)
            if x then return x,y end
        elseif mapped==root or (knownContinent(mapped)==continent and mapType(mapped)==3) then
            local x,y=S.ProjectTravelBetweenMaps(mapped,id,u,v)
            if x then return x,y end
        end
    end
    -- The continent view may work while the direct zone/city conversion
    -- does not. Use the same static continent point and invert the public
    -- rectangle for the selected child map. No player location is read.
    if root then
        mapped,p=invoke(C_Map.GetMapPosFromWorldPos,continent,world,root)
        u,v=xy(p)
        if mapped==root and u then
            if root==id then return u,v end
            return S.ProjectTravelBetweenMaps(root,id,u,v)
        end
    end
end
function S.TravelProject(id,continent,x,y,sourceMap)
    if not S.Number(id) or not C_Map then return end
    local ty=mapType(id)
    if ty~=1 and ty~=2 and ty~=3 then return end
    if sourceMap then
        if not S.Point(x,y) then return end
        if id==sourceMap then return x,y end
        local a,b=S.ProjectTravelBetweenMaps(sourceMap,id,x,y)
        if a then return a,b end
        if not CreateVector2D then return end
        local c,p=invoke(C_Map.GetWorldPosFromMapPos,sourceMap,CreateVector2D(x,y))
        if not S.Number(c) or not p then return end
        return worldProject(id,c,p)
    end
    if not CreateVector2D or not S.Number(continent) or not S.Number(x) or not S.Number(y) then return end
    return worldProject(id,continent,CreateVector2D(x,y))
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
function S.TravelPinGeometry(w,h,z,x,y)
    if not S.Number(w) or not S.Number(h) or not S.Number(z) or w<=0 or h<=0 or z<=0 or not S.Point(x,y) then return end
    return w*x,-h*y,32/z,26/z,1/z
end
local function acquire(index)
    if pins[index] then return pins[index] end
    local canvas=S.map:GetCanvas()
    local pin=CreateFrame("Button",nil,canvas)
    pin:SetSize(32,32); pin:SetFrameLevel(canvas:GetFrameLevel()+18)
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
    local tex=pin:CreateTexture(nil,"ARTWORK"); tex:SetPoint("CENTER"); tex:SetSize(26,26); pin.icon=tex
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
    local groups=S.GroupTravelRecords(records,w*z,h*z,36)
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
        local x,y,size,iconSize,fontScale=S.TravelPinGeometry(w,h,z,g.x,g.y)
        pin:SetScale(1); pin:SetSize(size,size); pin.icon:SetSize(iconSize,iconSize)
        pin.letter:SetScale(fontScale)
        pin:ClearAllPoints()
        pin:SetPoint("CENTER",canvas,"TOPLEFT",x,y)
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
