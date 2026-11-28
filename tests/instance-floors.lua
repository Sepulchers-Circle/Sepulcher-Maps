local S={}
local secret={}
issecretvalue=function(v)return v==secret end
function S.Number(v)return v~=secret and type(v)=="number" and v==v and v>-math.huge and v<math.huge end
local blocked=false
S.Blocked=function()return blocked end
Enum={UIMapType={Dungeon=4,Micro=5,Zone=3}}
local best,display=10,10
local maps={[10]={mapType=3,parentMapID=0},[11]={mapType=4,parentMapID=10}}
C_Map={GetBestMapForUnit=function()return best end,GetMapInfo=function(id)return maps[id]end,GetMapArtLayers=function(id)return id==11 and {{}} or nil end}
MapUtil={GetDisplayableMapForPlayer=function()return display end}
local kind,gameID="party",36
IsInInstance=function()return true,kind end
GetInstanceInfo=function()return "The Deadmines",kind,nil,nil,nil,nil,nil,gameID end
assert(loadfile("SepulcherMaps/Navigation.lua"))("SepulcherMaps",S)
assert(loadfile("SepulcherMaps/InstanceFloorData.lua"))("SepulcherMaps",S)
assert(loadfile("SepulcherMaps/InstanceFloors.lua"))("SepulcherMaps",S)
local id=10
local map={GetMapID=function()return id end,SetMapID=function(_,v)id=v end}
local native,instance,ty=S.OpenPlayerDungeon(map)
assert(not native and instance==36 and ty=="party" and id==10)
display=11; native=S.OpenPlayerDungeon(map); assert(native and id==11)
best=11; display=10; id=10; assert(S.OpenPlayerDungeon(map) and id==11)
best=secret; display=10; id=10; assert(not S.OpenPlayerDungeon(map))
blocked=true; assert(not S.OpenPlayerDungeon(map)); blocked=false
gameID=secret; assert(not S.OpenPlayerDungeon(map)); gameID=36
local known,loose=true,false
C_UIFileAsset={IsKnownFile=function()return known end,IsLooseFile=function()return loose end}
local floors=S.SelectInstanceFloor(36,"party"); assert(#floors==2 and #floors[1]==12)
assert(not S.SelectInstanceFloor(36,"raid"))
assert(not S.SelectInstanceFloor(43,"party"))
assert(not S.SelectInstanceFloor(999999,"party"))
known=false; assert(not S.SelectInstanceFloor(36,"party"))
known=true; loose=true; assert(not S.SelectInstanceFloor(36,"party"))
loose=false; known=secret; assert(not S.SelectInstanceFloor(36,"party"))
known=true; C_UIFileAsset.IsKnownFile=function()error("unavailable")end; assert(not S.SelectInstanceFloor(36,"party"))
print("Dungeon selection, public native asset validation, and missing/mismatched data tests passed")
