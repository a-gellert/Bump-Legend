-- Progression pacing check: a greedy player trains, buys gear and eggs,
-- rebirths and fights up the rival ladder, using the real rules
-- (game/progress.lua, game/clash.lua, game/league.lua). Prints when each
-- rival falls and what the player owned at that point.
--   ..\_tools\luajit\luajit-64.exe tools\sim_econ.lua [taps_per_s] [timing_sd]
package.path = "./?.lua;" .. package.path
local P = require "game.progress"
local L = require "game.league"
local K = require "game.clash"
local Rng = require "game.rng"

local TAPS = tonumber(arg[1]) or 4      -- training taps per second (0 = auto-training only)
local SD = tonumber(arg[2]) or 0.07     -- player timing spread, s
local MATCH_TIME = 24                   -- s per match incl. result screen
local TRAIN_STEP = 1                    -- s of training between decisions
local TARGET = 0.6                      -- fight when the win chance is this high

local rng = Rng.new(777)
local function gauss(sd)
	local u1, u2 = math.max(1e-9, rng:next()), rng:next()
	return math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2) * sd
end

-- one match: returns won, coins
local function match(d)
	local n = d.rival
	local r = L.rival(n)
	local power = P.clash_power(d.strength, P.rival_strength(n))
	local a, b, coins = 0, 0, 0
	while a < 2 and b < 2 do
		local v = K.decide(gauss(SD), L.rival_tap(r, rng:next()), power, 1)
		if v.winner == 1 then
			a = a + 1
			coins = coins + P.clash_coins(n) + (v.my_tag == "perfect" and P.perfect_coins(n) or 0)
			if v.k > 0.8 then coins = coins + P.ringout_coins(n) end
		elseif v.winner == 2 then
			b = b + 1
		end
	end
	if a == 2 then coins = coins + P.match_coins(n) end
	return a == 2, coins
end

local chance_rng = Rng.new(99)
local function win_chance(d, samples)
	local n = d.rival
	local r = L.rival(n)
	local power = P.clash_power(d.strength, P.rival_strength(n))
	local w = 0
	for _ = 1, samples do
		local a, b = 0, 0
		while a < 2 and b < 2 do
			local v = K.decide(gauss(SD), L.rival_tap(r, chance_rng:next()), power, 1)
			if v.winner == 1 then a = a + 1 elseif v.winner == 2 then b = b + 1 end
		end
		if a == 2 then w = w + 1 end
	end
	return w / samples
end

local d = { strength = P.START_STRENGTH, coins = 0, gear = 1, pets = {}, rebirths = 0, rival = 1 }
local t, matches, eggs, losses = 0, 0, 0, 0
local function clock(s)
	return string.format("%3d:%02d", math.floor(s / 60), math.floor(s % 60))
end

print(string.format("taps/s %.1f, timing sd %.2f", TAPS, SD))
print(" rival   time  matches lost  gear  pets(mult)  rebirth  strength  rival_str")
local LAST = tonumber(arg[3]) or 32
local combo = 0
local crit_avg = 1 + P.CRIT_CHANCE * (P.CRIT_MULT - 1)
while d.rival <= LAST and t < 8 * 3600 do
	if d.strength >= P.rebirth_cost(d.rebirths) and win_chance(d, 200) < TARGET then
		d.rebirths = d.rebirths + 1
		d.strength = P.START_STRENGTH
		print(string.format("        %s  REBIRTH -> x%d", clock(t), P.rebirth_mult(d.rebirths)))
	elseif win_chance(d, 200) >= TARGET then
		combo = 0
		local won, coins = match(d)
		t = t + MATCH_TIME
		matches = matches + 1
		d.coins = d.coins + coins
		if won then
			print(string.format("  %2d  %s  %5d %5d  %4d  %4d(x%.1f)  %5d  %9s  %9s", d.rival, clock(t), matches, losses, d.gear,
				P.pet_count(d.pets), P.pet_mult(d.pets), d.rebirths, P.fmt(d.strength), P.fmt(P.rival_strength(d.rival))))
			d.rival = d.rival + 1
		else
			losses = losses + 1
		end
	elseif d.gear < #P.GEAR and d.coins >= P.GEAR[d.gear + 1].cost then
		d.coins = d.coins - P.GEAR[d.gear + 1].cost
		d.gear = d.gear + 1
	else
		-- the best egg you can afford, up to 6 pets from each egg
		local bought = false
		for e = #P.EGGS, 1, -1 do
			local from = 0
			for id, c in pairs(d.pets) do if P.pet(id).egg == e then from = from + c end end
			if d.coins >= P.EGGS[e].cost and from < 6 then
				d.coins = d.coins - P.EGGS[e].cost
				local p = P.hatch(e, rng:next())
				d.pets[p.id] = (d.pets[p.id] or 0) + 1
				eggs = eggs + 1
				bought = true
				break
			end
		end
		if not bought then
			-- active taps build the combo and can crit; auto taps do neither
			local g = P.tap_gain(d)
			if TAPS > 0 and 1 / TAPS <= P.COMBO_WINDOW then
				for _ = 1, TAPS * TRAIN_STEP do
					combo = combo + 1
					d.strength = d.strength + g * P.combo_mult(combo) * crit_avg
				end
			elseif TAPS > 0 then
				d.strength = d.strength + g * crit_avg * TAPS * TRAIN_STEP
			end
			if d.rival >= P.AUTO_RIVAL then
				d.strength = d.strength + g * P.AUTO_RATE * TRAIN_STEP
			end
			t = t + TRAIN_STEP
		end
	end
end
print(string.format("eggs hatched %d, coins left %s", eggs, P.fmt(d.coins)))
