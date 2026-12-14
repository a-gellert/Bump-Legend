-- Who wins a clash and how hard. Pure Lua (no Defold API): game.script and
-- tools/sim.lua share it, so the balance check runs the real rules.
--
-- dt is the tap time relative to the contact instant (negative = early).
-- After contact the clinch waits C.LATE_GRACE for a late tap; anything later
-- (or no tap) is a miss.
local C = require "game.config"

local M = {}

M.NO_TAP = 9

function M.timing(dt)
	if dt > C.LATE_GRACE then
		return C.MISS_MULT, "miss"
	end
	local a = math.abs(dt)
	if a <= C.PERFECT_WIN then
		return C.PERFECT_MULT, "perfect"
	elseif a <= C.GOOD_WIN then
		return C.GOOD_MULT, "good"
	elseif a <= C.LATE_WIN then
		return C.LATE_MULT, "late"
	end
	return C.MISS_MULT, "miss"
end

-- winner: 1 = you, 2 = rival, 0 = both missed at equal power (double bounce).
-- k in [0, 1]: how one-sided the hit was, drives launch speed, freeze frame,
-- flash and camera punch.
function M.decide(my_dt, ai_dt, my_power, ai_power)
	local mm, my_tag = M.timing(my_dt)
	local am, ai_tag = M.timing(ai_dt)
	local ratio = (my_power * mm) / (ai_power * am)
	local r = { my_tag = my_tag, ai_tag = ai_tag, ratio = ratio }
	local margin
	if math.abs(ratio - 1) < C.TIE_TOL then
		if my_tag == "miss" and ai_tag == "miss" then
			r.winner = 0
			r.k = 0
			return r
		end
		-- equal strength: the tap closer to contact wins, narrowly
		local a = my_tag == "miss" and M.NO_TAP or math.abs(my_dt)
		local b = ai_tag == "miss" and M.NO_TAP or math.abs(ai_dt)
		r.winner = a <= b and 1 or 2
		r.photo = true
		margin = 0.03
	else
		r.winner = ratio > 1 and 1 or 2
		margin = ratio > 1 and ratio - 1 or 1 / ratio - 1
	end
	r.k = math.min(1, margin / 0.6) ^ 0.6
	-- way stronger (trained far past the rival): a one-punch launch
	r.over = math.max(0, math.min(1, (margin - 0.8) / 2.5))
	r.super = (r.winner == 1 and my_tag or ai_tag) == "perfect"
	return r
end

-- Loser launch: horizontal speed and lift, m/s.
function M.launch(r)
	local speed = C.KNOCK_MIN + (C.KNOCK_MAX - C.KNOCK_MIN) * r.k
	if r.super then
		speed = speed * C.PERFECT_KNOCK
	end
	local over = r.over or 0
	return speed + C.OVER_KNOCK * over, C.KNOCK_LIFT + (C.KNOCK_LIFT_MAX - C.KNOCK_LIFT) * r.k + C.OVER_LIFT * over
end

return M
