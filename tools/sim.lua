-- Balance check for the rival ladder: match win rate for a player profile
-- against each rival at a given strength ratio (yours / theirs), using the
-- real clash rules (game/clash.lua, game/progress.lua). Pure LuaJIT, no engine.
-- Pacing of the whole progression: tools/sim_econ.lua.
--   ..\_tools\luajit\luajit-64.exe tools\sim.lua
package.path = "./?.lua;" .. package.path
local L = require "game.league"
local P = require "game.progress"
local K = require "game.clash"
local Rng = require "game.rng"

local rng = Rng.new(12345)
local function gauss(sd)
	local u1, u2 = math.max(1e-9, rng:next()), rng:next()
	return math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2) * sd
end

local stats = { draw = 0, photo = 0, super = 0, n = 0 }
local function clash(r, ratio, sd)
	local d = K.decide(gauss(sd), L.rival_tap(r, rng:next()), P.clash_power(ratio * 1000, 1000), 1)
	stats.n = stats.n + 1
	if d.winner == 0 then stats.draw = stats.draw + 1 end
	if d.photo then stats.photo = stats.photo + 1 end
	if d.super then stats.super = stats.super + 1 end
	return d.winner
end

local function match(r, ratio, sd)
	local a, b = 0, 0
	while a < 2 and b < 2 do
		local w = clash(r, ratio, sd)
		if w == 1 then a = a + 1 elseif w == 2 then b = b + 1 end
	end
	return a == 2
end

local N = 4000
local RATIOS = { 0.5, 0.75, 1, 1.5, 2, 4 }
for _, prof in ipairs({ { "casual sd=.12", 0.12 }, { "decent sd=.07", 0.07 }, { "sharp sd=.04", 0.04 } }) do
	print(prof[1])
	io.write("rival ")
	for _, q in ipairs(RATIOS) do io.write(string.format("  x%-4s", q)) end
	print()
	for n = 1, 9 do
		local r = L.rival(n)
		io.write(string.format("%5d", n))
		for _, q in ipairs(RATIOS) do
			local w = 0
			for _ = 1, N do if match(r, q, prof[2]) then w = w + 1 end end
			io.write(string.format("  %4d%%", math.floor(100 * w / N + 0.5)))
		end
		print()
	end
end
print(string.format("clashes: draw %.1f%%, photo finish %.1f%%, super hit %.1f%%",
	100 * stats.draw / stats.n, 100 * stats.photo / stats.n, 100 * stats.super / stats.n))
