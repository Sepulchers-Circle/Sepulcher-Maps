local S={}
function S.Number(v)return type(v)=="number" and v==v and v>-math.huge and v<math.huge end
assert(loadfile("SepulcherMaps/EditMode.lua"))("SM",S)
assert(loadfile("SepulcherMaps/Zoom.lua"))("SM",S)
local combat=false
S.Combat=function()return combat end
local canvas={zoomLevels={{scale=1,layerIndex=1},{scale=2,layerIndex=1}}}
local nativeCalls=0
function canvas:SetScript()error("Native script must never be replaced")end
function canvas:InstantPanAndZoom()nativeCalls=nativeCalls+1 end
local map={GetCanvasContainer=function()return canvas end}
S.InstallWheel(map)
assert(not S.customWheel)
local lo,hi=S.ZoomBounds(canvas,true)
assert(lo==1 and hi==2 and #canvas.zoomLevels==2)
S.RemoveZoomExtension(canvas)
assert(#canvas.zoomLevels==2 and nativeCalls==0)
assert(not S.NativeMutationBlocked(map))
map.IsProtected=function()return true end
assert(S.NativeMutationBlocked(map))
map.IsProtected=function()return false end
map.IsForbidden=function()return true end
assert(S.NativeMutationBlocked(map))
map.IsForbidden=function()error("unreadable")end
assert(S.NativeMutationBlocked(map))
map.IsForbidden=function()return false end
combat=true;assert(S.NativeMutationBlocked(map));combat=false
assert(not S.NativeMutationBlocked(map))
print("Native wheel script/table isolation and protected-frame guards passed")
