local S={}
function S.Number(x)return type(x)=="number" and x==x and x<math.huge and x>-math.huge end
function S.Point(x,y)return S.Number(x) and S.Number(y) and x>=0 and x<=1 and y>=0 and y<=1 end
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

-- Forever may expose the current dungeon map ID without returning map art.
art.positionMap=230; art2.positionMap=231
C_Map.GetMapArtLayers=function()return {} end
C_Map.GetMapArtLayerTextures=function()return nil end
local resolved,cal=S.ResolveFloorPositionMap(70,art2)
assert(resolved==231 and cal[1]==0 and cal[4]==1)
assert(not S.ResolveFloorPositionMap(70,art))
C_Map.GetMapArtLayers=function()return {{}} end
assert(not S.ResolveFloorPositionMap(70,art2))
C_Map.GetMapArtLayers=function()return {} end
C_Map.GetMapArtLayerTextures=function()return {999} end
assert(not S.ResolveFloorPositionMap(70,art2))
-- Static map corners, matching world identity, and rotation support.
CreateVector2D=function(x,y)return {GetXY=function()return x,y end}end
current=2998
local newFloor={tiles={},worldFrame={1,0,0,0,1,0}}
S.InstanceMinimapData={[2998]={newFloor}}
C_Map.GetBestMapForUnit=function()return 500 end
C_Map.GetWorldPosFromMapPos=function(id,v)return 2998,v end
local map,cal=S.ResolveFloorPositionMap(2998,newFloor)
assert(map==500 and cal[1]==0 and cal[4]==1)
newFloor.worldFrame={0,1,0,-1,0,1}
map,cal=S.ResolveFloorPositionMap(2998,newFloor)
assert(map==500 and cal.affine and cal.affine[2]==1 and cal.affine[4]==-1)
S.InstanceMinimapData[2998][2]={tiles={}}
assert(not S.ResolveFloorPositionMap(2998,newFloor))
S.InstanceMinimapData[2998][2]=nil
C_Map.GetWorldPosFromMapPos=function(id,v)return 0,v end
assert(not S.ResolveFloorPositionMap(2998,newFloor))
print("Forever current floor identity fallback, static affine, world and ambiguity guards passed")

-- Missing live map IDs do not make a verified single-floor reference ambiguous.
assert(loadfile("SepulcherMaps/InstanceFloorData.lua"))("SM",S)
current=209
local zf=S.InstanceFloorData[209][1]
C_Map.GetBestMapForUnit=function()return nil end
C_Minimap={GetUiMapID=function()return nil end}
C_Map.GetMapInfo=function()return nil end
C_Map.GetMapArtLayers=function()return nil end
C_Map.GetMapArtLayerTextures=function()return nil end
local id,cal,rank,only=S.ResolveFloorPositionMap(209,zf)
assert(id==219 and cal[1]==0 and cal[4]==1 and only==true)
assert(S.PositionMapIsCurrent(209,id))
-- Same fallback for other single-floor dungeons, not just Zul'Farrak.
current=34
local stockade=S.InstanceFloorData[34][1]
id,cal,rank,only=S.ResolveFloorPositionMap(34,stockade)
assert(id==225 and only)
current=70
assert(not S.ResolveFloorPositionMap(70,S.InstanceFloorData[70][1]))
current=209
local copy={positionMap=219}
for i,v in ipairs(zf) do copy[i]=v end
assert(not S.ResolveFloorPositionMap(209,copy))
C_Map.GetBestMapForUnit=function()return 231 end
assert(not S.ResolveFloorPositionMap(209,zf))
C_Map.GetBestMapForUnit=function()return nil end
C_Map.GetMapInfo=function()return {mapType=3} end
assert(not S.ResolveFloorPositionMap(209,zf))
C_Map.GetMapInfo=function()return nil end
C_Map.GetMapArtLayerTextures=function()return {999} end
assert(not S.ResolveFloorPositionMap(209,zf))
print("Verified single-floor native-only fallback, global scope and mismatch refusal passed")

current=70
local multi=S.InstanceFloorData[70]
C_Map.GetMapInfo=function()return {mapType=4} end
C_Map.GetMapArtLayers=function()return {} end
C_Map.GetMapArtLayerTextures=function()return nil end
C_Map.GetBestMapForUnit=function()return multi[2].positionMap end
C_Minimap.GetUiMapID=function()return nil end
assert(S.IdentifyPositionFloor(70,multi)==2)
C_Minimap.GetUiMapID=function()return multi[1].positionMap end
assert(not S.IdentifyPositionFloor(70,multi))
C_Map.GetBestMapForUnit=function()return nil end
C_Minimap.GetUiMapID=function()return nil end
assert(not S.IdentifyPositionFloor(70,multi))
print("Unique current floor identity, conflicting IDs and missing IDs passed")
