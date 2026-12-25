-- Pistol tuning. See Rifle for what each number means.
return {
	Name = "Pistol", Title = "Pistol", Sound = "PistolShot",
	Auto = false,
	Magazine = 12, Spares = 3,
	RoundsPerMinute = 450,
	Reload = 1.6, ReloadEmpty = 2,
	ReadyTime = 0.18, TacReadyTime = 0.26, SlideReadyTime = 0.1,
	Swap = 0.4,
	AimTime = 0.18, AimFov = 60,

	BulletSpeed = 600, BulletDrop = 40, BulletLife = 2,
	Body = 26, Head = 55, Limb = 18,
	FullRange = 75, LongRange = 230, LongShare = 0.5,
	Soft = { [Enum.Material.Wood] = true, [Enum.Material.WoodPlanks] = true },
	SoftThickness = 0.35, SoftShare = 0.4,

	HipSpread = 1.2, AimSpread = 0.12,
	RecoilUp = 1, RecoilSide = 0.3, RecoilRecover = 12,
	MaxAimFromBody = 100,

	Elbows = 2.4, -- arms held out straight would hide such a small gun
	Reach = 1.7,
	SightHeight = 0.27, Length = 0,
	Mounts = { Sight = Vector3.new(0, 0.23, 0.02), Muzzle = Vector3.new(0, 0.16, -0.72), Grip = Vector3.new(0, -0.32, 0.09) },
	Hand = Vector3.new(0, -0.1, 0.03), Support = Vector3.new(-0.07, -0.17, -0.02),
	MagazineHand = Vector3.new(0, -0.4, 0.1), Belt = Vector3.new(-0.45, -0.7, 0.3),
}
