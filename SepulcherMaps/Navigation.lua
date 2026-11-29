local _,S=...
local function mapInfo(id)
    if not S.Number(id) or id<=0 or not C_Map or not C_Map.GetMapInfo then return end
    local ok,info=pcall(C_Map.GetMapInfo,id)
    if ok and type(info)=="table" and (not issecretvalue or not issecretvalue(info)) then return info end
end
local function isType(info,name,fallback)
    local kind=info and info.mapType
    return S.Number(kind) and kind==((Enum and Enum.UIMapType and Enum.UIMapType[name]) or fallback)
end
local function isDungeon(info) return isType(info,"Dungeon",4) or isType(info,"Micro",5) end
local function hasArt(id)
    if not mapInfo(id) or not C_Map.GetMapArtLayers then return false end
    local ok,layers=pcall(C_Map.GetMapArtLayers,id)
    return ok and type(layers)=="table" and (not issecretvalue or not issecretvalue(layers)) and #layers>0
end
-- Follow the actual map hierarchy rather than guessing a dungeon entrance.
function S.DungeonParentZone(id)
    if not isDungeon(mapInfo(id)) then return end
    local visited={[id]=true}
    for _=1,16 do
        local info=mapInfo(id); local parent=info and info.parentMapID
        if not S.Number(parent) or parent<=0 or visited[parent] then return end
        local p=mapInfo(parent)
        if isType(p,"Zone",3) and hasArt(parent) then return parent end
        if not isDungeon(p) then return end
        visited[parent]=true; id=parent
    end
end
local function safe(v) return not issecretvalue or not issecretvalue(v) end
function S.CurrentInstance()
    if S.ViewBlocked() or not IsInInstance or not GetInstanceInfo then return end
    local ok,inside,kind=pcall(IsInInstance)
    if not ok or not safe(inside) or not safe(kind) or inside~=true or (kind~="party" and kind~="raid") then return end
    local success,name,instanceKind,_,_,_,_,_,gameID=pcall(GetInstanceInfo)
    if not success or not safe(instanceKind) or instanceKind~=kind or not S.Number(gameID) or gameID<=0 then return end
    if not safe(name) or type(name)~="string" then name="Dungeon" end
    return gameID,kind,name
end
-- EJ_GetInstanceInfo returns UI map ID seventh and game map ID tenth.
-- Validate both identity and native artwork before opening a journal map.
function S.DungeonFromJournal(journalID)
    if not S.Number(journalID) or journalID<=0 or not EJ_GetInstanceInfo then return end
    local ok,name,_,_,_,_,_,uiMap,_,_,gameID,_,raid=pcall(EJ_GetInstanceInfo,journalID)
    if not ok or not S.Number(gameID) or gameID<=0 or not safe(raid) then return end
    if not safe(name) or type(name)~="string" then name="Dungeon" end
    return gameID,name,raid==true,uiMap
end
function S.FindNativeDungeon(gameID)
    if not S.Number(gameID) or gameID<=0 or not C_EncounterJournal or not C_EncounterJournal.GetInstanceForGameMap then return end
    local ok,j=pcall(C_EncounterJournal.GetInstanceForGameMap,gameID)
    if not ok then return end
    local actual,_,_,uiMap=S.DungeonFromJournal(j)
    if actual==gameID and S.Number(uiMap) and isDungeon(mapInfo(uiMap)) and hasArt(uiMap) then return uiMap end
end
local function nativeBlocked(map)
    return S.Blocked() or (S.NativeMutationBlocked and S.NativeMutationBlocked(map)) or false
end
local clickedReturn,clickedMap
function S.OpenDungeonFromEntrance(gameID,raid,name,wing)
    if S.ViewBlocked() or not S.map or not S.map:IsShown() or not S.Number(gameID) then return false end
    -- A shared journal instance ID cannot identify a requested wing.
    -- Explicit wing selection must never fall through to a generic map.
    if wing~=nil then
        if S.ShowInstanceFloor and S.ShowInstanceFloor(gameID,raid and "raid" or "party",name,wing) then
            S.Apply(); return true
        end
        S.Print((name or "Dungeon")..": the selected wing map is unavailable in this client.")
        return false
    end
    local id=S.FindNativeDungeon(gameID)
    if id and not nativeBlocked(S.map) then
        local previous=S.map:GetMapID()
        local ok=pcall(S.map.SetMapID,S.map,id)
        local shown=S.map:GetMapID()
        if ok and S.Number(shown) and shown==id then
            clickedReturn,clickedMap=previous,id
            S.ResetMapZoom(S.map)
            return true
        end
    end
    if S.ShowInstanceFloor and S.ShowInstanceFloor(gameID,raid and "raid" or "party",name) then
        S.Apply(); return true
    end
    S.Print((name or "Dungeon")..": no supported floor map is available in this client.")
    return false
end
function S.OpenPlayerDungeon(map)
    clickedReturn,clickedMap=nil,nil
    local gameID,kind,name=S.CurrentInstance()
    if not gameID or not C_Map then return false,gameID,kind,name end
    local function use(id)
        if not S.Number(id) or not isDungeon(mapInfo(id)) or not hasArt(id) then return false end
        local current=map:GetMapID()
        if not safe(current) then return false end
        if current~=id then
            if nativeBlocked(map) then return false end -- no native map mutation when protected
            local ok=pcall(map.SetMapID,map,id)
            if not ok then return false end
        end
        local shown=map:GetMapID()
        return S.Number(shown) and shown==id
    end
    if C_Map.GetBestMapForUnit then
        local ok,id=pcall(C_Map.GetBestMapForUnit,"player")
        if ok and use(id) then return true,gameID,kind,name end
    end
    if MapUtil and MapUtil.GetDisplayableMapForPlayer then
        local ok,id=pcall(MapUtil.GetDisplayableMapForPlayer)
        if ok and use(id) then return true,gameID,kind,name end
    end
    local id=S.FindNativeDungeon(gameID)
    if id and use(id) then return true,gameID,kind,name end
    return false,gameID,kind,name
end
function S.InstallDungeonNavigation(map)
    if not map.AddCanvasClickHandler then return end
    map:AddCanvasClickHandler(function(m,button,x,y)
        if button~="RightButton" or (IsShiftKeyDown and IsShiftKeyDown()) or (IsControlKeyDown and IsControlKeyDown()) or (IsAltKeyDown and IsAltKeyDown()) or nativeBlocked(m) then return false end
        local current=m:GetMapID()
        if current==clickedMap and S.Number(clickedReturn) and clickedReturn~=current then
            local back=clickedReturn; clickedReturn,clickedMap=nil,nil
            m:SetMapID(back); return true
        end
        clickedReturn,clickedMap=nil,nil
        local zone=S.DungeonParentZone(current)
        if not zone then return false end -- Let Blizzard handle the native parent if no zone is exposed.
        m:SetMapID(zone); return true
    end,50)
end
function S.ResetMapZoom(map)
    if nativeBlocked(map) then return end
    local c=map:GetCanvasContainer()
    if nativeBlocked(c) then return end
    local lo=S.ZoomBounds(c,false)
    if not lo or not c.InstantPanAndZoom then return end
    c:InstantPanAndZoom(lo,.5,.5,true)
    if c.SetZoomTarget then c:SetZoomTarget(lo) end
    if map.OnCanvasPanChanged then map:OnCanvasPanChanged() end
end
