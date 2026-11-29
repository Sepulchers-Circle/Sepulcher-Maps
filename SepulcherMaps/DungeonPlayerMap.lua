local _, S = ...
local function safe(v) return not issecretvalue or not issecretvalue(v) end
local function call(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and safe(v) then return v end
end
-- Exact full-tile matches from MIT ForeverDungeonRoutes/Data/Floors.lua,
-- blob 316a2dc1e82d6899389be75a0c56d9ee1971ffb8; see accompanying license.
local candidateByFirstTile={
    [448226]=310,[448238]=311,[448250]=312,[448262]=313,[448274]=314,[448286]=315,[448298]=316,
    [455959]=225,[449591]=291,[449603]=292,[448106]=301,[447578]=221,[447590]=222,[447602]=223,
    [448430]=230,[448442]=231,[449580]=226,[449628]=227,[449640]=228,[449652]=229,[448094]=300,
    [449760]=302,[449772]=303,[449784]=304,[449796]=305,[449820]=219,[447662]=250,[447674]=251,
    [447686]=252,[447698]=253,[447710]=1002295,[447722]=1002296,[447734]=1002297,[447638]=242,
    [447650]=243,[448322]=317,[448334]=318,[449676]=280,[449688]=281,[449736]=213,[449508]=235,
    [449520]=236,[449532]=237,[449544]=238,[449556]=239,[449568]=240,
}
function S.ResolveFloorPositionMap(gameID,floor)
    if S.ViewBlocked() or not S.Number(gameID) or type(floor)~="table" then return end
    local actual,kind=S.CurrentInstance()
    if actual~=gameID or kind~="party" then return end
    if gameID==3039 and floor.positionMap==2548 and floor.northBounds then return 2548 end
    if floor.tiles or #floor~=12 or not C_Map then return end
    local candidates,seen={},{}
    local function add(id,rank)
        if S.Number(id) and id>0 and not seen[id] then candidates[#candidates+1]={id,rank}; seen[id]=true end
    end
    add(call(C_Map.GetBestMapForUnit,"player"),1)
    add(C_Minimap and call(C_Minimap.GetUiMapID),2)
    add(S.FindNativeDungeon and S.FindNativeDungeon(gameID),3)
    if S.Number(floor[1]) then add(candidateByFirstTile[floor[1]],4) end
    for _,candidate in ipairs(candidates) do
        local id,rank=candidate[1],candidate[2]
        local info=call(C_Map.GetMapInfo,id)
        local mapType=type(info)=="table" and info.mapType
        local dungeon=(Enum and Enum.UIMapType and Enum.UIMapType.Dungeon) or 4
        local micro=(Enum and Enum.UIMapType and Enum.UIMapType.Micro) or 5
        if S.Number(mapType) and (mapType==dungeon or mapType==micro) then
            local layers=call(C_Map.GetMapArtLayers,id)
            if type(layers)=="table" and #layers==1 and safe(layers[1]) then
                local layer=layers[1]
                local tex=call(C_Map.GetMapArtLayerTextures,id,1)
                if type(layer)=="table" and S.Number(layer.layerWidth) and S.Number(layer.layerHeight) and S.Number(layer.tileWidth) and S.Number(layer.tileHeight) and layer.layerWidth==1002 and layer.layerHeight==668 and layer.tileWidth==256 and layer.tileHeight==256 and type(tex)=="table" and #tex==12 then
                    local match=true
                    for i=1,12 do
                        if not S.Number(tex[i]) or tex[i]~=floor[i] then match=false; break end
                    end
                    if match then return id,{0,0,1,1},rank end
                end
            end
        end
    end
end
function S.SelectPositionFloor(gameID,floors)
    local index,best=1,math.huge
    for i,floor in ipairs(floors) do
        local id,_,rank=S.ResolveFloorPositionMap(gameID,floor)
        if id and (rank or 1)<best then index,best=i,rank or 1 end
    end
    return index
end
function S.PositionMapIsCurrent(gameID,mapID)
    if not C_Map then return false end
    local best=call(C_Map.GetBestMapForUnit,"player")
    if not S.Number(best) then best=C_Minimap and call(C_Minimap.GetUiMapID) end
    if not S.Number(best) or best==mapID then return true end
    for _,floor in ipairs(S.InstanceFloorData and S.InstanceFloorData[gameID] or {}) do
        if candidateByFirstTile[floor[1]]==best then return false end
    end
    return true
end
