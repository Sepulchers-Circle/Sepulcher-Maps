local NAME, S = ...
local defaults = { smoothZoom = true,
    movable = true, waypoints = true, opacity = 1, zoneLevels = true, instanceFloors = true, transportPins = true, travelPinSize = "medium", flightPins = true, entrancePins = true, floorMarkers = true, floorPartyMarkers = false, bossPins = true, showOppositeFaction = false, experimentalDungeonEstimate = false }
function S.Number(n)
    return (not issecretvalue or not issecretvalue(n)) and type(n) == "number" and n == n and n > -math.huge and n < math.huge
end
function S.Point(x,y)
    return S.Number(x) and S.Number(y) and x >= 0 and x <= 1 and y >= 0 and y <= 1
end
function S.Combat() return InCombatLockdown and InCombatLockdown() end
function S.Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffcbb17bSepulcher Maps:|r " .. msg) end
function S.Cursor(map)
    if not map.GetNormalizedCursorPosition then return end
    local ok,x,y = pcall(map.GetNormalizedCursorPosition,map)
    if ok and S.Point(x,y) then return x,y end
end
function S.Player(mapID)
    if not S.Number(mapID) or not C_Map or not C_Map.GetPlayerMapPosition then return end
    local ok,x,y = pcall(function()
        local p = C_Map.GetPlayerMapPosition(mapID,"player")
        if p and (not issecretvalue or not issecretvalue(p)) then return p:GetXY() end
    end)
    if ok and S.Point(x,y) then return x,y end
end
-- Use the native map's managed pin levels, not canvas-relative guesses.
function S.MapPinLevel(map,kind)
    local manager=map.GetPinFrameLevelsManager and map:GetPinFrameLevelsManager()
    if manager and manager.GetValidFrameLevel then
        local n=manager:GetValidFrameLevel(kind)
        local fog=manager:GetValidFrameLevel("PIN_FRAME_LEVEL_FOG_OF_WAR")
        if S.Number(n) and S.Number(fog) then return math.max(n,fog+1) end
        if S.Number(n) then return n end
    end
    return map:GetCanvas():GetFrameLevel()+40
end
local function initializeDB()
    if type(SepulcherMapsDB) ~= "table" then SepulcherMapsDB = {} end
    S.db = SepulcherMapsDB
    S.db.coordinates = nil -- Native bottom-left coordinates only.
    S.db.dungeonArt = nil -- Loading-screen artwork removed at owner request.
    for key, value in pairs(defaults) do
        if type(S.db[key]) ~= type(value) then S.db[key] = value end
    end
    if S.db.travelPinSize ~= "small" and S.db.travelPinSize ~= "medium" and S.db.travelPinSize ~= "large" then S.db.travelPinSize = "medium" end
    if not S.Number(S.db.opacity) then S.db.opacity = 1 end
    S.db.opacity = math.max(.55,math.min(1,S.db.opacity))
    -- Migrate: never save map zoom/pan, only window geometry.
    S.db.views, S.db.viewSchema, S.db.rememberView, S.db.scale = nil,nil,nil,nil
    if type(S.db.size) ~= "table" then S.db.size = nil end
    if type(S.db.position) ~= "table" then S.db.position = nil end
    if type(S.db.waypoint) ~= "table" then S.db.waypoint = nil end
end
local function attach()
    if S.map or not S.db or not WorldMapFrame then return end
    S.InitMap(WorldMapFrame)
    S.InitWaypoints()
    S.InitZoneLevels()
    S.InitInstanceFloors()
    S.InitBossMarkers()
    S.InitDungeonEstimate()
    S.InitTravelPins()
    S.InitSettings()
    S.InstallEditModeGuard()
    S.Apply()
    if S.map:IsShown() then S.OnShow() end
end
local event = CreateFrame("Frame")
event:RegisterEvent("ADDON_LOADED")
event:RegisterEvent("PLAYER_LOGIN")
event:RegisterEvent("PLAYER_REGEN_ENABLED")
event:RegisterEvent("PLAYER_REGEN_DISABLED")
event:SetScript("OnEvent",function(_,e,arg)
    if e == "ADDON_LOADED" and arg == NAME then initializeDB() end
    if e == "PLAYER_REGEN_ENABLED" or e == "PLAYER_REGEN_DISABLED" then
        if S.map and S.map:IsShown() then S.Apply() end
        return
    end
    if e == "PLAYER_LOGIN" or (e == "ADDON_LOADED" and (arg == NAME or arg == "Blizzard_WorldMap")) then
        attach()
        if S.map then event:UnregisterEvent("ADDON_LOADED"); event:UnregisterEvent("PLAYER_LOGIN") end
    end
end)
SLASH_SEPULCHERMAPS1 = "/sm"
SLASH_SEPULCHERMAPS2 = "/sepulchermaps"
SlashCmdList.SEPULCHERMAPS = function(msg)
    msg = (msg or ""):lower():match("^%s*(.-)%s*$")
    if (msg=="nav" or msg:match("^nav%s")) and S.GroundNavCommand then S.GroundNavCommand(msg); return end
    if msg == "player" then
        S.Print(S.PlayerMarkerDiagnostic())
        return
    end
    if msg == "dungeon" then
        local id,kind,name=S.CurrentInstance()
        if not id then S.Print("No readable instance identity (or Edit Mode)."); return end
        local floors=S.SelectInstanceFloor(id,kind)
        S.Print(("Instance: %s (%d), type: %s. Static reference: %s."):format(name,id,kind,floors and "available" or "not available"))
        return
    end
    if msg == "reset" and S.db then
        if S.Blocked() then S.Print("Reset is unavailable during combat or Edit Mode."); return end
        S.db.position, S.db.size = nil,nil
        if S.map then S.ResetLayout() end
        S.Print("Map window reset.")
        return
    end
    if S.ViewBlocked() then S.Print("Open settings outside Edit Mode."); return end
    if not WorldMapFrame or not WorldMapFrame:IsShown() then
        if S.Blocked() then S.Print("Open the map normally during combat."); return end
        if ToggleWorldMap then ToggleWorldMap() end
    end
    attach()
    if S.settings and S.map:IsShown() then S.settings:SetShown(not S.settings:IsShown()) end
end
