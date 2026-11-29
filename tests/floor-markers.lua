local S={}
local secret={}
issecretvalue=function(v)return v==secret end
function S.Number(v)return type(v)=="number" and v==v and v>-math.huge and v<math.huge end
function S.Point(x,y)return S.Number(x) and S.Number(y) and x>=0 and x<=1 and y>=0 and y<=1 end
assert(loadfile("SepulcherMaps/DungeonPlayerMap.lua"))("SepulcherMaps",S)
assert(loadfile("SepulcherMaps/FloorMarkers.lua"))("SepulcherMaps",S)
assert(loadfile("SepulcherMaps/InstanceMinimapData.lua"))("SepulcherMaps",S)
local floor=S.InstanceMinimapData[3039][1]
CreateVector2D=function(x,y)return {GetXY=function()return x,y end}end
local b=floor.northBounds
local p=CreateVector2D(.5,.5)
local player,party=p,CreateVector2D(.45,.45)
local reads=0
C_Map={
 GetWorldPosFromMapPos=function(id,v)return 0,v end,
 GetMapPosFromWorldPos=function(c,v,id)local n,w=v:GetXY();return id,CreateVector2D(.25+.5*(b[4]-w)/(b[4]-b[2]),.25+.5*(b[3]-n)/(b[3]-b[1])) end,
 GetPlayerMapPosition=function(id,u)reads=reads+1;assert(id==2548);if u=="player" then return player elseif u=="party1" then return party end end
}
local c=S.CalibrateFloor(floor)
assert(c and c[1]==.25 and c[4]==.75)
local x,y=S.ProjectFloorMarker(c,.5,.5);assert(x==.5 and y==.5)
assert(not S.ProjectFloorMarker(c,.1,.1))
assert(not S.ReadFloorUnit(2548,"party2"))
player=secret;assert(not S.ReadFloorUnit(2548,"player"));player=p
local original=C_Map.GetMapPosFromWorldPos
C_Map.GetMapPosFromWorldPos=function(c,v,id)return 1415,p end
assert(not S.CalibrateFloor(floor));C_Map.GetMapPosFromWorldPos=original
assert(not S.CalibrateFloor(S.InstanceMinimapData[3065][1]))
local frames={}
local function widget()
 local w={shown=false}
 for _,k in ipairs({"SetSize","SetFrameLevel","EnableMouse","SetPropagateMouseClicks","SetPropagateMouseMotion","SetAllPoints","SetTexture","SetRotation","SetVertexColor","SetScript","ClearAllPoints","SetPoint"}) do w[k]=function()end end
 function w:Show()self.shown=true end
 function w:Hide()self.shown=false end
 function w:GetFrameLevel()return 1 end
 function w:GetSize()return 600,400 end
 function w:CreateTexture()self.texture=widget();return self.texture end
 function w:SetTexture(v)self.asset=v;return true end
 function w:SetText(t)self.text=t end
 return w
end
CreateFrame=function()local w=widget();frames[#frames+1]=w;return w end
local blocked,visible,inside=false,true,3039
S.ViewBlocked=function()return S.Blocked() end
S.Blocked=function()return blocked end
S.db={floorMarkers=true,floorPartyMarkers=true}
S.map={IsShown=function()return visible end}
S.InstanceFloorVisible=function()return visible end
S.CurrentInstance=function()return inside,"party" end
UnitIsVisible=function(u)return u=="party1" end
UnitIsConnected=UnitIsVisible
UnitClass=function()return "Mage","MAGE" end
UnitName=function()return "Test" end
local tick
C_Timer={NewTicker=function(_,fn)tick={fn=fn,cancelled=false,Cancel=function(self)self.cancelled=true end};return tick end}
local paper,status=widget(),widget()
S.StartFloorMarkers(paper,status,3039,floor,"Reference")
assert(#frames==2 and frames[1].shown and frames[2].shown and status.text=="Reference · you + 1 party")
party=nil;tick.fn();assert(frames[1].shown and not frames[2].shown)
party=CreateVector2D(.45,.45)
S.db.floorPartyMarkers=false;local onlyReads=reads;S.SyncFloorMarkers();assert(reads==onlyReads+1 and frames[1].shown and not frames[2].shown and status.text=="Reference · player position")
S.db.floorPartyMarkers=true;S.SyncFloorMarkers();assert(frames[2].shown)
player=nil;tick.fn();assert(not frames[1].shown and frames[2].shown and status.text=="Reference · player position unavailable · 1 party")
player=p;tick.fn();assert(frames[1].shown)
blocked=true;tick.fn();assert(tick.cancelled and not frames[1].shown)
blocked=false;S.SyncFloorMarkers();assert(not tick.cancelled and frames[1].shown)
S.db.floorMarkers=false;S.SyncFloorMarkers();assert(tick.cancelled and not frames[1].shown)
S.db.floorMarkers=true;inside=36;local oldReads=reads;S.StartFloorMarkers(paper,status,3039,floor,"Reference");assert(reads==oldReads)
inside=3039;S.StartFloorMarkers(paper,status,3039,floor,"Reference");S.StopFloorMarkers();assert(tick.cancelled and not frames[1].shown)
print("Public position, crop calibration, nil/secret rejection, party cleanup and timer guards passed")

C_Minimap={GetUiMapID=function()return 2548 end}
C_Map.GetBestMapForUnit=function()return 2548 end
GetPlayerFacing=function()return 1 end
local report=S.PlayerMarkerDiagnostic()
assert(report:find("minimap ID 2548",1,true) and report:find("within reference: yes",1,true))
player=nil
report=S.PlayerMarkerDiagnostic()
assert(report:find("Riverglades player position: unavailable",1,true))
blocked=true
assert(S.PlayerMarkerDiagnostic()=="Unavailable during Edit Mode.")
print("Independent party toggle, player-only query count and public API diagnostics passed")


-- Native renderer is display-only and must not need readable Lua positions.
blocked=false; player=nil; S.db.floorMarkers=true; S.db.floorPartyMarkers=false
local fw,fh,ox,oy=S.NativePlayerFrameGeometry({.25,.25,.75,.75},600,400)
assert(fw==1200 and fh==800 and ox==-300 and oy==200)
assert(not S.NativePlayerFrameGeometry({.25,.25,.25,.75},600,400))
local native,adds,finals,clips= nil,0,0,false
local nativeUnits={}
paper.SetClipsChildren=function(_,v)clips=v end
local originalCreate=CreateFrame
CreateFrame=function(kind,_,parent)
    if kind~="UnitPositionFrame" then return originalCreate() end
    native=widget()
    function native:GetParent()return parent end
    function native:SetUiMapID(id)assert(id==2548)end
    function native:ClearUnits()nativeUnits={} end
    function native:AddUnit(unit,atlas,_,_,_,_,_,_,_,facing)
        if unit=="player" then assert(atlas=="Interface\\WorldMap\\WorldMapArrow" and facing==true)
        else assert(unit=="party1" and atlas=="Interface\\Minimap\\UI-Minimap-Party" and facing==false) end
        nativeUnits[unit]=true;adds=adds+1
    end
    function native:FinalizeUnits()finals=finals+1 end
    return native
end
C_Map.GetMapDisplayInfo=function(id)assert(id==2548);return false end
local n=reads
S.StartFloorMarkers(paper,status,3039,floor,"Reference")
assert(native and native.shown and clips and adds==1 and finals==1 and reads==n+1)
tick.fn();assert(adds==1 and reads==n+2)
C_Map.GetMapDisplayInfo=function()return true end
tick.fn();assert(not native.shown and reads==n+2)
C_Map.GetMapDisplayInfo=function()return false end
tick.fn();assert(native.shown)
player=p;tick.fn();assert(not native.shown and frames[1].shown)
assert(frames[1].texture.asset=="Interface\\WorldMap\\WorldMapArrow")
S.Blocked=function()return true end; S.ViewBlocked=function()return false end
player=nil; S.RefreshFloorMarkers(); assert(native.shown and not tick.cancelled)
S.StopFloorMarkers();assert(not native.shown and tick.cancelled)
print("Native renderer fallback, readable position preference, static crop geometry, display policy and cleanup passed")

-- Moving between the inset and full reference must use separate parented pins.
local parentA,parentB=widget(),widget()
player=p
S.StartFloorMarkers(parentA,status,3039,floor,"Inset")
local pinA=frames[#frames]
assert(pinA.shown)
S.StartFloorMarkers(parentB,status,3039,floor,"Reference")
local pinB=frames[#frames]
assert(pinB~=pinA and pinB.shown and not pinA.shown)
S.StartFloorMarkers(parentA,status,3039,floor,"Inset")
assert(pinA.shown and not pinB.shown)
S.StopFloorMarkers()
assert(not pinA.shown and not pinB.shown and tick.cancelled)
print("Parent-specific marker reuse and cleanup passed")

local x,y=S.ProjectFloorMarker({affine={0,1,0,-1,0,1}},.25,.75)
assert(x==.75 and y==.75)
assert(not S.ProjectFloorMarker({affine={1,0,1,0,1,0}},.5,.5))
assert(not S.NativePlayerFrameGeometry({affine={0,1,0,-1,0,1}},600,400))
print("Affine projection and native rotation refusal passed")

-- Native-only fallback never reads player or party coordinates.
S.StopFloorMarkers()
local originalResolve=S.ResolveFloorPositionMap
S.ResolveFloorPositionMap=function()return 2548,{0,0,1,1},4,true end
S.db.floorPartyMarkers=true
player=p
local beforeReads=reads
S.StartFloorMarkers(paper,status,3039,floor,"Native only")
assert(native.shown and reads==beforeReads and nativeUnits.player and nativeUnits.party1)
tick.fn();assert(native.shown and reads==beforeReads)
C_Map.GetMapDisplayInfo=function()return true end
tick.fn();assert(not native.shown and reads==beforeReads)
C_Map.GetMapDisplayInfo=function()return false end
S.ResolveFloorPositionMap=function()return nil end
tick.fn();assert(not native.shown and reads==beforeReads)
S.StopFloorMarkers()
S.ResolveFloorPositionMap=originalResolve
print("Native-only fallback respects display policy without reading coordinates")

-- A readable party member is independent of the player; a missing party
-- position is delegated to native display without duplicating player dots.
S.Blocked=function()return false end
player=p;party=nil
S.StartFloorMarkers(paper,status,3039,floor,"Reference")
assert(frames[1].shown and native.shown and nativeUnits.party1 and not nativeUnits.player)
assert(status.text:find("1 native requested",1,true))
local stableAdds=adds;tick.fn();assert(adds==stableAdds)
party=CreateVector2D(.45,.45);tick.fn()
assert(frames[2].shown and not native.shown)
party=nil;tick.fn();assert(native.shown)
S.db.floorPartyMarkers=false;tick.fn();assert(not native.shown)
S.db.floorPartyMarkers=true;tick.fn();assert(native.shown)
UnitIsConnected=function()return false end
tick.fn();assert(not native.shown)
UnitIsConnected=UnitIsVisible
party=CreateVector2D(.1,.1);tick.fn();assert(not native.shown and not frames[2].shown)
party=CreateVector2D(.45,.45)
S.StopFloorMarkers()
print("Independent party rendering, native fallback, no duplicates, toggle and roster cleanup passed")

-- Estimate marker uses bundled arrow art, clearly labelled and
-- positioned above other pins. Switching to direct position restores native art.
local function estimateWidget()
    local w=widget()
    function w:SetColorTexture(...)self.rgba={...}end
    function w:SetVertexColor(...)self.tint={...}end
    function w:SetRotation(v)self.rotation=v end
    function w:SetTextColor(...)self.textColor={...}end
    function w:SetShadowColor()end
    function w:SetShadowOffset()end
    return w
end
local originalFactory=CreateFrame
local estimatePin
CreateFrame=function(kind,_,parent)
    if kind=="UnitPositionFrame" then return originalFactory(kind,nil,parent) end
    local w=estimateWidget()
    function w:CreateTexture()return estimateWidget()end
    function w:CreateFontString()return estimateWidget()end
    function w:SetPoint(...)self.point={...}end
    function w:SetFrameLevel(v)self.level=v end
    function w:SetScript(k,v)self.scripts=self.scripts or {};self.scripts[k]=v end
    estimatePin=w
    return w
end
S.Blocked=function()return false end
S.db.experimentalDungeonEstimate=true
S.ResolveFloorPositionMap=function()return 2548,{0,0,1,1},4,true end
S.EstimateDungeonPosition=function()return .35,.6,.5 end
local estimatePaper=widget()
S.db.floorPartyMarkers=false
S.StartFloorMarkers(estimatePaper,status,3039,floor,"Reference")
local ep=assert(estimatePin)
assert(ep.shown and ep.estimated and ep.level==9 and ep.estimateText.text=="YOU")
assert(ep.estimateCore.shown and not ep.icon.shown)
assert(ep.estimateCore.asset=="Interface\\AddOns\\SepulcherMaps\\EstimateArrow.tga" and ep.estimateCore.tint[1]==1)
local asset=assert(io.open("SepulcherMaps/EstimateArrow.tga","rb"));local raw=asset:read("*a");asset:close()
assert(#raw==18+32*32*4 and raw:byte(3)==2 and raw:byte(13)==32 and raw:byte(15)==32 and raw:byte(17)==32 and raw:byte(18)==40)
assert(raw:byte(22)==0 and raw:byte(18+(16*32+16)*4+4)==255)
local heldAsset=assert(io.open("SepulcherMaps/EstimateArrowHeld.tga","rb"));local heldRaw=heldAsset:read("*a");heldAsset:close()
assert(#heldRaw==#raw and heldRaw~=raw)
local square={estimateBounds={0,0,100,100}}
assert(math.abs(S.EstimateFacingRotation(square,0,100,100))<.001)
assert(math.abs(S.EstimateFacingRotation(square,math.pi/2,100,100)-math.pi/2)<.001)
assert(math.abs(S.EstimateFacingRotation({worldFrame={0,-.01,1,.01,0,0}},0,100,100))>3)
assert(not S.EstimateFacingRotation(square,secret,100,100))
assert(not S.EstimateFacingRotation(square,nil,100,100))
GetPlayerFacing=function()return nil end;tick.fn();assert(not ep.heading and ep.estimateCore.rotation==0)
GetPlayerFacing=function()return math.pi/2 end;tick.fn();assert(ep.heading and math.abs(ep.estimateCore.rotation-math.pi/2)<.001)
GetPlayerFacing=function()return secret end;tick.fn();assert(not ep.heading and ep.estimateCore.rotation==0)
GetPlayerFacing=function()return 1 end
assert(ep.point[4]==210 and ep.point[5]==-240)
assert(status.text:find("35.0, 60.0",1,true))
S.EstimateDungeonPosition=function()return .4,.65,.5 end
tick.fn()
assert(ep.point[4]==210 and ep.point[5]==-240 and ep.shown)
local animate=assert(ep.scripts.OnUpdate)
animate(ep,.2)
assert(math.abs(ep.point[4]-225)<.001 and math.abs(ep.point[5]+250)<.001)
tick.fn()
assert(ep.scripts.OnUpdate==animate)
animate(ep,.2)
assert(math.abs(ep.point[4]-240)<.001 and math.abs(ep.point[5]+260)<.001 and not ep.scripts.OnUpdate)
S.EstimateDungeonPosition=function()return .8,.8,.5 end
tick.fn();assert(ep.point[4]==480 and ep.point[5]==-320 and not ep.scripts.OnUpdate)
S.EstimateDungeonPosition=function()return .81,.8,.5 end
tick.fn();assert(ep.scripts.OnUpdate)
S.EstimateDungeonPosition=function()return .81,.8,.5,true end
tick.fn();assert(ep.shown and ep.held and ep.estimateText.text=="LAST" and ep.estimateCore.asset=="Interface\\AddOns\\SepulcherMaps\\EstimateArrowHeld.tga" and not ep.heading and status.text:find("tracking paused",1,true) and not ep.scripts.OnUpdate and math.abs(ep.point[4]-486)<.001)
S.EstimateDungeonPosition=function()return .4,.65,.5,false end
tick.fn();assert(ep.shown and not ep.held and ep.estimateText.text=="YOU" and ep.estimateCore.asset=="Interface\\AddOns\\SepulcherMaps\\EstimateArrow.tga")
S.ResolveFloorPositionMap=function()return 2548,{0,0,1,1},4,false end
S.EstimateDungeonPosition=function()end
player=p;tick.fn()
assert(ep.shown and not ep.estimated and ep.icon.shown and not ep.estimateCore.shown and not ep.estimateText.shown)
S.StopFloorMarkers();assert(not ep.shown and not ep.scripts.OnUpdate and not ep.motion)
print("Bundled estimate arrow, eased motion, unchanged targets, large relocations, combat hold, direct-position transition and cleanup passed")

-- Party rendering coexists with a self estimate on the exact calibrated floor.
player=nil;party=CreateVector2D(.45,.45)
S.db.floorPartyMarkers=true
S.ResolveFloorPositionMap=function()return 2548,{0,0,1,1},4,false end
S.EstimateDungeonPosition=function()return .35,.6,.5 end
S.StartFloorMarkers(estimatePaper,status,3039,floor,"Reference")
assert(ep.shown and ep.estimated and estimatePin~=ep and estimatePin.shown and estimatePin.unit=="party1")
S.StopFloorMarkers();assert(not ep.shown and not estimatePin.shown)
print("Self estimate and readable party marker coexistence passed")
