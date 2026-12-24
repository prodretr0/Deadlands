-- How bots see and react. The admin panel can change some of these during a game.
return {
	ViewAngle = 120,      -- width of the vision cone, in degrees
	ViewRange = 120,      -- studs
	NoticeTime = 0.7,     -- seconds to spot someone at long range (closer is quicker)
	MemoryTime = 4,       -- seconds they keep hunting where they last saw you
	HearingRange = 60,    -- studs they can hear gunfire from
	TurnSpeed = 200,      -- degrees per second
	AimTolerance = 9,     -- must be facing this close before shooting
	ReactionTime = 0.35,  -- pause after lining up
	DamageScale = 0.6,    -- bot damage compared to a player
	AimError = 1,         -- how far shots stray; higher misses more

	-- Multiplies the values above. Normal is the original balance.
	Difficulty = "Normal",
	Levels = {
		Easy = { NoticeTime = 1.6, ReactionTime = 1.7, TurnSpeed = 0.7, AimError = 1.6, DamageScale = 0.8 },
		Normal = {},
		Hard = { NoticeTime = 0.6, ReactionTime = 0.6, TurnSpeed = 1.4, AimError = 0.7, DamageScale = 1.3 },
	},
}
