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
}
