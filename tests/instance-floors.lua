local S={}
local secret={}
issecretvalue=function(v)return v==secret end
function S.Number(v)return v~=secret and type(v)=="number" and v==v and v>-math.huge and v<math.huge end
local blocked,combat=false,false
S.ViewBlocked=function()return blocked end
S.Blocked=function()return blocked or combat end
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
assert(loadfile("SepulcherMaps/InstanceMinimapData.lua"))("SepulcherMaps",S)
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

-- Lifecycle and user input test with a small mock of ordinary frame methods.
local function widget()
    local w={shown=true,width=600,height=400,h=0,v=0,scripts={},hooks={}}
    local methods={"SetPoint","ClearAllPoints","SetFrameLevel","SetBackdrop","SetBackdropColor","SetBackdropBorderColor","EnableMouse","EnableMouseWheel","SetJustifyH","SetWordWrap","SetTexCoord","SetDrawLayer","SetScrollChild","SetAllPoints","SetVertexColor"}
    for _,m in ipairs(methods) do w[m]=function()end end
    function w:SetPoint(...)self.point={...} end
    function w:SetShown(b)if b then self:Show() else self:Hide() end end
    function w:SetVertexColor(...)self.color={...} end
    function w:SetTexCoord(...)self.uv={...} end
    function w:SetScrollChild(child)self.child=child end
    function w:SetText(t)self.text=t end
    function w:SetTexture(t)assert(type(t)~="string" or not t:find("KroldokIllustrated",1,true)); self.texture=t; return true end
    function w:SetEnabled(b)self.enabled=b end
    function w:SetSize(a,b)self.width,self.height=a,b end
    function w:GetSize()return self.width,self.height end
    function w:GetWidth()return self.width end
    function w:GetHeight()return self.height end
    function w:GetFrameLevel()return 1 end
    function w:GetEffectiveScale()return 1 end
    function w:GetLeft()return 0 end
    function w:GetTop()return 400 end
    function w:GetHorizontalScroll()return self.h end
    function w:GetVerticalScroll()return self.v end
    function w:SetHorizontalScroll(x)self.h=x end
    function w:SetVerticalScroll(y)self.v=y end
    function w:SetScript(k,v)self.scripts[k]=v end
    function w:HookScript(k,v)self.hooks[k]=v end
    function w:Show()self.shown=true end
    function w:Hide()self.shown=false; if self.hooks.OnHide then self.hooks.OnHide(self) end end
    function w:IsShown()return self.shown end
    function w:CreateTexture(_,layer)local t=widget(); if layer~="BACKGROUND" then textures[#textures+1]=t else self.parchment=t end; return t end
    function w:CreateFontString()return widget()end
    return w
end
textures={}
local viewport
CreateFrame=function(kind) local w=widget(); if kind=="ScrollFrame" then viewport=w end; return w end
local buttons={}
S.Button=function(_,label)local b=widget();buttons[label]=b;return b end
local followTick
C_Timer={NewTicker=function(interval,fn)assert(interval==.5);followTick={fn=fn,Cancel=function(self)self.cancelled=true end};return followTick end}
S.map=widget()
local canvas=widget()
function S.map:GetCanvasContainer()return canvas end
S.map.OnMapChanged=function()end
hooksecurefunc=function(obj,key,cb)obj.mapChanged=cb end
S.db={instanceFloors=true,smoothZoom=true}
local applied=0
S.Apply=function()applied=applied+1 end
C_UIFileAsset.IsKnownFile=function()return true end
S.toolbar=widget(); S.toolbar.level=20
function S.toolbar:GetFrameLevel()return self.level end
function S.toolbar:SetFrameLevel(v)self.level=v end
S.InitInstanceFloors()
assert(S.instanceFloorPanel.parchment.texture=="Interface\\QuestFrame\\QuestBG")
assert(S.ShowInstanceFloor(36,"party","The Deadmines"))
assert(S.InstanceFloorVisible() and textures[1].texture==449591 and S.toolbar.level>20)
assert(textures[4].width>0 and textures[12].height>0)
GetCursorPosition=function()return 300,200 end
viewport.scripts.OnMouseWheel(viewport,1)
assert(viewport.h>0 or viewport.v>0)
IsShiftKeyDown=function()return false end
IsControlKeyDown=IsShiftKeyDown
IsAltKeyDown=IsShiftKeyDown
viewport.scripts.OnMouseUp(viewport,"RightButton")
assert(not S.InstanceFloorVisible() and not textures[1].texture and applied==1 and S.toolbar.level==20)
assert(S.ShowInstanceFloor(36,"party","The Deadmines"))
assert(viewport.h==0 and viewport.v==0)
S.map.mapChanged()
assert(not S.InstanceFloorVisible() and not textures[1].texture and applied==2)
assert(S.ShowInstanceFloor(36,"party","The Deadmines"))
S.map:Hide()
assert(not S.InstanceFloorVisible() and not textures[1].texture)
S.map:Show()
blocked=true; assert(not S.ShowInstanceFloor(36,"party","The Deadmines")); blocked=false
S.db.instanceFloors=false; assert(not S.ShowInstanceFloor(36,"party","The Deadmines"))
print("Static map opening, texture cleanup, zoom reset, right-click and native navigation lifecycle passed")

-- Journal map identity is not the game instance ID.
S.db.instanceFloors=true
C_EncounterJournal={GetInstanceForGameMap=function(id)return id==36 and 42 or nil end}
EJ_GetInstanceInfo=function(j) return "Deadmines","",nil,nil,nil,nil,11,nil,nil,36,nil,false end
assert(S.FindNativeDungeon(36)==11)
assert(not S.FindNativeDungeon(2959))
EJ_GetInstanceInfo=function(j)return "Other","",nil,nil,nil,nil,11,nil,nil,189,nil,false end
assert(not S.FindNativeDungeon(36))
EJ_GetInstanceInfo=function(j)return "Deadmines","",nil,nil,nil,nil,10,nil,nil,36,nil,false end
assert(not S.FindNativeDungeon(36))
local opened
S.ShowInstanceFloor=function(id,kind,name)opened=id;return id==36 end
S.Print=function(msg)end
S.map:Show()
assert(S.OpenDungeonFromEntrance(36,false,"Deadmines") and opened==36)
assert(not S.OpenDungeonFromEntrance(2959,false,"City of Dalaran"))
print("Journal map identity and click-to-reference fallback passed")

-- Restore the actual renderer after the journal fallback test's stub.
assert(loadfile("SepulcherMaps/InstanceFloors.lua"))("SepulcherMaps",S)
S.InitInstanceFloors()
local count=0
for _,id in ipairs({2959,2970,2974,2994,2998,2999,3001,3039,3065}) do
    local floors=S.SelectInstanceFloor(id,"party")
    assert(floors and #floors>0, "Missing map "..id)
    for i,floor in ipairs(floors) do assert(S.NativeFloorAvailable(floor),"Invalid tile data "..id..":"..i);count=count+1 end
end
assert(count==16)
assert(#S.InstanceMinimapData[3039][1].tiles==12)
assert(#S.InstanceMinimapData[2959]==1)
local before=#textures
assert(S.ShowInstanceFloor(3039,"party","Krol'dok Stronghold"))
assert(S.InstanceFloorVisible() and #textures==before+12)
assert(textures[before+1].texture==7540085)
S.HideInstanceFloor(true)
assert(not S.InstanceFloorVisible() and not textures[before+1].texture)
assert(S.ShowInstanceFloor(3065,"party","The Hall of Thanes"))
assert(#textures==before+34 and textures[before+34].texture)
S.HideInstanceFloor(true)
assert(S.ShowInstanceFloor(3039,"party","Krol'dok Stronghold"))
assert(#textures==before+34 and not textures[before+34].texture and not textures[before+34].shown)
S.HideInstanceFloor(true)
C_UIFileAsset.IsKnownFile=function(id)return id~=7540085 end
assert(not S.SelectInstanceFloor(3039,"party"))
assert(not S.ShowInstanceFloor(3039,"party","Krol'dok Stronghold"))
assert(not S.InstanceFloorVisible())
C_UIFileAsset.IsKnownFile=function()return true end
C_UIFileAsset.IsLooseFile=function()return true end
assert(not S.SelectInstanceFloor(3039,"party"))
print("Nine Forever minimap references, lazy pool and missing asset fail-closed tests passed")

-- All dungeon references render on one full-size paper with automatic markers.
C_UIFileAsset.IsLooseFile=function()return false end
local starts=0
local lastFloor,lastPaper,lastBase
S.StartFloorMarkers=function(paper,status,id,floor,base)
    starts=starts+1; lastFloor,lastPaper,lastBase=floor,paper,base
end
local tile=textures[before+1]
local countBefore=#textures
assert(S.ShowInstanceFloor(3039,"party","Krol'dok Stronghold"))
assert(starts==1 and lastBase=="Minimap reference 1/1" and lastFloor==S.InstanceMinimapData[3039][1])
assert(lastFloor.positionMap==2548 and tile.texture==7540085 and tile.shown)
assert(#textures==countBefore and not S.ToggleInstanceIllustration)
local fullPaper=lastPaper
local function near(a,b)return math.abs(a-b)<.00001 end
assert(near(fullPaper.width,600) and near(fullPaper.height,400))
viewport:SetSize(300,600); viewport.scripts.OnSizeChanged()
assert(near(fullPaper.width,300) and near(fullPaper.height,200))
viewport:SetSize(600,400); viewport.scripts.OnSizeChanged()
viewport.scripts.OnMouseWheel(viewport,1)
assert(viewport.h>0 or viewport.v>0)
assert(lastPaper==fullPaper and near(fullPaper.width/fullPaper.height,1002/668))
viewport.scripts.OnMouseWheel(viewport,-1)
assert(near(viewport.h,0) and near(viewport.v,0))
S.HideInstanceFloor(true)
assert(not tile.shown and not tile.texture and not S.InstanceFloorVisible())
C_UIFileAsset.IsKnownFile=function()return false end
assert(not S.ShowInstanceFloor(3039,"party","Krol'dok Stronghold") and starts==1)
C_UIFileAsset.IsKnownFile=function()return true end
combat=true
assert(S.ShowInstanceFloor(3039,"party","Krol'dok Stronghold") and starts==2 and lastPaper==fullPaper)
assert(tile.shown and #textures==countBefore)
viewport.scripts.OnMouseWheel(viewport,1)
assert(viewport.h>0 or viewport.v>0)
viewport.scripts.OnMouseUp(viewport,"RightButton")
assert(not S.InstanceFloorVisible() and not tile.shown)
gameID=36; id=10; best=11
local native,instance=S.OpenPlayerDungeon(map)
assert(not native and instance==36 and id==10)
assert(S.ShowInstanceFloor(36,"party","The Deadmines") and starts==3 and lastPaper==fullPaper)
S.HideInstanceFloor(true)
combat=false
print("Single full-size reference, automatic markers, missing assets and combat viewing passed")

-- Explicit selection ignores current player floor and generic journal map.
local cases={
 {429,"diremaul_east",239,2,449556},{429,"diremaul_west",236,3,449520},{429,"diremaul_north",235,1,449508},
 {189,"sm_graveyard",302,1,449760},{189,"sm_library",303,1,449772},{189,"sm_armory",304,1,449784},{189,"sm_cathedral",305,1,449796},
 {229,"lowerblackrock",250,6,447662},{229,"upperblackrock",1002295,3,8113868},
}
S.SelectPositionFloor=function()return 2 end
S.FindNativeDungeon=function()return 11 end
for _,case in ipairs(cases) do
 local floors=assert(S.SelectInstanceFloor(case[1],"party",case[2]))
 assert(#floors==case[4] and (floors[1].referenceID or floors[1].positionMap)==case[3])
 assert(S.OpenDungeonFromEntrance(case[1],false,case[2],case[2]))
 assert(lastFloor==floors[1] and tile.texture==case[5])
 S.HideInstanceFloor(true)
end
assert(not S.SelectInstanceFloor(429,"party","sm_library"))
assert(not S.OpenDungeonFromEntrance(429,false,"Unknown","unknown"))
C_UIFileAsset.IsKnownFile=function(id)return id~=449556 end
assert(not S.OpenDungeonFromEntrance(429,false,"Dire Maul - East","diremaul_east") and not S.InstanceFloorVisible())
C_UIFileAsset.IsKnownFile=function()return true end
combat=true
assert(S.OpenDungeonFromEntrance(429,false,"Dire Maul - North","diremaul_north") and lastFloor.positionMap==235)
S.HideInstanceFloor(true);combat=false
print("Wing-specific floor isolation, journal bypass, missing assets and combat browsing passed")

-- Own-dungeon floor switching, manual browsing, reopen and unknown identity.
gameID=36
local currentFloor
S.IdentifyPositionFloor=function(id,floors)if id==36 then return currentFloor end end
local floors=S.SelectInstanceFloor(36,"party")
S.db.lastDungeonFloor=nil
assert(S.ShowInstanceFloor(36,"party","Deadmines") and lastFloor==floors[1])
currentFloor=2;followTick.fn();assert(lastFloor==floors[2] and S.db.lastDungeonFloor.key==floors[2].positionMap)
local oldTicker=followTick
S.HideInstanceFloor(true);assert(oldTicker.cancelled)
currentFloor=nil
assert(S.ShowInstanceFloor(36,"party","Deadmines") and lastFloor==floors[2])
currentFloor=2;followTick.fn()
buttons["<"].scripts.OnClick();assert(lastFloor==floors[1])
followTick.fn();assert(lastFloor==floors[1])
currentFloor=1;followTick.fn();currentFloor=2;followTick.fn();assert(lastFloor==floors[2])
currentFloor=nil;followTick.fn();assert(lastFloor==floors[2])
S.EstimatedCurrentFloor=function()return floors[1] end
followTick.fn();assert(lastFloor==floors[1])
S.EstimatedCurrentFloor=nil
currentFloor=2;blocked=true;followTick.fn();assert(lastFloor==floors[1]);blocked=false
followTick.fn();assert(lastFloor==floors[2])
S.HideInstanceFloor(true)
currentFloor=1
assert(S.ShowInstanceFloor(36,"party","Deadmines") and lastFloor==floors[1])
gameID=70;followTick.fn();assert(not S.InstanceFloorVisible())
print("Automatic exact floor selection, estimate fallback, manual browse, saved view and lifecycle passed")
