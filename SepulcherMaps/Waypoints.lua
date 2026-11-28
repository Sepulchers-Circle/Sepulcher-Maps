local _, S = ...
local ARROW = "Interface\\Minimap\\MinimapArrow"
local function tint(texture,enabled)
    if enabled then texture:SetVertexColor(.38,1,.29) else texture:SetVertexColor(.47,.47,.43) end
end
local function clear()
    S.db.waypoint=nil; S.RefreshWaypoint()
end
function S.RefreshWaypoint()
    if not S.pin then return end
    tint(S.arrow,S.db.waypoints)
    local m,p=S.map,S.db.waypoint
    local id=m:GetMapID()
    if (S.InstanceFloorVisible and S.InstanceFloorVisible()) or not S.db.waypoints or not m:IsShown() or S.Blocked() or type(p)~="table" or not S.Number(p.mapID) or not S.Number(id) or p.mapID~=id or not S.Point(p.x,p.y) then S.pin:Hide(); return end
    local canvas=m:GetCanvas()
    local z=m:GetCanvasScale()
    if not S.Number(z) or z<=0 then S.pin:Hide(); return end
    local scale=1/z
    S.pin:SetScale(scale); S.pin:ClearAllPoints()
    S.pin:SetPoint("CENTER",canvas,"TOPLEFT",canvas:GetWidth()*p.x/scale,-canvas:GetHeight()*p.y/scale)
    S.pin:Show()
end
function S.InitWaypoints()
    local m=S.map
    local b=S.Button(S.toolbar,"",26); b:SetPoint("RIGHT",S.settingsButton,"LEFT",-2,0)
    local arrow=b:CreateTexture(nil,"OVERLAY"); arrow:SetSize(18,18); arrow:SetPoint("CENTER"); arrow:SetTexture(ARROW)
    S.arrow=arrow; S.waypointButton=b
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    b:SetScript("OnClick",function(_,button)
        if S.Blocked() then return end
        if button=="RightButton" then clear(); return end
        S.db.waypoints=not S.db.waypoints; S.RefreshWaypoint(); if S.SyncSettings then S.SyncSettings() end
    end)
    b:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_BOTTOMLEFT")
        GameTooltip:SetText("Waypoints: "..(S.db.waypoints and "Enabled" or "Disabled"))
        GameTooltip:AddLine("Click to toggle. Shift-right-click the map to place or move a waypoint.",.9,.9,.9,true)
        GameTooltip:AddLine("Right-click this button or your marker to clear it.",.9,.9,.9,true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function(self) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
    local pin=CreateFrame("Button",nil,m:GetCanvas()); pin:SetSize(24,24); pin:SetFrameLevel(m:GetCanvas():GetFrameLevel()+30)
    local t=pin:CreateTexture(nil,"OVERLAY"); t:SetAllPoints(); t:SetTexture(ARROW); tint(t,true)
    pin:RegisterForClicks("RightButtonUp"); pin:SetScript("OnClick",function() if not S.Blocked() then clear() end end)
    pin:SetScript("OnEnter",function(self)
        local p=S.db.waypoint; if not p or not S.Point(p.x,p.y) then return end
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT"); GameTooltip:SetText("Personal waypoint")
        GameTooltip:AddLine(("%.1f, %.1f"):format(p.x*100,p.y*100),1,.85,.48)
        local x,y=S.Player(p.mapID)
        if x and C_Map.GetMapWorldSize then
            local ok,w,h=pcall(C_Map.GetMapWorldSize,p.mapID)
            if ok and S.Number(w) and S.Number(h) and w>0 and h>0 then
                local dx,dy=(x-p.x)*w,(y-p.y)*h
                GameTooltip:AddLine(("Approx. %d yd"):format(math.floor(math.sqrt(dx*dx+dy*dy)+.5)),.85,.85,.85)
            end
        end
        GameTooltip:AddLine("Right-click to remove",.7,.7,.7); GameTooltip:Show()
    end)
    pin:SetScript("OnLeave",function(self) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
    pin:Hide(); S.pin=pin
    if m.AddCanvasClickHandler then
        m:AddCanvasClickHandler(function(map,button,x,y)
            if button~="RightButton" or not IsShiftKeyDown() or not S.db.waypoints or S.Blocked() then return false end
            local id=map:GetMapID(); if not S.Number(id) or not S.Point(x,y) then return false end
            S.db.waypoint={mapID=id,x=x,y=y}; S.RefreshWaypoint(); return true
        end,100)
    else
        b:Disable(); S.Print("Map click API unavailable; waypoint placement disabled.")
    end
    m:HookScript("OnHide",function() pin:Hide() end)
end
