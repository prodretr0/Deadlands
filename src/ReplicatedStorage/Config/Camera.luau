-- Camera tuning. Offsets are studs from the eye: right, up, back.
return {
	Offset = Vector3.new(1.6, 0.8, 6.5),
	Fov = 75, -- each gun says how much aiming zooms in
	MouseTurn = 0.0035, -- radians for each mouse count
	StickTurn = 3.2, -- radians a second at full stick
	MaxPitch = 80,
	SwitchTime = 0.2,
	HideHeadWithin = 1.3,
	SprintFov = 4, -- wider while sprinting
	TacFov = 7, -- and this much more in a tactical sprint or a dive
	Weight = 1, -- how much steps, landings and turns move the camera. 0 turns it off.
	DeathBack = 8, DeathUp = 1.4, -- the view of your own body
}
