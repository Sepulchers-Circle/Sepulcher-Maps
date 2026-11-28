local S={db={}}
function S.Number(v) return type(v)=='number' and v==v and v>-math.huge and v<math.huge end
function S.Point(x,y)return S.Number(x) and S.Number(y) and x>=0 and x<=1 and y>=0 and y<=1 end
assert(loadfile('SepulcherMaps/GroundNav.lua'))('SM',S)
assert(loadfile('SepulcherMaps/WalkRoute.lua'))('SM',S)
local near=function(a,b)return math.abs(a-b)<1e-6 end
-- A barrier separates endpoints; the only approved path bends around it.
local roads={{.1,.1,.1,.8},{.1,.8,.8,.8},{.8,.8,.8,.1}}
local r,d=S.FindGroundRoute(roads,.1,.1,.8,.1,1000,1000)
assert(r and #r==4 and near(d,2100) and r[2][2]==.8 and r[3][2]==.8)
-- Route within a verified segment, not detouring via a node.
r,d=S.FindGroundRoute(roads,.1,.2,.1,.4,1000,1000);assert(r and #r==2 and near(d,200))
-- Do not bridge an unverified gap or cross a non-junction.
assert(not S.FindGroundRoute({{.1,.1,.4,.4},{.6,.6,.8,.8}},.1,.1,.8,.8,1000,1000))
local cross={{.1,.5,.9,.5},{.5,.1,.5,.9}}
assert(not S.FindGroundRoute(cross,.1,.5,.5,.9,1000,1000))
assert(not S.FindGroundRoute(cross,.5,.5,.9,.5,1000,1000))
-- Explicit junction makes the crossing traversable.
r,d=S.FindGroundRoute({{.1,.5,.5,.5},{.5,.5,.5,.9}},.1,.5,.5,.9,1000,1000);assert(r and near(d,800))
-- A real alternative can beat a long route; choose by yards, not hops.
r,d=S.FindGroundRoute({{.1,.1,.1,.8},{.1,.8,.8,.1},{.1,.1,.3,.1},{.3,.1,.5,.1},{.5,.1,.8,.1}},.1,.1,.8,.1,1000,1000);assert(r and near(d,700))
assert(not S.FindGroundRoute(roads,.4,.4,.8,.1,1000,1000))
r,d=S.FindGroundRoute(roads,.102,.2,.1,.4,1000,1000);assert(r and near(r[1][1],.1) and near(d,200))
assert(not S.FindGroundRoute({{.1,.1,.1,.1}},.1,.1,.1,.1,1000,1000))
assert(not S.FindGroundRoute(roads,.1,.1,.8,.1,0,1000))
-- Map aspect affects distances, not connectivity.
r,d=S.FindGroundRoute({{.1,.1,.1,.6},{.1,.6,.6,.6}},.1,.1,.6,.6,2000,1000)
assert(r and near(d,1500))
-- Same coordinate values on different maps never imply a connection.
for _,e in ipairs(roads) do assert(S.AddGroundLink(42,e[1],e[2],e[3],e[4])) end
assert(not S.AddGroundLink(42,.1,.8,.1,.1))
local p={mapID=42,x=.8,y=.1}
r=S.GetWalkRoute(p,.1,.1,1000,1000);assert(r and #r==4)
local none,reason=S.GetWalkRoute({mapID=43,x=.8,y=.1},.1,.1,1000,1000);assert(not none and reason=='No walking data for this map')
S.ResetWalkRoute();assert(S.GetWalkRoute(p,.1,.1,1000,1000))
-- Use standalone verified routes first, then the optional walking provider.
local called,canceled=0,0
ShortestPathForever={API={version=2,minor=7,WalkPath=function(owner,from,to,cb)
    called=called+1;return function()canceled=canceled+1 end
end}}
assert(S.GetWalkRoute(p,.1,.1,1000,1000) and called==0)
assert(not S.GetWalkRoute(p,.4,.4,1000,1000) and called==1)
assert(S.GetWalkRoute(p,.1,.1,1000,1000) and canceled==1)
ShortestPathForever=nil
-- Explicit command authoring, no sampled positions, combat guard.
local messages={};S.Print=function(m) messages[#messages+1]=m end
local blocked=false;S.Blocked=function()return blocked end
S.map={IsShown=function()return true end,GetMapID=function()return 43 end}
C_Map={GetMapInfo=function()return {mapType=3} end}
S.GroundNavCommand('nav link 10 20 30 40');assert(#S.db.groundLinks[43]==1)
blocked=true;S.GroundNavCommand('nav link 30 40 50 60');assert(#S.db.groundLinks[43]==1)
blocked=false;S.GroundNavCommand('nav clear confirm');assert(not S.db.groundLinks[43])
print('Ground navigation: detours, shortest route, explicit junction, crossing refusal, bounded snapping, missing data, map isolation and guarded authoring passed')
