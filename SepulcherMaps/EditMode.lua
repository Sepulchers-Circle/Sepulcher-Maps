local _, S = ...
-- Blizzard owns Edit Mode and all of its registered systems. Never register
-- the map as an Edit Mode system, modify C_EditMode, or save layout data there.
function S.EditActive()
    local m=EditModeManagerFrame
    if m and type(m.IsEditModeActive)=="function" then
        local ok,active=pcall(m.IsEditModeActive,m)
        -- Fail closed if the client cannot tell us its current state.
        if not ok or (issecretvalue and issecretvalue(active)) then return true end
        return not not active
    end
    return false
end
-- Addon-owned presentation is distinct from native window mutations.
function S.ViewBlocked() return S.EditActive() end
function S.Blocked() return S.Combat() or S.ViewBlocked() end
-- Native map mutations are optional presentation, never secure actions.
-- A protected/forbidden frame or unreadable protection state is not modified.
function S.NativeMutationBlocked(frame)
    if S.Blocked() or not frame then return true end
    for _,method in ipairs({"IsProtected","IsForbidden"}) do
        if type(frame[method])=="function" then
            local ok,value=pcall(frame[method],frame)
            if not ok or (issecretvalue and issecretvalue(value)) or value then return true end
        end
    end
    return false
end
function S.NativeOwnsWindow(map)
    local m=EditModeManagerFrame
    if not m or not map then return false end
    if type(m.registeredSystemFrames)=="table" then
        for key,frame in pairs(m.registeredSystemFrames) do
            if key==map or frame==map then return true end
        end
    end
    return false
end
function S.InstallEditModeGuard()
    if S.editGuardInstalled or not EventRegistry or not EventRegistry.RegisterCallback then return end
    S.editGuardInstalled=true
    EventRegistry:RegisterCallback("EditMode.Enter",function()
        if S.SuspendMap then S.SuspendMap() end
    end,S)
    EventRegistry:RegisterCallback("EditMode.Exit",function()
        if S.map and not S.Blocked() then S.Apply() end
    end,S)
end
