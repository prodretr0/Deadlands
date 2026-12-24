-- Rifle tuning. Speeds are studs a second, distances studs, times seconds, angles degrees.
return {
	Name = "Rifle",
	Magazine = 30, Spares = 4,
	RoundsPerMinute = 650,
	Reload = 2.3, ReloadEmpty = 2.9,
	ReadyTime = 0.25, -- from sprinting to able to shoot
	TacReadyTime = 0.35, SlideReadyTime = 0.12,

	BulletSpeed = 2200, BulletDrop = 30.4, BulletLife = 1.2,
	Body = 27, Head = 60, Limb = 20,
	FullRange = 155, LongRange = 465, LongShare = 0.65,
	Soft = { [Enum.Material.Wood] = true, [Enum.Material.WoodPlanks] = true, [Enum.Material.Metal] = true, [Enum.Material.CorrodedMetal] = true, [Enum.Material.DiamondPlate] = true },
	SoftThickness = 0.5, SoftShare = 0.6,

	HipSpread = 1.6, AimSpread = 0.05,
	RecoilUp = 0.55, RecoilSide = 0.22, RecoilRecover = 9, -- recover: degrees a second
	MaxAimFromBody = 100,
}
