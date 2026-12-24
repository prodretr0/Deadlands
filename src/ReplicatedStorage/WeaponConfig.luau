-- Tuning for every weapon. Players carry two: a primary and a secondary.
-- A weapon's number is saved in player data, so never reorder or remove lines: add new guns at the end.
-- Category must be one of the names in WeaponCategories. Model is the folder in ReplicatedStorage.GunKit.
-- Pitch and Loudness change the shot sound of the category. Zoom is the field of view while aiming (52 if left out).
return {
	-- the original six, with their original balance
	{ Name = "Ashwrit", Category = "Rifles", Model = "Ashwrit", Auto = true, MagazineSize = 30, FireInterval = 0.12, ReloadTime = 1.4,
		Damage = 14, HeadshotMultiplier = 1.5, Pellets = 1, Spread = 1, Range = 500, Kick = 0.6 },
	{ Name = "Lastcoin", Category = "Pistols", Model = "Lastcoin", Auto = true, MagazineSize = 12, FireInterval = 0.18, ReloadTime = 1,
		Damage = 24, HeadshotMultiplier = 1.75, Pellets = 1, Spread = 0.4, Range = 400, Kick = 1.1, OneHanded = true },
	{ Name = "Gutterbloom", Category = "Shotguns", Model = "Gutterbloom", Auto = true, MagazineSize = 6, FireInterval = 0.85, ReloadTime = 1.9,
		Damage = 11, HeadshotMultiplier = 1.25, Pellets = 8, Spread = 5.5, Range = 120, Kick = 2.8 },
	{ Name = "Mournline", Category = "Snipers", Model = "Mournline", Auto = true, MagazineSize = 5, FireInterval = 1.2, ReloadTime = 2.4,
		Damage = 75, HeadshotMultiplier = 2, Pellets = 1, Spread = 0.1, Range = 900, Kick = 3.5, Zoom = 22 },
	{ Name = "Buzzgrave", Category = "SMGs", Model = "Buzzgrave", Auto = true, MagazineSize = 36, FireInterval = 0.07, ReloadTime = 1.6,
		Damage = 9, HeadshotMultiplier = 1.4, Pellets = 1, Spread = 2.2, Range = 220, Kick = 0.35 },
	{ Name = "Salt & Cinder", Category = "Duals", Model = "SaltAndCinder", Auto = true, MagazineSize = 24, FireInterval = 0.1, ReloadTime = 1.8,
		Damage = 18, HeadshotMultiplier = 1.5, Pellets = 1, Spread = 1.6, Range = 300, Kick = 0.8, Dual = true },

	-- rifles
	{ Name = "Duskrattle", Category = "Rifles", Model = "Duskrattle", Pitch = 1.15, Auto = true, MagazineSize = 34, FireInterval = 0.09, ReloadTime = 1.5,
		Damage = 11, HeadshotMultiplier = 1.4, Pellets = 1, Spread = 1.6, Range = 400, Kick = 0.45 },
	{ Name = "Thornvolt", Category = "Rifles", Model = "Thornvolt", Pitch = 0.78, Auto = true, MagazineSize = 20, FireInterval = 0.2, ReloadTime = 1.6,
		Damage = 22, HeadshotMultiplier = 1.6, Pellets = 1, Spread = 0.5, Range = 600, Kick = 1, Zoom = 45 },
	{ Name = "Marrowhymn", Category = "Rifles", Model = "Marrowhymn", Pitch = 0.88, Auto = true, MagazineSize = 55, FireInterval = 0.11, ReloadTime = 2.6,
		Damage = 12, HeadshotMultiplier = 1.4, Pellets = 1, Spread = 1.9, Range = 420, Kick = 0.6 },

	-- pistols
	{ Name = "Bonedial", Category = "Pistols", Model = "Bonedial", Pitch = 0.7, Auto = true, MagazineSize = 6, FireInterval = 0.42, ReloadTime = 1.6,
		Damage = 45, HeadshotMultiplier = 1.8, Pellets = 1, Spread = 0.3, Range = 450, Kick = 2.2, OneHanded = true },
	{ Name = "Pixelfang", Category = "Pistols", Model = "Pixelfang", Pitch = 1.3, Auto = true, MagazineSize = 20, FireInterval = 0.1, ReloadTime = 1.1,
		Damage = 13, HeadshotMultiplier = 1.5, Pellets = 1, Spread = 1.4, Range = 260, Kick = 0.6, OneHanded = true },
	{ Name = "Hushpenny", Category = "Pistols", Model = "Hushpenny", Pitch = 1.45, Loudness = 0.45, Auto = true, MagazineSize = 9, FireInterval = 0.26, ReloadTime = 0.9,
		Damage = 30, HeadshotMultiplier = 2, Pellets = 1, Spread = 0.2, Range = 480, Kick = 0.9, OneHanded = true, Zoom = 46 },

	-- shotguns
	{ Name = "Tombspray", Category = "Shotguns", Model = "Tombspray", Pitch = 1.25, Auto = true, MagazineSize = 12, FireInterval = 0.42, ReloadTime = 2.4,
		Damage = 7, HeadshotMultiplier = 1.2, Pellets = 7, Spread = 6.5, Range = 95, Kick = 1.7 },
	{ Name = "Rustchoir", Category = "Shotguns", Model = "Rustchoir", Pitch = 0.85, Auto = true, MagazineSize = 5, FireInterval = 1, ReloadTime = 2.1,
		Damage = 14, HeadshotMultiplier = 1.3, Pellets = 6, Spread = 2.8, Range = 190, Kick = 3 },
	{ Name = "Slagknuckle", Category = "Shotguns", Model = "Slagknuckle", Pitch = 0.72, Auto = true, MagazineSize = 2, FireInterval = 0.6, ReloadTime = 1.7,
		Damage = 9, HeadshotMultiplier = 1.2, Pellets = 10, Spread = 8, Range = 70, Kick = 3.6 },

	-- snipers
	{ Name = "Needlemoon", Category = "Snipers", Model = "Needlemoon", Pitch = 1.25, Auto = true, MagazineSize = 8, FireInterval = 0.55, ReloadTime = 2.1,
		Damage = 45, HeadshotMultiplier = 1.8, Pellets = 1, Spread = 0.2, Range = 750, Kick = 2, Zoom = 28 },
	{ Name = "Coldparish", Category = "Snipers", Model = "Coldparish", Pitch = 0.75, Auto = true, MagazineSize = 3, FireInterval = 1.7, ReloadTime = 3,
		Damage = 95, HeadshotMultiplier = 2, Pellets = 1, Spread = 0.05, Range = 1000, Kick = 4.6, Zoom = 16 },
	{ Name = "Farlantern", Category = "Snipers", Model = "Farlantern", Pitch = 1.4, Auto = true, MagazineSize = 12, FireInterval = 0.36, ReloadTime = 1.9,
		Damage = 34, HeadshotMultiplier = 1.7, Pellets = 1, Spread = 0.35, Range = 620, Kick = 1.4, Zoom = 34 },

	-- SMGs
	{ Name = "Hexwasp", Category = "SMGs", Model = "Hexwasp", Pitch = 1.25, Auto = true, MagazineSize = 45, FireInterval = 0.05, ReloadTime = 1.9,
		Damage = 7, HeadshotMultiplier = 1.3, Pellets = 1, Spread = 3.2, Range = 150, Kick = 0.25 },
	{ Name = "Cindertick", Category = "SMGs", Model = "Cindertick", Pitch = 0.8, Auto = true, MagazineSize = 25, FireInterval = 0.11, ReloadTime = 1.4,
		Damage = 14, HeadshotMultiplier = 1.5, Pellets = 1, Spread = 1.4, Range = 280, Kick = 0.55 },
	{ Name = "Mudvesper", Category = "SMGs", Model = "Mudvesper", Pitch = 0.92, Auto = true, MagazineSize = 60, FireInterval = 0.085, ReloadTime = 2.4,
		Damage = 10, HeadshotMultiplier = 1.35, Pellets = 1, Spread = 2.6, Range = 200, Kick = 0.4 },

	-- duals: two guns, one trigger, and no hand free to steady them
	{ Name = "Moth & Ember", Category = "Duals", Model = "MothAndEmber", Pitch = 1.3, Auto = true, MagazineSize = 40, FireInterval = 0.07, ReloadTime = 2.2,
		Damage = 11, HeadshotMultiplier = 1.35, Pellets = 1, Spread = 2.8, Range = 200, Kick = 0.45, Dual = true },
	{ Name = "Twin Tokens", Category = "Duals", Model = "TwinTokens", Pitch = 0.65, Auto = true, MagazineSize = 12, FireInterval = 0.28, ReloadTime = 2,
		Damage = 36, HeadshotMultiplier = 1.5, Pellets = 1, Spread = 0.9, Range = 350, Kick = 1.7, Dual = true },
	{ Name = "Crook & Candle", Category = "Duals", Model = "CrookAndCandle", Pitch = 0.8, Auto = true, MagazineSize = 8, FireInterval = 0.34, ReloadTime = 2.3,
		Damage = 8, HeadshotMultiplier = 1.2, Pellets = 5, Spread = 5, Range = 100, Kick = 1.9, Dual = true },
}
