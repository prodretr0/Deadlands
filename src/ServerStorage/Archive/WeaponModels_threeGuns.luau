-- Original low poly weapons. Forward is -Z, up is +Y, the grip is at the origin.
local SCALE = 0.7
local V = Vector3.new

local steel = Color3.fromRGB(128, 126, 118)
local pale = Color3.fromRGB(168, 164, 150)
local black = Color3.fromRGB(14, 24, 32)
local gunmetal = Color3.fromRGB(44, 56, 68)
local red = Color3.fromRGB(150, 56, 52)
local hot = Color3.fromRGB(255, 30, 40)
local cyan = Color3.fromRGB(40, 235, 255)
local amber = Color3.fromRGB(255, 180, 40)

local function builder()
	local list = {}
	-- tilt is in degrees around the side axis, for slanted struts
	local function add(name, size, pos, color, glow, tilt, class)
		table.insert(list, { name = name, size = size, pos = pos, color = color, glow = glow, tilt = tilt or 0, class = class })
	end
	local function both(name, size, pos, color, glow, tilt, class)
		for _, side in { -1, 1 } do
			add(name, size, V(side * pos.X, pos.Y, pos.Z), color, glow, tilt, class)
		end
	end
	return list, add, both
end

local function cannon() -- long rifle
	local l, add, both = builder()
	-- receiver
	add("Receiver", V(0.5, 0.58, 1.3), V(0, 0.28, -0.55), steel)
	add("ReceiverTop", V(0.42, 0.1, 1.45), V(0, 0.62, -0.5), pale)
	add("Belly", V(0.4, 0.16, 1.0), V(0, -0.06, -0.55), gunmetal)
	both("Window", V(0.04, 0.2, 0.5), V(0.265, 0.34, -0.35), black)
	both("WindowGlow", V(0.04, 0.09, 0.4), V(0.29, 0.34, -0.35), hot, true)
	both("Bolt", V(0.04, 0.09, 0.09), V(0.265, 0.1, -0.95), black)
	both("Panel", V(0.03, 0.06, 0.55), V(0.265, 0.5, -0.8), pale)
	-- slanted struts back to the stock
	both("Strut", V(0.1, 1.0, 0.3), V(0.17, 0.08, 0.32), steel, false, -40)
	add("InnerStrut", V(0.2, 0.75, 0.22), V(0, 0.08, 0.05), red, false, -40)
	add("LowerRail", V(0.16, 0.09, 1.0), V(0, -0.34, 0.45), black)
	-- slotted stock
	add("StockBody", V(0.3, 0.3, 0.95), V(0, 0.22, 0.98), red)
	add("StockStep", V(0.3, 0.2, 0.45), V(0, -0.02, 0.85), red)
	for i = 0, 2 do
		add("Tooth", V(0.34, 0.26, 0.17), V(0, 0.42, 0.68 + i * 0.3), black)
	end
	add("ButtPlate", V(0.36, 1.05, 0.18), V(0, 0.05, 1.54), pale)
	add("ButtPad", V(0.3, 0.9, 0.08), V(0, 0.05, 1.66), black)
	-- grip and magazine
	add("Grip", V(0.24, 0.6, 0.3), V(0, -0.35, 0.04), black, false, -14)
	add("Guard", V(0.1, 0.06, 0.45), V(0, -0.28, -0.28), black)
	add("Magazine", V(0.3, 0.95, 0.42), V(0, -0.62, -0.82), black)
	add("MagLip", V(0.34, 0.1, 0.46), V(0, -0.18, -0.82), gunmetal)
	both("MagRib", V(0.02, 0.6, 0.06), V(0.16, -0.68, -0.82), gunmetal)
	-- barrel assembly
	add("Barrel", V(0.18, 0.18, 1.7), V(0, 0.34, -2.0), black)
	add("BandRear", V(0.3, 0.4, 0.17), V(0, 0.33, -1.33), pale)
	add("BandFront", V(0.3, 0.4, 0.17), V(0, 0.33, -2.4), pale)
	add("MuzzleBrake", V(0.24, 0.24, 0.28), V(0, 0.34, -2.82), gunmetal)
	add("UnderTube", V(0.14, 0.14, 1.4), V(0, 0.03, -1.9), black)
	add("Handguard", V(0.28, 0.2, 0.9), V(0, -0.02, -1.75), red)
	for i = 0, 3 do
		both("Vent", V(0.02, 0.07, 0.08), V(0.145, -0.02, -1.45 - i * 0.2), black)
	end
	-- scope
	both("ScopeFoot", V(0.06, 0.16, 0.1), V(0.08, 0.74, -0.45), black)
	add("ScopeMount", V(0.16, 0.16, 0.4), V(0, 0.76, -0.45), black)
	add("ScopeTube", V(0.22, 0.22, 0.85), V(0, 0.94, -0.5), black)
	add("ScopeFront", V(0.32, 0.32, 0.26), V(0, 0.94, -1.0), gunmetal)
	add("ScopeRear", V(0.28, 0.28, 0.16), V(0, 0.94, -0.02), gunmetal)
	add("Lens", V(0.2, 0.2, 0.03), V(0, 0.94, -1.14), cyan, true)
	add("Dial", V(0.12, 0.12, 0.14), V(0, 1.1, -0.45), gunmetal, false, 30)
	return l
end

local function pistol()
	local l, add, both = builder()
	add("Frame", V(0.32, 0.22, 1.05), V(0, 0.02, -0.35), gunmetal)
	add("Slide", V(0.36, 0.3, 1.25), V(0, 0.28, -0.4), steel)
	add("SlideTop", V(0.24, 0.08, 1.15), V(0, 0.47, -0.4), pale)
	for i = 0, 3 do
		both("Serration", V(0.02, 0.24, 0.05), V(0.185, 0.28, 0.12 - i * 0.1), black)
	end
	both("Window", V(0.03, 0.15, 0.4), V(0.19, 0.29, -0.55), black)
	both("WindowGlow", V(0.03, 0.06, 0.32), V(0.21, 0.29, -0.55), cyan, true)
	add("Barrel", V(0.2, 0.2, 0.3), V(0, 0.28, -1.17), black)
	add("Compensator", V(0.34, 0.36, 0.16), V(0, 0.24, -1.36), pale)
	add("UnderRail", V(0.2, 0.14, 0.5), V(0, -0.14, -0.72), red)
	for i = 0, 2 do
		add("RailTooth", V(0.22, 0.06, 0.09), V(0, -0.24, -0.55 - i * 0.18), black)
	end
	add("Grip", V(0.28, 0.72, 0.38), V(0, -0.38, 0.08), black, false, -13)
	both("GripPanel", V(0.03, 0.48, 0.24), V(0.15, -0.38, 0.08), red, false, -13)
	add("Base", V(0.34, 0.1, 0.46), V(0, -0.76, 0.17), pale, false, -13)
	add("GuardBottom", V(0.08, 0.05, 0.42), V(0, -0.33, -0.34), black)
	add("GuardFront", V(0.08, 0.26, 0.06), V(0, -0.21, -0.55), black)
	add("Trigger", V(0.06, 0.18, 0.06), V(0, -0.17, -0.26), red, false, 15)
	add("Hammer", V(0.1, 0.16, 0.12), V(0, 0.42, 0.26), black, false, -30)
	add("RearSight", V(0.2, 0.1, 0.1), V(0, 0.55, 0.12), black)
	add("FrontSight", V(0.07, 0.12, 0.1), V(0, 0.56, -0.95), black)
	add("SightDot", V(0.05, 0.04, 0.02), V(0, 0.6, -0.89), hot, true)
	return l
end

local function shotgun()
	local l, add, both = builder()
	add("Receiver", V(0.54, 0.6, 1.15), V(0, 0.22, -0.4), gunmetal)
	add("ReceiverCap", V(0.46, 0.14, 1.0), V(0, 0.58, -0.45), steel)
	both("SidePlate", V(0.05, 0.36, 0.8), V(0.29, 0.22, -0.4), steel)
	for i = 0, 2 do
		both("Shell", V(0.07, 0.24, 0.11), V(0.33, 0.22, -0.18 - i * 0.22), red)
		both("ShellCap", V(0.075, 0.07, 0.115), V(0.33, 0.36, -0.18 - i * 0.22), amber, true)
	end
	both("Barrel2", V(0.22, 0.22, 1.7), V(0.13, 0.38, -1.8), black)
	add("Barrel", V(0.14, 0.14, 1.75), V(0, 0.38, -1.82), gunmetal)
	add("BandRear", V(0.6, 0.36, 0.14), V(0, 0.36, -1.06), pale)
	add("BandFront", V(0.6, 0.36, 0.18), V(0, 0.36, -2.55), pale)
	add("Bead", V(0.07, 0.1, 0.07), V(0, 0.59, -2.55), amber, true)
	add("Tube", V(0.22, 0.2, 1.55), V(0, 0.08, -1.72), black)
	add("Pump", V(0.5, 0.34, 0.75), V(0, -0.02, -1.6), red)
	for i = 0, 3 do
		add("PumpRib", V(0.54, 0.38, 0.07), V(0, -0.02, -1.36 - i * 0.16), black)
	end
	add("Grip", V(0.28, 0.62, 0.34), V(0, -0.34, 0.06), black, false, -18)
	add("Guard", V(0.1, 0.06, 0.45), V(0, -0.24, -0.27), black)
	add("Trigger", V(0.06, 0.17, 0.06), V(0, -0.13, -0.22), pale, false, 15)
	add("Neck", V(0.34, 0.3, 0.6), V(0, 0.18, 0.38), steel, false, 18)
	add("Stock", V(0.36, 0.42, 0.75), V(0, 0.0, 0.95), red)
	both("StockSlot", V(0.02, 0.1, 0.45), V(0.185, 0.02, 0.95), black)
	add("CheekRest", V(0.3, 0.1, 0.55), V(0, 0.26, 0.98), black)
	add("ButtPlate", V(0.42, 0.72, 0.14), V(0, -0.04, 1.4), pale)
	add("RearSight", V(0.24, 0.12, 0.14), V(0, 0.71, -0.05), black)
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
		part.Name = spec.name
		part.Size = spec.size * SCALE
		part.CFrame = grip * CFrame.new(spec.pos * SCALE) * CFrame.Angles(math.rad(spec.tilt), 0, 0)
		part.Color = spec.color
		part.Material = if spec.glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Massless = true
		part.CastShadow = false
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = hand
		weld.Part1 = part
		weld.Parent = part
		part.Parent = model
	end
	return model
end
