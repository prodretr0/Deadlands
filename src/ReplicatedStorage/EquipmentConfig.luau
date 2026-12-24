-- The gadgets, in menu order. Key E (L1 on a gamepad) uses the one you picked.
return {
	{ Name = "Damage Boost", Cooldown = 18, Duration = 6, Multiplier = 1.4, Color = Color3.fromRGB(255, 120, 40),
		Description = "Deal 40% more gun damage for 6 seconds." },
	{ Name = "Grenade", Cooldown = 10, Duration = 0, Damage = 90, Radius = 14, Fuse = 1.7, Color = Color3.fromRGB(110, 255, 110),
		Description = "Lob a bouncing grenade that explodes after 1.7 seconds. It can hurt you too." },
	{ Name = "Shield", Cooldown = 16, Duration = 6, Health = 60, Color = Color3.fromRGB(60, 180, 255),
		Description = "Absorb up to 60 damage for 6 seconds." },
	{ Name = "Light Dash", Cooldown = 5, Duration = 0.2, Speed = 85, Color = Color3.fromRGB(255, 240, 90),
		Description = "Burst forward in the direction you are moving." },
	{ Name = "Cloak", Cooldown = 20, Duration = 6, Color = Color3.fromRGB(200, 110, 255),
		Description = "Turn nearly invisible for 6 seconds. Shooting ends it." },
}
