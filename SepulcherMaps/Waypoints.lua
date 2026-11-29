local _, S = ...
local ARROW = "Interface\\Minimap\\MinimapArrow"
local ticker, line, routeFrame
local routeLines={}
local routeStatus="No walking route available"
local function hideRoute() for _,l in ipairs(routeLines) do l:Hide() end end
local function tint(texture,enabled)
    if enabled then texture:SetVertexColor(.38,1,.29) else texture:SetVertexColor(.47,.47,.43) end
end
local function arrowTexture(t)
    if t.SetAtlas and C_Texture and C_Texture.GetAtlasInfo then
        local ok, info=pcall(C_Texture.GetAtlasInfo,"UI-WorldMapArrow")
        if ok and (not issecretvalue or not issecretvalue(info)) and info and pcall(t.SetAtlas,t,"UI-WorldMapArrow") then return end
    end
    t:SetTexture(ARROW)
end
local function raise(m)
    if not S.MapPinLevel then return end
    if routeFrame then routeFrame:SetFrameLevel(S.MapPinLevel(m,"PIN_FRAME_LEVEL_MAP_HIGHLIGHT")) end
    if S.pin then S.pin:SetFrameLevel(S.MapPinLevel(m,"PIN_FRAME_LEVEL_WAYPOINT_LOCATION")) end
end
local function stopLine()
    if line then line:Hide() end
    hideRoute()
    if S.ResetWalkRoute then S.ResetWalkRoute() end
    if ticker then ticker:Cancel(); ticker=nil end
end
function S.HideWaypoint()
    stopLine()
    if S.pin then S.pin:Hide() end
end
local function clear()
    S.db.waypoint=nil; S.RefreshWaypoint()
end
function S.WaypointGeometry(w,h,z,x,y)
    if not S.Number(w) or not S.Number(h) or not S.Number(z) or w<=0 or h<=0 or z<=0 or not S.Point(x,y) then return end
    return w*x,-h*y,24/z,2.5/z
end
function S.WaypointRemaining(px,py,x,y,w,h)
    if not S.Point(px,py) or not S.Point(x,y) then return end
    local dx,dy=x-px,y-py
    if S.Number(w) and S.Number(h) and w>0 and h>0 then
        return math.sqrt((dx*w)^2+(dy*h)^2),true
    end
    return math.sqrt(dx*dx+dy*dy),false
end
local function active()
    local m,p=S.map,S.db.waypoint
    if S.ViewBlocked() or not m:IsShown() or not S.db.waypoints or (S.InstanceFloorVisible and S.InstanceFloorVisible()) or type(p)~="table" then return end
    local id=m:GetMapID()
    if not S.Number(id) or not S.Number(p.mapID) or id~=p.mapID or not S.Point(p.x,p.y) then return end
    return m,p
end
local function distance(px,py,p)
    local w,h
    if C_Map and C_Map.GetMapWorldSize then
        local ok,a,b=pcall(C_Map.GetMapWorldSize,p.mapID)
        if ok and S.Number(a) and S.Number(b) then w,h=a,b end
    end
    return S.WaypointRemaining(px,py,p.x,p.y,w,h)
end
function S.RefreshWaypointPath()
    local m,p=active()
    if not m then S.HideWaypoint(); return end
    raise(m)
    if not line then return end
    if S.Blocked() then
        stopLine(); routeStatus="Walking route paused during combat"; return
    end
    local px,py=S.Player(p.mapID)
    local d,yards=distance(px,py,p)
    if not d or d==0 then
        routeStatus=not d and "Player position unavailable" or "At waypoint coordinates"
        line:Hide(); hideRoute(); if S.ResetWalkRoute then S.ResetWalkRoute() end; return
    end
    local canvas=m:GetCanvas()
    local w,h,z=canvas:GetWidth(),canvas:GetHeight(),m:GetCanvasScale()
    local ax,ay,_,thickness=S.WaypointGeometry(w,h,z,px,py)
    local bx,by=S.WaypointGeometry(w,h,z,p.x,p.y)
    if not ax or not bx then line:Hide(); hideRoute(); return end
    local points,mw,mh
    routeStatus="No walking route available"
    if S.GetWalkRoute and C_Map and C_Map.GetMapWorldSize then
        local ok
        ok,mw,mh=pcall(C_Map.GetMapWorldSize,p.mapID)
        if ok and S.Number(mw) and S.Number(mh) and mw>0 and mh>0 then points,routeStatus=S.GetWalkRoute(p,px,py,mw,mh) end
    end
    hideRoute()
    if points then
        line:Hide()
        local remaining=0
        for i=1,#points-1 do
            remaining=remaining+S.WaypointRemaining(points[i][1],points[i][2],points[i+1][1],points[i+1][2],mw,mh)
        end
        if remaining<=2 and d<=2 and yards then routeStatus="Near waypoint";return end
        if routeStatus=="walking route" then routeStatus=("Walking route · approx. %d yd"):format(math.floor(remaining+.5)) end
        for i=1,#points-1 do
            local l=routeLines[i]
            if not l then l=routeFrame:CreateLine(nil,"OVERLAY"); routeLines[i]=l end
            l:SetColorTexture(.38,1,.29,.85); l:SetThickness(thickness)
            l:SetStartPoint("TOPLEFT",routeFrame,w*points[i][1],-h*points[i][2])
            l:SetEndPoint("TOPLEFT",routeFrame,w*points[i+1][1],-h*points[i+1][2]); l:Show()
        end
        return
    end
    -- No verified route: keep the waypoint visible, never draw a shortcut.
    line:Hide()
end
function S.RefreshWaypoint()
    if not S.pin then return end
    tint(S.arrow,S.db.waypoints)
    local m,p=active()
    if not m then S.HideWaypoint(); return end
    local canvas=m:GetCanvas()
    local x,y,size=S.WaypointGeometry(canvas:GetWidth(),canvas:GetHeight(),m:GetCanvasScale(),p.x,p.y)
    if not x then S.HideWaypoint(); return end
    S.pin:SetScale(1); S.pin:SetSize(size,size); S.pin:ClearAllPoints()
    S.pin:SetPoint("CENTER",canvas,"TOPLEFT",x,y)
    raise(m)
    S.pin:Show()
    S.RefreshWaypointPath()
    if not S.Blocked() and line and not ticker and C_Timer and C_Timer.NewTicker then
        ticker=C_Timer.NewTicker(1,S.RefreshWaypointPath)
    end
end
function S.InitWaypoints()
    local m=S.map
    local b=S.Button(S.toolbar,"",26); b:SetPoint("RIGHT",S.settingsButton,"LEFT",-2,0)
    local arrow=b:CreateTexture(nil,"OVERLAY"); arrow:SetSize(18,18); arrow:SetPoint("CENTER"); arrowTexture(arrow)
    S.arrow=arrow; S.waypointButton=b
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    b:SetScript("OnClick",function(_,button)
        if S.ViewBlocked() then return end
        if button=="RightButton" then clear(); return end
        S.db.waypoints=not S.db.waypoints; S.RefreshWaypoint(); if S.SyncSettings then S.SyncSettings() end
    end)
    b:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_BOTTOMLEFT")
        GameTooltip:SetText("Waypoints: "..(S.db.waypoints and "Enabled" or "Disabled"))
        GameTooltip:AddLine("Click to toggle. Shift-right-click the map to place or move a waypoint.",.9,.9,.9,true)
        GameTooltip:AddLine("Green: walking route when supported. No line when walking data is unavailable.",.9,.9,.9,true)
        GameTooltip:AddLine("Right-click this button or your marker to clear it.",.9,.9,.9,true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function(self) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
    local canvas=m:GetCanvas()
    routeFrame=CreateFrame("Frame",nil,canvas); routeFrame:SetAllPoints(canvas)
    routeFrame:SetFrameLevel(canvas:GetFrameLevel()+29); routeFrame:EnableMouse(false)
    if routeFrame.CreateLine then
        line=routeFrame:CreateLine(nil,"OVERLAY")
        line:SetColorTexture(.38,1,.29,.85); line:Hide()
    end
    local pin=CreateFrame("Button",nil,canvas); pin:SetSize(24,24); pin:SetFrameLevel(canvas:GetFrameLevel()+30)
    local t=pin:CreateTexture(nil,"OVERLAY"); t:SetAllPoints(); arrowTexture(t); tint(t,true)
    pin:RegisterForClicks("RightButtonUp"); pin:SetScript("OnClick",function() if not S.ViewBlocked() then clear() end end)
    pin:SetScript("OnEnter",function(self)
        local p=S.db.waypoint; if not p or not S.Point(p.x,p.y) then return end
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT"); GameTooltip:SetText("Personal waypoint")
        GameTooltip:AddLine(("%.1f, %.1f"):format(p.x*100,p.y*100),1,.85,.48)
        local x,y
        if not S.Blocked() then x,y=S.Player(p.mapID) end
        local d,yards=distance(x,y,p)
        if d and yards then GameTooltip:AddLine(("Approx. %d yd direct"):format(math.floor(d+.5)),.85,.85,.85) end
        GameTooltip:AddLine(routeStatus,.85,.85,.85,true)
        GameTooltip:AddLine("Right-click to remove",.7,.7,.7); GameTooltip:Show()
    end)
    pin:SetScript("OnLeave",function(self) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
    pin:Hide(); S.pin=pin
    if m.AddCanvasClickHandler then
        m:AddCanvasClickHandler(function(map,button,x,y)
            if button~="RightButton" or not IsShiftKeyDown() or not S.db.waypoints or S.ViewBlocked() or (S.InstanceFloorVisible and S.InstanceFloorVisible()) then return false end
            local id=map:GetMapID(); if not S.Number(id) or not S.Point(x,y) then return false end
            S.db.waypoint={mapID=id,x=x,y=y}; S.RefreshWaypoint(); return true
        end,100)
    else
        b:Disable(); S.Print("Map click API unavailable; waypoint placement disabled.")
    end
    m:HookScript("OnHide",S.HideWaypoint)
    if m.OnMapChanged then hooksecurefunc(m,"OnMapChanged",S.RefreshWaypoint) end
    if m.OnCanvasScaleChanged then hooksecurefunc(m,"OnCanvasScaleChanged",S.RefreshWaypoint) end
    if m.OnCanvasSizeChanged then hooksecurefunc(m,"OnCanvasSizeChanged",S.RefreshWaypoint) end
end
