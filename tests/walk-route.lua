local S={Number=function(v)return type(v)=='number' and v==v and v>-math.huge and v<math.huge end}
function S.Point(x,y)return S.Number(x) and S.Number(y) and x>=0 and x<=1 and y>=0 and y<=1 end
assert(loadfile('SepulcherMaps/WalkRoute.lua'))('SM',S)
local p={mapID=42,x=.7,y=.8}
assert(not S.GetWalkRoute(p,.1,.2,1000,1000))
local callback, calls,cancels=nil,0,0
ShortestPathForever={API={version=2,minor=7,WalkPath=function(owner,from,to,cb)
 assert(owner=='SepulcherMaps' and from.map==42 and to.x==.7); calls=calls+1; callback=cb;return function() cancels=cancels+1 end
end}}
assert(not S.GetWalkRoute(p,.1,.2,1000,1000)); assert(calls==1)
S.GetWalkRoute(p,.2,.2,1000,1000);assert(calls==1)
callback({waypoints={{map=42,x=.1,y=.2},{map=42,x=.5,y=.2},{map=42,x=.5,y=.8},{map=42,x=.7,y=.8}}})
local r=S.GetWalkRoute(p,.2,.2,1000,1000);assert(r and math.abs(r[1][1]-.2)<1e-8 and #r==4 and calls==2)
assert(not S.GetWalkRoute(p,.2,.5,1000,1000))
local old=callback;S.ResetWalkRoute();assert(cancels==1);old({waypoints={{map=42,x=.1,y=.2},{map=42,x=.7,y=.8}}})
assert(not S.GetWalkRoute(p,.1,.2,1000,1000));callback({waypoints={{map=42,x=.1,y=.2},{map=99,x=.7,y=.8}}})
assert(not S.GetWalkRoute(p,.1,.2,1000,1000))
print('Optional walk provider, bends, trimming, off-path, stale callbacks and map validation passed')
