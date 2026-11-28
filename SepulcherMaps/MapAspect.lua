local _,S=...
function S.AspectWindowSize(w,h,minW,minH,maxW,maxH,chromeW,chromeH,aspect)
    local values={w,h,minW,minH,maxW,maxH,chromeW,chromeH,aspect}
    for i=1,9 do if not S.Number(values[i]) then return end end
    if aspect<=0 or chromeW<0 or chromeH<0 then return end
    local lo=math.max(1,minH-chromeH,(minW-chromeW)/aspect)
    local hi=math.min(maxH-chromeH,(maxW-chromeW)/aspect)
    if hi<1 or lo>hi then return end
    local a,b=w-chromeW,h-chromeH
    local height=math.max(lo,math.min(hi,(aspect*a+b)/(aspect*aspect+1)))
    return chromeW+height*aspect,chromeH+height
end
