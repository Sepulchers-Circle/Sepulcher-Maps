local _, S = ...
local panel, viewport, paper, title, status, prev, nextFloor, close, tiles
local floorList, floorIndex, mapName
local fitScale, zoom, drag
local function safe(v) return not issecretvalue or not issecretvalue(v) end
local function clamp(n,a,b) return math.max(a,math.min(b,n)) end
local W,H,TILE=1002,668,256
-- Public, unrestricted file-availability APIs only. Never read archives or
-- fall back to unverified files when the running client refuses a lookup.
function S.NativeFloorAvailable(floor)
    local api=C_UIFileAsset
    if type(floor)~="table" or #floor~=12 or not api or not api.IsKnownFile or not api.IsLooseFile then return false end
    for _,id in ipairs(floor) do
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
    if not floors then return end
    -- Only probe the entrance/reference floor automatically. No scanning
    -- the client or guessing the player's actual floor.
    if S.NativeFloorAvailable(floors[1]) then return floors end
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
    panel:Hide()
    for _,t in ipairs(tiles) do t:SetTexture(nil) end
    floorList,floorIndex,mapName=nil,nil,nil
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
    for i,t in ipairs(tiles) do
        local col,row=(i-1)%4,math.floor((i-1)/4)
        local tw,th=math.min(TILE,W-col*TILE),math.min(TILE,H-row*TILE)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT",paper,"TOPLEFT",col*TILE*s,-row*TILE*s)
        t:SetSize(tw*s,th*s)
        t:SetTexCoord(0,tw/TILE,0,th/TILE)
    end
    if reset then scrollTo(0,0) else scrollTo(viewport:GetHorizontalScroll(),viewport:GetVerticalScroll()) end
end
local function showFloor(index)
    if S.Blocked() or not floorList or not floorList[index] then return false end
    if not S.NativeFloorAvailable(floorList[index]) then
        if status then status:SetText("This floor's artwork is unavailable in this client.") end
        return false
    end
    stopDrag()
    for i,t in ipairs(tiles) do
        local ok,result=pcall(t.SetTexture,t,floorList[index][i])
        if not ok or not safe(result) or result==false then
            S.HideInstanceFloor(); return false
        end
    end
    floorIndex=index
    title:SetText(mapName)
    status:SetText(("Reference map %d/%d · no live location · legacy layout may differ"):format(index,#floorList))
    prev:SetEnabled(index>1); nextFloor:SetEnabled(index<#floorList)
    panel:Show(); layout(true)
    return true
end
function S.ShowInstanceFloor(gameID,kind,name)
    if S.Blocked() or not S.map:IsShown() or not S.db.instanceFloors then return false end
    local floors=S.SelectInstanceFloor(gameID,kind)
    if not floors then return false end
    floorList,mapName=floors,name or "Dungeon"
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
    title:SetPoint("TOPLEFT",10,-9); title:SetPoint("RIGHT",panel,"RIGHT",-90,0)
    title:SetJustifyH("LEFT")
    close=S.Button(panel,"Zone map",78); close:SetPoint("TOPRIGHT",-6,-4)
    close:SetScript("OnClick",function() if not S.Blocked() then S.HideInstanceFloor() end end)
    viewport=CreateFrame("ScrollFrame",nil,panel)
    viewport:SetPoint("TOPLEFT",7,-30); viewport:SetPoint("BOTTOMRIGHT",-7,30)
    viewport:EnableMouse(true); viewport:EnableMouseWheel(true)
    paper=CreateFrame("Frame",nil,viewport); paper:SetSize(1,1); viewport:SetScrollChild(paper)
    tiles={}
    for i=1,12 do tiles[i]=paper:CreateTexture(nil,"ARTWORK") end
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
