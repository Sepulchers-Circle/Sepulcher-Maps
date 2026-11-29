local _, S = ...
local panel, viewport, scrollChild, paper, title, status, prev, nextFloor, close, tiles
local floorList, floorIndex, mapName, instanceID
local fitScale, zoom, drag, geometry
local illustration, illustrationButton, illustrated, styled
local styleBorder
local inset, insetPaper, insetTiles, insetFloor
local toolbarLevel
local function showPanel()
    panel:Show()
    if S.toolbar then
        if not toolbarLevel then toolbarLevel=S.toolbar:GetFrameLevel() end
        S.toolbar:SetFrameLevel(panel:GetFrameLevel()+20)
    end
end
local function restoreToolbar()
    if toolbarLevel and S.toolbar then S.toolbar:SetFrameLevel(toolbarLevel) end
    toolbarLevel=nil
end
local ILLUSTRATION_PATH="Interface\\AddOns\\SepulcherMaps\\KroldokIllustrated.blp"
local ILLUSTRATION_UV=789/1024
local ILLUSTRATION_W,ILLUSTRATION_H=1024,789
function S.HasInstanceIllustration(gameID,kind)
    return S.Number(gameID) and gameID==3039 and (not issecretvalue or not issecretvalue(kind)) and kind=="party"
end
local function safe(v) return not issecretvalue or not issecretvalue(v) end
local function clamp(n,a,b) return math.max(a,math.min(b,n)) end
local W,H,TILE=1002,668,256
-- Public, unrestricted file-availability APIs only. Never read archives or
-- fall back to unverified files when the running client refuses a lookup.
function S.NativeFloorAvailable(floor)
    local api=C_UIFileAsset
    if type(floor)~="table" or not api or not api.IsKnownFile or not api.IsLooseFile then return false end
    local list=floor.tiles or floor
    if type(list)~="table" or (floor.tiles and (#list<1 or #list>128)) or (not floor.tiles and #list~=12) then return false end
    for _,entry in ipairs(list) do
        local id=entry
        if floor.tiles then
            if type(entry)~="table" or #entry~=14 then return false end
            for i=1,14 do if not S.Number(entry[i]) then return false end end
            if entry[4]<=0 or entry[5]<=0 or entry[2]<0 or entry[3]<0 or entry[2]+entry[4]>W+1 or entry[3]+entry[5]>H+1 or entry[14]<0 or entry[14]>7 or entry[14]%1~=0 then return false end
            -- Rotated native tiles may have corner UVs outside 0..1.
            for i=6,13 do if math.abs(entry[i])>3 then return false end end
            id=entry[1]
        end
        if not S.Number(id) or id<=0 then return false end
        local ok,known=pcall(api.IsKnownFile,id)
        if not ok or not safe(known) or known~=true then return false end
        local success,loose=pcall(api.IsLooseFile,id)
        if not success or not safe(loose) or loose~=false then return false end
    end
    return true
end
function S.SelectInstanceFloor(gameID,kind)
    if not safe(kind) or kind~="party" or not S.Number(gameID) then return end
    local floors=S.InstanceFloorData[gameID]
    -- Only probe the first reference floor, without guessing player floor.
    if floors and S.NativeFloorAvailable(floors[1]) then return floors end
    floors=S.InstanceMinimapData and S.InstanceMinimapData[gameID]
    if floors and S.NativeFloorAvailable(floors[1]) then return floors end
end
function S.InstanceFloorVisible()
    return panel and panel:IsShown()
end
local function hideInset()
    if inset then inset:Hide() end
    if insetTiles then for _,t in ipairs(insetTiles) do t:Hide(); t:SetTexture(nil) end end
    insetFloor=nil
end
local function stopDrag()
    drag=nil
    if viewport then viewport:SetScript("OnUpdate",nil) end
end
function S.HideInstanceFloor(silent)
    if not panel then return end
    local was=panel:IsShown()
    stopDrag()
    if S.StopFloorMarkers then S.StopFloorMarkers() end
    hideInset()
    panel:Hide()
    restoreToolbar()
    illustrated,styled=false,false
    if styleBorder then styleBorder:Hide() end
    if illustration then illustration:Hide(); illustration:SetTexture(nil) end
    for _,t in ipairs(tiles) do t:Hide(); t:SetTexture(nil) end
    floorList,floorIndex,mapName,instanceID=nil,nil,nil,nil
    geometry,fitScale,zoom=nil,nil,nil
    if was and not silent and S.map:IsShown() and not S.ViewBlocked() then S.Apply() end
end
-- Illustrated maps fill the canvas on both axes, like native zone art.
-- Keep the calibrated reference's original aspect ratio for navigation.
-- Both modes retain the complete map; never crop the entrance or paths.
function S.FloorFitGeometry(w,h,aw,ah,z,fill)
    if not S.Number(w) or not S.Number(h) or not S.Number(aw) or not S.Number(ah) or not S.Number(z) or w<=0 or h<=0 or aw<=0 or ah<=0 or z<1 then return end
    local fit=math.min(w/aw,h/ah)
    local s=fit*z
    local iw,ih=aw*s,ah*s
    if fill then iw,ih=w*z,h*z end
    local cw,ch=math.max(w,iw),math.max(h,ih)
    return {fit=fit,scale=s,scaleX=iw/aw,scaleY=ih/ah,iw=iw,ih=ih,cw=cw,ch=ch,x=(cw-iw)/2,y=(ch-ih)/2,maxX=cw-w,maxY=ch-h}
end
function S.FloorZoomOffset(old,new,hx,hy,x,y)
    local rx,ry=new.scaleX/old.scaleX,new.scaleY/old.scaleY
    return clamp((hx+x-old.x)*rx+new.x-x,0,new.maxX),
           clamp((hy+y-old.y)*ry+new.y-y,0,new.maxY)
end
local function scrollTo(x,y)
    if not geometry then return end
    viewport:SetHorizontalScroll(clamp(x,0,geometry.maxX))
    viewport:SetVerticalScroll(clamp(y,0,geometry.maxY))
end
-- The inset is an independently calibrated native reference, not an overlay
-- projected onto the unregistered painting. Its geometry is aspect-preserving.
local function layoutInset()
    if not insetFloor or not inset then return end
    local w,h=viewport:GetSize()
    if not S.Number(w) or not S.Number(h) or w<=0 or h<=0 then return end
    local iw=math.min(300,w*.42,h*.55*W/H)
    local ih=iw*H/W
    if iw<=0 or ih<=0 then return end
    inset:SetSize(iw+8,ih+24)
    insetPaper:SetSize(iw,ih)
    local s=iw/W
    for i,r in ipairs(insetFloor.tiles) do
        local t=insetTiles[i]
        t:ClearAllPoints(); t:SetPoint("TOPLEFT",insetPaper,"TOPLEFT",r[2]*s,-r[3]*s)
        t:SetSize(r[4]*s,r[5]*s)
    end
end
local function showInset(floor)
    hideInset()
    if not floor.tiles or not S.NativeFloorAvailable(floor) then return false end
    if not inset then
        inset=CreateFrame("Frame",nil,panel,"BackdropTemplate")
        inset:SetPoint("TOPRIGHT",panel,"TOPRIGHT",-8,-36)
        inset:SetFrameLevel(viewport:GetFrameLevel()+12)
        inset:EnableMouse(false)
        inset:SetBackdrop({bgFile="Interface\\\\Buttons\\\\WHITE8X8",edgeFile="Interface\\\\Tooltips\\\\UI-Tooltip-Border",edgeSize=10})
        inset:SetBackdropColor(.10,.075,.045,.97); inset:SetBackdropBorderColor(.83,.65,.30,1)
        local heading=inset:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
        heading:SetPoint("TOP",inset,"TOP",0,-5); heading:SetText("Live position · reference")
        insetPaper=CreateFrame("Frame",nil,inset)
        insetPaper:SetPoint("TOPLEFT",inset,"TOPLEFT",4,-20)
        insetPaper:EnableMouse(false)
        insetTiles={}
    end
    for i,r in ipairs(floor.tiles) do
        local t=insetTiles[i]
        if not t then t=insetPaper:CreateTexture(nil,"ARTWORK"); insetTiles[i]=t end
        local ok,result=pcall(t.SetTexture,t,r[1])
        if not ok or not safe(result) or result==false then hideInset(); return false end
        if not pcall(t.SetTexCoord,t,unpack(r,6,13)) or not pcall(t.SetDrawLayer,t,"ARTWORK",r[14]) then hideInset(); return false end
        t:Show()
    end
    insetFloor=floor
    layoutInset(); inset:Show()
    return true
end
local function layout(reset)
    if not S.InstanceFloorVisible() or S.ViewBlocked() then return end
    local w,h=viewport:GetSize()
    if reset then zoom=1 end
    local aw,ah=W,H
    if illustrated then aw,ah=ILLUSTRATION_W,ILLUSTRATION_H end
    local g=S.FloorFitGeometry(w,h,aw,ah,zoom or 1,illustrated)
    if not g then return end
    geometry,fitScale=g,g.fit
    local s=g.scale
    scrollChild:SetSize(g.cw,g.ch)
    paper:ClearAllPoints(); paper:SetPoint("TOPLEFT",scrollChild,"TOPLEFT",g.x,-g.y)
    paper:SetSize(g.iw,g.ih)
    if illustrated and illustration then
        illustration:ClearAllPoints(); illustration:SetPoint("TOPLEFT",paper,"TOPLEFT",0,0)
        illustration:SetSize(g.iw,g.ih)
    else
        local floor=floorList and floorList[floorIndex]
        if not floor then return end
        local list=floor.tiles or floor
        for i=1,#list do
            local t=tiles[i]
            t:ClearAllPoints()
            if floor.tiles then
                local r=list[i]
                t:SetPoint("TOPLEFT",paper,"TOPLEFT",r[2]*s,-r[3]*s)
                t:SetSize(r[4]*s,r[5]*s)
            else
                local col,row=(i-1)%4,math.floor((i-1)/4)
                local tw,th=math.min(TILE,W-col*TILE),math.min(TILE,H-row*TILE)
                t:SetPoint("TOPLEFT",paper,"TOPLEFT",col*TILE*s,-row*TILE*s)
                t:SetSize(tw*s,th*s)
            end
        end
    end
    if viewport.UpdateScrollChildRect then viewport:UpdateScrollChildRect() end
    if reset then scrollTo(0,0) else scrollTo(viewport:GetHorizontalScroll(),viewport:GetVerticalScroll()) end
    if illustrated then layoutInset() end
    if S.RefreshFloorMarkers then S.RefreshFloorMarkers() end
end
local showFloor
local function showIllustration(index)
    if instanceID~=3039 or index~=1 or not floorList or not floorList[index] then return false end
    if not illustration then illustration=paper:CreateTexture(nil,"ARTWORK",nil,7) end
    local ok,result=pcall(illustration.SetTexture,illustration,ILLUSTRATION_PATH)
    if not ok or not safe(result) or result~=true then
        illustration:Hide(); illustration:SetTexture(nil); return false
    end
    if not pcall(illustration.SetTexCoord,illustration,0,1,0,ILLUSTRATION_UV) then
        illustration:Hide(); illustration:SetTexture(nil); return false
    end
    stopDrag()
    if S.StopFloorMarkers then S.StopFloorMarkers() end
    for _,t in ipairs(tiles) do t:Hide(); t:SetTexture(nil) end
    illustrated,styled=true,false; floorIndex=index
    if styleBorder then styleBorder:Hide() end
    title:SetText(mapName)
    illustrationButton:SetText("Reference"); illustrationButton:Show()
    prev:SetEnabled(index>1); nextFloor:SetEnabled(index<#floorList)
    if #floorList>1 then prev:Show(); nextFloor:Show() else prev:Hide(); nextFloor:Hide() end
    status:SetText("Illustration · live reference unavailable")
    illustration:Show(); showPanel(); layout(true)
    if showInset(floorList[index]) then
        status:SetText("Illustration · live reference")
        if S.StartFloorMarkers then S.StartFloorMarkers(insetPaper,status,instanceID,floorList[index],"Illustration · live reference") end
    end
    return true
end
showFloor=function(index,mode)
    if S.ViewBlocked() or not floorList or not floorList[index] then return false end
    local canStyle=instanceID==3039 and index==1
    -- Opening a floor always prefers its available full illustration.
    if not mode and canStyle and showIllustration(index) then return true end
    mode=mode or (canStyle and "styled" or "reference")
    if mode=="artwork" then return canStyle and showIllustration(index) or false end
    if not S.NativeFloorAvailable(floorList[index]) then
        if status and not S.InstanceFloorVisible() then status:SetText("This floor's artwork is unavailable in this client.") end
        return false
    end
    stopDrag()
    if S.StopFloorMarkers then S.StopFloorMarkers() end
    hideInset()
    illustrated,styled=false,canStyle and mode=="styled"
    if styleBorder then styleBorder:SetShown(styled) end
    if illustration then illustration:Hide(); illustration:SetTexture(nil) end
    local floor=floorList[index]
    local list=floor.tiles or floor
    for i=#tiles+1,#list do tiles[i]=paper:CreateTexture(nil,"ARTWORK") end
    for i,t in ipairs(tiles) do
        if i>#list then t:Hide(); t:SetTexture(nil)
        else
            local r=list[i]
            local ok,result=pcall(t.SetTexture,t,floor.tiles and r[1] or r)
            if not ok or not safe(result) or result==false then S.HideInstanceFloor(); return false end
            if floor.tiles then
                ok=pcall(t.SetTexCoord,t,unpack(r,6,13))
                if ok then ok=pcall(t.SetDrawLayer,t,"ARTWORK",r[14]) end
            else
                local col,row=(i-1)%4,math.floor((i-1)/4)
                ok=pcall(t.SetTexCoord,t,0,math.min(TILE,W-col*TILE)/TILE,0,math.min(TILE,H-row*TILE)/TILE)
                if ok then ok=pcall(t.SetDrawLayer,t,"ARTWORK",0) end
            end
            if not ok then S.HideInstanceFloor(); return false end
            -- Color-only treatment: identical native UVs, positions and dimensions.
            if styled then t:SetVertexColor(1,.96,.86) else t:SetVertexColor(1,1,1) end
            t:Show()
        end
    end
    floorIndex=index
    title:SetText(styled and (mapName.."  ·  N ↑") or mapName)
    if illustrationButton then
        illustrationButton:SetText("Illustration")
        if instanceID==3039 then illustrationButton:Show() else illustrationButton:Hide() end
    end
    if S.StopFloorMarkers then S.StopFloorMarkers() end
    local base=styled and "Styled reference" or (floor.tiles and "Minimap reference %d/%d" or "Reference map %d/%d"):format(index,#floorList)
    status:SetText(base.." · positions unavailable")
    prev:SetEnabled(index>1); nextFloor:SetEnabled(index<#floorList)
    if #floorList>1 then prev:Show(); nextFloor:Show() else prev:Hide(); nextFloor:Hide() end
    showPanel(); layout(true)
    if S.StartFloorMarkers then S.StartFloorMarkers(paper,status,instanceID,floor,base) end
    return true
end
-- The illustration already includes live tracking on its calibrated inset.
-- Reference is an optional full-size view, not an activation step.
function S.ToggleInstanceIllustration()
    if S.ViewBlocked() or not S.InstanceFloorVisible() or instanceID~=3039 or not floorIndex then return false end
    if illustrated then return showFloor(floorIndex,"reference") end
    return showFloor(floorIndex,"artwork")
end
function S.ShowInstanceFloor(gameID,kind,name)
    if S.ViewBlocked() or not S.map:IsShown() or not S.db.instanceFloors then return false end
    local floors
    if S.HasInstanceIllustration(gameID,kind) then
        -- Prefer full illustration; native geometry remains the tracking fallback.
        floors=S.InstanceMinimapData and S.InstanceMinimapData[gameID]
    else floors=S.SelectInstanceFloor(gameID,kind) end
    if not floors then return false end
    floorList,mapName,instanceID=floors,name or "Dungeon",gameID
    local index=1
    if not S.HasInstanceIllustration(gameID,kind) and S.SelectPositionFloor then index=S.SelectPositionFloor(gameID,floors) end
    if showFloor(index) then return true end
    S.HideInstanceFloor(true)
    return false
end
function S.InitInstanceFloors()
    local m=S.map; local canvas=m:GetCanvasContainer()
    panel=CreateFrame("Frame",nil,m,"BackdropTemplate")
    -- Occupy exactly the native map canvas. No inset panel or reserved
    -- header/footer rows; the quest log remains outside these anchors.
    panel:SetPoint("TOPLEFT",canvas,"TOPLEFT",0,0)
    panel:SetPoint("BOTTOMRIGHT",canvas,"BOTTOMRIGHT",0,0)
    panel:SetFrameLevel(canvas:GetFrameLevel()+1000)
    S.instanceFloorPanel=panel
    panel:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"})
    panel:SetBackdropColor(.62,.43,.23,1)
    -- Real parchment from the running client's unrestricted UI. A warm
    -- opaque base remains if the texture is unavailable; never expose
    -- the unrelated outdoor map underneath or invent missing terrain.
    local parchment=panel:CreateTexture(nil,"BACKGROUND")
    parchment:SetAllPoints(panel)
    local ok,loaded=pcall(parchment.SetTexture,parchment,"Interface\\QuestFrame\\QuestBG")
    if ok and safe(loaded) and loaded==true then
        parchment:SetTexCoord(0,.586,0,.65)
        parchment:SetVertexColor(.83,.72,.55,1)
    else parchment:Hide() end
    panel:EnableMouse(true)
    viewport=CreateFrame("ScrollFrame",nil,panel)
    viewport:SetPoint("TOPLEFT",panel,"TOPLEFT",0,0)
    viewport:SetPoint("BOTTOMRIGHT",panel,"BOTTOMRIGHT",0,0)
    viewport:EnableMouse(true); viewport:EnableMouseWheel(true)
    scrollChild=CreateFrame("Frame",nil,viewport); scrollChild:SetSize(1,1)
    viewport:SetScrollChild(scrollChild)
    paper=CreateFrame("Frame",nil,scrollChild); paper:SetSize(1,1)
    -- Cosmetic border anchored to the paper, not a second map projection.
    -- The native marker renderer sits above this frame and the tile art.
    styleBorder=CreateFrame("Frame",nil,paper,"BackdropTemplate")
    styleBorder:SetAllPoints(paper)
    styleBorder:SetFrameLevel(paper:GetFrameLevel()+1)
    styleBorder:EnableMouse(false)
    styleBorder:SetBackdrop({edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=12})
    styleBorder:SetBackdropBorderColor(.83,.65,.30,.95)
    styleBorder:Hide()
    tiles={}
    inset,insetPaper,insetTiles,insetFloor=nil,nil,nil,nil
    -- Overlay compact controls above the scroll child; do not reduce the
    -- image area to make room for them. Keep the existing toolbar clear.
    local controls=CreateFrame("Frame",nil,panel)
    controls:SetAllPoints(panel)
    controls:SetFrameLevel(viewport:GetFrameLevel()+10)
    title=controls:CreateFontString(nil,"OVERLAY","GameFontNormal")
    title:SetPoint("TOPLEFT",10,-10)
    title:SetPoint("RIGHT",controls,"RIGHT",-250,0)
    title:SetJustifyH("LEFT")
    if title.SetShadowOffset then title:SetShadowOffset(1,-1) end
    close=S.Button(controls,"Zone map",78); close:SetPoint("TOPRIGHT",-66,-6)
    close:SetScript("OnClick",function() if not S.ViewBlocked() then S.HideInstanceFloor() end end)
    illustrationButton=S.Button(controls,"Illustration",82)
    illustrationButton:SetPoint("RIGHT",close,"LEFT",-3,0)
    illustrationButton:SetScript("OnClick",S.ToggleInstanceIllustration); illustrationButton:Hide()
    prev=S.Button(controls,"<",24); prev:SetPoint("BOTTOMLEFT",6,4)
    nextFloor=S.Button(controls,">",24); nextFloor:SetPoint("LEFT",prev,"RIGHT",2,0)
    prev:SetScript("OnClick",function() if floorIndex then showFloor(floorIndex-1) end end)
    nextFloor:SetScript("OnClick",function() if floorIndex then showFloor(floorIndex+1) end end)
    status=controls:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    status:SetPoint("BOTTOM",controls,"BOTTOM",0,7)
    status:SetJustifyH("CENTER"); status:SetWordWrap(false)
    if status.SetShadowOffset then status:SetShadowOffset(1,-1) end
    viewport:SetScript("OnMouseWheel",function(self,delta)
        if S.ViewBlocked() or not fitScale or not S.db.smoothZoom or not S.Number(delta) then return end
        local old=zoom or 1
        local target=clamp(old*1.45^clamp(delta,-8,8),1,3)
        if math.abs(old-target)<.000001 then return end
        local x,y=GetCursorPosition(); local s=self:GetEffectiveScale()
        local l,t=self:GetLeft(),self:GetTop()
        if not S.Number(s) or s<=0 or not S.Number(l) or not S.Number(t) or not S.Number(x) or not S.Number(y) then return end
        x,y=x/s-l,t-y/s
        local hx,hy=self:GetHorizontalScroll(),self:GetVerticalScroll()
        local previous=geometry
        zoom=target; layout(false)
        if previous and geometry then scrollTo(S.FloorZoomOffset(previous,geometry,hx,hy,x,y)) end
    end)
    viewport:SetScript("OnMouseDown",function(self,button)
        if button~="LeftButton" or S.ViewBlocked() or not S.db.smoothZoom or (zoom or 1)<=1 then return end
        local x,y=GetCursorPosition()
        if not S.Number(x) or not S.Number(y) then return end
        drag={x=x,y=y,h=self:GetHorizontalScroll(),v=self:GetVerticalScroll()}
        self:SetScript("OnUpdate",function(v)
            if not drag or S.ViewBlocked() or not IsMouseButtonDown("LeftButton") then stopDrag(); return end
            local a,b=GetCursorPosition(); local s=v:GetEffectiveScale()
            if S.Number(a) and S.Number(b) and S.Number(s) and s>0 then scrollTo(drag.h-(a-drag.x)/s,drag.v+(b-drag.y)/s) end
        end)
    end)
    viewport:SetScript("OnMouseUp",function(_,button)
        stopDrag()
        if button=="RightButton" and not S.ViewBlocked() and not IsShiftKeyDown() and not IsControlKeyDown() and not IsAltKeyDown() then S.HideInstanceFloor() end
    end)
    viewport:SetScript("OnSizeChanged",function() stopDrag(); layout(true) end)
    if m.OnCanvasSizeChanged then hooksecurefunc(m,"OnCanvasSizeChanged",function() if S.InstanceFloorVisible() then layout(true) end end) end
    panel:HookScript("OnHide",function() stopDrag(); restoreToolbar() end)
    panel:Hide()
    m:HookScript("OnHide",function() S.HideInstanceFloor(true) end)
    if m.OnMapChanged then hooksecurefunc(m,"OnMapChanged",function() S.HideInstanceFloor() end) end
end
