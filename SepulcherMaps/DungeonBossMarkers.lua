local _,S=...
-- Static Forever landmark coordinates, exact source geometry; no unit position queries.
local context, parent, pins
local defeated={}
local sizes={small=14,medium=18,large=22}
local function safe(v)return not issecretvalue or not issecretvalue(v) end
function S.BossRows(gameID,floor)
    if not S.Number(gameID) or type(floor)~="table" or type(floor.bossMapKey)~="string" then return end
    local dataset=S.DungeonBossData and S.DungeonBossData[gameID]
    local rows=dataset and dataset[floor.bossMapKey]
    if type(rows)~="table" or #rows<1 or #rows>64 then return end
    local seen={}
    for _,r in ipairs(rows) do
        if type(r)~="table" or not S.Number(r[1]) or r[1]%1~=0 or r[1]<1 or r[1]>99 or seen[r[1]] or type(r[2])~="string" or r[2]=="" or not S.Point(r[3],r[4]) or (r[5]~=nil and r[5]~="event" and r[5]~="optional" and r[5]~="rare") then return end
        seen[r[1]]=true
    end
    return rows
end
function S.BossGeometry(w,h,x,y,size)
    if not S.Number(w) or not S.Number(h) or w<=0 or h<=0 or not S.Point(x,y) then return end
    return w*x,-h*y,sizes[size] or sizes.medium
end
local function hide(pin)
    if GameTooltip and GameTooltip:IsOwned(pin) then GameTooltip:Hide() end
    pin:Hide(); pin.record=nil; pin.done=nil
end
function S.StopBossMarkers()
    if pins then for _,pin in ipairs(pins) do hide(pin) end end
    context=nil
end
local function acquire(index,paper)
    if pins[index] then return pins[index] end
    local pin=CreateFrame("Frame",nil,paper)
    pin:SetFrameLevel(paper:GetFrameLevel()+4) -- below live player and party pins
    pin:EnableMouse(true)
    if pin.SetPropagateMouseClicks then pin:SetPropagateMouseClicks(true) end
    if pin.SetPropagateMouseMotion then pin:SetPropagateMouseMotion(true) end
    local bg=pin:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints()
    bg:SetTexture("Interface\\AddOns\\SepulcherMaps\\TravelRing.tga")
    bg:SetTexCoord(1/32,31/32,1/32,31/32)
    pin.ring=bg
    local number=pin:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    number:SetPoint("CENTER",pin,"CENTER",0,0); pin.number=number
    pin:SetScript("OnEnter",function(self)
        if S.ViewBlocked() or not self.record or not GameTooltip then return end
        local r=self.record
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText(r[1]..". "..r[2],1,.82,.35)
        GameTooltip:AddLine(r[5]=="event" and "Bridge event" or r[5]=="optional" and "Optional encounter" or r[5]=="rare" and "Rare encounter" or "Boss encounter",.9,.9,.9)
        if self.done then GameTooltip:AddLine("Defeated this visit",.7,.7,.7) end
        GameTooltip:AddLine("Approximate Forever encounter location",.8,.8,.8)
        GameTooltip:Show()
    end)
    pin:SetScript("OnLeave",function(self) if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
    pins[index]=pin
    return pin
end
function S.RefreshBossMarkers()
    local c=context
    if not c or S.ViewBlocked() or not S.db or not S.db.bossPins or not S.InstanceFloorVisible() or not S.map:IsShown() then
        if pins then for _,pin in ipairs(pins) do hide(pin) end end
        return
    end
    local w,h=c.paper:GetSize()
    local current=S.CurrentInstance()
    for i,r in ipairs(c.rows) do
        local x,y,size=S.BossGeometry(w,h,r[3],r[4],S.db.travelPinSize)
        if not x then if pins[i] then hide(pins[i]) end
        else
            local pin=acquire(i,c.paper)
            pin.record=r
            pin.done=current==c.gameID and defeated[c.gameID] and defeated[c.gameID][r[2]]==true
            pin:ClearAllPoints(); pin:SetPoint("CENTER",c.paper,"TOPLEFT",x,y); pin:SetSize(size,size)
            pin.ring:SetDesaturated(pin.done==true or r[5]==nil)
            if pin.done then pin.ring:SetVertexColor(.48,.48,.48); pin.number:SetTextColor(.8,.8,.8)
            elseif r[5]~=nil then pin.ring:SetVertexColor(1,.88,.55); pin.number:SetTextColor(1,.92,.65)
            else pin.ring:SetVertexColor(1,.33,.25); pin.number:SetTextColor(1,.94,.8) end
            pin.number:SetText(tostring(r[1])); pin.number:SetScale(size/24)
            pin:Show()
        end
    end
    for i=#c.rows+1,#pins do hide(pins[i]) end
end
function S.StartBossMarkers(paper,gameID,floor)
    S.StopBossMarkers()
    local rows=S.BossRows(gameID,floor)
    if not rows then return end
    if parent~=paper then parent,pins=paper,{} end
    context={paper=paper,gameID=gameID,rows=rows}
    S.RefreshBossMarkers()
end
-- Optional visit-local defeat state: only successful ordinary encounter-end
-- events with a readable exact name in the current dungeon. Never infer from
-- death, combat logs, targets, coordinates, or saved lockouts. Reset on entry.
function S.BossEncounterEnded(name,success)
    if not safe(name) or not safe(success) or type(name)~="string" or success~=1 then return end
    local gameID=S.CurrentInstance()
    local dataset=gameID and S.DungeonBossData[gameID]
    if not dataset then return end
    for _,rows in pairs(dataset) do
        for _,r in ipairs(rows) do
            if r[2]==name then
                defeated[gameID]=defeated[gameID] or {}
                defeated[gameID][name]=true
                S.RefreshBossMarkers()
                return
            end
        end
    end
end
function S.ResetBossVisit()
    defeated={}
    S.RefreshBossMarkers()
end
function S.InitBossMarkers()
    local event=CreateFrame("Frame")
    event:RegisterEvent("ENCOUNTER_END")
    event:RegisterEvent("PLAYER_ENTERING_WORLD")
    event:SetScript("OnEvent",function(_,e,_,name,_,_,success)
        if e=="PLAYER_ENTERING_WORLD" then S.ResetBossVisit()
        elseif e=="ENCOUNTER_END" then S.BossEncounterEnded(name,success) end
    end)
end
