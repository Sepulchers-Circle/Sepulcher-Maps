local S={}
function S.Number(v)return type(v)=="number" and v==v and v>-math.huge and v<math.huge end
function S.Point(x,y)return S.Number(x) and S.Number(y) and x>=0 and x<=1 and y>=0 and y<=1 end
assert(loadfile("SepulcherMaps/TravelData.lua"))("SepulcherMaps",S)
assert(loadfile("SepulcherMaps/TravelPins.lua"))("SepulcherMaps",S)
assert(#S.TravelInstances==31 and #S.TravelStops==27)
for _,v in ipairs(S.TravelStops) do assert(v[2]~="" and v[3]~="" and v[2]~=v[3]) end
assert(S.TravelStops[15][3]=="Southshore; then Auberdine")
assert(S.TravelStops[16][3]=="Auberdine; then Menethil Harbor")
assert(S.TravelStops[17][3]=="Menethil Harbor; then Southshore")
CreateVector2D=function(x,y)return {GetXY=function()return x,y end}end
local ty={[10]=3,[11]=4,[12]=1,[1415]=2,[1414]=2,[20]=3}
local initialParents={[10]=1415,[20]=1415,[1415]=12,[1414]=12}
C_Map={
 GetMapInfo=function(id)return {mapType=ty[id],parentMapID=initialParents[id]}end,
 GetWorldPosFromMapPos=function(id,v)return id==1414 and 1 or 0,v end,
 GetMapPosFromWorldPos=function(c,v,id)return id,v end,
 GetMapRectOnMap=function()return .5,1,0,.5 end
}
local x,y=S.TravelProject(10,0,.2,.3)
assert(x==.2 and y==.3)
assert(not S.TravelProject(10,1,.2,.3))
assert(not S.TravelProject(11,0,.2,.3))
assert(not S.TravelProject(10,0,2,.3))
x,y=S.TravelProject(12,0,.2,.3); assert(math.abs(x-.6)<.000001 and math.abs(y-.15)<.000001)
x,y=S.TravelProject(20,nil,.2,.3,20); assert(x==.2 and y==.3)
local items={{x=.1,y=.1},{x=.12,y=.1},{x=.8,y=.8}}
assert(#S.GroupTravelRecords(items,500,500,25)==2)
assert(#S.GroupTravelRecords(items,1500,1500,25)==3)
print("Transport directions, entrance data, map projection, and zoom clustering tests passed")

-- Forever-specific map-local locations can project via ancestor rectangles
-- even when world coordinates are unavailable.
local parents={[1455]=1426,[1426]=1415,[1415]=12,[2548]=1415,[1414]=12}
ty[1455]=3; ty[1426]=3; ty[2548]=3
C_Map.GetMapInfo=function(id)return {mapType=ty[id],parentMapID=parents[id]}end
C_Map.GetWorldPosFromMapPos=function()return nil end
x,y=S.TravelProject(1426,nil,.277,.479,1455); assert(math.abs(x-.6385)<.000001 and math.abs(y-.2395)<.000001)
x,y=S.TravelProject(1415,nil,.277,.479,1455); assert(x and y)
x,y=S.TravelProject(12,nil,.375,.373,2548); assert(x and y)
assert(not S.TravelProject(1414,nil,.375,.373,2548))
local newCount=0
for _,row in ipairs(S.TravelInstances) do
    if row[4][1][1]>=2959 then
        newCount=newCount+1; ty[row.map]=3
        assert(S.TravelProject(row.map,nil,row[2],row[3],row.map))
    end
end
assert(newCount==9)
local choices=S.TravelDungeonChoices({items={{dungeons={{36,"Deadmines",false}}},{dungeons={{36,"Deadmines",false},{189,"Scarlet Monastery",false}}},{kind="boat"}}})
assert(#choices==2)
S.db={entrancePins=true}; S.map={IsShown=function()return true end,GetMapID=function()return 1415 end}
S.ViewBlocked=function()return S.Blocked() end
S.Blocked=function()return false end; S.InstanceFloorVisible=function()return false end
local opened
S.OpenDungeonFromEntrance=function(id,raid,name)opened=id end
S.OpenTravelGroup({items={{dungeons={{36,"Deadmines",false}}}}},{}); assert(opened==36)
MenuUtil={CreateContextMenu=function(owner,build) build(owner,{CreateTitle=function()end,CreateButton=function(_,name,cb)if name=="Scarlet Monastery" then cb() end end}) end}
S.OpenTravelGroup({items={{dungeons=choices}}},{}); assert(opened==189)
S.Blocked=function()return true end
S.OpenTravelGroup({items={{dungeons={{36,"Deadmines",false}}}}},{}); assert(opened==189)
print("All nine Forever dungeon coordinates, parent projection and entrance click selection passed")


-- A real outdoor map is a child of a continent, and a city a child of a
-- zone. Model native rectangle results, not fabricated live coordinates.
local mapParent={[100]=1415,[101]=100,[102]=1415,[103]=1414,[1415]=12,[1414]=12}
ty[100]=3; ty[101]=3; ty[102]=3; ty[103]=3
C_Map.GetMapInfo=function(id)return {mapType=ty[id],parentMapID=mapParent[id]}end
local rectangles={
 ["100:1415"]={.2,.4,.3,.5},
 ["101:100"]={.25,.75,.25,.75},
 ["102:1415"]={.6,.8,.6,.8},
 ["103:1414"]={.2,.4,.3,.5},
 ["1415:12"]={.5,1,0,.5},
 ["1414:12"]={0,.5,0,.5}
}
C_Map.GetMapRectOnMap=function(a,b)local r=rectangles[a..":"..b]; if r then return unpack(r) end end
-- Native normalized map points for static test landmarks.
C_Map.GetWorldPosFromMapPos=function(id,v)
    if id==1415 then return 0,v end
    if id==1414 then return 1,v end
    return nil
end
C_Map.GetMapPosFromWorldPos=function(c,v,id)
    if id==1415 and c==0 then return 1415,v end
    if id==1414 and c==1 then return 1414,v end
    return nil -- client refuses direct zone conversion, no secret values
end
local function near(a,b)return a and math.abs(a-b)<.000001 end
x,y=S.TravelProject(100,0,.3,.4); assert(near(x,.5) and near(y,.5))
x,y=S.TravelProject(101,0,.3,.4); assert(near(x,.5) and near(y,.5))
assert(not S.TravelProject(102,0,.3,.4))
assert(not S.TravelProject(103,0,.3,.4))
assert(not S.TravelProject(101,0,.39,.49))
x,y=S.TravelProject(100,nil,.5,.5,101); assert(near(x,.5) and near(y,.5))
x,y=S.TravelProject(101,nil,.5,.5,100); assert(near(x,.5) and near(y,.5))
x,y=S.TravelProject(1415,nil,.5,.5,101); assert(near(x,.3) and near(y,.4))
x,y=S.TravelProject(12,0,.3,.4); assert(near(x,.65) and near(y,.2))
assert(not S.TravelProject(103,nil,.5,.5,101))
-- A client may return the continent even with the zone override.
C_Map.GetMapPosFromWorldPos=function(c,v,id)return c==0 and 1415 or 1414,v end
x,y=S.TravelProject(101,0,.3,.4); assert(near(x,.5) and near(y,.5))
-- A zero-area rect cannot produce a usable location.
rectangles["101:100"]={.25,.25,.25,.75}
assert(not S.TravelProject(101,0,.3,.4))
print("Continent-to-zone, nested city, parent/child and out-of-bounds marker regression tests passed")

local ax,ay,size,icon,font,ring=S.TravelPinGeometry(1000,600,1,.25,.75)
assert(ax==250 and ay==-450 and size==24 and icon==16 and font==.8 and ring==20)
local bx,by,s2,i2,f2,r2=S.TravelPinGeometry(1000,600,2,.25,.75)
assert(bx==ax and by==ay and s2*2==24 and i2*2==16 and f2*2==.8 and r2*2==20)
assert(not S.TravelPinGeometry(1000,600,0,.25,.75))
assert(#S.GroupTravelRecords({{x=.1,y=.1},{x=.139,y=.1}},1000,600,40)==1)
assert(#S.GroupTravelRecords({{x=.1,y=.1},{x=.141,y=.1}},1000,600,40)==2)

-- Size selection scales all marker geometry, with safe migration fallback.
for _,v in ipairs({{"small",20,12,16,.65},{"medium",24,16,20,.8},{"large",28,20,24,1},{"invalid",24,16,20,.8}}) do
    S.db.travelPinSize=v[1]
    local x,y,hit,icon,font,ring=S.TravelPinGeometry(1000,600,2,.25,.75)
    assert(x==250 and y==-450 and hit*2==v[2] and icon*2==v[3] and ring*2==v[4] and font*2==v[5])
end
local function rec(kind,faction) return {kind=kind,faction=faction} end
local alliance,horde=rec("boat","Alliance"),rec("zeppelin","Horde")
assert(S.TravelGroupFaction({items={alliance,rec("tram","Alliance")}})=="Alliance")
assert(S.TravelGroupFaction({items={horde,rec("airship","Horde")}})=="Horde")
assert(S.TravelGroupFaction({items={alliance,horde}})=="Neutral")
assert(S.TravelGroupFaction({items={rec("boat","Neutral")}})=="Neutral")
assert(S.TravelGroupFaction({items={horde,rec("dungeon",nil)}})=="Neutral")
assert(S.TravelGroupFaction({items={rec("boat",nil)}})=="Neutral")

assert(not S.ShowFactionMarker("Alliance","Horde",false))
assert(not S.ShowFactionMarker("Horde","Alliance",false))
assert(S.ShowFactionMarker("Alliance","Horde",true))
assert(S.ShowFactionMarker("Horde","Horde",false))
assert(S.ShowFactionMarker("Neutral","Horde",false))
assert(S.ShowFactionMarker("Alliance",nil,false))

-- All shared-instance menu entries retain their distinct wing IDs.
S.Blocked=function()return false end
local all={}
for _,row in ipairs(S.TravelInstances) do
 for _,choice in ipairs(row[4]) do if choice[6] then all[#all+1]=choice end end
end
assert(#all==9)
local picked={}
S.OpenDungeonFromEntrance=function(id,raid,name,wing)picked[#picked+1]={id,name,wing}end
local callbacks={}
MenuUtil={CreateContextMenu=function(owner,build)build(owner,{CreateTitle=function()end,CreateButton=function(_,name,cb)callbacks[name]=cb end})end}
S.OpenTravelGroup({items={{dungeons=all}}},{})
for _,choice in ipairs(all) do assert(callbacks[choice[2]]);callbacks[choice[2]]();local last=picked[#picked];assert(last[1]==choice[1] and last[2]==choice[2] and last[3]==choice[6]) end
assert(#picked==9)
print("Shared-instance menu forwards exact wing identity for all nine choices")
