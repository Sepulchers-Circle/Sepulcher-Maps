local _, S = ...
local function tooltip(button,title,detail)
    button:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_BOTTOMLEFT")
        GameTooltip:SetText(title,1,.82,.35)
        GameTooltip:AddLine(detail,.9,.9,.9,true); GameTooltip:Show()
    end)
    button:SetScript("OnLeave",function() if GameTooltip:IsOwned(button) then GameTooltip:Hide() end end)
end
S.Tooltip = tooltip
function S.Button(parent,text,width)
    local b = CreateFrame("Button",nil,parent,"UIPanelButtonTemplate")
    b:SetSize(width or 26,22); b:SetText(text or ""); return b
end
local function nativeBlocked(frame)
    return S.Blocked() or (S.NativeMutationBlocked and S.NativeMutationBlocked(frame)) or false
end
local function minimized()
    if S.NativeOwnsWindow(S.map) then return false end
    if S.map.IsMaximized and S.map:IsMaximized() then return false end
    -- IsMinimized can be false before the native display state initializes.
    -- The window is eligible unless explicitly maximized or native-owned.
    return true
end
local function ratio() return S.map:GetEffectiveScale()/UIParent:GetEffectiveScale() end
local function capturePosition()
    local x,y = S.map:GetCenter()
    local ux,uy = UIParent:GetCenter()
    if S.Number(x) and S.Number(y) and S.Number(ux) and S.Number(uy) then
        local r=ratio(); S.db.position={x=x*r-ux,y=y*r-uy}
    end
end
local function clamp(n,lo,hi) return math.max(lo,math.min(hi,n)) end
-- Native window dimensions, not a scale transform on the entire UI.
function S.WindowBounds(screenW,screenH,questW)
    local maxW,maxH=math.max(1,screenW-20),math.max(1,screenH-20)
    return math.min(maxW,math.max(560,(questW or 0)+360)),math.min(maxH,350),maxW,maxH
end
function S.ResizeTarget(startW,startH,startX,startY,x,y,scale,minW,minH,maxW,maxH)
    if not S.Number(startW) or not S.Number(startH) or not S.Number(startX) or not S.Number(startY) or not S.Number(x) or not S.Number(y) or not S.Number(scale) or scale<=0 then return end
    return clamp(startW+(x-startX)/scale,minW,maxW),clamp(startH-(y-startY)/scale,minH,maxH)
end
local function windowBounds()
    local m=S.map; local r=ratio()
    return S.WindowBounds(UIParent:GetWidth()/r,UIParent:GetHeight()/r,m.QuestLog and m.QuestLog:IsShown() and m.questLogWidth or 0)
end
local function boundedSize(w,h)
    local minW,minH,maxW,maxH=windowBounds()
    local m=S.map; local viewport=m:GetCanvasContainer()
    if viewport and viewport.GetSize and m.GetCanvas then
        local art=m:GetCanvas()
        if art and art.GetSize then
            local aw,ah=art:GetSize()
            local vw,vh=viewport:GetSize()
            if S.Number(aw) and S.Number(ah) and aw>0 and ah>0 and S.Number(vw) and S.Number(vh) and vw>0 and vh>0 then
                local cw,ch=m:GetWidth()-vw,m:GetHeight()-vh
                local fw,fh=S.AspectWindowSize(w,h,minW,minH,maxW,maxH,cw,ch,aw/ah)
                if fw then return fw,fh end
            end
        end
    end
    return clamp(w,minW,maxW),clamp(h,minH,maxH)
end
local function fitCanvas()
    local m=S.map
    if not m or not m:IsShown() or nativeBlocked(m) or nativeBlocked(m:GetCanvasContainer()) then return end
    S.ResetMapZoom(m)
end
local function setWindowSize(w,h)
    local m=S.map; if nativeBlocked(m) then return end; w,h=boundedSize(w,h)
    if math.abs(m:GetWidth()-w)<.5 and math.abs(m:GetHeight()-h)<.5 then return end
    m:SetSize(w,h)
    if m.OnFrameSizeChanged then m:OnFrameSizeChanged() end
    fitCanvas()
end
local function layout()
    if nativeBlocked(S.map) or not S.map:IsShown() then return end
    local m=S.map
    if not minimized() then return end
    if not S.db.movable then return end
    m:SetMovable(true); m:SetClampedToScreen(true)
    local size=S.db.size
    if size and S.Number(size.w) and S.Number(size.h) and size.w>0 and size.h>0 then setWindowSize(size.w,size.h)
    else setWindowSize(m:GetWidth(),m:GetHeight()) end
    local p=S.db.position
    if p and S.Number(p.x) and S.Number(p.y) then
        local r=ratio(); m:ClearAllPoints(); m:SetPoint("CENTER",UIParent,"CENTER",p.x/r,p.y/r)
    end
end
function S.ResetLayout()
    if nativeBlocked(S.map) or S.NativeOwnsWindow(S.map) then return end
    local m=S.map
    S.db.size,S.db.position=nil,nil
    m:SetUserPlaced(false)
    if minimized() and m:IsShown() then
        local w,h=m.minimizedWidth or S.baseWidth,m.minimizedHeight or S.baseHeight
        if S.Number(w) and S.Number(h) and w>0 and h>0 then setWindowSize(w,h) end
        m:ClearAllPoints(); m:SetPoint("CENTER",UIParent,"CENTER",0,0)
    end
    fitCanvas(); S.Apply()
end
local generation=0
local function scheduleFit()
    generation=generation+1; local ticket=generation; local m=S.map; local id=m:GetMapID()
    -- Do not write native canvas state synchronously from Blizzard's hooks.
    -- Reset only after the current native call stack has unwound.
    C_Timer.After(0,function()
        if ticket~=generation or not m:IsShown() or S.Blocked() or m:GetMapID()~=id then return end
        fitCanvas()
        if S.RefreshWaypoint then S.RefreshWaypoint() end
    end)
end
function S.OnShow()
    S.mapOpen=false
    if S.EditActive() then S.SuspendMap(); return end
    layout()
    local native,gameID,kind,name=S.OpenPlayerDungeon(S.map)
    S.Apply(); scheduleFit()
    S.mapOpen=true
    if not native and gameID and S.ShowInstanceFloor then S.ShowInstanceFloor(gameID,kind,name) end
    if S.InstanceFloorVisible and S.InstanceFloorVisible() then S.Apply() end
end
function S.Apply()
    if not S.map then return end
    if S.EditActive() then S.SuspendMap(); return end
    local m=S.map
    if S.HideInstanceFloor and not S.db.instanceFloors then S.HideInstanceFloor(true) end
    S.mapOpen=m:IsShown()
    if S.toolbar then S.toolbar:Show() end
    local zoom=S.baseZoom
    if not S.customWheel and S.db.smoothZoom then zoom=MAP_CANVAS_MOUSE_WHEEL_ZOOM_BEHAVIOR_FULL or S.baseZoom end
    if not nativeBlocked(m) and not nativeBlocked(m:GetCanvasContainer()) then
        if not S.db.smoothZoom then S.RemoveZoomExtension(m:GetCanvasContainer()) end
        if zoom and m.SetMouseWheelZoomMode then m:SetMouseWheelZoomMode(zoom) end
        -- Fade the artwork container only; buttons and text remain readable.
        m:GetCanvasContainer():SetAlpha(S.db.opacity)
    end
    if S.moving and S.moveButton and not S.moveButton:IsShown() and not nativeBlocked(m) and S.StopNativeMove then S.StopNativeMove() end
    if S.moveButton then
        local show=not nativeBlocked(m) and S.db.movable and minimized()
        if show and S.RaiseResizeHandle then S.RaiseResizeHandle() end
        S.moveButton:SetShown(show); S.resizeButton:SetShown(show)
    end
    if S.RefreshWaypoint then S.RefreshWaypoint() end
    if S.SyncSettings then S.SyncSettings() end
    if S.RefreshZoneLevels then S.RefreshZoneLevels() end
    if S.RefreshTravelPins then S.RefreshTravelPins(true) end
    if S.SyncFloorMarkers then S.SyncFloorMarkers() end
    if S.RefreshBossMarkers then S.RefreshBossMarkers() end
end
function S.InitMap(map)
    S.map=map; S.baseWidth=map:GetWidth(); S.baseHeight=map:GetHeight(); S.baseZoom=map:GetCanvasContainer().mouseWheelZoomMode or MAP_CANVAS_MOUSE_WHEEL_ZOOM_BEHAVIOR_FULL
    local canvas=map:GetCanvasContainer()
    S.baseAlpha=canvas:GetAlpha()
    S.InstallWheel(map)
    S.InstallDungeonNavigation(map)
    local toolbar=CreateFrame("Frame",nil,map); toolbar:SetSize(54,24); toolbar:SetPoint("TOPRIGHT",canvas,"TOPRIGHT",-8,-8); toolbar:SetFrameLevel(canvas:GetFrameLevel()+20)
    S.toolbar=toolbar
    local settings=S.Button(toolbar,"*",26); settings:SetPoint("RIGHT"); S.settingsButton=settings
    tooltip(settings,"Sepulcher Maps","Open map settings.")
    -- Drag the native title area; leave close/maximize and breadcrumb controls alone.
    local move=CreateFrame("Button",nil,map); move:SetHeight(22)
    move:SetPoint("TOPLEFT",map,"TOPLEFT",80,-2); move:SetPoint("TOPRIGHT",map,"TOPRIGHT",-70,-2)
    move:SetFrameLevel(map:GetFrameLevel()+30); move:RegisterForDrag("LeftButton"); S.moveButton=move
    move:SetScript("OnDragStart",function() if not nativeBlocked(map) and S.db.movable and minimized() then map:SetMovable(true); map:StartMoving(); S.moving=true end end)
    local function stopMove() if S.moving and not nativeBlocked(map) then map:StopMovingOrSizing(); S.moving=false; map:SetUserPlaced(false); capturePosition() end end
    S.StopNativeMove=stopMove
    move:SetScript("OnDragStop",stopMove); move:SetScript("OnHide",stopMove)
    -- WorldMapFrame.BorderFrame has HIGH strata in Forever. A handle
    -- inheriting the map's lower strata can be visible underneath yet
    -- never receive mouse input. Keep this tiny control above its own
    -- window chrome and quest log without raising the whole map.
    local resize=CreateFrame("Button",nil,map)
    resize:SetSize(24,24); resize:SetPoint("BOTTOMRIGHT",map,"BOTTOMRIGHT",-2,2)
    resize:EnableMouse(true); S.resizeButton=resize
    S.RaiseResizeHandle=function()
        local border=map.BorderFrame
        local strata=border and border:GetFrameStrata() or map:GetFrameStrata()
        -- Match the highest local child strata (no global TOOLTIP overlay).
        local order={BACKGROUND=1,LOW=2,MEDIUM=3,HIGH=4,DIALOG=5,FULLSCREEN=6,FULLSCREEN_DIALOG=7,TOOLTIP=8}
        local level=map:GetFrameLevel()
        for _,frame in pairs({border=border,quest=map.QuestLog,floor=S.instanceFloorPanel}) do
            level=math.max(level,frame:GetFrameLevel())
            local s=frame:GetFrameStrata()
            if (order[s] or 0)>(order[strata] or 0) then strata=s end
        end
        if (order[map:GetFrameStrata()] or 0)>(order[strata] or 0) then strata=map:GetFrameStrata() end
        resize:SetFrameStrata(strata); resize:SetFrameLevel(level+30)
    end
    S.RaiseResizeHandle()
    resize:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    resize:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    resize:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    tooltip(resize,"Resize map","Hold and drag this corner to resize the window. The map refits automatically.")
    local startX,startY,startW,startH,elapsed
    local function stopResize(self)
        self:SetScript("OnUpdate",nil)
        if startX~=nil then
            startX=nil
            if not nativeBlocked(map) and S.db.movable and minimized() then
                S.db.size={w=map:GetWidth(),h=map:GetHeight()}; capturePosition()
                fitCanvas()
            end
        end
    end
    resize:SetScript("OnMouseDown",function(self,button)
        if button~="LeftButton" or nativeBlocked(map) or not S.db.movable or not minimized() then return end
        local left,top=map:GetLeft(),map:GetTop()
        local r=ratio(); local ul,ut=UIParent:GetLeft(),UIParent:GetTop()
        local x,y=GetCursorPosition(); local w,h=map:GetSize()
        if not S.Number(left) or not S.Number(top) or not S.Number(r) or r<=0 or not S.Number(ul) or not S.Number(ut) or not S.Number(x) or not S.Number(y) or not S.Number(w) or not S.Number(h) then return end
        -- Manual size changes only in windowed mode. Keep the native
        -- opposite corner fixed and leave Edit Mode/fullscreen untouched.
        map:ClearAllPoints(); map:SetPoint("TOPLEFT",UIParent,"TOPLEFT",left-ul/r,top-ut/r)
        startX,startY,startW,startH,elapsed=x,y,w,h,0
        self:SetScript("OnUpdate",function(b,dt)
            if nativeBlocked(map) or not S.db.movable or not minimized() or (IsMouseButtonDown and not IsMouseButtonDown("LeftButton")) then stopResize(b); return end
            elapsed=elapsed+dt; if elapsed<.025 then return end; elapsed=0
            local x,y=GetCursorPosition(); local effective=map:GetEffectiveScale()
            local minW,minH,maxW,maxH=windowBounds()
            local nw,nh=S.ResizeTarget(startW,startH,startX,startY,x,y,effective,minW,minH,maxW,maxH)
            if nw then setWindowSize(nw,nh) end
        end)
    end)
    resize:SetScript("OnMouseUp",function(self,button) if button=="LeftButton" then stopResize(self) end end)
    resize:SetScript("OnHide",stopResize)
    S.SuspendMap=function()
        generation=generation+1; S.mapOpen=false
        stopMove(); stopResize(resize)
        S.toolbar:Hide(); S.moveButton:Hide(); S.resizeButton:Hide()
        if S.settings then S.settings:Hide() end
        if S.HideWaypoint then S.HideWaypoint() end
        if S.HideInstanceFloor then S.HideInstanceFloor(true) end
        if S.HideZoneLevels then S.HideZoneLevels() end
        if S.HideTravelPins then S.HideTravelPins() end
        if not nativeBlocked(map) and not nativeBlocked(canvas) then
            S.RemoveZoomExtension(canvas)
            if S.baseZoom and map.SetMouseWheelZoomMode then map:SetMouseWheelZoomMode(S.baseZoom) end
            canvas:SetAlpha(S.baseAlpha or 1)
        end
    end
    map:HookScript("OnShow",S.OnShow)
    map:HookScript("OnHide",function()
        S.mapOpen=false; generation=generation+1
        if S.HideWaypoint then S.HideWaypoint() end
        if S.settings then S.settings:Hide() end
        stopMove(); stopResize(resize)
    end)
    if map.OnMapChanged then hooksecurefunc(map,"OnMapChanged",function() if S.mapOpen and map:IsShown() then scheduleFit() end end) end
    if map.OnCanvasScaleChanged then hooksecurefunc(map,"OnCanvasScaleChanged",function() if S.RefreshWaypoint then S.RefreshWaypoint() end end) end
    if map.OnCanvasSizeChanged then hooksecurefunc(map,"OnCanvasSizeChanged",function() if S.RefreshWaypoint then S.RefreshWaypoint() end end) end
    for _,method in ipairs({"Minimize","Maximize"}) do
        if map[method] then hooksecurefunc(map,method,function()
            C_Timer.After(0,function()
                if map:IsShown() and not S.EditActive() then layout(); S.Apply(); scheduleFit() end
            end)
        end) end
    end
end
