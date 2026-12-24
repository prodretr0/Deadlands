-- Tuning for every weapon, in slot order (keys 1, 2, 3).
return {
	{ Name = "Cannon", Auto = true, MagazineSize = 30, FireInterval = 0.12, ReloadTime = 1.4,
		Damage = 14, HeadshotMultiplier = 1.5, Pellets = 1, Spread = 1, Range = 500, Kick = 0.6 },
	{ Name = "Pistol", Auto = false, MagazineSize = 12, FireInterval = 0.18, ReloadTime = 1,
		Damage = 24, HeadshotMultiplier = 1.75, Pellets = 1, Spread = 0.4, Range = 400, Kick = 1.1 },
	{ Name = "Shotgun", Auto = false, MagazineSize = 6, FireInterval = 0.85, ReloadTime = 1.9,
		Damage = 11, HeadshotMultiplier = 1.25, Pellets = 8, Spread = 5.5, Range = 120, Kick = 2.8 },
}
