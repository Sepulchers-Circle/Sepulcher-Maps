local _, S = ...
local function clamp(n,lo,hi) return math.max(lo,math.min(hi,n)) end
local function positive(n) return S.Number(n) and n>0 end

-- Read native zoom limits without extending Blizzard's internal table.
function S.ZoomBounds(canvas)
    local levels=canvas and canvas.zoomLevels
    if type(levels)~="table" or #levels==0 then return end
    local first,last=levels[1],levels[#levels]
    if not first or not last or not positive(first.scale) or not positive(last.scale) or last.scale<first.scale then return end
    return first.scale,last.scale
end
function S.RemoveZoomExtension() end -- compatibility: no native entries are installed

-- The scroll controller's pan values are normalized canvas CENTRES, not
-- top-left scroll offsets. Preserve the pixel beneath the cursor when possible.
function S.CalculateWheelView(scale,lo,hi,cx,cy,x,y,delta,w,h,vw,vh)
    if not (positive(scale) and positive(lo) and positive(hi) and hi>=lo and S.Number(delta)
        and S.Point(x,y) and S.Number(cx) and S.Number(cy)
        and positive(w) and positive(h) and positive(vw) and positive(vh)) then return end
    local nextScale=clamp(scale*1.45^clamp(delta,-8,8),lo,hi)
    local rx,ry=math.min(.5,vw/(2*w*nextScale)),math.min(.5,vh/(2*h*nextScale))
    local factor=scale/nextScale
    local nx,ny=clamp(x+(cx-x)*factor,rx,1-rx),clamp(y+(cy-y)*factor,ry,1-ry)
    if math.abs(nextScale-scale)<.000001 then return end
    return nextScale,nx,ny
end
-- Never replace a Blizzard-owned script, even outside combat.
function S.InstallWheel(map)
    S.customWheel=false
end
