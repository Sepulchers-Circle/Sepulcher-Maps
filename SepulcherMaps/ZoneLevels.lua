local _, S = ...
local label
local function safe(v)
    return not issecretvalue or not issecretvalue(v)
end
-- Read only the range for the currently displayed outdoor zone. Never
-- substitute Retail scaling or guessed values for absent Forever data.
function S.GetZoneLevelText(id)
    if not S.Number(id) or id <= 0 or not C_Map or not C_Map.GetMapInfo or not C_Map.GetMapLevels then return end
    local ok, info = pcall(C_Map.GetMapInfo, id)
    if not ok or not safe(info) or type(info) ~= "table" then return end
    local zone = Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    if not S.Number(info.mapType) or info.mapType ~= zone then return end
    local success, lo, hi = pcall(C_Map.GetMapLevels, id)
    if not success or not S.Number(lo) or not S.Number(hi) or lo < 1 or hi < lo or hi > 999 or lo % 1 ~= 0 or hi % 1 ~= 0 then return end
    if lo == hi then return ("Level %d"):format(lo) end
    return ("Levels %d–%d"):format(lo, hi)
end
function S.HideZoneLevels()
    if label then label:Hide(); label:SetText("") end
end
function S.RefreshZoneLevels()
    if not label then return end
    local map = S.map
    if (S.InstanceFloorVisible and S.InstanceFloorVisible()) or not S.db.zoneLevels or S.ViewBlocked() or not map:IsShown() then S.HideZoneLevels(); return end
    local canvas = map:GetCanvasContainer()
    -- Keep compact maps clear of the native navigation controls.
    if canvas:GetWidth() < 250 then S.HideZoneLevels(); return end
    local text = S.GetZoneLevelText(map:GetMapID())
    if not text then S.HideZoneLevels(); return end
    label:SetText(text); label:Show()
end
function S.InitZoneLevels()
    local map = S.map
    label = S.toolbar:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    label:SetPoint("RIGHT",S.toolbar,"LEFT",-6,0)
    label:SetJustifyH("RIGHT")
    label:SetShadowColor(0,0,0,1); label:SetShadowOffset(1,-1)
    label:Hide()
    map:HookScript("OnHide", S.HideZoneLevels)
    if map.OnMapChanged then hooksecurefunc(map,"OnMapChanged",S.RefreshZoneLevels) end
    if map.OnCanvasSizeChanged then hooksecurefunc(map,"OnCanvasSizeChanged",S.RefreshZoneLevels) end
end
