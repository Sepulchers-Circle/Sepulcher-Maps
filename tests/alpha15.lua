-- Mocked Forever client regression: global native layer, travel fallback and menu.
local S={}
local frames={}
local function widget()
    local f={shown=false}
    for _,k in ipairs({'RegisterEvent','SetScript','EnableMouse','RegisterForClicks','SetPropagateMouseMotion','SetPropagateMouseClicks','SetAlpha','SetScale','ClearAllPoints','SetTexture','SetText','SetPoint','SetSize','SetVertexColor','SetAllPoints','SetColorTexture','SetThickness','HookScript'}) do f[k]=function()end end
    function f:SetPoint(...) self.point={...} end
    function f:SetSize(w,h) self.width,self.height=w,h end
    function f:SetTexCoord(...) self.coords={...} end
    function f:SetDesaturated(v) self.desaturated=v end
    function f:SetVertexColor(...) self.color={...} end
    function f:SetTextColor(...) self.color={...} end
    function f:SetFrameLevel(v) self.level=v end
    function f:GetFrameLevel() return self.level or 1 end
    function f:Show() self.shown=true end
    function f:Hide() self.shown=false end
    function f:IsShown() return self.shown end
    function f:CreateTexture()return widget()end
    function f:CreateFontString()return widget()end
    function f:CreateLine()local l=widget();l.SetStartPoint=function()end;l.SetEndPoint=function()end;return l end
    function f:SetAtlas(a)self.atlas=a end
    function f:GetAtlas()return self.atlas end
    function f:GetSize()return 1000,600 end
    function f:GetWidth()return 1000 end
    function f:GetHeight()return 600 end
    return f
end
CreateFrame=function(kind) local f=widget();if kind=='Button' then frames[#frames+1]=f end;return f end
SlashCmdList={}
assert(loadfile('SepulcherMaps/Core.lua'))('SepulcherMaps',S)
assert(loadfile('SepulcherMaps/TravelPins.lua'))('SepulcherMaps',S)
assert(loadfile('SepulcherMaps/FlightData.lua'))('SepulcherMaps',S)
assert(#S.FlightReferenceNodes==69)
local canvas=widget();local map=widget();map:Show()
function map:GetMapID()return 42 end
function map:GetCanvas()return canvas end
local zoom=1
function map:GetCanvasScale()return zoom end
function map:GetPinFrameLevelsManager()return {GetValidFrameLevel=function(_,k)return ({PIN_FRAME_LEVEL_FOG_OF_WAR=2005,PIN_FRAME_LEVEL_MAP_HIGHLIGHT=2007,PIN_FRAME_LEVEL_DUNGEON_ENTRANCE=2010,PIN_FRAME_LEVEL_WAYPOINT_LOCATION=2040})[k] end}end
assert(S.MapPinLevel(map,'PIN_FRAME_LEVEL_MAP_HIGHLIGHT')==2007)
assert(S.MapPinLevel(map,'PIN_FRAME_LEVEL_DUNGEON_ENTRANCE')==2010)
assert(S.MapPinLevel(map,'PIN_FRAME_LEVEL_WAYPOINT_LOCATION')==2040)
S.map=map;S.db={flightPins=true,entrancePins=true};S.ViewBlocked=function()return S.Blocked() end
S.Blocked=function()return false end;S.InstanceFloorVisible=function()return false end
S.TravelInstances={};S.TravelStops={};S.FlightReferenceNodes={{1,'Fallback',0,.3,.4,1},{2,'Enemy',0,.5,.6,2},{3,'Neutral',0,.7,.8,3},{4,'Class only',0,.9,.9,1,'DRUID'}}
CreateVector2D=function(x,y)return {GetXY=function()return x,y end}end
C_Map={GetMapInfo=function()return {mapType=3}end,GetWorldPosFromMapPos=function(id,v)return 0,v end,GetMapPosFromWorldPos=function(c,v,id)return id,v end,GetMapChildrenInfo=function()return {{mapID=43,name='City'}}end,GetMapRectOnMap=function()return .2,.4,.3,.5 end}
UnitFactionGroup=function()return 'Alliance'end;UnitClass=function()return 'Warrior','WARRIOR'end
local native={poiInfo={nodeID=3},IsShown=function()return true end}
function map:EnumeratePinsByTemplate(template) if template=='FlightPointPinTemplate' then return next,{[native]=true},nil end;return function()end end
C_TaxiMap={GetTaxiNodesForMap=function()return {{nodeID=1,name='Native API node',position=CreateVector2D(.3,.4),faction=2,isUndiscovered=false,atlasName='TaxiNode_Alliance'}}end}
S.RefreshTravelPins(true);assert(#frames==1 and frames[1].shown and frames[1].group.items[1].title=='Native API node')
local pin=frames[1]
assert(pin.ring.width==20 and pin.ring.height==20 and pin.icon.width==16 and pin.icon.height==16)
for _,tex in ipairs({pin.ring,pin.icon}) do
    assert(tex.point[1]=='CENTER' and tex.point[2]==pin and tex.point[3]=='CENTER' and tex.point[4]==nil)
end
local uv=pin.ring.coords
assert(uv[1]==1/32 and uv[2]==31/32 and uv[3]==1/32 and uv[4]==31/32)
local px,py=pin.point[4],pin.point[5]
zoom=2; S.RefreshTravelPins()
assert(pin.ring.width==10 and pin.icon.width==8 and pin.point[4]==px and pin.point[5]==py)
zoom=1; S.RefreshTravelPins()
S.db.travelPinSize="small"; S.RefreshTravelPins()
assert(pin.ring.width==16 and pin.icon.width==12 and pin.width==20)
assert(pin.point[4]==px and pin.point[5]==py)
S.db.travelPinSize="large"; S.RefreshTravelPins()
assert(pin.ring.width==24 and pin.icon.width==20 and pin.width==28)
zoom=2; S.RefreshTravelPins()
assert(pin.ring.width==12 and pin.icon.width==10 and pin.point[4]==px and pin.point[5]==py)
zoom=1; S.db.travelPinSize="medium"; S.RefreshTravelPins()
C_TaxiMap.GetTaxiNodesForMap=function()return {}end;S.RefreshTravelPins(true);assert(frames[1].group.items[1].title=='Fallback')
local group={x=.3,y=.4,items={{x=.3,y=.4,dungeons={{70,'Dungeon',false}}}}}
local choices=S.TravelMapChoices(group,1000,600,44,{{linkedUiMapID=43,name='City',position=CreateVector2D(.31,.4)}},42)
assert(#choices==1 and choices[1][1]==43)
assert(#S.TravelMapChoices(group,1000,600,44,{},42)==1)
local selected
function map:SetMapID(id) selected=id end
MenuUtil={CreateContextMenu=function(owner,build)build(owner,{CreateTitle=function()end,CreateButton=function(_,name,cb)if name=='City — map' then cb() end end})end}
S.OpenTravelGroup(group,{});assert(selected==43)
local x,y,size,icon,font,ring=S.TravelPinGeometry(1000,600,2,.25,.75);assert(x==250 and y==-450 and size==12 and icon==8 and font==.4 and ring==10)
S.db.flightPins=false;S.db.transportPins=true
S.TravelStops={{"boat","Port","Destination","Alliance",nil,.3,.4,map=42}}
S.RefreshTravelPins(true)
assert(pin.ring.desaturated and pin.ring.color[3]==1 and pin.ring.color[1]==.28 and pin.letter.color[3]==1)
S.TravelStops[1][4]="Horde"; S.RefreshTravelPins(true)
assert(not pin.shown)
S.db.showOppositeFaction=true; S.RefreshTravelPins(); assert(pin.shown)
assert(pin.ring.desaturated and pin.ring.color[1]==1 and pin.ring.color[2]==.25)
S.db.showOppositeFaction=false; S.RefreshTravelPins(); assert(not pin.shown)
S.TravelStops[1][4]="Neutral"; S.RefreshTravelPins(true)
assert(not pin.ring.desaturated and pin.ring.color[1]==1 and pin.ring.color[2]==1 and pin.ring.color[3]==1)
S.Blocked=function()return true end; S.ViewBlocked=function()return false end
S.RefreshTravelPins(true); assert(pin.shown)
S.db.transportPins=false;S.RefreshTravelPins(true);assert(not frames[1].shown)
print('Alpha 15 global managed levels, native flight deduplication, static fallback, faction/class filter, city choices, zoom geometry and toggle passed')
