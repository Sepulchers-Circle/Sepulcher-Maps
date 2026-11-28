local _,S=...
-- Original, bounded ground-route graph. Edges are manually verified walkable
-- straight segments on one exact map. Intersections do not imply connectivity.
-- No terrain extraction, character control, live position recording or network.
local MAX_EDGES,MAX_MAPS,MAX_NODES=480,64,240
local SNAP_YARDS=4
local function dist(x,y,u,v,w,h)
    return math.sqrt(((x-u)*w)^2+((y-v)*h)^2)
end
local function key(x,y) return ("%.6f:%.6f"):format(x,y) end
local function safe(v) return not issecretvalue or not issecretvalue(v) end
local function rowsFor(id)
    local data=S.db and S.db.groundLinks
    return type(data)=="table" and data[id]
end
local function build(rows,w,h)
    if type(rows)~="table" or #rows==0 or #rows>MAX_EDGES then return end
    local nodes,byKey,edges={},{},{}
    local function node(x,y)
        local k=key(x,y)
        if byKey[k] then return byKey[k] end
        if #nodes>=MAX_NODES then return end
        local n=#nodes+1; nodes[n]={x=x,y=y,adj={}};byKey[k]=n;return n
    end
    local seen={}
    for _,e in ipairs(rows) do
        if not safe(e) or type(e)~="table" or not S.Point(e[1],e[2]) or not S.Point(e[3],e[4]) then return end
        local a,b=node(e[1],e[2]),node(e[3],e[4]);if not a or not b or a==b then return end
        local k=math.min(a,b)..":"..math.max(a,b)
        if not seen[k] then
            local u,v=nodes[a],nodes[b];local length=dist(u.x,u.y,v.x,v.y,w,h)
            if length<=0 then return end
            edges[#edges+1]={a=a,b=b,length=length}
            u.adj[#u.adj+1]={b,length};v.adj[#v.adj+1]={a,length};seen[k]=true
        end
    end
    return nodes,edges
end
-- Snap only to verified edges; never draw an off-network connector. Ties at
-- unrelated crossings (e.g. a bridge over a road) are deliberately refused.
local function snap(nodes,edges,x,y,w,h)
    local best,ambiguous
    for i,e in ipairs(edges) do
        local a,b=nodes[e.a],nodes[e.b]
        local dx,dy=(b.x-a.x)*w,(b.y-a.y)*h
        local t=math.max(0,math.min(1,((x-a.x)*w*dx+(y-a.y)*h*dy)/(e.length^2)))
        local u,v=a.x+(b.x-a.x)*t,a.y+(b.y-a.y)*t
        local d=dist(x,y,u,v,w,h)
        local n=t<=1e-8 and e.a or t>=1-1e-8 and e.b or nil
        if d<=SNAP_YARDS then
            if not best or d<best.d-1e-6 then
                best={edge=i,t=t,x=u,y=v,d=d,node=n};ambiguous=false
            elseif math.abs(d-best.d)<=1e-6 and not (n and n==best.node) then ambiguous=true end
        end
    end
    if not ambiguous then return best end
end
-- Dijkstra over bounded explicit links, with virtual start/end edge splits.
-- No arbitrary shortcuts between nearby vertices, and no geometry smoothing.
function S.FindGroundRoute(rows,x,y,tx,ty,w,h)
    if not S.Point(x,y) or not S.Point(tx,ty) or not S.Number(w) or not S.Number(h) or w<=0 or h<=0 then return end
    local nodes,edges=build(rows,w,h);if not nodes then return end
    local from,to=snap(nodes,edges,x,y,w,h),snap(nodes,edges,tx,ty,w,h)
    if not from or not to then return end
    local start,goal=#nodes+1,#nodes+2
    nodes[start]={x=from.x,y=from.y,adj={}};nodes[goal]={x=to.x,y=to.y,adj={}}
    local function connect(a,b,d)
        nodes[a].adj[#nodes[a].adj+1]={b,d};nodes[b].adj[#nodes[b].adj+1]={a,d}
    end
    local function attach(id,p)
        local e=edges[p.edge]
        connect(id,e.a,p.t*e.length);connect(id,e.b,(1-p.t)*e.length)
    end
    attach(start,from);attach(goal,to)
    if from.edge==to.edge then connect(start,goal,math.abs(from.t-to.t)*edges[from.edge].length) end
    local costs,prev,done={[start]=0},{},{}
    for _=1,#nodes do
        local u,best
        for i=1,#nodes do if not done[i] and costs[i] and (not best or costs[i]<best) then u,best=i,costs[i] end end
        if not u then return end
        if u==goal then break end
        done[u]=true
        for _,e in ipairs(nodes[u].adj) do
            local v,c=e[1],best+e[2]
            if not done[v] and (not costs[v] or c<costs[v]) then costs[v],prev[v]=c,u end
        end
    end
    if not costs[goal] then return end
    local reverse,idx={},goal
    while idx do
        local n=nodes[idx];reverse[#reverse+1]={n.x,n.y};if idx==start then break end;idx=prev[idx]
    end
    if idx~=start then return end
    local points={}
    for i=#reverse,1,-1 do
        local p=reverse[i];local last=points[#points]
        if not last or last[1]~=p[1] or last[2]~=p[2] then points[#points+1]=p end
    end
    if #points<2 then return end
    return points,costs[goal],from.d,to.d
end
local cache
function S.ResetGroundRoute() cache=nil end
function S.GetGroundRoute(p,x,y,w,h)
    local rows=rowsFor(p.mapID)
    if type(rows)~="table" or #rows==0 then return end
    if cache and cache.p==p and cache.rows==rows and cache.x==x and cache.y==y and cache.w==w and cache.h==h then return cache.points,cache.status end
    local points,yards,from,to=S.FindGroundRoute(rows,x,y,p.x,p.y,w,h)
    local status=points and ("Mapped walking route · approx. %d yd%s"):format(math.floor(yards+.5),(from>.05 or to>.05) and " · endpoints snapped" or "") or "No connected verified walking route"
    cache={p=p,rows=rows,x=x,y=y,w=w,h=h,points=points,status=status}
    return points,status
end
-- Explicit authoring only: user enters previously walked and checked segments
-- as map percentages. Nothing reads/records the player's position here.
function S.AddGroundLink(id,x,y,u,v)
    if not S.Number(id) or id<=0 or not S.Point(x,y) or not S.Point(u,v) or key(x,y)==key(u,v) or not S.db then return false,"Invalid link" end
    local data=S.db.groundLinks
    if type(data)~="table" then data={};S.db.groundLinks=data end
    local old=data[id];if type(old)~="table" then old={} end
    if #old>=MAX_EDGES then return false,"Map link limit reached" end
    if not data[id] then local n=0;for _ in pairs(data) do n=n+1 end;if n>=MAX_MAPS then return false,"Map limit reached" end end
    local rows={}
    local a,b=key(x,y),key(u,v)
    for _,e in ipairs(old) do
        if type(e)~="table" or not S.Point(e[1],e[2]) or not S.Point(e[3],e[4]) then return false,"Invalid stored links; clear this map first" end
        local c,d=key(e[1],e[2]),key(e[3],e[4])
        if (a==c and b==d) or (a==d and b==c) then return false,"Link already exists" end
        rows[#rows+1]=e
    end
    rows[#rows+1]={x,y,u,v}
    if not build(rows,1,1) then return false,"Invalid graph or node limit reached" end
    data[id]=rows;S.ResetGroundRoute();return true,"Verified link added"
end
function S.GroundNavCommand(msg)
    if not S.db or not S.map or not S.map:IsShown() or S.Blocked() or (S.InstanceFloorVisible and S.InstanceFloorVisible()) then S.Print("Open a supported outdoor map outside combat/Edit Mode.");return end
    local id=S.map:GetMapID()
    if not S.Number(id) or id<=0 then S.Print("Map identity unavailable.");return end
    local ok,info=false,nil
    if C_Map and C_Map.GetMapInfo then ok,info=pcall(C_Map.GetMapInfo,id) end
    if not ok or not safe(info) or type(info)~="table" or not S.Number(info.mapType) or info.mapType~=3 then S.Print("Link authoring requires a zone or city map.");return end
    if msg=="nav" then
        local rows=rowsFor(id);S.Print(("Ground navigation: %d verified links on this map. /sm nav link x1 y1 x2 y2 (percentages); /sm nav clear confirm."):format(type(rows)=="table" and #rows or 0));return
    end
    if msg=="nav clear confirm" then
        if type(S.db.groundLinks)=="table" then S.db.groundLinks[id]=nil end
        S.ResetGroundRoute();if S.RefreshWaypoint then S.RefreshWaypoint() end;S.Print("Ground links cleared for this map.");return
    end
    local a,b,c,d=msg:match("^nav link%s+([%d.]+)%s+([%d.]+)%s+([%d.]+)%s+([%d.]+)$")
    a,b,c,d=tonumber(a),tonumber(b),tonumber(c),tonumber(d)
    if not a or not b or not c or not d then S.Print("Use /sm nav link x1 y1 x2 y2 for a manually verified straight walking segment (0–100).");return end
    local added,reason=S.AddGroundLink(id,a/100,b/100,c/100,d/100)
    S.Print(reason);if added and S.RefreshWaypoint then S.RefreshWaypoint() end
end
