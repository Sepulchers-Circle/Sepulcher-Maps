local S={}
local secret={}
issecretvalue=function(v)return v==secret end
function S.Number(v) return not issecretvalue(v) and type(v)=="number" and v==v and v>-math.huge and v<math.huge end
assert(loadfile("SepulcherMaps/ZoneLevels.lua"))("SepulcherMaps",S)
Enum={UIMapType={Zone=3}}
local kind,lo,hi=3,10,20
C_Map={GetMapInfo=function()return {mapType=kind}end,GetMapLevels=function()return lo,hi end}
assert(S.GetZoneLevelText(1)=="Levels 10–20")
lo,hi=60,60; assert(S.GetZoneLevelText(1)=="Level 60")
lo,hi=0,0; assert(not S.GetZoneLevelText(1))
lo,hi=20,10; assert(not S.GetZoneLevelText(1))
lo,hi=10,20; kind=4; assert(not S.GetZoneLevelText(1))
kind=2; assert(not S.GetZoneLevelText(1))
kind=3; lo=secret; assert(not S.GetZoneLevelText(1))
lo=10; assert(not S.GetZoneLevelText(secret))
local levels=C_Map.GetMapLevels
C_Map.GetMapLevels=function()error("unavailable")end
assert(not S.GetZoneLevelText(1))
C_Map.GetMapLevels=nil; assert(not S.GetZoneLevelText(1))
C_Map.GetMapLevels=levels
local label={shown=false,text=""}
function label:SetPoint()end
function label:SetJustifyH()end
function label:SetShadowColor()end
function label:SetShadowOffset()end
function label:Show()self.shown=true end
function label:Hide()self.shown=false end
function label:SetText(t)self.text=t end
local width, visible, blocked=400,true,false
local hooks={}
S.toolbar={CreateFontString=function()return label end}
S.map={GetMapID=function()return 1 end,IsShown=function()return visible end,GetCanvasContainer=function()return {GetWidth=function()return width end} end,HookScript=function(_,k,v)hooks[k]=v end,OnMapChanged=function()end,OnCanvasSizeChanged=function()end}
hooksecurefunc=function(_,k,v)hooks[k]=v end
S.db={zoneLevels=true}
S.ViewBlocked=function()return S.Blocked() end
S.Blocked=function()return blocked end
S.InitZoneLevels()
S.RefreshZoneLevels(); assert(label.shown and label.text=="Levels 10–20")
kind=4; hooks.OnMapChanged(); assert(not label.shown and label.text=="")
kind=3; hooks.OnMapChanged(); assert(label.shown)
width=200; hooks.OnCanvasSizeChanged(); assert(not label.shown)
width=400; hooks.OnCanvasSizeChanged(); assert(label.shown)
blocked=true; S.RefreshZoneLevels(); assert(not label.shown)
blocked=false; S.RefreshZoneLevels(); assert(label.shown)
S.db.zoneLevels=false; S.RefreshZoneLevels(); assert(not label.shown)
S.db.zoneLevels=true; S.RefreshZoneLevels(); assert(label.shown)
hooks.OnHide(); assert(not label.shown)
visible=false; S.RefreshZoneLevels(); assert(not label.shown)
print("Zone level validation, map transitions, resize, settings and suspension tests passed")
