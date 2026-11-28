local S={}
function S.Number(v) return type(v)=='number' and v==v and v>-math.huge and v<math.huge end
function S.Point(x,y)return S.Number(x) and S.Number(y) and x>=0 and x<=1 and y>=0 and y<=1 end
assert(loadfile('SepulcherMaps/Waypoints.lua'))('SepulcherMaps',S)
local function near(a,b)return math.abs(a-b)<.00001 end
local x,y,size,t=S.WaypointGeometry(1000,600,2,.25,.75)
assert(x==250 and y==-450 and size==12 and t==1.25)
local a,b=S.WaypointGeometry(1000,600,1,.25,.75);assert(a==x and b==y)
assert(not S.WaypointGeometry(1000,600,0,.25,.75))
local d,yd=S.WaypointRemaining(0,0,.3,.4,1000,1000);assert(d==500 and yd)
local d2=S.WaypointRemaining(.15,.2,.3,.4,1000,1000);assert(d2==250)
local line,pin,ticker,handler,blocked,overlay
local function widget()
 local f={shown=false,scripts={}}
 for _,k in ipairs({'SetFrameLevel','EnableMouse','SetAllPoints','SetTexture','SetVertexColor','RegisterForClicks','SetScale','ClearAllPoints','SetColorTexture','SetThickness'})do f[k]=function()end end
 function f:SetSize(w,h)self.w,self.h=w,h end
 function f:SetPoint(...)self.point={...}end
 function f:SetStartPoint(...)self.start={...}end
 function f:SetEndPoint(...)self.finish={...}end
 function f:SetScript(k,v)self.scripts[k]=v end
 function f:HookScript(k,v)self.scripts[k]=v end
 function f:GetFrameLevel()return 1 end
 function f:GetWidth()return self.w end
 function f:GetHeight()return self.h end
 function f:Show()self.shown=true end
 function f:Hide()self.shown=false end
 function f:IsShown()return self.shown end
 function f:CreateTexture()return widget()end
 function f:CreateLine()line=widget();return line end
 return f
end
CreateFrame=function(k) local f=widget();if k=='Button' then pin=f end;return f end
local canvas=widget();canvas:SetSize(1000,600)
local m=widget();m:Show();m.id=42;m.zoom=1
function m:GetMapID()return self.id end
function m:GetCanvas()return canvas end
function m:GetCanvasScale()return self.zoom end
function m:AddCanvasClickHandler(fn)handler=fn end
S.map=m;S.toolbar=widget();S.settingsButton=widget();S.Button=function()return widget()end
S.db={waypoints=true};S.Blocked=function()return blocked end;S.InstanceFloorVisible=function()return overlay end
local px,py=.1,.2
S.Player=function(id)assert(id==42);return px,py end
C_Map={GetMapWorldSize=function()return 1000,1000 end}
C_Timer={NewTicker=function(interval,fn)assert(interval==1);ticker={fn=fn,Cancel=function(self)self.cancelled=true end};return ticker end}
IsShiftKeyDown=function()return true end
S.InitWaypoints();assert(handler(m,'RightButton',.5,.6));assert(pin.shown and line.shown)
assert(pin.point[4]==500 and pin.point[5]==-360)
assert(line.start[3]==100 and line.start[4]==-120 and line.finish[3]==500)
px,py=.3,.4;ticker.fn();assert(line.start[3]==300 and line.start[4]==-240)
m.zoom=2;S.RefreshWaypoint();assert(pin.point[4]==500 and pin.w==12)
px,py=.499,.6;ticker.fn();assert(not line.shown and pin.shown)
px,py=.4,.6;ticker.fn();assert(line.shown)
px=nil;ticker.fn();assert(not line.shown and pin.shown)
px=.4;overlay=true;S.RefreshWaypoint();assert(not line.shown and not pin.shown and ticker.cancelled)
overlay=false;S.RefreshWaypoint();assert(line.shown and not ticker.cancelled)
blocked=true;ticker.fn();assert(ticker.cancelled and not line.shown and not pin.shown)
blocked=false;S.RefreshWaypoint();pin.scripts.OnClick();assert(not S.db.waypoint and not line.shown and ticker.cancelled)
print('Waypoint anchor, zoom, movement, arrival, missing data, overlay, combat and removal passed')
