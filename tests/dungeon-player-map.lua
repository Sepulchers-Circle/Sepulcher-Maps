local S={}
function S.Number(x)return type(x)=="number" and x==x and x<math.huge and x>-math.huge end
S.ViewBlocked=function()return S.Blocked() end
S.Blocked=function()return false end
local current=70
S.CurrentInstance=function()return current,"party" end
local art={448430,448434,448435,448436,448437,448438,448439,448440,448441,448431,448432,448433}
local art2={448442,448446,448447,448448,448449,448450,448451,448452,448453,448443,448444,448445}
C_Map={GetBestMapForUnit=function()return 231 end,GetMapInfo=function()return {mapType=4}end,GetMapArtLayers=function()return {{layerWidth=1002,layerHeight=668,tileWidth=256,tileHeight=256}}end,GetMapArtLayerTextures=function(id)if id==230 then return art elseif id==231 then return art2 end end}
assert(loadfile("SepulcherMaps/DungeonPlayerMap.lua"))("SepulcherMaps",S)
local id,c,rank=S.ResolveFloorPositionMap(70,art)
assert(id==230 and rank==4 and c[1]==0 and c[4]==1)
assert(S.SelectPositionFloor(70,{art,art2})==2)
S.InstanceFloorData={[70]={art,art2}}
assert(not S.PositionMapIsCurrent(70,230) and S.PositionMapIsCurrent(70,231))
current=36;assert(not S.ResolveFloorPositionMap(70,art))
current=70;C_Map.GetMapArtLayerTextures=function()return nil end
assert(not S.ResolveFloorPositionMap(70,art))
print("Exact floor identity and current-floor selection passed")
