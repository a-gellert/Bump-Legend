-- Shared state between game.script (writer), hud.gui_script (reader) and
-- camera.script. shared_state = 1 in game.project.
return {
	phase = "boot",          -- title (the gym lobby) | ready | run | ko | result
	clash = 0,               -- 1..3
	score = { 0, 0 },        -- you, rival
	wins = 2,                -- clashes needed to take the match
	banner = nil,            -- { text, sub, t, dur, id }
	ring = nil,              -- { t, start, contact, dur }
	tap_tag = nil,           -- last timing tag, shown briefly after the tap
	tap_until = 0,           -- run time until the tag stays on screen
	hint = nil,              -- short bottom line
	result = nil,            -- { win, title, sub, id }
	coins = 0,
	best = 0,
	rival = 1,               -- ladder position (game/league.lua)
	power = 1,               -- clash power from the strength ratio (game/progress.lua)
	rival_power = 1,
	strength = 10,           -- trained strength
	rival_strength = 10,
	gear = 1,                -- training gear tier
	rebirths = 0,
	pets = {},               -- { [id] = count }
	gain = 1,                -- strength per training tap
	pet_mult = 1,
	panel = nil,             -- nil | "shop" | "pets" | "rebirth"
	hatch = nil,             -- { pet, egg, id } egg opening on screen
	pops = {},               -- floating "+12" numbers: { x, y, text, color }; hud drains it
	press = nil,             -- { name, id } a hud button was pressed
	best_kmh = 0,            -- hardest hit you have landed
	flash = nil,             -- { a, id } white flash at the hit
	impact = nil,            -- { kmh, super, record, mine, photo, id }
	ringout = nil,           -- { mine, coins, id } loser cleared the end curb
	buttons = {},            -- hud -> game: clickable rects in canvas units
	toast = nil,             -- { text, id } short pop under the title
	resumed_at = 0,          -- socket.gettime() of the last unpause
	lang = "en",
	paused = false,
	cam = { focus = nil, dist = 10.5, zoom = 1, tilt = 0, shake = 0 },
}
