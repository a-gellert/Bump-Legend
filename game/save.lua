-- Progress kept between sessions: strength, coins, gear tier, rebirths, pets,
-- the current rival and stats (matches won, furthest rival, hardest hit in
-- km/h, ring-outs, training taps), the quest board and the auto-train switch.
-- sys.save works on HTML5 too (IndexedDB behind the engine's file system).
local P = require "game.progress"

local M = {}

local DEFAULTS = {
	coins = 0, strength = P.START_STRENGTH, gear = 1, rebirths = 0, rival = 1,
	wins = 0, best = 0, best_kmh = 0, ringouts = 0, taps = 0, eggs = 0, auto = 0, auto_told = 0,
}

local function path()
	return sys.get_save_file("bump_legend", "progress")
end

function M.load()
	local data = {}
	local ok, t = pcall(sys.load, path())
	if ok and type(t) == "table" then
		data = t
	end
	-- saves from before the strength system: start at the strength of the
	-- last rival beaten, so the ladder position still means something
	local old = data.strength == nil and type(data.rival) == "number" and data.rival > 1
	for k, v in pairs(DEFAULTS) do
		if type(data[k]) ~= "number" then
			data[k] = v
		end
	end
	data.rival = math.max(1, math.floor(data.rival))
	data.coins = math.max(0, math.floor(data.coins))
	data.gear = math.max(1, math.min(#P.GEAR, math.floor(data.gear)))
	data.rebirths = math.max(0, math.floor(data.rebirths))
	data.strength = math.max(P.START_STRENGTH, data.strength)
	if old then
		data.strength = P.rival_strength(data.rival - 1)
	end
	local pets = {}
	if type(data.pets) == "table" then
		for id, n in pairs(data.pets) do
			if P.pet(id) and type(n) == "number" and n > 0 then
				pets[id] = math.floor(n)
			end
		end
	end
	data.pets = pets
	local quests = {}
	if type(data.quests) == "table" then
		for _, q in ipairs(data.quests) do
			if type(q) == "table" and type(q.kind) == "string" and type(q.need) == "number"
				and type(q.have) == "number" and type(q.reward) == "number" then
				quests[#quests + 1] = { kind = q.kind, need = q.need, have = q.have, reward = q.reward }
			end
		end
	end
	data.quests = quests
	data.level = nil
	return data
end

function M.save(data)
	local t = {}
	for k in pairs(DEFAULTS) do
		t[k] = data[k]
	end
	t.pets = {}
	for id, n in pairs(data.pets or {}) do
		t.pets[id] = n
	end
	t.quests = {}
	for i, q in ipairs(data.quests or {}) do
		t.quests[i] = { kind = q.kind, need = q.need, have = q.have, reward = q.reward }
	end
	pcall(sys.save, path(), t)
end

return M
