local S={}
function S.Number(v)return type(v)=="number" and v==v and v>-math.huge and v<math.huge end
function S.Point(x,y)return S.Number(x) and S.Number(y) and x>=0 and x<=1 and y>=0 and y<=1 end
assert(loadfile("SepulcherMaps/DungeonEstimateSolver.lua"))("SM",S)
assert(loadfile("SepulcherMaps/DungeonEstimate.lua"))("SM",S)
local coords={{1000,100,10},{-1000,100,20},{0,1000,50},{0,-1000,200},{700,700,20},{-700,-700,60}}
local readings={}
for i,p in ipairs(coords) do readings[i]={x=p[1],y=p[2],z=p[3],d=math.sqrt((p[1]-100)^2+(p[2]-200)^2+(p[3]-30)^2)} end
local x,y,res=S.SolveDungeonEstimate(readings,0,0)
assert(x and math.abs(x-100)<.01 and math.abs(y-200)<.01 and res<.01)
assert(not S.SolveDungeonEstimate({readings[1],readings[2],readings[3]}))
local floor={positionMap=219,estimateBounds={0,0,1000,1000}}
x,y=S.EstimateFloorPoint(floor,100,200);assert(x==.8 and y==.9)
assert(not S.EstimateFloorPoint(floor,2000,300))
local now,combat,shown,kind,pt,pid,quest,waypoint=0,false,true,nil,nil,nil,0,false
GetTime=function()return now end
UnitAffectingCombat=function()return combat end
UnitIsDeadOrGhost=function()return false end
UnitFactionGroup=function()return "Alliance" end
S.Blocked=function()return combat end
S.db={floorMarkers=true,experimentalDungeonEstimate=false}
S.map={IsShown=function()return shown end}
S.InstanceFloorVisible=function()return shown end
S.CurrentInstance=function()return 209,"party" end
S.InstanceFloorData={[209]={floor}}
S.EstimateTaxiNodes={}
for i,p in ipairs(coords) do S.EstimateTaxiNodes[i]={0,1,p[1],p[2],p[3]} end
Enum={SuperTrackingType={MapPin=6,Quest=0,UserWaypoint=1},SuperTrackingMapPinType={TaxiNode=2}}
local mutations=0
C_SuperTrack={
 GetHighestPrioritySuperTrackingType=function()return kind end,
 GetSuperTrackedMapPin=function()return pt,pid end,
 GetSuperTrackedQuestID=function()return quest end,
 IsSuperTrackingUserWaypoint=function()return waypoint end,
 SetSuperTrackedMapPin=function(a,b)assert(not combat);kind,pt,pid=6,a,b;mutations=mutations+1 end,
 ClearSuperTrackedMapPin=function()assert(not combat);kind,pt,pid=nil,nil,nil;mutations=mutations+1 end,
 SetSuperTrackedQuestID=function(id)assert(not combat);kind,quest=0,id end,
 SetSuperTrackedUserWaypoint=function(v)assert(not combat);kind,waypoint=1,v end,
}
C_Navigation={GetDistance=function()return readings[pid].d end}
C_Map={GetMapDisplayInfo=function()return false end}
assert(not S.EstimateDungeonPosition(209,floor) and mutations==0)
S.db.experimentalDungeonEstimate=true
S.EstimateDungeonPosition(209,floor)
assert(mutations==1 and kind==6)
local u,v
for i=1,6 do now=now+.25;u,v=S.EstimateDungeonPosition(209,floor) end
assert(kind==nil and mutations==7 and u and math.abs(u-.8)<.001 and math.abs(v-.9)<.001)
assert(S.DungeonEstimateStatus():find("map 80.0, 90.0",1,true) and S.DungeonEstimateStatus():find("accepted 6 readings",1,true))
local last=now;local prior=mutations
now=now+.25;S.EstimateDungeonPosition(209,floor);assert(mutations==prior)
now=now+.25;S.EstimateDungeonPosition(209,floor);assert(mutations==prior+1)
for i=1,6 do now=now+.25;u,v=S.EstimateDungeonPosition(209,floor) end
assert(u and kind==nil and now-last==2)
assert(S.DungeonEstimateStatus():find("interval 2.00s",1,true))
now=now+.5;S.EstimateDungeonPosition(209,floor)
assert(kind==6)
combat=true;local before=mutations
local distanceCalls=0;local originalDistance=C_Navigation.GetDistance
C_Navigation.GetDistance=function()distanceCalls=distanceCalls+1;return originalDistance()end
local hx,hy,_,held=S.EstimateDungeonPosition(209,floor)
assert(held and math.abs(hx-.8)<.001 and math.abs(hy-.9)<.001 and mutations==before)
now=now+20;hx,hy,_,held=S.EstimateDungeonPosition(209,floor)
assert(held and mutations==before and distanceCalls==0)
combat=false;hx,hy,_,held=S.EstimateDungeonPosition(209,floor)
assert(held and kind==6 and mutations==before+2)
for i=1,6 do now=now+.25;hx,hy,_,held=S.EstimateDungeonPosition(209,floor) end
assert(not held and hx and kind==nil)
-- Closing the map clears held fixes even in combat.
combat=true;hx,hy,_,held=S.EstimateDungeonPosition(209,floor);assert(held)
shown=false;assert(not S.EstimateDungeonPosition(209,floor))
shown=true;assert(not S.EstimateDungeonPosition(209,floor))
combat=false;S.StopDungeonEstimate()
now=now+3;S.EstimateDungeonPosition(209,floor);assert(kind==6)
kind,pt,pid=6,99,999
before=mutations
now=now+.25;assert(not S.EstimateDungeonPosition(209,floor) and mutations==before and pid==999)
S.StopDungeonEstimate();assert(pid==999)
print("Synthetic estimate math, opt-in, bounded rounds, combat-safe restoration and manual tracking priority passed")

-- A fresh unique estimate on a different reference is a floor hint only.
S.StopDungeonEstimate()
kind,pt,pid=nil,nil,nil
local other={positionMap=220,estimateBounds={0,0,150,300}}
floor.estimateBounds={400,400,1000,1000}
S.InstanceFloorData[209]={floor,other}
now=now+20
S.EstimateDungeonPosition(209,floor)
for i=1,6 do now=now+.25;assert(not S.EstimateDungeonPosition(209,floor)) end
assert(S.EstimatedCurrentFloor(209)==other)
combat=true;assert(not S.EstimatedCurrentFloor(209));combat=false
S.StopDungeonEstimate();assert(not S.EstimatedCurrentFloor(209))
print("Unique other-floor estimate hint without wrong-floor coordinates passed")
