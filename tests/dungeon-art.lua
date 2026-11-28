local S={}
function S.Number(x) return type(x)=="number" and x==x and x>-math.huge and x<math.huge end
assert(loadfile("SepulcherMaps/DungeonArtData.lua"))("SepulcherMaps",S)
assert(loadfile("SepulcherMaps/DungeonArt.lua"))("SepulcherMaps",S)
Enum={UIMapType={Dungeon=4}}
local maps={[1]={name="Ragefire Chasm",mapType=4,parentMapID=2},[2]={name="Orgrimmar",mapType=3,parentMapID=0},[3]={name="Unknown floor",mapType=4,parentMapID=1},[4]={name="Ragefire Chasm",mapType=3,parentMapID=0},[5]={name="Unknown floor",mapType=4,parentMapID=5},[6]={name="Localized dungeon",mapType=4,parentMapID=0}}
C_Map={GetMapInfo=function(id)return maps[id]end,GetBestMapForUnit=function()return 2 end}
assert(S.FindDungeonArt(1).id==389)
assert(S.FindDungeonArt(3).id==389)
assert(not S.FindDungeonArt(4))
assert(not S.FindDungeonArt(5))
EJ_GetInstanceForMap=function(id) if id==6 then return 42 end end
EJ_GetInstanceInfo=function(id)return "name","desc",nil,nil,nil,nil,nil,nil,nil,36,nil,false end
assert(S.FindDungeonArt(6).id==36)
GetInstanceInfo=function()return "Ragefire Chasm","party",nil,nil,nil,nil,nil,389 end
assert(S.FindDungeonArt(2,true).id==389)
assert(not S.FindDungeonArt(2,false))
assert(not S.FindDungeonArt(4,true))
C_Map.GetBestMapForUnit=function()return nil end
MapUtil={GetDisplayableMapForPlayer=function()return 2 end}
assert(S.FindDungeonArt(2,true).id==389)
assert(not S.FindDungeonArt(2,false))
GetInstanceInfo=function()return "Raid","raid",nil,nil,nil,nil,nil,389 end
assert(not S.FindDungeonArt(2,true))
local e=S.FindDungeonArt(1)
local base="Interface/Glues/LoadingScreens/LoadScreenRFC"
local available={[base..".blp"]=123,[base.."_Wide.blp"]=456}
C_UIFileAsset={IsKnownFile=function(p)return available[p]~=nil end,GetFileID=function(p)return available[p]end,IsLooseFile=function()return false end}
local file,aspect,quality=S.ResolveDungeonArt(e)
assert(file==456 and aspect==16/9 and quality=="Widescreen candidate")
available[base.."_Wide.blp"]=nil
file,aspect,quality=S.ResolveDungeonArt(e)
assert(file==123 and aspect==4/3 and quality=="Classic artwork")
C_UIFileAsset.IsLooseFile=function()return true end
assert(not S.ResolveDungeonArt(e))
C_UIFileAsset=nil
assert(not S.ResolveDungeonArt(e))
local w,h=S.ArtFit(400,100,16/9); assert(math.abs(w/h-16/9)<.000001 and h==100)
w,h=S.ArtFit(200,400,4/3); assert(w==200 and h==150)
print("Dungeon artwork identity, native file validation and aspect fitting tests passed")
