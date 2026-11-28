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
