local S={}
local secret={}
issecretvalue=function(v)return v==secret end
function S.Number(v)return type(v)=="number" and v==v and v>-math.huge and v<math.huge end
function S.Point(x,y)return S.Number(x) and S.Number(y) and x>=0 and x<=1 and y>=0 and y<=1 end
assert(loadfile("SepulcherMaps/InstanceMinimapData.lua"))("SM",S)
assert(loadfile("SepulcherMaps/DungeonBossData.lua"))("SM",S)
assert(loadfile("SepulcherMaps/DungeonBossMarkers.lua"))("SM",S)
local floor=S.InstanceMinimapData[3039][1]
local rows=S.BossRows(3039,floor)
assert(#rows==6 and rows[5][5]=="event" and rows[6][2]=="Overlord Mugg")
assert(not S.BossRows(36,floor) and not S.BossRows(3039,{}))
local x,y,size=S.BossGeometry(1000,600,.325,.676,"small")
assert(x==325 and math.abs(y+405.6)<.001 and size==14)
assert(not S.BossGeometry(0,600,.5,.5,"medium"))
local edit,visible,gameID=false,true,3039
S.ViewBlocked=function()return edit end
S.Blocked=function()return true end -- combat must not disable static rendering
S.InstanceFloorVisible=function()return visible end
S.CurrentInstance=function()return gameID,"party" end
S.map={IsShown=function()return visible end}
S.db={bossPins=true,travelPinSize="medium"}
local frames={}
local function widget()
 local w={shown=false,scripts={}}
 for _,k in ipairs({"SetFrameLevel","EnableMouse","SetPropagateMouseClicks","SetPropagateMouseMotion","SetAllPoints","SetTexture","SetTexCoord","SetTextColor","ClearAllPoints","SetScale"}) do w[k]=function()end end
 function w:SetPoint(...)self.point={...}end
 function w:SetSize(a,b)self.width,self.height=a,b end
 function w:GetSize()return self.width or 600,self.height or 400 end
 function w:GetFrameLevel()return 1 end
 function w:SetScript(k,v)self.scripts[k]=v end
 function w:SetDesaturated(v)self.desat=v end
 function w:SetVertexColor(...)self.color={...}end
 function w:SetText(v)self.text=v end
 function w:CreateTexture()return widget()end
 function w:CreateFontString()return widget()end
 function w:Show()self.shown=true end
 function w:Hide()self.shown=false end
 return w
end
CreateFrame=function(_,_,paper)local f=widget();f.parent=paper;frames[#frames+1]=f;return f end
local paper=widget()
S.StartBossMarkers(paper,3039,floor)
assert(#frames==6 and frames[1].shown and frames[5].shown)
local p=frames[1]
assert(p.parent==paper and p.width==18 and p.number.text=="1")
assert(p.ring.desat and not frames[5].ring.desat)
assert(math.abs(p.point[4]-195)<.001 and math.abs(p.point[5]+270.4)<.001)
paper:SetSize(1200,800);S.RefreshBossMarkers()
assert(math.abs(p.point[4]-390)<.001 and p.width==18)
S.db.travelPinSize="large"; S.RefreshBossMarkers(); assert(p.width==22)
S.BossEncounterEnded("Slavecrusher Grox",0);assert(not p.done)
S.BossEncounterEnded(secret,1);assert(not p.done)
S.BossEncounterEnded("Slavecrusher Grox",secret);assert(not p.done)
gameID=36;S.BossEncounterEnded("Slavecrusher Grox",1);assert(not p.done)
gameID=3039;S.BossEncounterEnded("Slavecrusher Grox",1);assert(p.done and p.ring.color[1]==.48)
S.ResetBossVisit();assert(not p.done and p.ring.color[1]==1)
S.db.bossPins=false; S.RefreshBossMarkers();assert(not p.shown)
S.db.bossPins=true; S.RefreshBossMarkers();assert(p.shown)
edit=true;S.RefreshBossMarkers();assert(not p.shown)
edit=false;S.RefreshBossMarkers();assert(p.shown)
S.StopBossMarkers();assert(not p.shown)
S.StartBossMarkers(paper,36,floor);assert(not p.shown)
S.StartBossMarkers(paper,3039,floor);assert(#frames==6 and p.shown)
visible=false;S.RefreshBossMarkers();assert(not p.shown)
print("Boss dataset identity, geometry, combat, defeat state, toggles and cleanup passed")

assert(loadfile("SepulcherMaps/InstanceFloorData.lua"))("SM",S)
local imported,matched=0,0
for _,source in ipairs({S.InstanceFloorData,S.InstanceMinimapData}) do
 for id,floors in pairs(source) do
  if id~=3039 then for _,f in ipairs(floors) do
   if f.bossMapKey then local rows=assert(S.BossRows(id,f)); imported=imported+#rows; matched=matched+1; assert(not S.BossRows(3039,f)) end
  end end
 end
end
assert(imported==198 and matched==56)
print("Forever encounter coverage and floor identity validated")
