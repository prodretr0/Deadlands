-- The 3D arcade behind the menu: metal floor, synthwave sun, cabinets, moving neon lights and the showcase.
-- It only exists on this player's screen, far above the arena, and is removed during a round.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Gear = require(ReplicatedStorage:WaitForChild("EquipmentConfig"))
local buildWeapon = require(ReplicatedStorage:WaitForChild("WeaponModels"))
local Neon = require(script.Parent:WaitForChild("Neon"))
local CYAN, PINK, YELLOW = Neon.CYAN, Neon.PINK, Neon.YELLOW
local Material = Enum.Material

local Stage = {}
local HOME = CFrame.new(0, 1500, 0) -- where the menu camera stands
local FLOOR = -12.5 -- low enough that the floor never cuts through the menu plates

local folder = Instance.new("Folder")
folder.Name = "ArcadeStage"

local function part(size, at, color, material, parent)
	local new = Instance.new("Part")
	new.Anchored = true
	new.CanCollide, new.CanQuery, new.CanTouch, new.CastShadow = false, false, false, false
	new.Size, new.CFrame, new.Color, new.Material = size, HOME * at, color, material
	new.Parent = parent or folder
	return new
end

local function light(parent, color, range, brightness)
	return Neon.make("PointLight", { Color = color, Range = range, Brightness = brightness, Shadows = false }, parent)
end

---------------------------------------------------------------- the room

local NAVY, BLACK = Color3.fromRGB(38, 32, 78), Color3.fromRGB(16, 13, 36)
part(Vector3.new(190, 1, 150), CFrame.new(0, FLOOR - 0.5, -40), Color3.fromRGB(34, 28, 70), Material.DiamondPlate).Reflectance = 0.12
-- walls and a roof keep the sun out
for _, wall in {
	{ Vector3.new(190, 80, 2), CFrame.new(0, 25, -112) }, { Vector3.new(190, 80, 2), CFrame.new(0, 25, 34) },
	{ Vector3.new(2, 80, 150), CFrame.new(-94, 25, -40) }, { Vector3.new(2, 80, 150), CFrame.new(94, 25, -40) },
	{ Vector3.new(190, 2, 150), CFrame.new(0, 62, -40) },
} do
	part(wall[1], wall[2], BLACK, Material.Metal).CastShadow = true
end

-- the sun: stripes that get thinner toward the horizon
for i = 0, 8 do
	local y = 25 - i * 3.6
	local half = math.sqrt(math.max(28 ^ 2 - (y - 0) ^ 2, 1))
	part(Vector3.new(half * 2, 3.4 - i * 0.3, 0.4), CFrame.new(0, y - 2, -108), Color3.fromRGB(150, 34, 60):Lerp(Color3.fromRGB(120, 16, 110), i / 8), Material.Neon)
end
local glow = part(Vector3.one, CFrame.new(0, 6, -92), PINK, Material.Neon)
glow.Transparency = 1
light(glow, PINK, 60, 3)

-- floor grid: lines away from the camera stand still, lines across roll toward it
for i = -9, 9 do
	part(Vector3.new(0.14, 0.06, 118), CFrame.new(i * 9, FLOOR + 0.04, -50), PINK:Lerp(BLACK, 0.45), Material.Neon)
end
local rolling = {}
for i = 1, 13 do
	rolling[i] = part(Vector3.new(180, 0.06, 0.14), CFrame.new(0, FLOOR + 0.04, 0), PINK:Lerp(BLACK, 0.45), Material.Neon)
end

-- arcade cabinets down both sides
local screens = {}
local SCREEN_COLORS = { CYAN, PINK, YELLOW, Neon.LIME, Color3.fromRGB(150, 110, 255) }
for side = -1, 1, 2 do
	for i = 1, 4 do
		local at = CFrame.new(side * (31 + i * 5), FLOOR, -34 - i * 15) * CFrame.Angles(0, side * math.rad(-62), 0)
		part(Vector3.new(9, 18, 7), at * CFrame.new(0, 9, 0), NAVY, Material.Metal)
		part(Vector3.new(9.4, 2.6, 8), at * CFrame.new(0, 18.6, 0), Color3.fromRGB(70, 60, 130), Material.DiamondPlate)
		part(Vector3.new(9, 1, 4), at * CFrame.new(0, 7, 4.6) * CFrame.Angles(math.rad(15), 0, 0), Color3.fromRGB(80, 76, 110), Material.Metal)
		part(Vector3.new(0.3, 18, 0.3), at * CFrame.new(-4.6, 9, 3.6), if i % 2 == 0 then CYAN else PINK, Material.Neon)
		part(Vector3.new(0.3, 18, 0.3), at * CFrame.new(4.6, 9, 3.6), if i % 2 == 0 then CYAN else PINK, Material.Neon)
		local screen = part(Vector3.new(7, 5.6, 0.2), at * CFrame.new(0, 12, 3.7), CYAN, Material.Neon)
		table.insert(screens, { part = screen, offset = i * 1.7 + side })
	end
end

-- dust drifting through the light
local air = part(Vector3.new(60, 24, 30), CFrame.new(0, 2, -45), BLACK, Material.SmoothPlastic)
air.Transparency = 1
Neon.make("ParticleEmitter", { Texture = "rbxasset://textures/particles/sparkles_main.dds", Rate = 9, Lifetime = NumberRange.new(5, 8), Speed = NumberRange.new(0.4, 1.2), SpreadAngle = Vector2.new(180, 180),
	Size = NumberSequence.new(0.22), LightEmission = 1, Color = ColorSequence.new(CYAN, PINK), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.4), NumberSequenceKeypoint.new(1, 1) }) }, air)

-- two lights that sweep across the plates
local sweepers = {}
for i, color in { CYAN, PINK } do
	local lamp = part(Vector3.one * 0.1, CFrame.new(), color, Material.Neon)
	lamp.Transparency = 1
	light(lamp, color, 18, 3.2)
	sweepers[i] = lamp
end
local key = part(Vector3.one * 0.1, CFrame.new(), Neon.WHITE, Material.Neon)
key.Transparency = 1
light(key, Color3.fromRGB(235, 230, 255), 48, 1.5)

---------------------------------------------------------------- the showcase

local base = part(Vector3.new(0.8, 9, 9), CFrame.new(), Color3.fromRGB(70, 64, 120), Material.DiamondPlate)
base.Shape = Enum.PartType.Cylinder
local rim = part(Vector3.new(0.3, 9.5, 9.5), CFrame.new(), CYAN, Material.Neon)
rim.Shape = Enum.PartType.Cylinder
local spokes = {}
for i = 1, 6 do spokes[i] = part(Vector3.new(1.5, 0.12, 0.35), CFrame.new(), PINK, Material.Neon) end
local spot = part(Vector3.one * 0.1, CFrame.new(), Neon.WHITE, Material.Neon)
spot.Transparency = 1
light(spot, Neon.WHITE, 16, 1)

-- gadget icons built from blocks; up is -Z and across is Y, the same way round as the guns
local function gadget(index)
	local model = Instance.new("Model")
	local color, black, pale = Gear[index].Color, Color3.fromRGB(20, 28, 38), Color3.fromRGB(168, 164, 150)
	local function add(size, position, tint, lit, roll)
		Neon.make("Part", { Size = size, CFrame = CFrame.new(position) * CFrame.Angles(math.rad(roll or 0), 0, 0), Color = tint, Material = if lit then Material.Neon else Material.Metal }, model)
	end
	local name = Gear[index].Name
	if name == "Grenade" then
		add(Vector3.new(1, 1.3, 1.3), Vector3.zero, black)
		add(Vector3.new(1.1, 1.4, 0.3), Vector3.zero, color, true)
		add(Vector3.new(0.6, 0.6, 0.35), Vector3.new(0, 0, -0.8), pale)
		add(Vector3.new(0.2, 0.9, 0.2), Vector3.new(0, 0.35, -1), pale, false, 20)
	elseif name == "Damage Boost" then
		add(Vector3.new(0.7, 0.9, 1.8), Vector3.zero, black)
		add(Vector3.new(0.8, 0.45, 1.3), Vector3.zero, color, true)
		add(Vector3.new(0.6, 0.6, 0.35), Vector3.new(0, 0, -1.05), pale)
		add(Vector3.new(0.6, 0.6, 0.35), Vector3.new(0, 0, 1.05), pale)
	elseif name == "Shield" then
		for _, roll in { 0, 60, 120 } do add(Vector3.new(0.3, 2.3, 1.3), Vector3.zero, black, false, roll) end
		add(Vector3.new(0.5, 1, 1), Vector3.zero, color, true)
	elseif name == "Light Dash" then
		for i = -1, 1 do
			add(Vector3.new(0.4, 0.3, 1.1), Vector3.new(0, i * 0.75, -0.33), color, true, 40)
			add(Vector3.new(0.4, 0.3, 1.1), Vector3.new(0, i * 0.75, 0.33), color, true, -40)
		end
	else
		add(Vector3.new(0.8, 1.2, 2), Vector3.zero, black)
		add(Vector3.new(0.9, 0.35, 1.5), Vector3.zero, color, true)
		for i = -2, 2 do add(Vector3.new(0.95, 1.4, 0.12), Vector3.new(0, 0, i * 0.42), pale) end
	end
	return model
end

local UPRIGHT = CFrame.Angles(math.pi / 2, 0, 0) -- models are built lying down
local shownKey, model, modelLength, appear = nil, nil, 1, 1

-- kind is "gun" or "gear"
function Stage.show(kind, index)
	local new = kind .. index
	if new == shownKey then return end
	shownKey = new
	if model then model:Destroy() end
	if kind == "gun" then
		model = buildWeapon(index, Neon.make("Part", { Size = Vector3.new(1, 2, 1), CFrame = CFrame.new(), Anchored = true }))
	else
		model = gadget(index)
	end
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide, item.CanQuery, item.CanTouch, item.CastShadow = false, false, false, false
			if item.Material ~= Material.Neon then item.Material = Material.Metal end
		elseif item:IsA("JointInstance") or item:IsA("WeldConstraint") then
			item:Destroy()
		end
	end
	local center, size = model:GetBoundingBox()
	model.PrimaryPart = nil
	model.WorldPivot = CFrame.new(center.Position)
	modelLength = math.max(size.Y, size.Z)
	appear = 0
	model.Parent = folder
end

---------------------------------------------------------------- every frame

-- each menu screen looks at the room from its own angle
local VIEWS = {
	home = { yaw = 0, x = 0, y = 0 }, loadout = { yaw = -20, x = 10, y = 1 }, settings = { yaw = 22, x = -10, y = 2 },
}
local yaw, x, y = 0, 0, 0
local showX, showY, showWide = 0, 0, 1

-- showcase is { x, y, width } in screen pixels from the centre, or nil to leave it off screen
function Stage.update(camera, screen, showcase, dt, still)
	folder.Parent = workspace
	local now = if still then 0 else os.clock()
	local view = VIEWS[screen]
	local ease = if still then 1 else 1 - math.exp(-5 * dt)
	yaw += (view.yaw - yaw) * ease
	x += (view.x - x) * ease
	y += (view.y - y) * ease
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 40
	local eye = HOME * CFrame.new(x + math.sin(now * 0.23) * 0.9, y + math.sin(now * 0.31) * 0.4, 0) * CFrame.Angles(math.rad(-1.5), math.rad(yaw + math.sin(now * 0.17) * 1.2), 0)
	camera.CFrame = eye
	camera.Focus = eye * CFrame.new(0, 0, -24)

	for i, line in rolling do
		local depth = ((i - 1) * 9 + now * 6) % 117
		line.CFrame = HOME * CFrame.new(0, FLOOR + 0.05, -108 + depth)
	end
	for _, screenPart in screens do
		local t = (now * 0.35 + screenPart.offset) % #SCREEN_COLORS
		local from, to = SCREEN_COLORS[math.floor(t) + 1], SCREEN_COLORS[(math.floor(t) + 1) % #SCREEN_COLORS + 1]
		screenPart.part.Color = from:Lerp(to, math.clamp((t % 1) * 4 - 3, 0, 1)):Lerp(BLACK, 0.35 + 0.12 * math.sin(now * 9 + screenPart.offset))
	end
	sweepers[1].CFrame = eye * CFrame.new(math.sin(now * 0.55) * 15, 4 + math.cos(now * 0.4) * 5, -18)
	sweepers[2].CFrame = eye * CFrame.new(-math.sin(now * 0.47 + 1) * 15, -4 + math.cos(now * 0.6) * 4, -17)
	key.CFrame = eye * CFrame.new(-6, 10, -6)

	local pixel = 2 * math.tan(math.rad(20)) / camera.ViewportSize.Y
	if showcase then
		showX += (showcase[1] - showX) * ease
		showY += (showcase[2] - showY) * ease
		showWide += (showcase[3] - showWide) * ease
	else
		showY += (camera.ViewportSize.Y - showY) * ease
	end
	local depth = 27
	local wide = showWide * pixel * depth
	local center = eye * CFrame.new(showX * pixel * depth, -showY * pixel * depth, -depth)
	local under = center * CFrame.new(0, -wide * 0.3, 0) * CFrame.Angles(math.rad(6), 0, 0)
	local size = wide * 0.62
	base.Size, rim.Size = Vector3.new(size * 0.07, size, size), Vector3.new(size * 0.03, size * 1.05, size * 1.05)
	base.CFrame = under * CFrame.new(0, -size * 0.05, 0) * CFrame.Angles(0, 0, math.pi / 2)
	rim.CFrame = under * CFrame.new(0, -size * 0.06, 0) * CFrame.Angles(0, 0, math.pi / 2)
	for i, spoke in spokes do
		spoke.Size = Vector3.new(size * 0.18, size * 0.012, size * 0.035)
		spoke.CFrame = under * CFrame.Angles(0, now * 0.7 + i * math.pi / 3, 0) * CFrame.new(size * 0.33, -size * 0.012, 0)
	end
	spot.CFrame = center * CFrame.new(-2, 5, 6)
	if model then
		appear += (1 - appear) * (if still then 1 else 1 - math.exp(-9 * dt))
		model:ScaleTo(math.max(wide * 0.8 / modelLength * (0.55 + 0.45 * appear), 0.01))
		local turn = math.pi / 2 + math.sin(now * 0.6) * 0.6 + (1 - appear) * 2.4
		model:PivotTo(center * CFrame.new(0, math.sin(now * 1.1) * wide * 0.012, 0) * CFrame.Angles(0, turn, 0) * UPRIGHT)
	end
end

function Stage.hide()
	folder.Parent = nil
end

return Stage
