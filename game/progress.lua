-- Simulator-style progression: strength from training taps, gear and pets
-- that multiply it, rebirths that reset it for a permanent multiplier, and
-- the strength each rival brings. Pure Lua (no Defold API): game.script and
-- tools/sim_econ.lua share it.
--
--   gain per tap = gear value x pet multiplier x rebirth multiplier
--   clash power  = (your strength / rival strength) ^ POWER_EXP
local M = {}

M.START_STRENGTH = 10
M.POWER_EXP = 0.3        -- 2x the rival's strength = +23% clash power
M.POWER_MIN = 0.3
M.POWER_MAX = 4

-- ------------------------------------------------------------------ rivals
-- Strength of rival n (ladder position, 1-based; loops into leagues).
function M.rival_strength(n)
	return math.floor(10 * 2.5 ^ (n - 1) + 0.5)
end

function M.clash_power(strength, rival_strength)
	local p = (math.max(1, strength) / math.max(1, rival_strength)) ^ M.POWER_EXP
	return math.max(M.POWER_MIN, math.min(M.POWER_MAX, p))
end

-- ------------------------------------------------------------------ coins
function M.clash_coins(n)
	return math.floor(4 * 2.0 ^ (n - 1) + 0.5)
end

function M.perfect_coins(n)
	return math.floor(M.clash_coins(n) * 0.5 + 0.5)
end

function M.match_coins(n)
	return M.clash_coins(n) * 3
end

function M.ringout_coins(n)
	return math.floor(M.clash_coins(n) * 0.5 + 0.5)
end

-- ------------------------------------------------------------------ gear
-- Training gear: strength per tap. Tier 1 is what you start with; each tier
-- is ~2.7x the value for 4.2x the price.
M.GEAR = {
	{ value = 1, cost = 0 },
	{ value = 3, cost = 40 },
	{ value = 8, cost = 170 },
	{ value = 20, cost = 700 },
	{ value = 55, cost = 3000 },
	{ value = 150, cost = 12400 },
	{ value = 400, cost = 52300 },
	{ value = 1100, cost = 219600 },
	{ value = 3000, cost = 922200 },
	{ value = 8000, cost = 3873100 },
	{ value = 22000, cost = 16266900 },
	{ value = 60000, cost = 68320800 },
	{ value = 160000, cost = 286947300 },
	{ value = 450000, cost = 1205178800 },
	{ value = 1200000, cost = 5061750900 },
	{ value = 3300000, cost = 21259353700 },
	{ value = 9000000, cost = 89289285400 },
	{ value = 24000000, cost = 375014998700 },
	{ value = 65000000, cost = 1575062994700 },
	{ value = 175000000, cost = 6615264577700 },
	{ value = 470000000, cost = 27784111226300 },
	{ value = 1270000000, cost = 116693267150300 },
	{ value = 3400000000, cost = 490111722031300 },
	{ value = 9200000000, cost = 2058469232531400 },
}

function M.gear(tier)
	return M.GEAR[math.max(1, math.min(#M.GEAR, tier))]
end

-- ------------------------------------------------------------------ pets
-- Three eggs; every egg hatches one of three pets. bonus adds to the pet
-- multiplier (1 + sum over the best PET_SLOTS pets you own).
M.PET_SLOTS = 3
M.RARITY = { "common", "rare", "epic" }
M.RARITY_COLOR = {
	common = { 0.62, 0.86, 0.48 },
	rare = { 0.36, 0.66, 1.00 },
	epic = { 0.86, 0.42, 1.00 },
}
M.PETS = {
	-- egg 1
	{ id = "kitty", egg = 1, rarity = "common", bonus = 0.25, color = { 1.00, 0.72, 0.38 } },
	{ id = "chick", egg = 1, rarity = "rare", bonus = 0.6, color = { 1.00, 0.90, 0.30 } },
	{ id = "fox", egg = 1, rarity = "epic", bonus = 1.5, color = { 1.00, 0.45, 0.20 } },
	-- egg 2
	{ id = "pup", egg = 2, rarity = "common", bonus = 1.5, color = { 0.80, 0.62, 0.45 } },
	{ id = "panda", egg = 2, rarity = "rare", bonus = 4, color = { 0.95, 0.95, 0.95 } },
	{ id = "dragon", egg = 2, rarity = "epic", bonus = 10, color = { 0.30, 0.85, 0.45 } },
	-- egg 3
	{ id = "robo", egg = 3, rarity = "common", bonus = 8, color = { 0.60, 0.68, 0.78 } },
	{ id = "unicorn", egg = 3, rarity = "rare", bonus = 20, color = { 1.00, 0.62, 0.90 } },
	{ id = "phoenix", egg = 3, rarity = "epic", bonus = 60, color = { 1.00, 0.35, 0.25 } },
	-- egg 4
	{ id = "gem", egg = 4, rarity = "common", bonus = 40, color = { 0.45, 0.95, 0.95 } },
	{ id = "astro", egg = 4, rarity = "rare", bonus = 100, color = { 0.55, 0.60, 1.00 } },
	{ id = "golem", egg = 4, rarity = "epic", bonus = 300, color = { 0.95, 0.60, 0.30 } },
	-- egg 5
	{ id = "shade", egg = 5, rarity = "common", bonus = 250, color = { 0.50, 0.38, 0.70 } },
	{ id = "titan", egg = 5, rarity = "rare", bonus = 600, color = { 1.00, 0.84, 0.30 } },
	{ id = "stardrake", egg = 5, rarity = "epic", bonus = 2000, color = { 0.98, 0.98, 1.00 } },
}
M.EGGS = {
	{ cost = 150, odds = { 0.65, 0.30, 0.05 } },
	{ cost = 25000, odds = { 0.65, 0.30, 0.05 } },
	{ cost = 10000000, odds = { 0.65, 0.30, 0.05 } },
	{ cost = 4000000000, odds = { 0.65, 0.30, 0.05 } },
	{ cost = 4000000000000, odds = { 0.65, 0.30, 0.05 } },
}

-- The egg window shows three eggs. It slides on once you can afford the
-- third one, so the newest egg is always the right-hand card.
function M.egg_window(coins)
	local a = 1
	for i, e in ipairs(M.EGGS) do
		if coins >= e.cost then
			a = i
		end
	end
	return math.max(1, math.min(#M.EGGS - 2, a - 1))
end

local by_id = {}
for i, p in ipairs(M.PETS) do
	p.index = i
	by_id[p.id] = p
end

function M.pet(id)
	return by_id[id]
end

-- u in [0, 1): the roll from the game's RNG (deterministic, not math.random).
function M.hatch(egg, u)
	local odds = M.EGGS[egg].odds
	local acc = 0
	local rarity = M.RARITY[#M.RARITY]
	for i, o in ipairs(odds) do
		acc = acc + o
		if u < acc then
			rarity = M.RARITY[i]
			break
		end
	end
	for _, p in ipairs(M.PETS) do
		if p.egg == egg and p.rarity == rarity then
			return p
		end
	end
end

-- owned: { [id] = count }. Returns the ids of the best PET_SLOTS pets
-- (duplicates count separately), best first.
function M.equipped(owned)
	local list = {}
	for _, p in ipairs(M.PETS) do
		for _ = 1, (owned and owned[p.id] or 0) do
			list[#list + 1] = p
		end
	end
	table.sort(list, function(a, b)
		if a.bonus ~= b.bonus then
			return a.bonus > b.bonus
		end
		return a.index < b.index
	end)
	local out = {}
	for i = 1, math.min(M.PET_SLOTS, #list) do
		out[i] = list[i].id
	end
	return out
end

function M.pet_mult(owned)
	local m = 1
	for _, id in ipairs(M.equipped(owned)) do
		m = m + by_id[id].bonus
	end
	return m
end

function M.pet_count(owned)
	local n = 0
	for _, c in pairs(owned or {}) do
		n = n + c
	end
	return n
end

-- ------------------------------------------------------------------ rebirth
function M.rebirth_cost(r)
	return math.floor(5000 * 15 ^ r + 0.5)
end

function M.rebirth_mult(r)
	return 1 + r
end

-- ------------------------------------------------------------------ training
-- Taps closer together than COMBO_WINDOW build a combo up to x2 gain; any
-- tap can crit for x4. Auto-training taps at AUTO_RATE without either.
M.COMBO_WINDOW = 0.45
M.COMBO_MAX = 40
M.CRIT_CHANCE = 0.08
M.CRIT_MULT = 4
M.AUTO_RATE = 2
M.AUTO_RIVAL = 4          -- auto-training unlocks when you reach this rival

function M.combo_mult(combo)
	return 1 + math.min(combo or 0, M.COMBO_MAX) / M.COMBO_MAX
end

-- ------------------------------------------------------------------ quests
-- Three small tasks at a time; rewards scale with the rival you are on.
M.QUEST_KINDS = {
	{ kind = "train", need = function(n) return 60 + 10 * math.min(n, 24) end, pay = 1.0 },
	{ kind = "crit", need = function(n) return 8 + math.min(n, 12) end, pay = 0.8 },
	{ kind = "win", need = function() return 1 end, pay = 1.5 },
	{ kind = "perfect", need = function() return 3 end, pay = 1.2 },
	{ kind = "ringout", need = function() return 2 end, pay = 1.2 },
	{ kind = "egg", need = function() return 1 end, pay = 0.8 },
}

-- u1, u2 in [0, 1) from the game's RNG; taken = kinds already on the board.
function M.new_quest(n, u1, taken)
	local pool = {}
	for _, q in ipairs(M.QUEST_KINDS) do
		if not (taken and taken[q.kind]) then
			pool[#pool + 1] = q
		end
	end
	if #pool == 0 then
		pool = M.QUEST_KINDS
	end
	local q = pool[math.floor(u1 * #pool) + 1] or pool[1]
	return {
		kind = q.kind,
		need = q.need(n),
		have = 0,
		reward = math.max(10, math.floor(M.match_coins(n) * q.pay + 0.5)),
	}
end

-- ------------------------------------------------------------------ totals
-- d: { gear, pets, rebirths }
function M.tap_gain(d)
	return M.gear(d.gear or 1).value * M.pet_mult(d.pets) * M.rebirth_mult(d.rebirths or 0)
end

-- ------------------------------------------------------------------ format
-- 999 -> "999", 1234 -> "1.23K", 45600 -> "45.6K", 7.8e6 -> "7.8M"
local SUFFIX = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc" }

function M.fmt(v)
	v = math.floor(v or 0)
	if v < 1000 then
		return tostring(v)
	end
	local i = 1
	while v >= 1000 and i < #SUFFIX do
		v = v / 1000
		i = i + 1
	end
	local s
	if v >= 100 then
		s = string.format("%d", math.floor(v))
	elseif v >= 10 then
		s = string.format("%.1f", math.floor(v * 10) / 10)
	else
		s = string.format("%.2f", math.floor(v * 100) / 100)
	end
	if s:find("%.") then
		s = s:gsub("0+$", ""):gsub("%.$", "")
	end
	return s .. SUFFIX[i]
end

-- Gains and multipliers can be fractional: 1.6 -> "1.6", 12.25 -> "12.3",
-- 2400 -> "2.4K".
function M.fmt1(v)
	v = v or 0
	if v >= 100 then
		return M.fmt(v)
	end
	local s = string.format("%.1f", math.floor(v * 10 + 0.5) / 10)
	return (s:gsub("%.0$", ""))
end

return M
