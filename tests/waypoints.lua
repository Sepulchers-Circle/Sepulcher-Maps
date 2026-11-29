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
local lines={}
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
 function f:CreateLine()line=widget();lines[#lines+1]=line;return line end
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
S.db={waypoints=true};S.ViewBlocked=function()return S.Blocked() end
S.Blocked=function()return blocked end;S.InstanceFloorVisible=function()return overlay end
local px,py=.1,.2
S.Player=function(id)assert(id==42);return px,py end
C_Map={GetMapWorldSize=function()return 1000,1000 end}
C_Timer={NewTicker=function(interval,fn)assert(interval==1);ticker={fn=fn,Cancel=function(self)self.cancelled=true end};return ticker end}
IsShiftKeyDown=function()return true end
local available=false
S.GetWalkRoute=function(p,x,y,w,h)
 if not available then return nil,"No walking route available" end
 return {{x,y},{.5,y},{p.x,p.y}},"walking route"
end
local function shown()
 local n=0;for _,l in ipairs(lines) do if l.shown then n=n+1 end end;return n
end
S.InitWaypoints();assert(handler(m,'RightButton',.5,.6));assert(pin.shown and shown()==0)
assert(pin.point[4]==500 and pin.point[5]==-360)
available=true;ticker.fn();assert(shown()==2 and not lines[1].shown)
assert(lines[2].start[3]==100 and lines[2].start[4]==-120 and lines[2].finish[3]==500)
px,py=.3,.4;ticker.fn();assert(lines[2].start[3]==300 and lines[2].start[4]==-240)
m.zoom=2;S.RefreshWaypoint();assert(pin.point[4]==500 and pin.w==12)
px,py=.499,.6;ticker.fn();assert(shown()==0 and pin.shown)
px,py=.4,.6;ticker.fn();assert(shown()==2)
px=nil;ticker.fn();assert(shown()==0 and pin.shown)
px=.4;overlay=true;S.RefreshWaypoint();assert(shown()==0 and not pin.shown and ticker.cancelled)
overlay=false;S.RefreshWaypoint();assert(shown()==2 and not ticker.cancelled)
blocked=true;ticker.fn();assert(ticker.cancelled and shown()==0 and not pin.shown)
blocked=false; S.ViewBlocked=function()return false end; S.RefreshWaypoint()
blocked=true; ticker.fn(); assert(ticker.cancelled and shown()==0 and pin.shown)
S.ViewBlocked=function()return S.Blocked() end
blocked=false;S.RefreshWaypoint();pin.scripts.OnClick();assert(not S.db.waypoint and shown()==0 and ticker.cancelled)
print('Waypoint anchor, zoom, walking route, no straight fallback, arrival, missing data, overlay, combat and removal passed')
