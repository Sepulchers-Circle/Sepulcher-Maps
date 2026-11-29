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
local function currentMap()
    if not C_Map then return end
    local best=call(C_Map.GetBestMapForUnit,"player")
    local mini=C_Minimap and call(C_Minimap.GetUiMapID)
    if S.Number(best) and best>0 then return best end
    if S.Number(mini) and mini>0 then return mini end
end
local function isDungeonMap(id)
    local info=C_Map and call(C_Map.GetMapInfo,id)
    local ty=type(info)=="table" and info.mapType
    return S.Number(ty) and (ty==((Enum and Enum.UIMapType and Enum.UIMapType.Dungeon) or 4) or ty==((Enum and Enum.UIMapType and Enum.UIMapType.Micro) or 5))
end
-- For the new references, static map corners are the ONLY world positions
-- supplied to the API. Never transform a live unit position through it.
-- Refuse a different world ID, non-affine map, or ambiguous stacked floors.
function S.CalibrateWorldFrame(gameID,mapID,floor)
    local f=floor and floor.worldFrame
    if type(f)~="table" or #f~=6 or not C_Map or not CreateVector2D or not C_Map.GetWorldPosFromMapPos then return end
    for i=1,6 do if not S.Number(f[i]) then return end end
    local function sample(x,y)
        local ok,id,v=pcall(C_Map.GetWorldPosFromMapPos,mapID,CreateVector2D(x,y))
        if not ok or not S.Number(id) or id~=gameID or not safe(v) or not v then return end
        local good,n,w=pcall(function()return v:GetXY()end)
        if not good or not S.Number(n) or not S.Number(w) then return end
        local u,z=f[1]*n+f[2]*w+f[3],f[4]*n+f[5]*w+f[6]
        if S.Number(u) and S.Number(z) then return u,z end
    end
    local x0,y0=sample(0,0); local x1,y1=sample(1,0); local x2,y2=sample(0,1)
    local x3,y3=sample(1,1); local xm,ym=sample(.5,.5)
    if not (x0 and x1 and x2 and x3 and xm) then return end
    local a,b,c,d=x1-x0,x2-x0,y1-y0,y2-y0
    local det=a*d-b*c
    if math.abs(det)<.000001 or math.abs(x3-x0-a-b)>.0001 or math.abs(y3-y0-c-d)>.0001 or math.abs(xm-x0-(a+b)/2)>.0001 or math.abs(ym-y0-(c+d)/2)>.0001 then return end
    -- Floor must overlap the client map; reject unrelated coordinate frames.
    if math.max(x0,x1,x2,x3)<0 or math.min(x0,x1,x2,x3)>1 or math.max(y0,y1,y2,y3)<0 or math.min(y0,y1,y2,y3)>1 then return end
    -- Native display supports only unrotated, positive axis-aligned crops.
    if a>0 and d>0 and math.abs(b)<.0001 and math.abs(c)<.0001 then
        local l,t,r,z=-x0/a,-y0/d,(1-x0)/a,(1-y0)/d
        if S.Point(l,t) and S.Point(r,z) then return {l,t,r,z} end
    end
    -- For rotated art, only ordinary readable normalized map positions can
    -- be projected. The native display frame cannot represent this affine.
    return {affine={a,b,x0,c,d,y0}}
end
function S.ResolveFloorPositionMap(gameID,floor)
    if S.ViewBlocked() or not S.Number(gameID) or type(floor)~="table" then return end
    local actual,kind=S.CurrentInstance()
    if actual~=gameID or kind~="party" then return end
    if gameID==3039 and floor.positionMap==2548 and floor.northBounds then return 2548 end
    if not C_Map then return end
    if floor.tiles then
        local floors=S.InstanceMinimapData and S.InstanceMinimapData[gameID]
        local id=currentMap()
        -- A source synthetic floor ID is not a client UI map. Single-floor
        -- identity is safe only in the exact current instance coordinate space.
        if floors and #floors==1 and floors[1]==floor and S.Number(id) and isDungeonMap(id) then
            local cal=S.CalibrateWorldFrame(gameID,id,floor)
            if cal then return id,cal,1 end
        end
        return
    end
    if #floor~=12 then return end
    -- The bundled positionMap is assigned only after a full source tile match.
    -- A single-floor instance identifies its own reference even if the client
    -- withholds both player map IDs. This does not establish player coordinates.
    local live=currentMap()
    local bundled=S.InstanceFloorData and S.InstanceFloorData[gameID]
    local verified=false
    if S.Number(floor.positionMap) and floor.positionMap>0 and floor.positionMap<1000000 then
        for _,entry in ipairs(bundled or {}) do
            if entry==floor then verified=true; break end
        end
    end
    local single=verified and #bundled==1
    local candidates,seen={},{} 
    local function add(id,rank)
        if S.Number(id) and id>0 and not seen[id] then candidates[#candidates+1]={id,rank}; seen[id]=true end
    end
    add(call(C_Map.GetBestMapForUnit,"player"),1)
    add(C_Minimap and call(C_Minimap.GetUiMapID),2)
    add(S.FindNativeDungeon and S.FindNativeDungeon(gameID),3)
    if verified then add(floor.positionMap,4) end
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
        -- Allow only the explicitly verified bundled map ID. Missing public
        -- metadata is not conflicting metadata. Never use a guessed map ID,
        -- a different live map, or an ambiguous multi-floor instance here.
        if verified and id==floor.positionMap and (live==id or not live and single) and
            (info==nil or type(info)=="table" and (mapType==nil or mapType==dungeon or mapType==micro)) then
            local layers=call(C_Map.GetMapArtLayers,id)
            local tex=call(C_Map.GetMapArtLayerTextures,id,1)
            if (layers==nil or type(layers)=="table" and #layers==0) and (tex==nil or type(tex)=="table" and #tex==0) then
                -- No readable current map: ask only Blizzard's display-only
                -- renderer, subject to its normal icon policy. Do not query
                -- or reconstruct a live location from this fallback.
                return id,{0,0,1,1},rank,not live
            end
        end
    end
end
-- Only an exact, unique current public map match may change a viewed floor.
-- Journal candidates and synthetic IDs are not evidence of player floor.
function S.IdentifyPositionFloor(gameID,floors)
    if S.ViewBlocked() or not C_Map or type(floors)~="table" then return end
    local actual,kind=S.CurrentInstance()
    if actual~=gameID or kind~="party" then return end
    local best=call(C_Map.GetBestMapForUnit,"player")
    local mini=C_Minimap and call(C_Minimap.GetUiMapID)
    local found
    for i,floor in ipairs(floors) do
        local id,_,rank=S.ResolveFloorPositionMap(gameID,floor)
        if S.Number(id) and id>0 and id<1000000 and (id==best or id==mini) and rank and rank<=2 then
            if found and found~=i then return end
            found=i
        end
        -- A contradictory exact bundled public identity is not a tie-breaker.
        if S.Number(floor.positionMap) and floor.positionMap>0 and floor.positionMap<1000000 and (floor.positionMap==best or floor.positionMap==mini) then
            if found and found~=i then return end
            if id==floor.positionMap then found=i else return end
        end
    end
    return found
end
function S.SelectPositionFloor(gameID,floors)
    return S.IdentifyPositionFloor(gameID,floors) or 1
end
function S.PositionMapIsCurrent(gameID,mapID)
    if not C_Map then return false end
    local best=call(C_Map.GetBestMapForUnit,"player")
    if not S.Number(best) then best=C_Minimap and call(C_Minimap.GetUiMapID) end
    if not S.Number(best) or best==mapID then return true end
    for _,floor in ipairs(S.InstanceFloorData and S.InstanceFloorData[gameID] or {}) do
        if floor.positionMap==best or candidateByFirstTile[floor[1]]==best then return false end
    end
    -- A different known dungeon/micro map cannot establish this floor.
    if isDungeonMap(best) then return false end
    return true
end
