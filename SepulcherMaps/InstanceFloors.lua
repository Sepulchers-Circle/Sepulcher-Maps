local _, S = ...
local panel, viewport, paper, title, status, prev, nextFloor, close, tiles
local floorList, floorIndex, mapName, instanceID
local fitScale, zoom, drag
local illustration, illustrationButton, illustrated
local ILLUSTRATION_PATH="Interface\\AddOns\\SepulcherMaps\\KroldokIllustrated.tga"
local ILLUSTRATION_UV=789/1024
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
local function stopDrag()
    drag=nil
    if viewport then viewport:SetScript("OnUpdate",nil) end
end
function S.HideInstanceFloor(silent)
    if not panel then return end
    local was=panel:IsShown()
    stopDrag()
    if S.StopFloorMarkers then S.StopFloorMarkers() end
    panel:Hide()
    illustrated=false
    if illustration then illustration:Hide(); illustration:SetTexture(nil) end
    for _,t in ipairs(tiles) do t:Hide(); t:SetTexture(nil) end
    floorList,floorIndex,mapName,instanceID=nil,nil,nil,nil
    if was and not silent and S.map:IsShown() and not S.Blocked() then S.Apply() end
end
local function scrollTo(x,y)
    viewport:SetHorizontalScroll(clamp(x,0,math.max(0,paper:GetWidth()-viewport:GetWidth())))
    viewport:SetVerticalScroll(clamp(y,0,math.max(0,paper:GetHeight()-viewport:GetHeight())))
end
local function layout(reset)
    if not S.InstanceFloorVisible() then return end
    local w,h=viewport:GetSize()
    if not S.Number(w) or not S.Number(h) or w<=0 or h<=0 then return end
    fitScale=math.min(w/W,h/H)
    if reset then zoom=1 end
    local s=fitScale*(zoom or 1)
    paper:SetSize(W*s,H*s)
    local floor=floorList and floorList[floorIndex]
    if not floor then return end
    local list=floor.tiles or floor
    if illustrated and illustration then
        illustration:ClearAllPoints(); illustration:SetPoint("CENTER",paper,"CENTER")
        illustration:SetSize(H/ILLUSTRATION_UV*s,H*s)
    end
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
    if reset then scrollTo(0,0) else scrollTo(viewport:GetHorizontalScroll(),viewport:GetVerticalScroll()) end
    if S.RefreshFloorMarkers then S.RefreshFloorMarkers() end
end
local function showFloor(index)
    if S.Blocked() or not floorList or not floorList[index] then return false end
    if not S.NativeFloorAvailable(floorList[index]) then
        if status then status:SetText("This floor's artwork is unavailable in this client.") end
        return false
    end
    stopDrag()
    illustrated=false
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
            t:Show()
        end
    end
    floorIndex=index
    title:SetText(mapName)
    if illustrationButton then
        illustrationButton:SetText("Illustration")
        if instanceID==3039 then illustrationButton:Show() else illustrationButton:Hide() end
    end
    if S.StopFloorMarkers then S.StopFloorMarkers() end
    local base=(floor.tiles and "Minimap reference %d/%d" or "Reference map %d/%d"):format(index,#floorList)
    status:SetText(base.." · positions unavailable")
    prev:SetEnabled(index>1); nextFloor:SetEnabled(index<#floorList)
    panel:Show(); layout(true)
    if S.StartFloorMarkers then S.StartFloorMarkers(paper,status,instanceID,floor,base) end
    return true
end
-- The generated illustration is a visual reference, not a calibrated
-- replacement. No live markers or position reads while it is displayed.
function S.ToggleInstanceIllustration()
    if S.Blocked() or not S.InstanceFloorVisible() or instanceID~=3039 or not floorIndex then return false end
    if illustrated then return showFloor(floorIndex) end
    if not illustration then illustration=paper:CreateTexture(nil,"ARTWORK",nil,7) end
    local ok,result=pcall(illustration.SetTexture,illustration,ILLUSTRATION_PATH)
    if not ok or not safe(result) or result~=true then
        illustration:Hide(); illustration:SetTexture(nil)
        S.Print("Krol'dok illustration unavailable; keeping native reference.")
        return false
    end
    local success=pcall(illustration.SetTexCoord,illustration,0,1,0,ILLUSTRATION_UV)
    if not success then illustration:Hide(); illustration:SetTexture(nil); return false end
    stopDrag()
    if S.StopFloorMarkers then S.StopFloorMarkers() end
    for _,t in ipairs(tiles) do t:Hide(); t:SetTexture(nil) end
    illustrated=true
    illustrationButton:SetText("Reference")
    status:SetText("Illustrated reference · not position-calibrated")
    illustration:Show(); layout(true)
    return true
end
function S.ShowInstanceFloor(gameID,kind,name)
    if S.Blocked() or not S.map:IsShown() or not S.db.instanceFloors then return false end
    local floors=S.SelectInstanceFloor(gameID,kind)
    if not floors then return false end
    floorList,mapName,instanceID=floors,name or "Dungeon",gameID
    if showFloor(1) then return true end
    S.HideInstanceFloor(true)
    return false
end
function S.InitInstanceFloors()
    local m=S.map; local canvas=m:GetCanvasContainer()
    panel=CreateFrame("Frame",nil,m,"BackdropTemplate")
    -- Only cover the art canvas, never the quest log, title bar or toolbar.
    panel:SetPoint("TOPLEFT",canvas,"TOPLEFT",4,-34)
    panel:SetPoint("BOTTOMRIGHT",canvas,"BOTTOMRIGHT",-4,4)
    panel:SetFrameLevel(canvas:GetFrameLevel()+1000)
    S.instanceFloorPanel=panel
    panel:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=12})
    panel:SetBackdropColor(.095,.075,.052,1); panel:SetBackdropBorderColor(.65,.48,.24,1)
    panel:EnableMouse(true)
    title=panel:CreateFontString(nil,"OVERLAY","GameFontNormal")
    title:SetPoint("TOPLEFT",10,-9); title:SetPoint("RIGHT",panel,"RIGHT",-178,0)
    title:SetJustifyH("LEFT")
    close=S.Button(panel,"Zone map",78); close:SetPoint("TOPRIGHT",-6,-4)
    close:SetScript("OnClick",function() if not S.Blocked() then S.HideInstanceFloor() end end)
    illustrationButton=S.Button(panel,"Illustration",82); illustrationButton:SetPoint("RIGHT",close,"LEFT",-3,0)
    illustrationButton:SetScript("OnClick",S.ToggleInstanceIllustration); illustrationButton:Hide()
    viewport=CreateFrame("ScrollFrame",nil,panel)
    viewport:SetPoint("TOPLEFT",7,-30); viewport:SetPoint("BOTTOMRIGHT",-7,30)
    viewport:EnableMouse(true); viewport:EnableMouseWheel(true)
    paper=CreateFrame("Frame",nil,viewport); paper:SetSize(1,1); viewport:SetScrollChild(paper)
    tiles={}
    -- Allocate textures only when a floor is requested.
    prev=S.Button(panel,"<",24); prev:SetPoint("BOTTOMLEFT",6,4)
    nextFloor=S.Button(panel,">",24); nextFloor:SetPoint("LEFT",prev,"RIGHT",2,0)
    prev:SetScript("OnClick",function() if floorIndex then showFloor(floorIndex-1) end end)
    nextFloor:SetScript("OnClick",function() if floorIndex then showFloor(floorIndex+1) end end)
    status=panel:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    status:SetPoint("LEFT",nextFloor,"RIGHT",5,0); status:SetPoint("RIGHT",panel,"RIGHT",-6,0)
    status:SetJustifyH("LEFT"); status:SetWordWrap(false)
    viewport:SetScript("OnMouseWheel",function(self,delta)
        if S.Blocked() or not fitScale or not S.db.smoothZoom or not S.Number(delta) then return end
        local old=zoom or 1
        local target=clamp(old*1.45^clamp(delta,-8,8),1,3)
        if math.abs(old-target)<.000001 then return end
        local x,y=GetCursorPosition(); local s=self:GetEffectiveScale()
        local l,t=self:GetLeft(),self:GetTop()
        if not S.Number(s) or s<=0 or not S.Number(l) or not S.Number(t) or not S.Number(x) or not S.Number(y) then return end
        x,y=x/s-l,t-y/s
        local hx,hy=self:GetHorizontalScroll(),self:GetVerticalScroll()
        zoom=target; layout(false)
        scrollTo((hx+x)*target/old-x,(hy+y)*target/old-y)
    end)
    viewport:SetScript("OnMouseDown",function(self,button)
        if button~="LeftButton" or S.Blocked() or not S.db.smoothZoom or (zoom or 1)<=1 then return end
        local x,y=GetCursorPosition()
        if not S.Number(x) or not S.Number(y) then return end
        drag={x=x,y=y,h=self:GetHorizontalScroll(),v=self:GetVerticalScroll()}
        self:SetScript("OnUpdate",function(v)
            if not drag or S.Blocked() or not IsMouseButtonDown("LeftButton") then stopDrag(); return end
            local a,b=GetCursorPosition(); local s=v:GetEffectiveScale()
            if S.Number(a) and S.Number(b) and S.Number(s) and s>0 then scrollTo(drag.h-(a-drag.x)/s,drag.v+(b-drag.y)/s) end
        end)
    end)
    viewport:SetScript("OnMouseUp",function(_,button)
        stopDrag()
        if button=="RightButton" and not S.Blocked() and not IsShiftKeyDown() and not IsControlKeyDown() and not IsAltKeyDown() then S.HideInstanceFloor() end
    end)
    viewport:SetScript("OnSizeChanged",function() layout(true) end)
    panel:HookScript("OnHide",stopDrag)
    panel:Hide()
    m:HookScript("OnHide",function() S.HideInstanceFloor(true) end)
    if m.OnMapChanged then hooksecurefunc(m,"OnMapChanged",function() S.HideInstanceFloor() end) end
end
