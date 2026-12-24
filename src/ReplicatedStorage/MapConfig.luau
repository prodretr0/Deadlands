-- Every map: who it is for and how it is lit. The model with the same key is in ServerStorage.Maps.
-- Min is how many people should be in the server before it is picked, Max how many fit in a round.
-- Goals and RoundTime replace a mode's own.
-- Size and Hunt are only for test bots: how many fighters they fill it up to, and how often an idle one goes looking
-- for an enemy.
-- Look is applied on each player's screen by MapLook. At clock time 12 the sun stands over the side of a map,
-- never over an end, so no team has to fight into the glare; Latitude sets how high it is.
local rgb = Color3.fromRGB
local function sky(ft, bk, lf, rt, up, dn)
	local faces = {}
	for face, id in { Ft = ft, Bk = bk, Lf = lf, Rt = rt, Up = up, Dn = dn } do faces["Skybox" .. face] = "rbxassetid://" .. id end
	return faces
end

return {
	-- medium: scrap canyon at sunset
	Coinfall = {
		Name = "Coinfall", Min = 0, Max = 12, Size = 8, Hunt = 0.35,
		Modes = { ["Free-For-All"] = true, ["Team Deathmatch"] = true, ["Gun Game"] = true },
		Goals = { ["Team Deathmatch"] = 50 },
		Look = {
			Sky = sky("113156796917689", "106973410408584", "122542593410009", "120006883889457", "96270156831272", "114789284087162"),
			Lighting = { ClockTime = 12, GeographicLatitude = -38.5, Brightness = 3, Ambient = rgb(98, 80, 112), OutdoorAmbient = rgb(140, 112, 140),
				ColorShift_Top = rgb(92, 48, 8), ColorShift_Bottom = rgb(24, 10, 40), EnvironmentDiffuseScale = 0.45, EnvironmentSpecularScale = 0.5 },
			Atmosphere = { Density = 0.26, Offset = 0.15, Color = rgb(255, 188, 160), Decay = rgb(170, 92, 130), Glare = 0, Haze = 0 },
			Color = { Brightness = 0, Contrast = 0.08, Saturation = 0.1, TintColor = rgb(255, 248, 238) },
			Bloom = { Intensity = 0.4, Size = 24, Threshold = 1.6 },
			SunRays = { Intensity = 0.05, Spread = 0.5 },
		},
	},
	-- big: a whole town on a clear morning
	HollowRow = {
		Name = "Hollow Row", Min = 8, Max = 16, Size = 16, Hunt = 0.7,
		Modes = { ["Team Deathmatch"] = true },
		Goals = { ["Team Deathmatch"] = 75 }, RoundTime = 360,
		Look = {
			Sky = sky("101417988982898", "94404398721928", "98382578381283", "134439488443674", "104679841770049", "79020123563061"),
			Lighting = { ClockTime = 12, GeographicLatitude = 63.5, Brightness = 2.8, Ambient = rgb(92, 100, 118), OutdoorAmbient = rgb(128, 140, 158),
				ColorShift_Top = rgb(40, 32, 12), ColorShift_Bottom = rgb(0, 16, 30), EnvironmentDiffuseScale = 0.45, EnvironmentSpecularScale = 0.5 },
			Atmosphere = { Density = 0.24, Offset = 0.2, Color = rgb(200, 232, 240), Decay = rgb(120, 170, 200), Glare = 0, Haze = 0 },
			Color = { Brightness = 0, Contrast = 0.08, Saturation = 0.12, TintColor = rgb(255, 253, 246) },
			Bloom = { Intensity = 0.3, Size = 24, Threshold = 1.8 },
			SunRays = { Intensity = 0.03, Spread = 0.4 },
		},
	},
}
