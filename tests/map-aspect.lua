local S={Number=function(v)return type(v)=="number" and v==v and v>-math.huge and v<math.huge end}
assert(loadfile("SepulcherMaps/MapAspect.lua"))("SM",S)
local w,h=S.AspectWindowSize(1400,350,693,350,1900,1060,340,65,1.5)
assert(math.abs((w-340)/(h-65)-1.5)<1e-8 and w<=1900 and h>=350)
w,h=S.AspectWindowSize(10000,10000,693,350,1200,800,340,65,1.5)
assert(w<=1200.000001 and h<=800 and w>=693)
assert(not S.AspectWindowSize(800,600,900,900,1000,1000,340,65,1.5))
print("Window aspect fitting passed")
