local _, S = ...
local panel, viewport, scrollChild, paper, title, status, prev, nextFloor, close, tiles
local floorList, floorIndex, mapName, instanceID
local followTimer, followPlayer, observedFloor, manualBrowse
local fitScale, zoom, drag, geometry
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
function S.SelectInstanceFloor(gameID,kind,wing)
    if not safe(kind) or kind~="party" or not S.Number(gameID) then return end
    if wing~=nil then
        if not safe(wing) or type(wing)~="string" then return end
        local spec=S.InstanceWingMaps and S.InstanceWingMaps[gameID] and S.InstanceWingMaps[gameID][wing]
        if not spec then return end
        local source=spec.minimap and S.InstanceMinimapData or S.InstanceFloorData
        local all=source and source[gameID]
        if not all then return end
        local selected={}
        for _,id in ipairs(spec.maps) do
            local match
            for _,floor in ipairs(all) do
                if (spec.minimap and floor.referenceID or not spec.minimap and floor.positionMap)==id then
                    if match then return end
                    match=floor
                end
            end
            if not match or not S.NativeFloorAvailable(match) then return end
            selected[#selected+1]=match
        end
        if #selected>0 then return selected end
        return
    end
    local floors=S.InstanceFloorData[gameID]
    -- Only probe the first reference floor, without guessing player floor.
    if floors and S.NativeFloorAvailable(floors[1]) then return floors end
    floors=S.InstanceMinimapData and S.InstanceMinimapData[gameID]
    if floors and S.NativeFloorAvailable(floors[1]) then return floors end
end
function S.InstanceFloorVisible()
    return panel and panel:IsShown()
end
local function stopFollow()
    if followTimer then followTimer:Cancel(); followTimer=nil end
    followPlayer,observedFloor,manualBrowse=nil,nil,nil
end
local function stopDrag()
    drag=nil
    if viewport then viewport:SetScript("OnUpdate",nil) end
end
function S.HideInstanceFloor(silent)
    if not panel then return end
    local was=panel:IsShown()
    stopFollow()
    stopDrag()
    if S.StopFloorMarkers then S.StopFloorMarkers() end
    if S.StopBossMarkers then S.StopBossMarkers() end
    panel:Hide()
    restoreToolbar()
    for _,t in ipairs(tiles) do t:Hide(); t:SetTexture(nil) end
    floorList,floorIndex,mapName,instanceID=nil,nil,nil,nil
    geometry,fitScale,zoom=nil,nil,nil
    if was and not silent and S.map:IsShown() and not S.ViewBlocked() then S.Apply() end
end
-- A single full-size reference uses uniform scaling and preserves calibration.
function S.FloorFitGeometry(w,h,aw,ah,z)
    if not S.Number(w) or not S.Number(h) or not S.Number(aw) or not S.Number(ah) or not S.Number(z) or w<=0 or h<=0 or aw<=0 or ah<=0 or z<1 then return end
    local fit=math.min(w/aw,h/ah)
    local s=fit*z
    local iw,ih=aw*s,ah*s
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
local function layout(reset)
    if not S.InstanceFloorVisible() or S.ViewBlocked() then return end
    local w,h=viewport:GetSize()
    if reset then zoom=1 end
    local g=S.FloorFitGeometry(w,h,W,H,zoom or 1)
    if not g then return end
    geometry,fitScale=g,g.fit
    local s=g.scale
    scrollChild:SetSize(g.cw,g.ch)
    paper:ClearAllPoints(); paper:SetPoint("TOPLEFT",scrollChild,"TOPLEFT",g.x,-g.y)
    paper:SetSize(g.iw,g.ih)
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
    if viewport.UpdateScrollChildRect then viewport:UpdateScrollChildRect() end
    if reset then scrollTo(0,0) else scrollTo(viewport:GetHorizontalScroll(),viewport:GetVerticalScroll()) end
    if S.RefreshFloorMarkers then S.RefreshFloorMarkers() end
    if S.RefreshBossMarkers then S.RefreshBossMarkers() end
end
-- Remember one selected reference (not player coordinates or a history).
-- A stable artwork identifier avoids restoring an unrelated reordered floor.
local function floorKey(floor)
    local key=floor.referenceID or floor.positionMap or (floor.tiles and floor.tiles[1] and floor.tiles[1][1]) or floor[1]
    if S.Number(key) and key>0 and key%1==0 then return key end
end
local function rememberedIndex(id,floors)
    local saved=S.db and S.db.lastDungeonFloor
    if type(saved)~="table" or saved.instance~=id or not S.Number(saved.key) then return end
    local match
    for i,floor in ipairs(floors) do
        if floorKey(floor)==saved.key then if match then return end;match=i end
    end
    return match
end
local function rememberFloor()
    if not followPlayer or not S.db or not floorList or not floorIndex then return end
    local id,kind=S.CurrentInstance()
    local key=floorKey(floorList[floorIndex])
    if id==instanceID and kind=="party" and key then S.db.lastDungeonFloor={instance=id,key=key} end
end
local function showFloor(index)
    if S.ViewBlocked() or not floorList or not floorList[index] then return false end
    if not S.NativeFloorAvailable(floorList[index]) then
        if status and not S.InstanceFloorVisible() then status:SetText("This floor's artwork is unavailable in this client.") end
        return false
    end
    stopDrag()
    if S.StopFloorMarkers then S.StopFloorMarkers() end
    if S.StopBossMarkers then S.StopBossMarkers() end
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
            t:SetVertexColor(1,1,1)
            t:Show()
        end
    end
    floorIndex=index
    title:SetText(mapName)
    local base=(floor.tiles and "Minimap reference %d/%d" or "Reference map %d/%d"):format(index,#floorList)
    status:SetText(base.." · positions unavailable")
    prev:SetEnabled(index>1); nextFloor:SetEnabled(index<#floorList)
    if #floorList>1 then prev:Show(); nextFloor:Show() else prev:Hide(); nextFloor:Hide() end
    showPanel(); layout(true)
    if S.StartFloorMarkers then S.StartFloorMarkers(paper,status,instanceID,floor,base) end
    if S.StartBossMarkers then S.StartBossMarkers(paper,instanceID,floor) end
    rememberFloor()
    return true
end
local function detectedIndex()
    if not followPlayer or not floorList then return end
    local actual,kind=S.CurrentInstance()
    if actual~=instanceID or kind~="party" then return end
    local index=S.IdentifyPositionFloor and S.IdentifyPositionFloor(instanceID,floorList)
    if index then return index end
    local estimated=S.EstimatedCurrentFloor and S.EstimatedCurrentFloor(instanceID)
    if estimated then
        for i,floor in ipairs(floorList) do if floor==estimated then return i end end
    end
end
function S.RefreshInstanceFloorSelection()
    if not followPlayer or not S.InstanceFloorVisible() or not S.map:IsShown() or S.ViewBlocked() or not S.db.instanceFloors then return end
    local id,kind=S.CurrentInstance()
    if id~=instanceID or kind~="party" then S.HideInstanceFloor(true);return end
    local index=detectedIndex()
    if not index then return end
    if observedFloor~=index then observedFloor=index;manualBrowse=nil end
    if not manualBrowse and index~=floorIndex then showFloor(index) end
end
local function browseFloor(index)
    if not floorList or not floorList[index] then return end
    local current=detectedIndex()
    if current then observedFloor=current end
    if showFloor(index) then manualBrowse=true end
end
function S.ShowInstanceFloor(gameID,kind,name,wing)
    if S.ViewBlocked() or not S.map:IsShown() or not S.db.instanceFloors then return false end
    local floors=S.SelectInstanceFloor(gameID,kind,wing)
    if not floors then return false end
    stopFollow()
    floorList,mapName,instanceID=floors,name or "Dungeon",gameID
    local actual,actualKind=S.CurrentInstance()
    followPlayer=wing==nil and actual==gameID and actualKind=="party"
    observedFloor=detectedIndex()
    local index=observedFloor or (followPlayer and rememberedIndex(gameID,floors)) or 1
    if showFloor(index) or index~=1 and showFloor(1) then
        if followPlayer and #floors>1 and C_Timer and C_Timer.NewTicker then
            followTimer=C_Timer.NewTicker(.5,S.RefreshInstanceFloorSelection)
        end
        return true
    end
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
    tiles={}
    -- Overlay compact controls above the scroll child; do not reduce the
    -- image area to make room for them. Keep the existing toolbar clear.
    local controls=CreateFrame("Frame",nil,panel)
    controls:SetAllPoints(panel)
    controls:SetFrameLevel(viewport:GetFrameLevel()+10)
    title=controls:CreateFontString(nil,"OVERLAY","GameFontNormal")
    title:SetPoint("TOPLEFT",10,-10)
    title:SetPoint("RIGHT",controls,"RIGHT",-160,0)
    title:SetJustifyH("LEFT")
    if title.SetShadowOffset then title:SetShadowOffset(1,-1) end
    close=S.Button(controls,"Zone map",78); close:SetPoint("TOPRIGHT",-66,-6)
    close:SetScript("OnClick",function() if not S.ViewBlocked() then S.HideInstanceFloor() end end)
    prev=S.Button(controls,"<",24); prev:SetPoint("BOTTOMLEFT",6,4)
    nextFloor=S.Button(controls,">",24); nextFloor:SetPoint("LEFT",prev,"RIGHT",2,0)
    prev:SetScript("OnClick",function() if floorIndex then browseFloor(floorIndex-1) end end)
    nextFloor:SetScript("OnClick",function() if floorIndex then browseFloor(floorIndex+1) end end)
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
