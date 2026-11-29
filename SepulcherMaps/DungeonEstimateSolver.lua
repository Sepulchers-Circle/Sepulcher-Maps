local _, S = ...
-- Adapted from MIT ForeverDungeonRoutes Locator.lua, pinned fdc80043ead0784703a5d0636f509dbde5e0139c.
-- Pure numerical solver, no game API or tracking mutations.
local MIN_READINGS=4
local Locator={}
-- Solve a 3 x 3 system A p = b (Gauss with pivoting); nil when it has no single answer.
local function solve3(A, b)
	local m = { { A[1][1], A[1][2], A[1][3], b[1] }, { A[2][1], A[2][2], A[2][3], b[2] }, { A[3][1], A[3][2], A[3][3], b[3] } }
	for col = 1, 3 do
		local pivot = col
		for r = col + 1, 3 do
			if math.abs(m[r][col]) > math.abs(m[pivot][col]) then pivot = r end
		end
		if math.abs(m[pivot][col]) < 1e-12 then return nil end
		m[col], m[pivot] = m[pivot], m[col]
		for r = col + 1, 3 do
			local f = m[r][col] / m[col][col]
			for c = col, 4 do m[r][c] = m[r][c] - f * m[col][c] end
		end
	end
	local p = {}
	for r = 3, 1, -1 do
		local s = m[r][4]
		for c = r + 1, 3 do s = s - m[r][c] * p[c] end
		p[r] = s / m[r][r]
	end
	return p
end

-- Gauss-Newton from one start: x, y, z and the root mean square misfit in yards, or nil.
local function newton(readings, x, y, z)
	for _ = 1, 25 do
		local JtJ = { { 1e-6, 0, 0 }, { 0, 1e-6, 0 }, { 0, 0, 1e-6 } }
		local Jtr = { 0, 0, 0 }
		for _, r in ipairs(readings) do
			local dx, dy, dz = x - r.x, y - r.y, z - r.z
			local range = math.sqrt(dx * dx + dy * dy + dz * dz)
			if range < 1e-6 then return nil end
			local j = { dx / range, dy / range, dz / range }
			local misfit = range - r.d
			for a = 1, 3 do
				Jtr[a] = Jtr[a] + j[a] * misfit
				for b = 1, 3 do JtJ[a][b] = JtJ[a][b] + j[a] * j[b] end
			end
		end
		local step = solve3(JtJ, Jtr)
		if not step then return nil end
		x, y, z = x - step[1], y - step[2], z - step[3]
		if x ~= x or y ~= y or z ~= z then return nil end -- not a number: the start led nowhere
		if math.abs(step[1]) + math.abs(step[2]) + math.abs(step[3]) < 1e-4 then break end
	end
	local sum = 0
	for _, r in ipairs(readings) do
		local range = math.sqrt((x - r.x) ^ 2 + (y - r.y) ^ 2 + (z - r.z) ^ 2)
		sum = sum + (range - r.d) ^ 2
	end
	return x, y, z, math.sqrt(sum / #readings)
end

-- x and y from the differences of the equations (straight lines, least squares), the height taken as the flight
-- masters' mean height: a start close to the answer.
local function linearStart(readings, meanZ)
	local a1 = readings[1]
	local q1 = a1.x * a1.x + a1.y * a1.y + (a1.z - meanZ) ^ 2
	local s11, s12, s22, v1, v2 = 0, 0, 0, 0, 0
	for i = 2, #readings do
		local r = readings[i]
		local ax, ay = r.x - a1.x, r.y - a1.y
		local rhs = (a1.d * a1.d - r.d * r.d + r.x * r.x + r.y * r.y + (r.z - meanZ) ^ 2 - q1) / 2
		s11, s12, s22 = s11 + ax * ax, s12 + ax * ay, s22 + ay * ay
		v1, v2 = v1 + ax * rhs, v2 + ay * rhs
	end
	local det = s11 * s22 - s12 * s12
	if math.abs(det) < 1e-9 then return nil end
	return (v1 * s22 - s12 * v2) / det, (s11 * v2 - v1 * s12) / det
end

-- The place whose straight distances to the flight masters fit the measured ones best (least squares). The flight
-- masters stand at much the same height, so a place below them fits nearly as well as its mirror image above them:
-- Gauss-Newton runs from four heights (HEIGHT_STARTS around their mean) and the best fit wins. Checked in a copy of
-- this calculation (28.11.2026) at 2,130 random places on the 71 floors with a world rectangle, both factions: always
-- the right place (from one start only, 12 to 23 % were wrong); with the distances rounded to whole yards (1,420
-- places) within 1.6 yards. Returns x, y, z and the misfit in yards.
local HEIGHT_STARTS = { -900, -300, 300, 900 }
function Locator.Solve(readings, startX, startY)
	if #readings < MIN_READINGS then return nil end
	local meanZ = 0
	for _, r in ipairs(readings) do meanZ = meanZ + r.z end
	meanZ = meanZ / #readings
	local sx, sy = linearStart(readings, meanZ)
	if not sx or sx ~= sx or sy ~= sy then sx, sy = startX or 0, startY or 0 end
	local best
	for _, dz in ipairs(HEIGHT_STARTS) do
		local x, y, z, misfit = newton(readings, sx, sy, meanZ + dz)
		if x and (not best or misfit < best[4]) then best = { x, y, z, misfit } end
	end
	if not best then return nil end
	return best[1], best[2], best[3], best[4]
end


function S.SolveDungeonEstimate(readings,mx,my)
    if type(readings)~="table" or #readings<4 or #readings>6 then return end
    for _,r in ipairs(readings) do
        if type(r)~="table" or not S.Number(r.x) or not S.Number(r.y) or not S.Number(r.z) or not S.Number(r.d) or r.d<=0 or r.d>1000000 then return end
    end
    local x,y,z,residual=Locator.Solve(readings,mx,my)
    if S.Number(x) and S.Number(y) and S.Number(z) and S.Number(residual) and residual<=4 then return x,y,residual end
end
