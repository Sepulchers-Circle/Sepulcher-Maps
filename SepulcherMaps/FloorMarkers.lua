local _, S = ...
-- Exact native floor matches and validated static world-frame projections.
-- Prefer ordinary C_Map positions and native display. Optional experimental
-- self-only distance estimates are separate; no secret values or party proxies.
local context, timer
local pool={}
local poolsByPaper={}
local nativePin
local nativeByPaper={}
-- Classic GroupMembersPin uses this texture, not the Retail arrow atlas.
local PLAYER_ARROW_TEXTURE="Interface\\WorldMap\\WorldMapArrow"
local function safe(v) return not issecretvalue or not issecretvalue(v) end
local function call(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b=pcall(fn,...)
    if ok and safe(a) and safe(b) then return a,b end
end
local function point(p)
    if not safe(p) or not p then return end
    local ok,x,y=pcall(function() return p:GetXY() end)
    if not ok then return end
    if S.Point(x,y) then return x,y end
end
function S.ReadFloorUnit(mapID,unit)
    if not C_Map or not S.Number(mapID) then return end
    -- No fallback to another API or map when the direct position is absent.
    local p=call(C_Map.GetPlayerMapPosition,mapID,unit)
    return point(p)
end
-- Calibrate only STATIC published map corners; no live position is passed
-- to the world-coordinate API. Confirm the exact returned UI map, and
-- north-up axis alignment before allowing any crop-relative display.
function S.CalibrateFloor(floor)
    if type(floor)~="table" or not S.Number(floor.positionMap) or not C_Map or not CreateVector2D then return end
    local mapID=floor.positionMap
    local b=floor.northBounds
    if type(b)~="table" or #b~=4 then return end
    for i=1,4 do if not S.Number(b[i]) then return end end
    if b[3]<=b[1] or b[4]<=b[2] then return end
    local c=call(C_Map.GetWorldPosFromMapPos,mapID,CreateVector2D(.5,.5))
    if not S.Number(c) then return end
    local function corner(n,w)
        local id,p=call(C_Map.GetMapPosFromWorldPos,c,CreateVector2D(n,w),mapID)
        if not S.Number(id) or id~=mapID then return end
        return point(p)
    end
    local l,t=corner(b[3],b[4])
    local r,d=corner(b[1],b[2])
    local x,y=corner(b[3],b[2])
    local u,v=corner(b[1],b[4])
    if not S.Point(l,t) or not S.Point(r,d) or not S.Point(x,y) or not S.Point(u,v) then return end
    if r-l<.001 or d-t<.001 or math.abs(x-r)>.0001 or math.abs(y-t)>.0001 or math.abs(u-l)>.0001 or math.abs(v-d)>.0001 then return end
    return {l,t,r,d}
end
function S.ProjectFloorMarker(c,x,y)
    if type(c)~="table" or not S.Point(x,y) then return end
    local u,v
    if c.affine then
        local a=c.affine
        u,v=a[1]*x+a[2]*y+a[3],a[4]*x+a[5]*y+a[6]
    else
        if not S.Point(c[1],c[2]) or not S.Point(c[3],c[4]) or c[3]<=c[1] or c[4]<=c[2] then return end
        u,v=(x-c[1])/(c[3]-c[1]),(y-c[2])/(c[4]-c[2])
    end
    if S.Point(u,v) then return u,v end
end
local function stopMotion(pin)
    if pin.motion then
        pin:SetScript("OnUpdate",nil)
        pin.motion=nil
    end
end
local function hide(pin)
    stopMotion(pin)
    if GameTooltip and GameTooltip:IsOwned(pin) then GameTooltip:Hide() end
    pin:Hide(); pin.unit=nil; pin.estimated=nil; pin.held=nil; pin.heading=nil
end
local function hideNative()
    if nativePin then nativePin:Hide() end
end
local function hideAll()
    hideNative()
    for _,pin in pairs(pool) do hide(pin) end
end
-- Use the same documented map-display gate as Blizzard's GroupMembersPin.
-- Never extract positions or inspect the native renderer's internal state.
local function iconsAllowed(mapID)
    if not C_Map or type(C_Map.GetMapDisplayInfo)~="function" then return false end
    local ok,hidden=pcall(C_Map.GetMapDisplayInfo,mapID)
    return ok and safe(hidden) and (hidden==false or hidden==nil)
end
function S.NativePlayerFrameGeometry(cal,w,h)
    if type(cal)~="table" or not S.Point(cal[1],cal[2]) or not S.Point(cal[3],cal[4]) or cal[3]-cal[1]<.001 or cal[4]-cal[2]<.001 or not S.Number(w) or not S.Number(h) or w<=0 or h<=0 then return end
    local fw,fh=w/(cal[3]-cal[1]),h/(cal[4]-cal[2])
    return fw,fh,-cal[1]*fw,cal[2]*fh
end
local function renderNative(c)
    -- The frame spans the original public map extent and is clipped to
    -- the calibrated reference. This is ordinary client-side map drawing,
    -- not a request for or a reconstruction of restricted coordinates.
    if c.calibration.affine or not iconsAllowed(c.positionMap) or not c.paper.SetClipsChildren then return false end
    local w,h=c.paper:GetSize()
    local fw,fh,x,y=S.NativePlayerFrameGeometry(c.calibration,w,h)
    if not fw then return false end
    if not nativePin or nativePin:GetParent()~=c.paper then
        hideNative()
        local ok,p=pcall(CreateFrame,"UnitPositionFrame",nil,c.paper)
        if not ok or not p then return false end
        nativePin=p; nativeByPaper[c.paper]=p; nativePin:Hide(); c.nativeMap=nil
    end
    local ok=pcall(function()
        c.paper:SetClipsChildren(true)
        nativePin:EnableMouse(false)
        nativePin:SetFrameLevel(c.paper:GetFrameLevel()+6)
        nativePin:ClearAllPoints()
        nativePin:SetPoint("TOPLEFT",c.paper,"TOPLEFT",x,y)
        nativePin:SetSize(fw,fh)
        if c.nativeMap~=c.positionMap then
            nativePin:SetUiMapID(c.positionMap)
            nativePin:ClearUnits()
            nativePin:AddUnit("player",PLAYER_ARROW_TEXTURE,27,27,1,1,1,1,7,true)
            nativePin:FinalizeUnits()
            c.nativeMap=c.positionMap
        end
        nativePin:Show()
    end)
    if not ok then hideNative(); c.nativeMap=nil; return false end
    return true
end
function S.StopFloorMarkers()
    if timer then timer:Cancel(); timer=nil end
    if S.StopDungeonEstimate then S.StopDungeonEstimate() end
    hideAll(); context=nil
end
local function label(c,s)
    local text=c.base.." · "..s
    if c.last~=text then c.status:SetText(text); c.last=text end
end
local function eligible(c)
    if not c or S.ViewBlocked() or not S.db or not S.db.floorMarkers or not S.map or not S.map:IsShown() or not S.InstanceFloorVisible() then return false end
    local id,kind=S.CurrentInstance()
    return id==c.gameID and kind=="party"
end
local function acquire(c,unit)
    local pin=pool[unit]
    if pin then return pin end
    pin=CreateFrame("Frame",nil,c.paper)
    pin:SetSize(unit=="player" and 27 or 14,unit=="player" and 27 or 14)
    pin:SetFrameLevel(c.paper:GetFrameLevel()+5)
    pin:EnableMouse(true)
    if pin.SetPropagateMouseClicks then pin:SetPropagateMouseClicks(true) end
    if pin.SetPropagateMouseMotion then pin:SetPropagateMouseMotion(true) end
    local tex=pin:CreateTexture(nil,"OVERLAY")
    tex:SetAllPoints()
    -- Actual native map arrow and party dot atlas; never assume facing.
    tex:SetTexture("Interface\\Minimap\\UI-Minimap-Party")
    pin.icon=tex
    pin:SetScript("OnEnter",function(self)
        if S.ViewBlocked() or not self.unit then return end
        if self.estimated then
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT"); GameTooltip:SetText("Approximate position"); GameTooltip:AddLine(self.held and "Last known position; updates paused" or "Experimental navigation estimate",.9,.8,.5); GameTooltip:AddLine(self.heading and "Heading: readable character facing." or "Facing unavailable; arrow indicates position only.",.8,.8,.8); GameTooltip:Show(); return
        end
        local name=call(UnitName,self.unit)
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText(type(name)=="string" and name or (self.unit=="player" and "You" or "Party member"))
        GameTooltip:Show()
    end)
    pin:SetScript("OnLeave",function(self) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
    pool[unit]=pin; return pin
end
local function place(c,unit,x,y)
    local u,v=S.ProjectFloorMarker(c.calibration,x,y)
    if not u then if pool[unit] then hide(pool[unit]) end; return false end
    local w,h=c.paper:GetSize()
    if not S.Number(w) or not S.Number(h) or w<=0 or h<=0 then return false end
    local pin=acquire(c,unit)
    stopMotion(pin)
    pin.unit=unit; pin.estimated=nil; pin.held=nil
    if pin.estimateCore then
        pin.estimateCore:Hide(); pin.estimateText:Hide()
        pin.icon:Show()
        pin:SetFrameLevel(c.paper:GetFrameLevel()+5)
    end
    pin:ClearAllPoints(); pin:SetPoint("CENTER",c.paper,"TOPLEFT",u*w,-v*h)
    if unit=="player" then
        local facing=call(GetPlayerFacing)
        local arrow=false
        if not c.calibration.affine and S.Number(facing) and pin.icon.SetRotation then
            local ok,result=pcall(pin.icon.SetTexture,pin.icon,PLAYER_ARROW_TEXTURE)
            arrow=ok and safe(result) and result~=false
        end
        if arrow then
            pin.icon:SetRotation(facing)
            pin.icon:SetVertexColor(1,1,1)
        else
            pin.icon:SetTexture("Interface\\Minimap\\UI-Minimap-Party")
            if pin.icon.SetRotation then pin.icon:SetRotation(0) end
            pin.icon:SetVertexColor(1,.85,.3)
        end
    else
        local _,class=call(UnitClass,unit)
        local color=type(class)=="string" and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
        if color then pin.icon:SetVertexColor(color.r,color.g,color.b)
        else pin.icon:SetVertexColor(.3,.75,1) end
    end
    pin:Show(); return true
end
-- Presentation only: interpolate between accepted fixes, never extrapolate.
-- No extra navigation calls; the handler runs only while the arrow is moving.
local function drawEstimate(pin,c,x,y)
    local w,h=c.paper:GetSize()
    if not S.Number(w) or not S.Number(h) or w<=0 or h<=0 then return end
    pin:ClearAllPoints();pin:SetPoint("CENTER",c.paper,"TOPLEFT",x*w,-y*h)
end
local function animateEstimate(pin,c,x,y,held,wasHeld)
    local state=pin.motion
    if not state then
        pin.motion={x=x,y=y,tx=x,ty=y}
        drawEstimate(pin,c,x,y)
        return
    end
    if held or wasHeld or (x-state.x)^2+(y-state.y)^2>.15^2 then
        pin:SetScript("OnUpdate",nil)
        state.x,state.y,state.tx,state.ty,state.elapsed=x,y,x,y,nil
        drawEstimate(pin,c,x,y)
        return
    end
    if x~=state.tx or y~=state.ty then
        state.sx,state.sy,state.tx,state.ty=state.x,state.y,x,y
        state.elapsed,state.drawElapsed=0,0
        pin:SetScript("OnUpdate",function(self,dt)
            if context~=c or not self.estimated or self.held or S.Blocked() or not S.db.experimentalDungeonEstimate then
                stopMotion(self);return
            end
            if not S.Number(dt) or dt<=0 then return end
            state.elapsed=state.elapsed+dt
            state.drawElapsed=state.drawElapsed+dt
            local u=math.min(1,state.elapsed/.4)
            if state.drawElapsed<1/30 and u<1 then return end
            state.drawElapsed=0
            local ease=u*u*(3-2*u)
            state.x=state.sx+(state.tx-state.sx)*ease
            state.y=state.sy+(state.ty-state.sy)*ease
            drawEstimate(self,c,state.x,state.y)
            if u>=1 then
                state.elapsed=nil
                self:SetScript("OnUpdate",nil)
            end
        end)
    end
    drawEstimate(pin,c,state.x,state.y)
end
-- Public facing is north=0, counterclockwise; texture rotation uses the
-- same convention. Project the world direction through the floor geometry.
-- Never substitute movement direction, minimap texture state or secret data.
function S.EstimateFacingRotation(floor,facing,w,h)
    if type(floor)~="table" or not S.Number(facing) or facing<0 or facing>2*math.pi or not S.Number(w) or not S.Number(h) or w<=0 or h<=0 then return end
    local n,west=math.cos(facing),math.sin(facing)
    local f,b=floor.worldFrame,floor.estimateBounds or floor.northBounds
    local dx,dy
    if type(f)=="table" and #f==6 then
        for i=1,6 do if not S.Number(f[i]) then return end end
        dx,dy=(f[1]*n+f[2]*west)*w,(f[4]*n+f[5]*west)*h
    elseif type(b)=="table" and #b==4 then
        for i=1,4 do if not S.Number(b[i]) then return end end
        if b[3]<=b[1] or b[4]<=b[2] then return end
        dx,dy=-west*w/(b[4]-b[2]),-n*h/(b[3]-b[1])
    end
    if not S.Number(dx) or not S.Number(dy) or dx*dx+dy*dy<1e-18 then return end
    return math.atan2(-dx,-dy)
end
local function estimated(c)
    if not S.EstimateDungeonPosition then return false end
    local x,y,_,held=S.EstimateDungeonPosition(c.gameID,c.floor)
    if not S.Point(x,y) then return false end
    local w,h=c.paper:GetSize()
    if not S.Number(w) or not S.Number(h) or w<=0 or h<=0 then return false end
    hideNative()
    for unit,other in pairs(pool) do if unit~="player" then hide(other) end end
    local pin=acquire(c,"player")
    local wasHeld=pin.held
    pin.unit="player";pin.estimated=true;pin.held=held==true
    pin:SetFrameLevel(c.paper:GetFrameLevel()+8)
    animateEstimate(pin,c,x,y,held,wasHeld)
    -- Original gold-edged, blue inset arrow with a separate muted held asset.
    -- The public heading is optional and independent of position samples.
    if not pin.estimateCore then
        local core=pin:CreateTexture(nil,"OVERLAY")
        core:SetSize(26,26);core:SetPoint("CENTER",pin,"CENTER",0,0)
        core:SetTexture("Interface\\AddOns\\SepulcherMaps\\EstimateArrow.tga")
        local text=pin:CreateFontString(nil,"OVERLAY","GameFontNormal")
        text:SetPoint("BOTTOM",pin,"TOP",0,1);text:SetText("YOU")
        text:SetTextColor(.3,1,1)
        text:SetShadowColor(0,0,0,1);text:SetShadowOffset(1,-1)
        pin.estimateCore,pin.estimateText=core,text
    end
    local heading
    if not held and not S.Blocked() then
        heading=S.EstimateFacingRotation(c.floor,call(GetPlayerFacing),w,h)
    end
    local core=pin.estimateCore
    if core.SetRotation then
        local ok=pcall(core.SetRotation,core,heading or 0)
        if not ok then heading=nil end
    else heading=nil end
    pin.heading=heading~=nil
    if held then
        core:SetTexture("Interface\\AddOns\\SepulcherMaps\\EstimateArrowHeld.tga")
        pin.estimateText:SetText("LAST");pin.estimateText:SetTextColor(.75,.8,.85)
    else
        core:SetTexture("Interface\\AddOns\\SepulcherMaps\\EstimateArrow.tga")
        pin.estimateText:SetText("YOU");pin.estimateText:SetTextColor(.65,.89,1)
    end
    core:SetVertexColor(1,1,1,1)
    pin.icon:Hide();pin.estimateCore:Show();pin.estimateText:Show()
    pin:Show()
    label(c,((held and "last known (tracking paused)" or "approximate position").." (%.1f, %.1f)"):format(x*100,y*100))
    return true
end
function S.RefreshFloorMarkers()
    local c=context
    if not eligible(c) then
        if S.StopDungeonEstimate then S.StopDungeonEstimate() end
        hideAll()
        if c then label(c,"positions unavailable") end
        if timer then timer:Cancel(); timer=nil end
        return
    end
    if not c.positionMap then
        local id,cal,_,nativeOnly=S.ResolveFloorPositionMap(c.gameID,c.floor)
        c.positionMap,c.calibration,c.nativeOnly=id,cal,nativeOnly
    end
    if not c.positionMap then if estimated(c) then return end; hideAll(); label(c,"no matching client position map"); return end
    if c.nativeOnly then
        local id,cal,_,nativeOnly=S.ResolveFloorPositionMap(c.gameID,c.floor)
        if not id then
            c.positionMap,c.calibration,c.nativeOnly=nil,nil,nil
            if estimated(c) then return end; hideAll(); label(c,"no matching client position map"); return
        end
        c.positionMap,c.calibration,c.nativeOnly=id,cal,nativeOnly
    end
    if not S.PositionMapIsCurrent(c.gameID,c.positionMap) then if S.StopDungeonEstimate then S.StopDungeonEstimate() end; hideAll(); label(c,"different floor"); return end
    -- Respect the native map's explicit icon visibility policy.
    if C_Map and C_Map.GetMapDisplayInfo and not iconsAllowed(c.positionMap) then
        if S.StopDungeonEstimate then S.StopDungeonEstimate() end; hideAll(); label(c,"player icons unavailable"); return
    end
    if not c.calibration then c.calibration=S.CalibrateFloor(c.floor) end
    if not c.calibration then if estimated(c) then return end; hideAll(); label(c,"map calibration unavailable"); return end
    if c.nativeOnly then
        if estimated(c) then return end
        for _,pin in pairs(pool) do hide(pin) end
        if renderNative(c) then label(c,"native player arrow requested (client controls visibility)")
        else hideNative(); label(c,"native player arrow unavailable") end
        return
    end
    local x,y=S.ReadFloorUnit(c.positionMap,"player")
    local native=false
    if x and S.ProjectFloorMarker(c.calibration,x,y) then
        if S.StopDungeonEstimate then S.StopDungeonEstimate() end
        hideNative()
    else
        if estimated(c) then return end
        native=renderNative(c)
    end
    if native then
        if pool.player then hide(pool.player) end
        if not S.db.floorPartyMarkers then
            for unit,pin in pairs(pool) do if unit~="player" then hide(pin) end end
            label(c,"native player arrow requested (client controls visibility)")
            return
        end
    else
        hideNative()
        if not x then hideAll(); label(c,"player position unavailable"); return end
        if not place(c,"player",x,y) then hideAll(); label(c,"position outside reference"); return end
    end
    local count=0
    for i=1,4 do
        local unit="party"..i
        -- Only visible, connected group members; never query proxies for
        -- absent/restricted players or infer a position from their actions.
        if S.db.floorPartyMarkers==true and call(UnitIsVisible,unit)==true and call(UnitIsConnected,unit)==true then
            local a,b=S.ReadFloorUnit(c.positionMap,unit)
            if a and place(c,unit,a,b) then count=count+1
            elseif pool[unit] then hide(pool[unit]) end
        elseif pool[unit] then hide(pool[unit]) end
    end
    if native then label(c,("native arrow requested · %d party"):format(count))
    elseif S.db.floorPartyMarkers then label(c,("you + %d party"):format(count)) else label(c,"player position") end
end
function S.StartFloorMarkers(paper,status,gameID,floor,base)
    S.StopFloorMarkers()
    pool=poolsByPaper[paper] or {}; poolsByPaper[paper]=pool
    nativePin=nativeByPaper[paper]
    context={paper=paper,status=status,gameID=gameID,floor=floor,base=base}
    S.RefreshFloorMarkers()
    if eligible(context) and C_Timer and C_Timer.NewTicker then
        timer=C_Timer.NewTicker(.25,S.RefreshFloorMarkers)
    end
end
function S.SyncFloorMarkers()
    local c=context
    if not c then return end
    if not eligible(c) then
        if S.StopDungeonEstimate then S.StopDungeonEstimate() end
        hideAll(); if timer then timer:Cancel(); timer=nil end
        label(c,"positions unavailable")
    else
        S.RefreshFloorMarkers()
        if not timer and eligible(c) and C_Timer and C_Timer.NewTicker then timer=C_Timer.NewTicker(.25,S.RefreshFloorMarkers) end
    end
end

-- Explicit one-shot diagnostic, no location logging, no proxy coordinates.
-- Report readable position availability separately from map calibration.
function S.PlayerMarkerDiagnostic()
    if S.ViewBlocked() then return "Unavailable during Edit Mode." end
    local id,kind=S.CurrentInstance()
    local mini=C_Minimap and call(C_Minimap.GetUiMapID)
    local best=C_Map and call(C_Map.GetBestMapForUnit,"player")
    local function mapLabel(n) return S.Number(n) and tostring(n) or "unavailable" end
    local function readable(mapID)
        if not S.Number(mapID) then return "unavailable" end
        local x=S.ReadFloorUnit(mapID,"player")
        return x and "readable" or "unavailable"
    end
    local lines={
        "Instance "..mapLabel(id).."; minimap ID "..mapLabel(mini).."; player map ID "..mapLabel(best)..".",
        "Public player position on minimap ID: "..readable(mini).."; on player map ID: "..readable(best)..".",
        "Facing: "..(S.Number(call(GetPlayerFacing)) and "readable" or "unavailable").."."
    }
    if id and kind=="party" then
        local floors=S.SelectInstanceFloor and S.SelectInstanceFloor(id,kind)
        for i,floor in ipairs(floors or {}) do
            local mapID,cal,_,nativeOnly=S.ResolveFloorPositionMap(id,floor)
            if mapID and not cal then cal=S.CalibrateFloor(floor) end
            lines[#lines+1]=("Floor %d: map %s; calibration %s; public position %s."):format(i,mapLabel(mapID),cal and (nativeOnly and "native display only" or cal.affine and "affine (readable only)" or "valid") or "unavailable",nativeOnly and "not queried" or readable(mapID))
        end
    end
    if id==3039 and kind=="party" then
        local floor=S.InstanceMinimapData and S.InstanceMinimapData[3039] and S.InstanceMinimapData[3039][1]
        local cal=floor and S.CalibrateFloor(floor)
        local x,y=S.ReadFloorUnit(2548,"player")
        local inside=cal and x and S.ProjectFloorMarker(cal,x,y)
        lines[#lines+1]="Riverglades player position: "..(x and "readable" or "unavailable").."; native reference calibration: "..(cal and "valid" or "unavailable").."; within reference: "..(inside and "yes" or "not confirmed").."."
        lines[#lines+1]="Native arrow uses Classic texture; rendering must be visually confirmed."
        lines[#lines+1]="The full-size dungeon reference starts tracking automatically."
    end
    if S.DungeonEstimateStatus then lines[#lines+1]="Experimental estimate: "..S.DungeonEstimateStatus() end
    return table.concat(lines,"\n")
end
