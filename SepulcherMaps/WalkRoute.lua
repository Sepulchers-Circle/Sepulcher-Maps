local _,S=...
-- Optional documented ShortestPathForever API; no copied code/data or auto-movement.
local owner="SepulcherMaps"
local current, cancel, generation, requestedX,requestedY, pending= nil,nil,0,nil,nil,false
local route,provider,status
local function safe(v) return not issecretvalue or not issecretvalue(v) end
local function api()
    local a=ShortestPathForever and ShortestPathForever.API
    if type(a)=="table" and a.version==2 and S.Number(a.minor) and a.minor>=7 and type(a.WalkPath)=="function" then return a end
end
function S.ResetWalkRoute()
    if S.ResetGroundRoute then S.ResetGroundRoute() end
    generation=generation+1
    if cancel then pcall(cancel) end
    current,cancel,requestedX,requestedY,route,provider,status=nil,nil,nil,nil,nil,nil,nil
    pending=false
end
local function validate(path,map)
    if not safe(path) or type(path)~="table" or not safe(path.waypoints) or type(path.waypoints)~="table" or #path.waypoints<2 or #path.waypoints>256 then return end
    local points={}
    for _,p in ipairs(path.waypoints) do
        if not safe(p) or type(p)~="table" or not S.Number(p.map) or p.map~=map or not S.Point(p.x,p.y) then return end
        points[#points+1]={p.x,p.y}
    end
    return points
end
function S.TrimWalkRoute(points,x,y,w,h)
    if type(points)~="table" or #points<2 or not S.Point(x,y) or not S.Number(w) or not S.Number(h) or w<=0 or h<=0 then return end
    local best,bestT,bestD
    for i=1,#points-1 do
        local a,b=points[i],points[i+1]
        local dx,dy=(b[1]-a[1])*w,(b[2]-a[2])*h
        local len=dx*dx+dy*dy
        if len>0 then
            local t=math.max(0,math.min(1,((x-a[1])*w*dx+(y-a[2])*h*dy)/len))
            local d=((x-a[1])*w-t*dx)^2+((y-a[2])*h-t*dy)^2
            if not bestD or d<bestD then best,bestT,bestD=i,t,d end
        end
    end
    if not best or bestD>64 then return end
    local a,b=points[best],points[best+1]
    local out={{a[1]+bestT*(b[1]-a[1]),a[2]+bestT*(b[2]-a[2])}}
    for i=best+1,#points do out[#out+1]=points[i] end
    return out
end
function S.GetWalkRoute(p,x,y,w,h)
    if not S.Point(x,y) or not S.Point(p.x,p.y) or not S.Number(w) or not S.Number(h) or w<=0 or h<=0 then S.ResetWalkRoute();return nil,"Walking coordinates unavailable" end
    local points,groundStatus
    if S.GetGroundRoute then points,groundStatus=S.GetGroundRoute(p,x,y,w,h) end
    if points then
        if current then S.ResetWalkRoute() end
        return points,groundStatus
    end
    local a=api()
    if not a or not S.Number(w) or not S.Number(h) or w<=0 or h<=0 then if current then S.ResetWalkRoute() end; return nil,groundStatus or "No walking data for this map" end
    if current~=p or provider~=a then S.ResetWalkRoute(); current,provider=p,a end
    if not pending and (not requestedX or ((x-requestedX)*w)^2+((y-requestedY)*h)^2>=25) then
        requestedX,requestedY=x,y
        generation=generation+1; local token=generation
        pending=true; status="calculating walking route"
        local ok,fn=pcall(a.WalkPath,owner,{map=p.mapID,x=x,y=y},{map=p.mapID,x=p.x,y=p.y},function(result)
            if generation~=token or current~=p then return end
            pending=false; cancel=nil
            route=validate(result,p.mapID)
            status=route and "walking route" or "No walking route available"
        end)
        if ok and type(fn)=="function" then if pending then cancel=fn end
        else pending=false; route=nil; status="No walking route available" end
    end
    local points=route and S.TrimWalkRoute(route,x,y,w,h)
    if points then return points,"walking route" end
    return nil,pending and "calculating walking route" or "No walking route available"
end
