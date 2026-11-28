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
C_Map={
 GetMapInfo=function(id)return {mapType=ty[id]}end,
 GetWorldPosFromMapPos=function(id,v)return id==1414 and 1 or 0,v end,
 GetMapPosFromWorldPos=function(c,v,id)return id,v end,
 GetMapRectOnMap=function()return .5,1,0,.5 end
}
local x,y=S.TravelProject(10,0,.2,.3)
assert(x==.2 and y==.3)
assert(not S.TravelProject(10,1,.2,.3))
assert(not S.TravelProject(11,0,.2,.3))
assert(not S.TravelProject(10,0,2,.3))
x,y=S.TravelProject(12,0,.2,.3); assert(x==.6 and y==.15)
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
S.Blocked=function()return false end; S.InstanceFloorVisible=function()return false end
local opened
S.OpenDungeonFromEntrance=function(id,raid,name)opened=id end
S.OpenTravelGroup({items={{dungeons={{36,"Deadmines",false}}}}},{}); assert(opened==36)
MenuUtil={CreateContextMenu=function(owner,build) build(owner,{CreateTitle=function()end,CreateButton=function(_,name,cb)if name=="Scarlet Monastery" then cb() end end}) end}
S.OpenTravelGroup({items={{dungeons=choices}}},{}); assert(opened==189)
S.Blocked=function()return true end
S.OpenTravelGroup({items={{dungeons={{36,"Deadmines",false}}}}},{}); assert(opened==189)
print("All nine Forever dungeon coordinates, parent projection and entrance click selection passed")
