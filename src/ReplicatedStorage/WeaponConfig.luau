-- Tuning for every weapon, in menu order. Players carry two: a primary and a secondary.
return {
	{ Name = "Cannon", Auto = true, MagazineSize = 30, FireInterval = 0.12, ReloadTime = 1.4,
		Damage = 14, HeadshotMultiplier = 1.5, Pellets = 1, Spread = 1, Range = 500, Kick = 0.6 },
	{ Name = "Pistol", Auto = true, MagazineSize = 12, FireInterval = 0.18, ReloadTime = 1,
		Damage = 24, HeadshotMultiplier = 1.75, Pellets = 1, Spread = 0.4, Range = 400, Kick = 1.1, OneHanded = true },
	{ Name = "Shotgun", Auto = true, MagazineSize = 6, FireInterval = 0.85, ReloadTime = 1.9,
		Damage = 11, HeadshotMultiplier = 1.25, Pellets = 8, Spread = 5.5, Range = 120, Kick = 2.8 },
	{ Name = "Sniper", Auto = true, MagazineSize = 5, FireInterval = 1.2, ReloadTime = 2.4,
		Damage = 75, HeadshotMultiplier = 2, Pellets = 1, Spread = 0.1, Range = 900, Kick = 3.5, Zoom = 22 },
	{ Name = "SMG", Auto = true, MagazineSize = 36, FireInterval = 0.07, ReloadTime = 1.6,
		Damage = 9, HeadshotMultiplier = 1.4, Pellets = 1, Spread = 2.2, Range = 220, Kick = 0.35 },
	{ Name = "Dual Pistols", Auto = true, MagazineSize = 24, FireInterval = 0.1, ReloadTime = 1.8,
		Damage = 18, HeadshotMultiplier = 1.5, Pellets = 1, Spread = 1.6, Range = 300, Kick = 0.8, Dual = true },
}
