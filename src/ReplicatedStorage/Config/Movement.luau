-- Movement tuning. 3.1 studs is 1 metre. Speeds are studs a second, times are seconds.
return {
	Walk = 10, Sprint = 18.5, Crouch = 5.5, Aim = 6, Prone = 2, LeanWalk = 6,
	Accel = 40, Brake = 55,
	TurnRate = 420, -- degrees a second the body can turn

	StaminaMax = 150, SprintDrain = 5, StaminaRegain = 25, StaminaRest = 1.2, SprintMinimum = 10,
	JumpHeight = 3.2, JumpCooldown = 0.6, JumpCost = 8, TakeOff = 0.1,

	-- tactical sprint: tap sprint twice. It drops to a normal sprint at TacReserve, so there is always some run left.
	Tactical = 23, TacDrain = 24, TacReserve = 25, TacMinimum = 40, TacTap = 0.35,

	-- dolphin dive: prone while sprinting. Its own lighter gravity makes the leap long enough to feel.
	DiveSpeed = 26, DiveHeight = 1.8, DiveGravity = 105, DiveCost = 15, DiveNeedsSpeed = 13, DiveDown = 0.3,

	SlideStart = 20.5, SlideEnd = 6, SlideTime = 0.7, SlideCooldown = 2, SlideCost = 8, SlideNeedsSpeed = 13,

	CrouchTime = 0.2, ProneDown = 0.5, ProneUp = 0.55,
	CrouchDepth = 0.9, -- how far to bend past the crouch clip. 0 gives the clip as it was made.

	VaultMin = 2, VaultMax = 4.5, VaultDeep = 2, VaultReach = 2.4,

	-- momentum
	SprintAccel = 26, SprintBrake = 42, -- above walking speed: a run takes longer to build and to stop
	AirSteer = 10,
	LandFree = 18, LandKeepLeast = 0.3, LandRecover = 1.6, -- falls slower than LandFree cost nothing. A normal jump is measured at about 25.
	VaultSlow = 0.62, VaultFast = 0.42, VaultKeep = 0.85, -- seconds from standing and from a sprint, and speed kept

	LeanTime = 0.14, LeanOffset = 1.35, LeanAngle = 17,
	AimTime = 0.25,

	-- height of the middle of the body above the ground, and how tall the solid part is
	Center = 3.71, ProneCenter = 0.95,
	SolidStand = 2.02, SolidCrouch = 1.2, SolidProne = 0.8,
	-- the space needed to be in each stance
	RoomStand = 5.6, RoomCrouch = 4.4,
}
