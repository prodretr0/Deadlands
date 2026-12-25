-- Rifle tuning. Speeds are studs a second, distances studs, times seconds, angles degrees.
return {
	Name = "Rifle", Title = "Assault rifle", Sound = "Shot",
	Auto = true, -- can be switched to single shots
	Magazine = 30, Spares = 4,
	RoundsPerMinute = 650,
	Reload = 2.3, ReloadEmpty = 2.9,
	ReadyTime = 0.25, -- from sprinting to able to shoot
	TacReadyTime = 0.35, SlideReadyTime = 0.12,
	Swap = 0.4, -- to put it away, and again to take it out
	AimTime = 0.25, AimFov = 55,

	-- slow enough to see, to lead a runner, and to hold over a far target
	BulletSpeed = 900, BulletDrop = 40, BulletLife = 2.5,
	Body = 27, Head = 60, Limb = 20,
	FullRange = 155, LongRange = 465, LongShare = 0.65,
	Soft = { [Enum.Material.Wood] = true, [Enum.Material.WoodPlanks] = true, [Enum.Material.Metal] = true, [Enum.Material.CorrodedMetal] = true, [Enum.Material.DiamondPlate] = true },
	SoftThickness = 0.5, SoftShare = 0.6,

	HipSpread = 1.6, AimSpread = 0.05,
	RecoilUp = 0.55, RecoilSide = 0.22, RecoilRecover = 9, -- recover: degrees a second
	MaxAimFromBody = 100,

	-- places on the gun, from its grip. The barrel points along -Z.
	Elbows = 0.6, -- how far out they point in first person
	Reach = 2.4, -- from the eye to the end of the barrel
	SightHeight = 0.42, Length = 0, -- length: how far a muzzle attachment sticks out
	Mounts = { Sight = Vector3.new(0, 0.31, -0.25), Muzzle = Vector3.new(0, 0.14, -2.02), Grip = Vector3.new(0, 0.04, -1.02) },
	Hand = Vector3.new(0, -0.08, 0.02), Support = Vector3.new(0, 0, -1.02),
	MagazineHand = Vector3.new(0, -0.35, -0.42), Belt = Vector3.new(-0.35, -1, 0.1),
}
