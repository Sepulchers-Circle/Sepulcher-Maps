local _, S = ...
function S.InitSettings()
    local panel=CreateFrame("Frame",nil,S.map,"BackdropTemplate")
    panel:SetSize(242,515); panel:SetPoint("TOPRIGHT",S.toolbar,"BOTTOMRIGHT",0,-4)
    panel:SetFrameLevel(math.max(S.toolbar:GetFrameLevel()+10,S.instanceFloorPanel and S.instanceFloorPanel:GetFrameLevel()+10 or 0)); panel:EnableMouse(true)
    panel:SetBackdrop({bgFile="Interface\\Tooltips\\UI-Tooltip-Background",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=14,insets={left=3,right=3,top=3,bottom=3}})
    panel:SetBackdropColor(.09,.065,.04,.98); panel:SetBackdropBorderColor(.67,.51,.29,1)
    local title=panel:CreateFontString(nil,"OVERLAY","GameFontNormalLarge"); title:SetPoint("TOPLEFT",12,-12); title:SetText("Sepulcher Maps")
    local close=S.Button(panel,"X",24); close:SetPoint("TOPRIGHT",-7,-7); close:SetScript("OnClick",function() panel:Hide() end)
    local checks={}
    local labels={{"coordinates","Player and cursor coordinates"},{"smoothZoom","Fast cursor zoom"},{"movable","Move and resize window"},{"waypoints","Personal waypoints"},{"zoneLevels","Zone level ranges"},{"instanceFloors","Dungeon floor plans"},{"transportPins","Transport locations"},{"entrancePins","Dungeon and raid entrances"},{"floorMarkers","Dungeon player marker"},{"floorPartyMarkers","Dungeon party markers"}}
    for i,entry in ipairs(labels) do
        local key,label=entry[1],entry[2]
        local check=CreateFrame("CheckButton",nil,panel,"UICheckButtonTemplate"); check:SetSize(24,24); check:SetPoint("TOPLEFT",9,-32-(i-1)*27)
        local text=check:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); text:SetPoint("LEFT",check,"RIGHT",3,0); text:SetText(label)
        check:SetScript("OnClick",function(self)
            if S.Blocked() then self:SetChecked(S.db[key]); return end
            S.db[key]=not not self:GetChecked(); S.Apply()
        end)
        checks[key]=check
    end
    local opacity=panel:CreateFontString(nil,"OVERLAY","GameFontNormal"); opacity:SetPoint("TOPLEFT",13,-308)
    local down=S.Button(panel,"-",26); down:SetPoint("TOPRIGHT",-42,-303)
    local up=S.Button(panel,"+",26); up:SetPoint("LEFT",down,"RIGHT",3,0)
    local function change(amount)
        if S.Blocked() then return end
        S.db.opacity=math.max(.55,math.min(1,S.db.opacity+amount)); S.Apply()
    end
    down:SetScript("OnClick",function() change(-.05) end); up:SetScript("OnClick",function() change(.05) end)
    local reset=S.Button(panel,"Reset layout",110); reset:SetPoint("TOPLEFT",12,-336)
    reset:SetScript("OnClick",function()
        if S.Blocked() then return end
        S.db.size,S.db.position=nil,nil; S.ResetLayout()
    end)
    local version=panel:CreateFontString(nil,"OVERLAY","GameFontDisableSmall"); version:SetPoint("BOTTOMLEFT",12,9); version:SetText("0.1.3-alpha.13  |  Forever")
    local updateTitle=panel:CreateFontString(nil,"OVERLAY","GameFontNormal"); updateTitle:SetPoint("TOPLEFT",12,-372); updateTitle:SetText("Update Companion")
    local updateText=panel:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); updateText:SetPoint("TOPLEFT",12,-390); updateText:SetWidth(218); updateText:SetJustifyH("LEFT"); updateText:SetWordWrap(true)
    local checked=panel:CreateFontString(nil,"OVERLAY","GameFontDisableSmall"); checked:SetPoint("TOPLEFT",12,-438); checked:SetWidth(218); checked:SetJustifyH("LEFT")
    local checkUpdate=S.Button(panel,"Check",95); checkUpdate:SetPoint("TOPLEFT",12,-459)
    local installUpdate=S.Button(panel,"Queue update",117); installUpdate:SetPoint("LEFT",checkUpdate,"RIGHT",5,0)
    local function syncUpdate()
        local u=S.updateStatus or {}
        local latest=type(u.latest)=="string" and u.latest or ""
        local detail=type(u.detail)=="string" and u.detail or "Run the companion to check."
        updateText:SetText((latest~="" and ("Available: "..latest.."\n") or "")..detail)
        checked:SetText(u.checked~="" and (u.checked or "") or "Not checked yet")
        installUpdate:SetEnabled(u.state=="available" or u.state=="unknown")
    end
    local function request(action)
        if S.Blocked() then return end
        local now=GetServerTime and GetServerTime() or time()
        SepulcherMapsUpdateRequest=action..":"..tostring(math.floor(now))
        updateText:SetText(action=="install" and "Update requested. Log out, close WoW, then run the companion." or "Check requested. /reload saves it; open the companion or click Check for updates.")
        S.Print("Request saved on logout or /reload. The companion handles GitHub access.")
    end
    checkUpdate:SetScript("OnClick",function() request("check") end)
    installUpdate:SetScript("OnClick",function() request("install") end)
    panel:HookScript("OnShow",syncUpdate)
    S.settings=panel
    S.SyncSettings=function()
        for k,check in pairs(checks) do check:SetChecked(S.db[k]) end
        opacity:SetText(("Map opacity: %d%%"):format(math.floor(S.db.opacity*100+.5)))
    end
    S.settingsButton:SetScript("OnClick",function() if not S.Blocked() then panel:SetShown(not panel:IsShown()) end end)
    panel:HookScript("OnShow",S.SyncSettings); panel:Hide()
end
