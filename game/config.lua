-- Tuning in one place. Units: metres, seconds, radians, kilograms.
return {
	-- body and locomotion (ragdoll controller, see Ragdoll-Rumble)
	ROOT_Y = 1.7,          -- torso centre above the feet with straight legs
	LEG_LEN = 1.2,         -- thigh 0.6 + shin 0.6
	THIGH_LEN = 0.6,
	SHIN_LEN = 0.6,
	MOVE_SPEED = 2.8,      -- normal walk speed; the run-up overrides it per puppet
	TURN_RATE = 9,
	GRAVITY = 20,
	JUMP_SPEED = 6.2,
	HEIGHT_K = 14,
	HEIGHT_MAX = 5,
	RAY_LEN = 3.0,
	RAY_LIMP = 2.2,
	RAY_GETUP = 2.6,
	VOID_TIME = 0.3,
	OUT_Y = -5,
	WALK_AMP = 0.42,
	HIP_KP = 300, HIP_KD = 25, HIP_MAX = 45,
	KNEE_AMP = 0.75,
	KNEE_KP = 110, KNEE_KD = 9, KNEE_MAX = 24,
	KNEE_AIR = 0.9,
	ARM_AMP = 0.35,
	ARM_KP = 60, ARM_KD = 9, ARM_MAX = 40,
	GAIT_BLEND = 8,

	-- unused brawl actions kept so the shared ragdoll module compiles and the
	-- celebration jump works
	PUNCH_WINDUP = 0.06,
	PUNCH_STRIKE = 0.13,
	PUNCH_RECOVER = 0.15,
	PUNCH_CD = 0.34,
	PUNCH_POSE = 1.55,
	PUNCH_KP = 220, PUNCH_KD = 10, PUNCH_MAX = 90,
	PUNCH_IMPULSE = 5.5,
	PUNCH_LUNGE = 1.6,
	PUNCH_AIM_RANGE = 2.8,
	PUNCH_AIM_COS = 0.3,
	HIT_TORSO = 0.2,
	HIT_HEAD = 0.42,
	KICK_BOOST = 5.5,
	KICK_POSE = 1.25,
	KICK_POWER = 1.8,
	KICK_FALL = 0.8,
	KNOCK_BODY = 3.4,
	KNOCK_HEAD = 4.4,
	KNOCK_DAMP = 5,
	DAZE_BODY = 0.24,
	DAZE_HEAD = 0.36,
	DAZE_DECAY = 0.12,
	KO_TIME = 2.4,
	KO_PUSH = 6,
	KO_LIFT = 3.5,
	GETUP_TIME = 0.9,
	GETUP_ROT = 9,
	GRAB_RANGE = 0.85,
	GRAB_POSE = 1.1,
	GRAB_KP = 30, GRAB_KD = 6, GRAB_MAX = 20,
	GRAB_CD = 0.3,
	THROW_CD = 0.25,
	ESCAPE_KO = 0.3,
	GRAB_BREAK = 1.7,
	HOLD_TIME = 1.4,
	THROW_SPEED = 9.5,
	THROW_UP = 5.5,
	THROW_KO = 1.4,
	CRATE_THROW = 10,
	CRATE_UP = 4,

	-- crash duel
	LANE = 5.5,            -- each fighter starts this far from the centre line
	RUN_SPEED = 8.6,       -- m/s during the run-up
	CONTACT = 1.15,        -- torso distance that counts as the hit
	READY_TIME = 0.75,     -- "clash n" card before the run
	KO_HOLD = 2.3,         -- ragdoll screen time before the next clash
	LATE_GRACE = 0.17,     -- after contact the clinch waits this long for a late tap
	TIE_TOL = 0.02,        -- equal strength: the tap closer to contact wins
	PERFECT_WIN = 0.055,   -- seconds around the contact point
	GOOD_WIN = 0.17,
	LATE_WIN = 0.30,
	PERFECT_MULT = 1.30,
	GOOD_MULT = 1.05,
	LATE_MULT = 0.90,
	MISS_MULT = 0.75,
	KNOCK_MIN = 7.0,       -- loser launch speed, m/s, by the strength margin
	KNOCK_MAX = 16.0,
	KNOCK_LIFT = 4.5,
	KNOCK_LIFT_MAX = 7.5,
	PERFECT_KNOCK = 1.15,  -- a perfect winner hits this much harder
	RECOIL_MAX = 3.2,      -- a close win pushes the winner back too
	HITSTOP_MIN = 0.05,    -- freeze frame at the hit, s (real time)
	HITSTOP_MAX = 0.16,
	RING_OUT_X = 6.9,      -- loser torso past the end curb
	OVER_KNOCK = 9.0,      -- extra launch speed when you massively outpower the rival
	OVER_LIFT = 2.5,

	COLORS = {
		{ 0.20, 0.66, 0.98 }, -- you: bright blue
		{ 0.96, 0.30, 0.32 }, -- rival: coral red
	},
}
