local _, S = ...
local pins, records = {}, {}
local cachedMap, cachedSettings
local presets = {
    small={hit=20,icon=12,ring=16,spacing=19,font=.65},
    medium={hit=24,icon=16,ring=20,spacing=23,font=.8},
    large={hit=28,icon=20,ring=24,spacing=27,font=1},
}
local function preset()
    return presets[S.db and S.db.travelPinSize or "medium"] or presets.medium
end
-- TravelRing.tga is 32x32 with a one-pixel transparent border on each side.
local RING_INSET = 1/32
local function safe(v) return not issecretvalue or not issecretvalue(v) end
local function invoke(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d=pcall(fn,...)
    if ok and safe(a) and safe(b) and safe(c) and safe(d) then return a,b,c,d end
end
-- Unknown player affiliation cannot establish an opposing faction.
function S.ShowFactionMarker(marker,player,showOpposite)
    if showOpposite==true then return true end
    if player~="Alliance" and player~="Horde" then return true end
    return (marker~="Alliance" and marker~="Horde") or marker==player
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
local fallback={boat="B",zeppelin="Z",airship="A",tram="T",dungeon="D",raid="R",flight="F",cluster="+"}
local function hide(pin)
    if GameTooltip and GameTooltip:IsOwned(pin) then GameTooltip:Hide() end
    pin:Hide(); pin.group=nil
end
function S.HideTravelPins()
    for _,p in ipairs(pins) do hide(p) end
    cachedMap,cachedSettings=nil,nil; records={}
end
local function add(kind,x,y,title,detail,dungeons,faction)
    if S.Point(x,y) then records[#records+1]={kind=kind,x=x,y=y,title=title,detail=detail,dungeons=dungeons,faction=faction} end
end
-- Only homogeneous transport groups get faction color. Mixed groups retain gold.
local transportKinds={boat=true,zeppelin=true,airship=true,tram=true}
function S.TravelGroupFaction(group)
    local faction
    for _,r in ipairs(group.items or {}) do
        if not transportKinds[r.kind] or (r.faction~="Alliance" and r.faction~="Horde") then return "Neutral" end
        if faction and faction~=r.faction then return "Neutral" end
        faction=r.faction
    end
    return faction or "Neutral"
end
local factionColors={Alliance={.28,.62,1},Horde={1,.25,.25}}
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
            if not nativeHooks[pin] and not S.Blocked() then
                local ok=pcall(hooksecurefunc,pin,"OnMouseClickAction",function(self,button)
                    if button~="LeftButton" or S.ViewBlocked() or not S.db.entrancePins or not S.map:IsShown() or not self:IsShown() then return end
                    -- Native pins are pooled: resolve their current journal
                    -- identity instead of capturing the initial dungeon.
                    local gameID,name,raid=S.DungeonFromJournal(self.journalInstanceID)
                    if gameID then
                        local x,y=invoke(self.GetPosition,self)
                        S.OpenTravelGroup({x=x,y=y,items={{x=x,y=y,dungeons={{gameID,name,raid}}}}},self)
                    end
                end)
                if ok then nativeHooks[pin]=true end
            end
            if nativeHooks[pin] or S.Blocked() then return true end
        end
    end
    return false
end
function S.TravelDungeonChoices(group)
    local result,seen={},{}
    for _,record in ipairs(group.items or {}) do
        for _,d in ipairs(record.dungeons or {}) do
            local key=tostring(d[1])..":"..tostring(d[6] or d[2])
            if not seen[key] then seen[key]=true; result[#result+1]=d end
        end
    end
    return result
end
function S.OpenTravelGroup(group,owner)
    if S.ViewBlocked() or not S.db.entrancePins or not S.map:IsShown() or S.InstanceFloorVisible() then return end
    local list=S.TravelDungeonChoices(group)
    if #list==0 then return end
    local function open(d)
        if not S.ViewBlocked() and S.db.entrancePins and S.map:IsShown() and not S.InstanceFloorVisible() then
            S.OpenDungeonFromEntrance(d[1],d[3],d[2],d[6])
        end
    end
    local cities={}
    if S.Point(group.x,group.y) and S.map.GetCanvas then
        local canvas=S.map:GetCanvas(); local w,h=canvas:GetSize(); local z=S.map:GetCanvasScale()
        if S.Number(w) and S.Number(h) and S.Number(z) and w>0 and h>0 and z>0 then
            local id=S.map:GetMapID()
            local links=C_Map and invoke(C_Map.GetMapLinksForMap,id)
            cities=S.TravelMapChoices(group,w*z,h*z,math.max(44,preset().spacing),links,id)
        end
    end
    if #list==1 and #cities==0 then open(list[1]); return end
    if MenuUtil and MenuUtil.CreateContextMenu then
        local origin=S.map:GetMapID()
        MenuUtil.CreateContextMenu(owner,function(_,root)
            root:CreateTitle("Choose a map")
            for _,city in ipairs(cities) do
                local choice=city
                root:CreateButton(choice[2].." — map",function()
                    if not S.Blocked() and S.map:IsShown() and not S.InstanceFloorVisible() and S.Number(origin) and S.Number(S.map:GetMapID()) and S.map:GetMapID()==origin then S.map:SetMapID(choice[1]) end
                end)
            end
            for _,d in ipairs(list) do
                local choice=d
                root:CreateButton(d[2],function()
                    if S.Number(origin) and S.Number(S.map:GetMapID()) and S.map:GetMapID()==origin then open(choice) end
                end)
            end
        end)
    else
        S.Print("Several maps share this marker; zoom in to separate nearby entrances, or use the native city link.")
    end
end
local function collectFlights(id)
    if not S.db.flightPins or not C_Map then return end
    local ty=mapType(id)
    if ty~=1 and ty~=2 and ty~=3 then return end
    if invoke(C_Map.GetMapDisplayInfo,id)==true then return end
    local nodes=C_TaxiMap and invoke(C_TaxiMap.GetTaxiNodesForMap,id)
    if type(nodes)~="table" then nodes={} end
    local faction=UnitFactionGroup and invoke(UnitFactionGroup,"player")
    local existing={}
    if S.map.EnumeratePinsByTemplate then
        for pin in S.map:EnumeratePinsByTemplate("FlightPointPinTemplate") do
            local poi=pin.poiInfo
            if pin:IsShown() and safe(poi) and type(poi)=="table" and S.Number(poi.nodeID) then existing[poi.nodeID]=true end
        end
    end
    local reported={}
    for _,n in ipairs(nodes) do
        if safe(n) and type(n)=="table" and S.Number(n.nodeID) then reported[n.nodeID]=true end
        if safe(n) and type(n)=="table" and S.Number(n.nodeID) and not existing[n.nodeID] and S.Number(n.faction) and (n.faction==0 or n.faction==1 and S.ShowFactionMarker("Horde",faction,S.db.showOppositeFaction) or n.faction==2 and S.ShowFactionMarker("Alliance",faction,S.db.showOppositeFaction)) then
            local x,y=xy(n.position)
            if x and safe(n.name) and type(n.name)=="string" then
                local detail="Flight master"
                if safe(n.isUndiscovered) and type(n.isUndiscovered)=="boolean" then detail=n.isUndiscovered and "Undiscovered flight point" or "Discovered flight point" end
                existing[n.nodeID]=true
                add("flight",x,y,n.name,detail)
                if safe(n.atlasName) and type(n.atlasName)=="string" then records[#records].atlas=n.atlasName end
            end
        end
    end
    local _,class=invoke(UnitClass,"player")
    for _,n in ipairs(S.FlightReferenceNodes or {}) do
        local node,name,continent,x,y,side,onlyClass=n[1],n[2],n[3],n[4],n[5],n[6],n[7]
        if not existing[node] and not reported[node] and (side==3 or side==1 and S.ShowFactionMarker("Alliance",faction,S.db.showOppositeFaction) or side==2 and S.ShowFactionMarker("Horde",faction,S.db.showOppositeFaction)) and (not onlyClass or class==onlyClass) then
            local u,v=S.TravelProject(id,continent,x,y)
            if u then
                add("flight",u,v,name,"Flight master · reference location; discovery unknown")
                records[#records].atlas=side==1 and "TaxiNode_Alliance" or side==2 and "TaxiNode_Horde" or "TaxiNode_Neutral"
            end
        end
    end
end
function S.TravelMapChoices(group,w,h,spacing,links,id)
    local result,seen={},{}
    if not S.Point(group.x,group.y) then return result end
    local function near(x,y)
        if ((x-group.x)*w)^2+((y-group.y)*h)^2<spacing^2 then return true end
        for _,r in ipairs(group.items or {}) do
            if r.dungeons and S.Point(r.x,r.y) and ((x-r.x)*w)^2+((y-r.y)*h)^2<spacing^2 then return true end
        end
    end
    for _,link in ipairs(type(links)=="table" and links or {}) do
        if safe(link) and type(link)=="table" and S.Number(link.linkedUiMapID) and safe(link.name) and type(link.name)=="string" then
            local x,y=xy(link.position)
            local ty=mapType(link.linkedUiMapID)
            if x and (ty==2 or ty==3) and not seen[link.linkedUiMapID] and near(x,y) then
                seen[link.linkedUiMapID]=true; result[#result+1]={link.linkedUiMapID,link.name}
            end
        end
    end
    -- Native child rectangles cover clickable city regions even without a map-link POI.
    local children=id and C_Map and invoke(C_Map.GetMapChildrenInfo,id,3,false)
    if type(children)=="table" then
        for _,child in ipairs(children) do
            if safe(child) and type(child)=="table" and S.Number(child.mapID) and child.mapID~=id and not seen[child.mapID] and safe(child.name) and type(child.name)=="string" then
                local l,r,t,b=rect(child.mapID,id)
                local inside=l and group.x>=l and group.x<=r and group.y>=t and group.y<=b
                if l and not inside then
                    for _,entry in ipairs(group.items or {}) do
                        if entry.dungeons and S.Point(entry.x,entry.y) and entry.x>=l and entry.x<=r and entry.y>=t and entry.y<=b then inside=true; break end
                    end
                end
                if inside then
                    seen[child.mapID]=true; result[#result+1]={child.mapID,child.name}
                end
            end
        end
    end
    return result
end
local function collect(id)
    records={}
    collectFlights(id)
    if S.db.transportPins then
        local faction=invoke(UnitFactionGroup,"player")
        for _,v in ipairs(S.TravelStops) do
            local x,y
            if S.ShowFactionMarker(v[4],faction,S.db.showOppositeFaction) then x,y=S.TravelProject(id,v[5],v[6],v[7],v.map) end
            if x then add(v[1],x,y,labels[v[1]]..": "..v[2],"Goes to: "..v[3].."\nIntended faction: "..v[4],nil,v[4]) end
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
    local size=preset()
    return w*x,-h*y,size.hit/z,size.icon/z,size.font/z,size.ring/z
end
local function acquire(index)
    if pins[index] then return pins[index] end
    local canvas=S.map:GetCanvas()
    local pin=CreateFrame("Button",nil,canvas)
    pin:SetSize(presets.medium.hit,presets.medium.hit); pin:SetFrameLevel(canvas:GetFrameLevel()+18)
    pin:EnableMouse(true)
    pin:RegisterForClicks("LeftButtonUp")
    pin:SetScript("OnClick",function(self,button)
        if button=="LeftButton" and self.group then
            if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
            S.OpenTravelGroup(self.group,self)
        end
    end)
    if pin.SetPropagateMouseMotion then pin:SetPropagateMouseMotion(true) end
    local bg=pin:CreateTexture(nil,"BACKGROUND"); bg:SetPoint("CENTER",pin,"CENTER"); bg:SetTexture("Interface\\AddOns\\SepulcherMaps\\TravelRing.tga"); bg:SetTexCoord(RING_INSET,1-RING_INSET,RING_INSET,1-RING_INSET); bg:SetSize(presets.medium.ring,presets.medium.ring); bg:SetAlpha(1); pin.ring=bg
    local tex=pin:CreateTexture(nil,"ARTWORK"); tex:SetPoint("CENTER",pin,"CENTER"); tex:SetSize(presets.medium.icon,presets.medium.icon); pin.icon=tex
    local letter=pin:CreateFontString(nil,"OVERLAY","GameFontNormalSmall"); letter:SetPoint("CENTER"); pin.letter=letter
    pin:SetScript("OnEnter",function(self)
        if S.ViewBlocked() or not self.group then return end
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
    if not m or not m:IsShown() or S.ViewBlocked() or (S.InstanceFloorVisible and S.InstanceFloorVisible()) then S.HideTravelPins(); return end
    local canvas=m:GetCanvas(); local z=m:GetCanvasScale()
    local w,h=canvas:GetSize()
    if not S.Number(z) or z<=0 or not S.Number(w) or not S.Number(h) or w<=0 or h<=0 then S.HideTravelPins(); return end
    local groups=S.GroupTravelRecords(records,w*z,h*z,preset().spacing)
    local id=m:GetMapID()
    local links=C_Map and invoke(C_Map.GetMapLinksForMap,id)
    for i,g in ipairs(groups) do
        local pin=acquire(i); pin.group=g
        if pin.SetPropagateMouseClicks then
            -- Transport-only pins remain passive; dungeon clicks must not
            -- also navigate the underlying outdoor canvas.
            pin:SetPropagateMouseClicks(#S.TravelDungeonChoices(g)==0)
        end
        local kind=#g.items>1 and "cluster" or g.items[1].kind
        local color=factionColors[S.TravelGroupFaction(g)]
        -- Desaturate the original gold artwork before tinting it; reset pooled
        -- textures to original gold for shared, mixed and non-transport groups.
        pin.ring:SetDesaturated(color~=nil)
        if color then
            pin.ring:SetVertexColor(unpack(color))
            pin.letter:SetTextColor(unpack(color))
        else
            pin.ring:SetVertexColor(1,1,1)
            pin.letter:SetTextColor(1,.82,0)
        end
        pin.icon:SetTexture(nil); pin.icon:Hide(); pin.letter:Hide()
        local atlas=kind=="flight" and g.items[1].atlas or atlases[kind]
        local info=atlas and C_Texture and invoke(C_Texture.GetAtlasInfo,atlas)
        local rendered=false
        if type(info)=="table" then
            local ok,result=pcall(pin.icon.SetAtlas,pin.icon,atlas,false)
            if ok and result~=false and (not pin.icon.GetAtlas or invoke(pin.icon.GetAtlas,pin.icon)==atlas) then pin.icon:Show(); rendered=true end
        end
        if not rendered then pin.letter:SetText(kind=="cluster" and tostring(#g.items) or fallback[kind]); pin.letter:Show() end
        local x,y,size,iconSize,fontScale,ringSize=S.TravelPinGeometry(w,h,z,g.x,g.y)
        pin:SetScale(1); pin:SetSize(size,size); pin.ring:SetSize(ringSize,ringSize)
        if S.MapPinLevel then
            local level=S.MapPinLevel(m,"PIN_FRAME_LEVEL_DUNGEON_ENTRANCE")
            if #S.TravelDungeonChoices(g)>0 and MenuUtil and #S.TravelMapChoices(g,w*z,h*z,math.max(44,preset().spacing),links,id)>0 then
                level=math.max(level,S.MapPinLevel(m,"PIN_FRAME_LEVEL_MAP_LINK")+1)
            end
            pin:SetFrameLevel(level)
        end
        local iw,ih=iconSize,iconSize
        if type(info)=="table" and S.Number(info.width) and S.Number(info.height) and info.width>0 and info.height>0 then
            local scale=iconSize/math.max(info.width,info.height); iw,ih=info.width*scale,info.height*scale
        end
        pin.icon:SetSize(iw,ih)
        pin.letter:SetScale(fontScale)
        pin:ClearAllPoints()
        pin:SetPoint("CENTER",canvas,"TOPLEFT",x,y)
        pin:Show()
    end
    for i=#groups+1,#pins do hide(pins[i]) end
end
function S.RefreshTravelPins(force)
    if not S.map or not S.db or not S.map:IsShown() or S.ViewBlocked() or (S.InstanceFloorVisible and S.InstanceFloorVisible()) or (not S.db.transportPins and not S.db.entrancePins and not S.db.flightPins) then S.HideTravelPins(); return end
    local id=S.map:GetMapID()
    if not S.Number(id) then S.HideTravelPins(); return end
    local settings=tostring(S.db.transportPins)..tostring(S.db.entrancePins)..tostring(S.db.flightPins)..tostring(S.db.showOppositeFaction)..tostring(invoke(UnitFactionGroup,"player"))
    if force or id~=cachedMap or settings~=cachedSettings then
        collect(id); cachedMap,cachedSettings=id,settings
    end
    paint()
end
function S.InitTravelPins()
    local m=S.map
    m:HookScript("OnHide",S.HideTravelPins)
    local event=CreateFrame("Frame")
    event:RegisterEvent("TAXI_NODE_STATUS_CHANGED")
    event:SetScript("OnEvent",function()
        if m:IsShown() and C_Timer and C_Timer.After then C_Timer.After(0,function() if m:IsShown() then S.RefreshTravelPins(true) end end) end
    end)
    if m.OnMapChanged then hooksecurefunc(m,"OnMapChanged",function() S.RefreshTravelPins(true) end) end
    if m.OnCanvasScaleChanged then hooksecurefunc(m,"OnCanvasScaleChanged",function() S.RefreshTravelPins() end) end
    if m.OnCanvasSizeChanged then hooksecurefunc(m,"OnCanvasSizeChanged",function() S.RefreshTravelPins() end) end
end
