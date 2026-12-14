-- Rival ladder: names, colours and timing skill. Strength and coins live in
-- game/progress.lua. Pure Lua (no Defold API), so
-- tools/sim.lua and the unit tests can run it in plain LuaJIT.
--
-- Rival n (1-based) is defined by how close to the contact instant they tap
-- (bias + spread, in seconds); later rivals and later leagues time better.
-- After the 8th rival the ladder loops as the next league.
local M = {}

M.COUNT = 8

M.COLORS = {
	{ 0.96, 0.30, 0.32 }, -- coral
	{ 0.98, 0.62, 0.18 }, -- orange
	{ 0.45, 0.82, 0.32 }, -- lime
	{ 0.72, 0.42, 0.95 }, -- violet
	{ 0.98, 0.84, 0.22 }, -- yellow
	{ 0.20, 0.80, 0.78 }, -- teal
	{ 0.95, 0.40, 0.70 }, -- pink
	{ 0.22, 0.22, 0.26 }, -- black belt
}

function M.slot(n)
	return (n - 1) % M.COUNT + 1
end

function M.league(n)
	return math.floor((n - 1) / M.COUNT) + 1
end

function M.rival(n)
	local i = M.slot(n)
	local loop = M.league(n) - 1
	local k = i - 1
	return {
		n = n,
		slot = i,
		league = loop + 1,
		bias = math.max(0, 0.16 - 0.022 * k - 0.02 * loop),
		spread = math.max(0.06, 0.30 - 0.028 * k - 0.02 * loop),
		color = M.COLORS[i],
	}
end

-- Offset of the rival's tap from the contact instant, u in [0, 1).
function M.rival_tap(r, u)
	return r.bias + (u - 0.5) * r.spread
end

return M
