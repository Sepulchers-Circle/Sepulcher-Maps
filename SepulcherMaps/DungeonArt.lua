local _, S = ...
local byID, byName = {}, {}
for _, entry in ipairs(S.DungeonArtData) do
    byID[entry.id] = entry
    byName[entry.name] = entry
    for _, name in ipairs(entry.aliases) do byName[name] = entry end
end
local function safe(value)
    return not issecretvalue or not issecretvalue(value)
end
local function info(id)
    if not S.Number(id) or id <= 0 or not C_Map or not C_Map.GetMapInfo then return end
    local ok, data = pcall(C_Map.GetMapInfo,id)
    if ok and safe(data) and type(data) == "table" then return data end
end
local function dungeon(data)
    local kind = data and data.mapType
    return S.Number(kind) and kind == (Enum and Enum.UIMapType and Enum.UIMapType.Dungeon or 4)
end
local function journalGameID(uiMapID)
    -- EJ_GetInstanceForMap accepts UI map IDs. C_EncounterJournal.
    -- GetInstanceForGameMap accepts a *different* ID; never mix them.
    if not EJ_GetInstanceForMap or not EJ_GetInstanceInfo then return end
    local ok, id = pcall(EJ_GetInstanceForMap,uiMapID)
    if not ok or not S.Number(id) or id <= 0 then return end
    local success, _, _, _, _, _, _, _, _, _, gameID, _, isRaid = pcall(EJ_GetInstanceInfo,id)
    if success and S.Number(gameID) and safe(isRaid) and isRaid ~= true then return gameID end
end
function S.FindDungeonArt(uiMapID, allowCurrent)
    local data = info(uiMapID)
    if dungeon(data) then
        local id = journalGameID(uiMapID)
        if id and byID[id] then return byID[id] end
        -- Only match exact names on dungeon maps, never outdoor zones or
        -- generic floor names. IDs also work on non-English clients.
        if safe(data.name) and type(data.name) == "string" and byName[data.name] then return byName[data.name] end
        -- Floor -> instance parent, bounded and cycle-safe.
        local seen = {[uiMapID]=true}
        for _=1,12 do
            local parent = data.parentMapID
            if not S.Number(parent) or parent <= 0 or seen[parent] then break end
            seen[parent] = true; data = info(parent)
            if not dungeon(data) then break end
            id = journalGameID(parent)
            if id and byID[id] then return byID[id] end
            if safe(data.name) and type(data.name)=="string" and byName[data.name] then return byName[data.name] end
        end
    end
    -- Some Forever dungeons expose no native dungeon UiMap. Offer the
    -- player's actual instance art on the initially opened player map only.
    if not allowCurrent or not GetInstanceInfo or not C_Map or not C_Map.GetBestMapForUnit then return end
    local ok, _, kind, _, _, _, _, _, gameID = pcall(GetInstanceInfo)
    if not ok or not safe(kind) or kind ~= "party" or not S.Number(gameID) then return end
    local success, best = pcall(C_Map.GetBestMapForUnit,"player")
    if (not success or not S.Number(best) or best <= 0) and MapUtil and MapUtil.GetDisplayableMapForPlayer then
        success,best=pcall(MapUtil.GetDisplayableMapForPlayer)
    end
    if success and S.Number(best) and best == uiMapID then return byID[gameID] end
end
local prefix = "Interface/Glues/LoadingScreens/"
local function nativeFile(path)
    local api = C_UIFileAsset
    if not api or not api.GetFileID or not api.IsKnownFile then return end
    local ok, known = pcall(api.IsKnownFile,path)
    if not ok or not safe(known) or known ~= true then return end
    local success, id = pcall(api.GetFileID,path)
    if success and S.Number(id) and id > 0 then
        if api.IsLooseFile then
            local good, loose = pcall(api.IsLooseFile,path)
            if not good or not safe(loose) or loose ~= false then return end
        end
        return id
    end
end
function S.ResolveDungeonArt(entry)
    if not entry then return end
    -- Prefer modern wide variants only if the client recognizes a shipped
    -- file. Suffixes are discovery probes; native pixels are not measured.
    for _, suffix in ipairs({"_Wide","Wide","_16x9"}) do
        for _, stem in ipairs(entry.stems) do
            local id = nativeFile(prefix..stem..suffix..".blp")
            if id then return id,16/9,"Widescreen candidate" end
        end
    end
    for _, stem in ipairs(entry.stems) do
        local id = nativeFile(prefix..stem..".blp")
        if id then return id,4/3,"Classic artwork" end
    end
end
function S.ArtFit(width,height,aspect)
    if not S.Number(width) or not S.Number(height) or not S.Number(aspect) or width<=0 or height<=0 or aspect<=0 then return 0,0 end
    local w=math.min(width,height*aspect)
    return w,w/aspect
end
local frame, image, caption, button, entry, file, aspect, quality
local lastMap, lastAllow, lastEnabled, fallbackMap
local function clearPreview()
    if frame then frame:Hide(); image:SetTexture(nil); caption:SetText("") end
end
function S.HideDungeonArt()
    clearPreview()
    if button then button:Hide() end
    entry,file,aspect,quality=nil,nil,nil,nil
    lastMap,lastAllow,lastEnabled=nil,nil,nil
end
local function fit()
    if not frame or not frame:IsShown() or not aspect then return end
    local canvas=S.map:GetCanvasContainer()
    local w,h=S.ArtFit(math.min(420,canvas:GetWidth()-24),canvas:GetHeight()-86,aspect)
    if w<96 or h<64 then clearPreview(); return end
    frame:SetSize(w+12,h+30); image:SetSize(w,h)
end
local function toggle()
    if S.Blocked() or not S.db.dungeonArt or not file or not entry then return end
    if frame:IsShown() then clearPreview(); return end
    image:SetTexture(file)
    caption:SetText(entry.name.."  |  "..quality)
    frame:Show(); fit()
end
function S.RefreshDungeonArt(allowCurrent)
    if not button then return end
    local m=S.map
    local id=m:GetMapID()
    if not S.Number(id) then fallbackMap=nil; S.HideDungeonArt(); return end
    if allowCurrent==true then fallbackMap=id elseif allowCurrent==false then fallbackMap=nil end
    if (S.InstanceFloorVisible and S.InstanceFloorVisible()) or not S.db.dungeonArt or S.Blocked() or not m:IsShown() then S.HideDungeonArt(); return end
    -- Preserve the current-instance fallback through settings and Edit Mode,
    -- but never through map navigation or closing the map.
    allowCurrent=fallbackMap==id
    if lastMap==id and lastAllow==allowCurrent and lastEnabled then fit(); return end
    S.HideDungeonArt(); lastMap,lastAllow,lastEnabled=id,allowCurrent,true
    entry=S.FindDungeonArt(id,allowCurrent)
    file,aspect,quality=S.ResolveDungeonArt(entry)
    button:SetShown(file~=nil)
end
function S.InitDungeonArt()
    local m=S.map; local canvas=m:GetCanvasContainer()
    button=S.Button(S.toolbar,"Art",40)
    button:SetPoint("RIGHT",S.waypointButton,"LEFT",-2,0)
    S.Tooltip(button,"Dungeon artwork","Show or hide authentic Blizzard loading-screen art available in this client.")
    button:SetScript("OnClick",toggle); button:Hide()
    -- No mouse capture on preview itself, so map navigation stays native.
    frame=CreateFrame("Frame",nil,m,"BackdropTemplate")
    frame:SetPoint("TOPRIGHT",canvas,"TOPRIGHT",-8,-36)
    frame:SetFrameLevel(S.toolbar:GetFrameLevel()+2)
    frame:EnableMouse(false)
    frame:SetBackdrop({bgFile="Interface\\Tooltips\\UI-Tooltip-Background",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=14,insets={left=3,right=3,top=3,bottom=3}})
    frame:SetBackdropColor(.08,.055,.035,.97); frame:SetBackdropBorderColor(.67,.51,.29,1)
    image=frame:CreateTexture(nil,"ARTWORK"); image:SetPoint("TOP",frame,"TOP",0,-6)
    caption=frame:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    caption:SetPoint("BOTTOMLEFT",frame,"BOTTOMLEFT",6,6); caption:SetPoint("BOTTOMRIGHT",frame,"BOTTOMRIGHT",-6,6)
    caption:SetJustifyH("CENTER")
    frame:Hide()
    m:HookScript("OnHide",function() fallbackMap=nil; S.HideDungeonArt() end)
    if m.OnMapChanged then hooksecurefunc(m,"OnMapChanged",function() S.RefreshDungeonArt(false) end) end
    if m.OnCanvasSizeChanged then hooksecurefunc(m,"OnCanvasSizeChanged",fit) end
end
