local S={}
function S.Number(v)return type(v)=="number" and v==v and v>-math.huge and v<math.huge end
assert(loadfile("SepulcherMaps/Map.lua"))("SepulcherMaps",S)
local a,b,c,d=S.WindowBounds(1920,1080,333)
assert(a==693 and b==350 and c==1900 and d==1060)
local w,h=S.ResizeTarget(800,500,100,100,300,-100,2,a,b,c,d)
assert(w==900 and h==600)
w,h=S.ResizeTarget(800,500,100,100,-10000,10000,1,a,b,c,d)
assert(w==a and h==b)
w,h=S.ResizeTarget(800,500,100,100,10000,-10000,1,a,b,c,d)
assert(w==c and h==d)
assert(not S.ResizeTarget(800,500,100,100,300,-100,0,a,b,c,d))
assert(not S.ResizeTarget(800,500,100,100,nil,-100,1,a,b,c,d))
local function frame(strata,level)
    local f={strata=strata or "MEDIUM",level=level or 1,w=800,h=500,scripts={},shown=true}
    for _,k in ipairs({"SetPoint","ClearAllPoints","SetHeight","RegisterForDrag","SetNormalTexture","SetHighlightTexture","SetPushedTexture","EnableMouse","SetText","SetBackdrop","SetBackdropColor","SetBackdropBorderColor"}) do f[k]=function()end end
    function f:SetSize(w,h)self.w,self.h=w,h end
    function f:GetSize()return self.w,self.h end
    function f:GetWidth()return self.w end
    function f:GetHeight()return self.h end
    function f:GetFrameLevel()return self.level end
    function f:SetFrameLevel(v)self.level=v end
    function f:GetFrameStrata()return self.strata end
    function f:SetFrameStrata(v)self.strata=v end
    function f:GetAlpha()return 1 end
    function f:SetAlpha()end
    function f:GetLeft()return 0 end
    function f:GetTop()return 500 end
    function f:GetCenter()return self.w/2,self.h/2 end
    function f:GetEffectiveScale()return 1 end
    function f:SetScript(k,v)self.scripts[k]=v end
    function f:HookScript()end
    function f:IsShown()return self.shown end
    function f:Show()self.shown=true end
    function f:Hide()self.shown=false end
    function f:SetShown(v)self.shown=v end
    function f:CreateFontString()return frame()end
    return f
end
CreateFrame=function()return frame()end
UIParent=frame();UIParent:SetSize(1920,1080)
local map=frame("MEDIUM",10)
map.BorderFrame=frame("HIGH",20)
map.QuestLog=frame("HIGH",25);map.questLogWidth=333
local canvas=frame("MEDIUM",15)
function map:GetCanvasContainer()return canvas end
function map:IsMaximized()return self.maximized end
function map:IsMinimized()return false end
function map:OnFrameSizeChanged()self.refits=(self.refits or 0)+1 end
function map:SetMovable()end
function map:SetClampedToScreen()end
function map:SetUserPlaced()end
local blocked,owned=false,false
S.Blocked=function()return blocked end
S.EditActive=function()return false end
S.NativeOwnsWindow=function()return owned end
S.InstallWheel=function()end;S.InstallDungeonNavigation=function()end;S.ResetMapZoom=function()end
S.db={movable=true,opacity=1,smoothZoom=true}
S.InitMap(map)
S.instanceFloorPanel=frame("MEDIUM",1015)
S.Apply()
local resize=S.resizeButton
assert(resize.shown and resize.strata=="HIGH" and resize.level>1015)
local x,y,held=100,100,true
GetCursorPosition=function()return x,y end
IsMouseButtonDown=function()return held end
resize.scripts.OnMouseDown(resize,"LeftButton")
assert(resize.scripts.OnUpdate)
x,y=200,50;resize.scripts.OnUpdate(resize,.04)
assert(map.w==900 and map.h==550 and map.refits==1)
held=false;resize.scripts.OnUpdate(resize,.04)
assert(not resize.scripts.OnUpdate and S.db.size.w==900 and S.db.size.h==550)
map.maximized=true;S.Apply();assert(not resize.shown)
resize.scripts.OnMouseDown(resize,"LeftButton");assert(not resize.scripts.OnUpdate)
map.maximized=false;owned=true;S.Apply();assert(not resize.shown)
owned=false;blocked=true
local hidden=0;S.HideInstanceFloor=function()hidden=hidden+1 end
S.db.instanceFloors=true;S.Apply();assert(not resize.shown and hidden==0)
S.db.instanceFloors=false;S.Apply();assert(hidden==1)
blocked=false;S.Apply();assert(resize.shown)
S.db.movable=false;S.Apply();assert(not resize.shown)
print("Window resize bounds, frame strata, real drag lifecycle and ownership guards passed")

-- Protected map frames must not be resized or expose native movement handles.
S.db.movable=true
S.NativeMutationBlocked=function(frame)return frame==map end
S.Apply();assert(not resize.shown)
resize.scripts.OnMouseDown(resize,"LeftButton");assert(not resize.scripts.OnUpdate)
assert(map.w==900 and map.h==550)
print("Protected native window guard passed")
