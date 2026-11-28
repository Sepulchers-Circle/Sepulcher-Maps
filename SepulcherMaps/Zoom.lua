local _, S = ...
local function clamp(n,lo,hi) return math.max(lo,math.min(hi,n)) end
local function positive(n) return S.Number(n) and n>0 end

-- The native world/continent artwork sometimes has only one zoom level.
-- Add a display-only level on the last native art layer, never a new texture.
local extension
function S.ZoomBounds(canvas, extend)
    local levels=canvas and canvas.zoomLevels
    if type(levels)~="table" or #levels==0 then return end
    if extension and extension.levels~=levels then extension=nil end
    local first,last=levels[1],levels[#levels]
    if not first or not last or not positive(first.scale) or not positive(last.scale) or last.scale<first.scale then return end
    if extend and last.scale<first.scale*3 and S.Number(last.layerIndex) then
        local extra={scale=first.scale*3,layerIndex=last.layerIndex}
        levels[#levels+1]=extra
        extension={levels=levels,entry=extra}
        last=extra
    end
    return first.scale,last.scale
end
function S.RemoveZoomExtension(canvas)
    if not extension then return end
    local e=extension; extension=nil
    local levels=canvas.zoomLevels
    if levels~=e.levels or levels[#levels]~=e.entry then return end
    levels[#levels]=nil
    local lo,hi=S.ZoomBounds(canvas,false)
    local scale=canvas:GetCanvasScale()
    if lo and positive(scale) and scale>hi then
        canvas:InstantPanAndZoom(hi,.5,.5,true)
        canvas:SetZoomTarget(hi)
    end
end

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
function S.InstallWheel(map)
    local canvas=map:GetCanvasContainer()
    if not canvas or not canvas.GetScript or not canvas.InstantPanAndZoom or not canvas.SetZoomTarget
        or not canvas.GetNormalizedHorizontalScroll or not canvas.GetNormalizedVerticalScroll then return end
    local original=canvas:GetScript("OnMouseWheel")
    if not original then return end
    canvas:SetScript("OnMouseWheel",function(self,delta,...)
        if not S.db.smoothZoom or S.Blocked() then return original(self,delta,...) end
        local x,y=S.Cursor(map)
        if not x then return end -- Ignore wheels outside actual map artwork.
        local lo,hi=S.ZoomBounds(self,true)
        if not lo then return original(self,delta,...) end
        local child=self.Child
        if not child then return original(self,delta,...) end
        local w,h=child:GetSize(); local vw,vh=self:GetSize()
        local scale=self:GetCanvasScale()
        local nextScale,nx,ny=S.CalculateWheelView(scale,lo,hi,self:GetNormalizedHorizontalScroll(),self:GetNormalizedVerticalScroll(),x,y,delta,w,h,vw,vh)
        if not nextScale then return end -- Never pan when already at the zoom limit.
        self:InstantPanAndZoom(nextScale,nx,ny,true)
        self:SetZoomTarget(nextScale) -- Keep native refreshes from reusing a stale target.
        if map.OnCanvasPanChanged then map:OnCanvasPanChanged() end
    end)
    S.customWheel=true
end
