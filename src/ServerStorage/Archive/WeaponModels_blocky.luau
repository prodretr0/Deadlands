-- Original block weapons. Forward is -Z, up is +Y, the grip is at the origin.
local SCALE = 0.75
local V = Vector3.new
local dark = Color3.fromRGB(32, 38, 62)
local navy = Color3.fromRGB(52, 70, 128)
local cream = Color3.fromRGB(242, 232, 205)
local teal = Color3.fromRGB(40, 240, 205)
local coral = Color3.fromRGB(255, 95, 110)
local gold = Color3.fromRGB(240, 185, 70)

-- { name, size, position, color, glow }
local function mirrored(list, name, size, pos, color, glow)
	for _, x in { -pos.X, pos.X } do
		table.insert(list, { name, size, V(x, pos.Y, pos.Z), color, glow })
	end
end

local function cannon()
	local l = {
		{ "Body", V(0.7, 0.75, 1.9), V(0, 0.15, -0.55), navy },
		{ "TopRail", V(0.35, 0.18, 2), V(0, 0.62, -0.7), dark },
		{ "Tank", V(0.55, 0.55, 0.9), V(0, 0.95, -0.35), teal, true },
		{ "CapFront", V(0.7, 0.7, 0.16), V(0, 0.95, -0.9), coral },
		{ "CapBack", V(0.7, 0.7, 0.16), V(0, 0.95, 0.2), coral },
		{ "Stock", V(0.4, 0.55, 0.6), V(0, 0.1, 0.7), dark },
		{ "Butt", V(0.55, 0.8, 0.18), V(0, 0.05, 1.05), cream },
		{ "Grip", V(0.3, 0.7, 0.38), V(0, -0.52, 0), dark },
		{ "Magazine", V(0.4, 0.75, 0.55), V(0, -0.55, -0.7), gold },
		{ "Foregrip", V(0.34, 0.5, 0.34), V(0, -0.45, -1.3), cream },
		{ "Collar", V(0.8, 0.8, 0.22), V(0, 0.15, -1.6), coral },
		{ "Barrel", V(0.38, 0.38, 1.4), V(0, 0.15, -2.3), dark },
		{ "Muzzle", V(0.6, 0.6, 0.3), V(0, 0.15, -2.95), cream },
	}
	mirrored(l, "Stripe", V(0.06, 0.12, 1.4), V(0.38, 0.15, -0.6), teal, true)
	mirrored(l, "Fin", V(0.12, 0.1, 1), V(0.25, 0.38, -2.2), navy)
	return l
end

local function pistol()
	local l = {
		{ "Body", V(0.45, 0.5, 1.15), V(0, 0.2, -0.35), cream },
		{ "Top", V(0.3, 0.14, 1.2), V(0, 0.52, -0.4), dark },
		{ "Cell", V(0.3, 0.24, 0.4), V(0, 0.2, 0.3), teal, true },
		{ "Grip", V(0.32, 0.7, 0.42), V(0, -0.35, 0.05), dark },
		{ "Base", V(0.4, 0.14, 0.52), V(0, -0.75, 0.05), coral },
		{ "Guard", V(0.14, 0.1, 0.5), V(0, -0.2, -0.45), dark },
		{ "Barrel", V(0.3, 0.3, 0.4), V(0, 0.2, -1.1), dark },
		{ "Sight", V(0.1, 0.16, 0.12), V(0, 0.64, -0.9), gold },
	}
	mirrored(l, "Stripe", V(0.05, 0.1, 0.8), V(0.24, 0.2, -0.4), teal, true)
	return l
end

local function shotgun()
	local l = {
		{ "Body", V(0.85, 0.65, 1.4), V(0, 0.15, -0.3), dark },
		{ "Top", V(0.55, 0.2, 1.1), V(0, 0.57, -0.3), gold },
		{ "Stock", V(0.45, 0.55, 0.8), V(0, -0.02, 0.8), coral },
		{ "Butt", V(0.6, 0.75, 0.18), V(0, -0.05, 1.25), dark },
		{ "Grip", V(0.32, 0.65, 0.4), V(0, -0.45, 0.05), cream },
		{ "Pump", V(0.9, 0.42, 0.75), V(0, -0.22, -1.45), coral },
		{ "Barrel", V(0.3, 0.3, 1.7), V(0, 0.2, -1.8), navy },
		{ "Muzzle", V(0.95, 0.5, 0.25), V(0, 0.2, -2.65), cream },
	}
	mirrored(l, "Tube", V(0.34, 0.34, 1.6), V(0.24, 0.2, -1.75), navy)
	mirrored(l, "Shell", V(0.12, 0.22, 0.18), V(0.47, 0.15, -0.6), teal, true)
	mirrored(l, "Ring", V(0.4, 0.4, 0.14), V(0.24, 0.2, -2.2), gold)
	return l
end

local builders = { cannon, pistol, shotgun }

return function(index: number, hand: BasePart): Model
	local model = Instance.new("Model")
	model.Name = "Rifle" -- the pose and effects scripts look for this name
	model:SetAttribute("Index", index)
	local grip = hand.CFrame * CFrame.new(0, -1, 0) * CFrame.Angles(math.rad(-90), 0, 0)
	for _, spec in builders[index]() do
		local part = Instance.new("Part")
		part.Name = spec[1]
		part.Size = spec[2] * SCALE
		part.CFrame = grip * CFrame.new(spec[3] * SCALE)
		part.Color = spec[4]
		part.Material = if spec[5] then Enum.Material.Neon else Enum.Material.SmoothPlastic
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Massless = true
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = hand
		weld.Part1 = part
		weld.Parent = part
		part.Parent = model
	end
	return model
end
