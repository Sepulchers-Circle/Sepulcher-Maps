local _,S=...
-- Experimental self-only estimate using ordinary readable navigation distances.
-- Never inspect secret values, mutate protected frames, or measure in combat.
-- One bounded round, no persistent coordinate storage, no communication.
local round,pending,fix,nextAt,disabled,failures=nil,nil,nil,0,false,0
local lastResult="no completed measurement"
local SUCCESS_PAUSE,FAILURE_PAUSE=.5,2
local lastInterval
local function safe(v)return not issecretvalue or not issecretvalue(v) end
local function call(fn,...)
    if type(fn)~="function" then return false end
    local ok,a,b=pcall(fn,...)
    if ok and safe(a) and safe(b) then return true,a,b end
    return false
end
local function clock()return GetTime and GetTime() or 0 end
local function locked()
    if S.Blocked() then return true end
    local ok,v=call(UnitAffectingCombat,"player")
    return not ok or v~=false
end
local function enums()
    local e=Enum and Enum.SuperTrackingType
    local pin=Enum and Enum.SuperTrackingMapPinType and Enum.SuperTrackingMapPinType.TaxiNode
    if not e or not S.Number(pin) or not S.Number(e.MapPin) or not S.Number(e.Quest) or not S.Number(e.UserWaypoint) then return end
    return e,pin
end
local function snapshot()
    local st=C_SuperTrack
    local e=enums()
    if not st or not e then return end
    local ok,kind=call(st.GetHighestPrioritySuperTrackingType)
    local good,pt,pid=call(st.GetSuperTrackedMapPin)
    local qok,q=call(st.GetSuperTrackedQuestID)
    local wok,w=call(st.IsSuperTrackingUserWaypoint)
    if not ok or not good or not qok or not wok or type(w)~="boolean" or not (q==nil or S.Number(q)) then return end
    -- Never replace unsupported tracking kinds or ambiguous combinations.
    local hasPin=S.Number(pt) and S.Number(pid) and pid>0
    if (pt~=nil or pid~=nil) and not hasPin and not ((pt==nil or pt==0) and (pid==nil or pid==0)) then return end
    if kind==e.MapPin and hasPin and type(st.SetSuperTrackedMapPin)=="function" then return {kind=kind,pt=pt,pid=pid,q=q,w=w} end
    if kind==e.Quest and S.Number(q) and q>0 and not hasPin and not w and type(st.SetSuperTrackedQuestID)=="function" then return {kind=kind,q=q,w=w} end
    if kind==e.UserWaypoint and w and not hasPin and (not q or q==0) and type(st.SetSuperTrackedUserWaypoint)=="function" then return {kind=kind,w=w,q=q} end
    if kind==nil and not hasPin and not w and (not q or q==0) and type(st.ClearSuperTrackedMapPin)=="function" then return {} end
end
local function owns(id)
    local e,pin=enums()
    if not e or not C_SuperTrack then return false end
    local ok,k=call(C_SuperTrack.GetHighestPrioritySuperTrackingType)
    local good,pt,pid=call(C_SuperTrack.GetSuperTrackedMapPin)
    return ok and good and k==e.MapPin and pt==pin and pid==id
end
local function restore()
    local r=pending
    if not r then return true end
    if locked() then return false end
    pending=nil
    if not owns(r.expected) then return true end -- user or another addon changed tracking
    local st=C_SuperTrack
    local e=enums()
    if not e then disabled=true; return false end
    local saved=r.saved
    local ok
    if saved.kind==e.MapPin then ok=call(st.SetSuperTrackedMapPin,saved.pt,saved.pid)
    else
        ok=call(st.ClearSuperTrackedMapPin)
        if ok and saved.kind==e.Quest then ok=call(st.SetSuperTrackedQuestID,saved.q)
        elseif ok and saved.kind==e.UserWaypoint then ok=call(st.SetSuperTrackedUserWaypoint,true) end
    end
    local actual=snapshot()
    if not ok or not actual or actual.kind~=saved.kind or (saved.kind==e.MapPin and (actual.pt~=saved.pt or actual.pid~=saved.pid)) or (saved.kind==e.Quest and actual.q~=saved.q) or (saved.kind==e.UserWaypoint and actual.w~=true) then
        disabled=true
        return false
    end
    return true
end
local function pause()
    if fix and (not fix.held or fix.untilTime) then
        if clock()-fix.t<=4 then fix.held=true;fix.untilTime=nil else fix=nil end
    end
    if round then pending=round;round=nil end
    restore()
end
function S.StopDungeonEstimate()
    fix=nil;lastInterval=nil
    if round then pending=round;round=nil end
    restore()
end
function S.EstimateFloorPoint(floor,n,w)
    if type(floor)~="table" or not S.Number(n) or not S.Number(w) then return end
    local f,b=floor.worldFrame,floor.estimateBounds
    local x,y
    if type(f)=="table" and #f==6 then
        x,y=f[1]*n+f[2]*w+f[3],f[4]*n+f[5]*w+f[6]
    elseif type(b)=="table" and #b==4 and b[3]>b[1] and b[4]>b[2] then
        x,y=(b[4]-w)/(b[4]-b[2]),(b[3]-n)/(b[3]-b[1])
    end
    if S.Point(x,y) then return x,y end
end
local function center(floor)
    local b,f=floor.estimateBounds,floor.worldFrame
    if type(b)=="table" and #b==4 then return (b[1]+b[3])/2,(b[2]+b[4])/2 end
    if type(f)=="table" and #f==6 then
        local det=f[1]*f[5]-f[2]*f[4]
        if math.abs(det)<1e-12 then return end
        local a,b=.5-f[3],.5-f[6]
        return (a*f[5]-b*f[2])/det,(f[1]*b-f[4]*a)/det
    end
end
local function anchors(floor)
    local n,w=center(floor)
    if not n then return end
    local ok,faction=call(UnitFactionGroup,"player")
    if not ok or (faction~="Alliance" and faction~="Horde") then return end
    local side=faction=="Alliance" and 1 or 2
    local sectors,rest={},{}
    for id,node in pairs(S.EstimateTaxiNodes or {}) do
        if node[2]==side or node[2]==3 then
            local dx,dy=node[3]-n,node[4]-w
            local a=math.floor((math.atan2(dy,dx)+math.pi)/(2*math.pi)*6)%6+1
            local entry={id=id,dist=dx*dx+dy*dy}
            if not sectors[a] or entry.dist<sectors[a].dist then
                if sectors[a] then rest[#rest+1]=sectors[a] end
                sectors[a]=entry
            else rest[#rest+1]=entry end
        end
    end
    local out={}
    for i=1,6 do if sectors[i] then out[#out+1]=sectors[i].id end end
    table.sort(rest,function(a,b)return a.dist<b.dist end)
    for _,e in ipairs(rest) do if #out>=6 then break end;out[#out+1]=e.id end
    if #out>=4 then return out,n,w end
end
local function floorMatches(id,floor,n,w)
    -- Do not guess an overlapping floor. Current public exact identity may
    -- resolve it; otherwise all available floors must have usable geometry
    -- and precisely one may contain the estimate.
    local _,best=call(C_Map and C_Map.GetBestMapForUnit,"player")
    local _,mini=call(C_Minimap and C_Minimap.GetUiMapID)
    if S.Number(floor.positionMap) and (best==floor.positionMap or mini==floor.positionMap) then
        local x,y=S.EstimateFloorPoint(floor,n,w)
        if x then return x,y,floor end
        return
    end
    local selected,seen,count=nil,false,0
    for _,source in ipairs({S.InstanceFloorData or {},S.InstanceMinimapData or {}}) do
        for _,candidate in ipairs(source[id] or {}) do
            if not center(candidate) then return end
            if candidate==floor then seen=true end
            local x=S.EstimateFloorPoint(candidate,n,w)
            if x then count=count+1;selected=candidate end
        end
    end
    if seen and count==1 then
        -- A different floor can be selected only by unique geometry; do not
        -- override an explicit icon-suppression policy on that destination.
        if S.Number(selected.positionMap) then
            local good,hidden=call(C_Map and C_Map.GetMapDisplayInfo,selected.positionMap)
            if not good or (hidden~=nil and hidden~=false) then return end
        end
        local x,y=S.EstimateFloorPoint(selected,n,w)
        return x,y,selected
    end
end
local function wanted(id,floor)
    if disabled or not S.db or S.db.experimentalDungeonEstimate~=true or not S.db.floorMarkers or (S.ViewBlocked and S.ViewBlocked()) or id==3039 or not center(floor) then return false end
    if not S.map or not S.map:IsShown() or not S.InstanceFloorVisible() then return false end
    local actual,kind=S.CurrentInstance()
    if actual~=id or kind~="party" then return false end
    local ok,dead=call(UnitIsDeadOrGhost,"player")
    if not ok or dead~=false then return false end
    -- Respect explicit native icon suppression whenever a real map ID exists.
    if S.Number(floor.positionMap) then
        local good,hidden=call(C_Map and C_Map.GetMapDisplayInfo,floor.positionMap)
        if not good or (hidden~=nil and hidden~=false) then return false end
    end
    return C_SuperTrack and C_Navigation and type(C_Navigation.GetDistance)=="function" and enums()~=nil
end
local function track(r)
    if locked() then return false end
    local _,pin=enums()
    local id=r.anchors[r.i]
    if not pin or not id then return false end
    local ok=call(C_SuperTrack.SetSuperTrackedMapPin,pin,id)
    if not ok or not owns(id) then return false end
    r.expected=id
    r.sampleAt=clock()+.2
    return true
end
local function finish(success)
    local r=round
    round=nil
    if not r then return end
    pending=r
    local restored=restore()
    nextAt=clock()+FAILURE_PAUSE
    if not success or not restored then fix=nil;lastResult="measurement stopped or tracking restoration failed";return end
    local n,w,res=S.SolveDungeonEstimate(r.readings,r.n,r.w)
    local x,y,selected
    if n then x,y,selected=floorMatches(r.id,r.floor,n,w) end
    if x then
        local now=clock()
        lastInterval=fix and not fix.held and fix.id==r.id and fix.floor==selected and now-fix.t or nil
        fix={id=r.id,floor=selected,x=x,y=y,t=now,res=res}
        nextAt=now+SUCCESS_PAUSE
        failures=0;lastResult=("accepted %d readings"):format(#r.readings)
    else
        lastResult=("rejected %d readings (inconsistent or outside/ambiguous floor)"):format(#r.readings)
        failures=failures+1;fix=nil
        if failures>=3 then disabled=true end
    end
end
function S.EstimateDungeonPosition(id,floor)
    if not wanted(id,floor) then S.StopDungeonEstimate();return end
    if fix and fix.id~=id then fix=nil end
    if locked() then
        pause()
        if fix and fix.held and not fix.untilTime then return fix.x,fix.y,fix.res,true end
        return
    end
    if fix and fix.held and not fix.untilTime then
        fix.untilTime=clock()+4
        nextAt=0
    end
    if fix and fix.held and clock()>fix.untilTime then fix=nil end
    if pending and not restore() then return end
    if round and (round.id~=id or round.floor~=floor) then S.StopDungeonEstimate() end
    local now=clock()
    if round then
        local r=round
        if not owns(r.expected) then round=nil;fix=nil;nextAt=now+10;return end
        if now>=r.sampleAt then
            local ok,dist=call(C_Navigation.GetDistance)
            if ok and S.Number(dist) and dist>0 and dist<1000000 then
                local node=S.EstimateTaxiNodes[r.expected]
                r.readings[#r.readings+1]={x=node[3],y=node[4],z=node[5],d=dist}
            end
            r.i=r.i+1
            if not r.anchors[r.i] then finish(true)
            elseif not track(r) then
                -- Failed API or tracking changed; do not retry a refused action.
                disabled=true;finish(false)
            end
        end
    elseif now>=nextAt then
        local saved=snapshot()
        local list,n,w=anchors(floor)
        if not saved or not list then nextAt=now+5;return end
        round={id=id,floor=floor,anchors=list,n=n,w=w,saved=saved,i=1,readings={}}
        if not track(round) then disabled=true;finish(false) end
    end
    if fix and fix.id==id and fix.floor==floor and (fix.held and now<=fix.untilTime or not fix.held and now-fix.t<=4) then return fix.x,fix.y,fix.res,fix.held==true end
end
-- Fresh accepted floor identity only; never persist estimate coordinates.
function S.EstimatedCurrentFloor(id)
    if not fix or fix.id~=id or fix.held or clock()-fix.t>4 or locked() or not wanted(id,fix.floor) then return end
    return fix.floor
end
function S.DungeonEstimateStatus()
    if disabled then return "stopped for session (failed measurement or tracking API)" end
    if pending then return "waiting for safe tracking restoration" end
    if not S.db or not S.db.experimentalDungeonEstimate then return "off (experimental opt-in)" end
    if round and not fix then return "sampling ordinary navigation distances" end
    if fix then return (fix.held and "last known (paused); " or "")..("fix %.1fs old; map %.1f, %.1f; residual %.2f yd"):format(math.max(0,clock()-fix.t),fix.x*100,fix.y*100,fix.res).."; "..lastResult..(lastInterval and ("; interval %.2fs"):format(lastInterval) or "") end
    return "waiting / unavailable; "..lastResult
end
function S.InitDungeonEstimate()
    local frame=CreateFrame("Frame")
    frame:RegisterEvent("PLAYER_REGEN_DISABLED")
    frame:RegisterEvent("PLAYER_REGEN_ENABLED")
    frame:RegisterEvent("PLAYER_LEAVING_WORLD")
    frame:SetScript("OnEvent",function(_,event)
        if event=="PLAYER_REGEN_ENABLED" then
            restore()
            if fix and fix.held then fix.untilTime=clock()+4 end
            nextAt=0
        elseif event=="PLAYER_REGEN_DISABLED" then pause()
        else S.StopDungeonEstimate() end
    end)
end
