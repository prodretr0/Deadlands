-- The 3D lobby behind the menu: a neon hangar with the player's avatar on a platform, arcade cabinets, and a city
-- outside the window. The models come from Blender (see Kit). It only exists on this player's screen, far above
-- the arena, and is removed during a round.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Gear = require(ReplicatedStorage:WaitForChild("EquipmentConfig"))
local buildWeapon = require(ReplicatedStorage:WaitForChild("WeaponModels"))
local Neon = require(script.Parent:WaitForChild("Neon"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Avatar = require(script.Parent:WaitForChild("LobbyAvatar"))
local CYAN, PINK, YELLOW = Neon.CYAN, Neon.PINK, Neon.YELLOW
local Material = Enum.Material
local player = Players.LocalPlayer

local Stage = { haze = 0, spin = 0 } -- haze: 0 to 1, extra fog for the intro. spin: how far the player has turned the avatar
local HOME = CFrame.new(0, 1500, 0) -- where the menu camera stands
local FLOOR = -4.3
local FEET = CFrame.new(0, FLOOR + 0.83, -12.5) -- the top of the platform
Stage.HOME = HOME

local folder = Instance.new("Folder")
folder.Name = "ArcadeStage"
Avatar.load(folder)

local function part(size, at, color, material)
	local new = Instance.new("Part")
	new.Anchored = true
	new.CanCollide, new.CanQuery, new.CanTouch, new.CastShadow = false, false, false, false
	new.Size, new.CFrame, new.Color, new.Material = size, HOME * at, color, material
	new.Parent = folder
	return new
end

local function lamp(at, color, range, brightness, shadows)
	local holder = part(Vector3.one * 0.05, at, color, Material.SmoothPlastic)
	holder.Transparency = 1
	return holder, Neon.make("PointLight", { Color = color, Range = range, Brightness = brightness, Shadows = shadows == true }, holder)
end

local function model(name, at, scale, colors)
	return Kit.build(name, folder, HOME * at, Vector3.one * scale, colors)
end
local function turned(x, y, z, degrees) return CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(degrees or 0), 0) end

---------------------------------------------------------------- the hangar

local WALL = Color3.fromRGB(20, 16, 42)
model("Floor", CFrame.new(0, FLOOR, -14), 0.5).parts.Metal.Material = Material.DiamondPlate
local window = model("Window", CFrame.new(0, FLOOR, -36), 0.5, { Neon = PINK })
part(Vector3.new(1, 26, 46), CFrame.new(-33.5, FLOOR + 12, -14), WALL, Material.Metal)
part(Vector3.new(1, 26, 46), CFrame.new(33.5, FLOOR + 12, -14), WALL, Material.Metal)
part(Vector3.new(68, 26, 1), CFrame.new(0, FLOOR + 12, 9), WALL, Material.Metal)
part(Vector3.new(68, 1, 46), CFrame.new(0, FLOOR + 25, -14), WALL, Material.Metal)
model("Truss", CFrame.new(0, FLOOR + 14, -26), 0.6)
model("Truss", CFrame.new(0, FLOOR + 14, -8), 0.6, { Neon = PINK })
local platform = model("Platform", FEET * CFrame.new(0, -0.83, 0), 0.72)

local screens = {}
local SCREEN_COLORS = { CYAN, PINK, YELLOW, Neon.LIME, Color3.fromRGB(150, 110, 255) }
local function lit(built, offset) table.insert(screens, { part = built.parts.Screen, offset = offset }) end
for i, spot in { { -6.9, -19, 34 }, { -11.2, -21.5, 40 }, { -15.4, -24.5, 46 }, { -19.4, -28, 52 }, { 15.6, -25.5, -42 }, { 19.6, -29, -50 } } do
	lit(model("Cabinet", turned(spot[1], FLOOR, spot[2], spot[3]), 0.42, { Neon = if i % 2 == 0 then PINK else CYAN }), i * 1.7)
end
lit(model("Console", turned(7.6, FLOOR, -19.5, -26), 0.44, { Neon = YELLOW }), 0.6)

---------------------------------------------------------------- outside the window

model("City", CFrame.new(0, FLOOR - 28, -165), 0.7, { Dark = Color3.fromRGB(13, 10, 28) }).parts.Dark.Material = Material.SmoothPlastic
-- the sun: stripes that get thinner toward the horizon
for i = 0, 9 do
	local y = 58 - i * 7
	part(Vector3.new(math.sqrt(62 ^ 2 - math.min(y ^ 2, 61 ^ 2)) * 2, 6.6 - i * 0.55, 1), CFrame.new(14, y + 16, -330), Color3.fromRGB(190, 60, 50):Lerp(Color3.fromRGB(140, 16, 120), i / 9), Material.Neon)
end
local HOLO = CFrame.new(34, FLOOR - 9, -88)
local rings = model("Hologram", HOLO, 0.8)
local map = model("HologramMap", HOLO, 1.1, { Neon = PINK })
local emblem = model("Emblem", HOLO * CFrame.new(0, 13, 0), 0.7, { Metal = Color3.fromRGB(150, 160, 230) })
for _, glow in { rings.parts.Neon, map.parts.Neon } do glow.Transparency = 0.25 end
local flyers = {}
for i = 1, 4 do
	flyers[i] = { model = model("Flyer", CFrame.new(), 1.1, { Neon = if i % 2 == 0 then PINK else YELLOW }), speed = 9 + i * 2.6, height = -4 + i * 5.5, far = -72 - i * 15, start = i * 47, way = if i % 2 == 0 then 1 else -1 }
end

---------------------------------------------------------------- light

lamp(CFrame.new(-2.6, 2.4, -5.5), Color3.fromRGB(255, 232, 210), 11, 1.15, true) -- on the avatar
local rimLeft, rimLeftLight = lamp(FEET * CFrame.new(-4.2, 4.5, -3), CYAN, 13, 5)
local rimRight, rimRightLight = lamp(FEET * CFrame.new(4.2, 4.5, -3), PINK, 13, 5)
lamp(FEET * CFrame.new(0, 0.5, 2.6), CYAN, 6, 0.5)
lamp(CFrame.new(0, 7, -24), Color3.fromRGB(110, 80, 255), 34, 0.55)
lamp(CFrame.new(-17, 5, -22), PINK, 22, 0.75)
lamp(CFrame.new(17, 5, -22), CYAN, 22, 0.75)
-- two lights that sweep across the plates
local sweepers = {}
for i, color in { CYAN, PINK } do sweepers[i] = lamp(CFrame.new(), color, 5.5, 1.1) end
local key = lamp(CFrame.new(), Color3.fromRGB(225, 220, 255), 9, 0.28)

-- dust drifting through the light
local air = part(Vector3.new(26, 11, 16), CFrame.new(0, 1, -17), WALL, Material.SmoothPlastic)
air.Transparency = 1
Neon.make("ParticleEmitter", { Texture = "rbxasset://textures/particles/sparkles_main.dds", Rate = 9, Lifetime = NumberRange.new(5, 8), Speed = NumberRange.new(0.2, 0.6), SpreadAngle = Vector2.new(180, 180),
	Size = NumberSequence.new(0.09), LightEmission = 1, Color = ColorSequence.new(CYAN, PINK), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.4), NumberSequenceKeypoint.new(1, 1) }) }, air)

-- Night, on this player's screen only. The map's own look (MapLook) comes back when a round starts.
local MapLook = require(script.Parent:WaitForChild("MapLook"))
local NIGHT = {
	[Lighting] = { ClockTime = 0, Brightness = 0, Ambient = Color3.fromRGB(74, 66, 108), OutdoorAmbient = Color3.fromRGB(74, 66, 108), EnvironmentDiffuseScale = 0, EnvironmentSpecularScale = 0.35 },
}
local fog = Lighting:FindFirstChildOfClass("Atmosphere")
if fog then NIGHT[fog] = { Density = 0.3, Haze = 1.2, Glare = 0, Color = Color3.fromRGB(70, 46, 120), Decay = Color3.fromRGB(38, 20, 80) } end
local day
local function setNight(on)
	if on == (day ~= nil) then return end
	if on then
		MapLook.clear()
		day = {}
		for item, look in NIGHT do
			day[item] = {}
			for name, value in look do
				day[item][name] = item[name]
				item[name] = value
			end
		end
	else
		for item, look in day do
			for name, value in look do item[name] = value end
		end
		day = nil
		MapLook.apply()
	end
end

---------------------------------------------------------------- the showcase on the loadout screen

local base = Kit.build("Platform", folder)
local baseScale = 0
local spot = lamp(CFrame.new(), Neon.WHITE, 7, 1.3)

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
local shownKey, item, itemLength, itemHeight, appear = nil, nil, 1, 1, 1

-- kind is "gun" or "gear"
function Stage.show(kind, index)
	local new = kind .. index
	if new == shownKey then return end
	shownKey = new
	if item then item:Destroy() end
	if kind == "gun" then
		item = buildWeapon(index, Neon.make("Part", { Size = Vector3.new(1, 2, 1), CFrame = CFrame.new(), Anchored = true }))
	else
		item = gadget(index)
	end
	for _, piece in item:GetDescendants() do
		if piece:IsA("BasePart") then
			piece.Anchored = true
			piece.CanCollide, piece.CanQuery, piece.CanTouch, piece.CastShadow = false, false, false, false
			if piece.Material ~= Material.Neon then piece.Material = Material.Metal end
		elseif piece:IsA("JointInstance") or piece:IsA("WeldConstraint") then
			piece:Destroy()
		end
	end
	item.WorldPivot = CFrame.identity -- or the box would be measured along the gun instead of along the world
	local center, size = item:GetBoundingBox()
	item.PrimaryPart = nil
	item.WorldPivot = CFrame.new(center.Position)
	itemLength, itemHeight = size.Y, size.Z
	appear = 0
	item.Parent = folder
end

---------------------------------------------------------------- every frame

-- each menu screen looks at the room from its own angle
local VIEWS = {
	home = { yaw = 0, x = 0, y = 0, z = 0 }, loadout = { yaw = 30, x = -5, y = 0.4, z = -3 }, settings = { yaw = -26, x = 6, y = 0.4, z = -4 },
}
local view = { yaw = 0, x = 0, y = 0, z = 0 }
local showX, showY, showWide = 0, 0, 1
local fullHeight -- of the whole display, in pixels

-- Puts the menu camera somewhere at once, so that it glides home from there.
function Stage.from(x, y, z, yaw) view = { yaw = yaw, x = x, y = y, z = z } end

-- showcase is { x, y, width } in screen pixels from the centre plus the height of the display, or nil to leave it off screen.
-- shot replaces the menu camera: { at = CFrame from HOME, fov, pose, yaw = where the avatar faces }.
function Stage.update(camera, screen, showcase, dt, still, shot)
	folder.Parent = workspace
	setNight(true)
	if fog then fog.Density = 0.3 + Stage.haze * 0.45 end
	local now = if still then 0 else os.clock()
	local goal = VIEWS[screen] or VIEWS.home
	local ease = if still then 1 else 1 - math.exp(-4.5 * dt)
	for name, value in goal do view[name] += (value - view[name]) * ease end
	camera.CameraType = Enum.CameraType.Scriptable
	local eye
	if shot then
		eye = HOME * shot.at
		camera.FieldOfView = shot.fov
	else
		eye = HOME * CFrame.new(view.x + math.sin(now * 0.23) * 0.22, view.y + math.sin(now * 0.31) * 0.1, view.z) * CFrame.Angles(0, math.rad(view.yaw + math.sin(now * 0.17) * 0.8), 0)
		camera.FieldOfView = 40
	end
	camera.CFrame = eye
	camera.Focus = eye * CFrame.new(0, 0, -12)

	-- the avatar watches the pointer
	local screenSize = camera.ViewportSize
	local pointer = UserInputService:GetMouseLocation()
	local toward = if shot or UserInputService.PreferredInput ~= Enum.PreferredInput.KeyboardAndMouse then Vector2.zero
		else Vector2.new(math.clamp(pointer.X / screenSize.X * 2 - 1, -1, 1), math.clamp(1 - pointer.Y / screenSize.Y * 2, -1, 1))
	local facing = if shot then shot.yaw else math.pi + 0.3 + Stage.spin
	Avatar.update(HOME * FEET * CFrame.Angles(0, facing, 0), if shot then shot.pose else "hold", player:GetAttribute("Primary") or 1, toward, dt, still)

	for _, screenPart in screens do
		local t = (now * 0.35 + screenPart.offset) % #SCREEN_COLORS
		local from, to = SCREEN_COLORS[math.floor(t) + 1], SCREEN_COLORS[(math.floor(t) + 1) % #SCREEN_COLORS + 1]
		screenPart.part.Color = from:Lerp(to, math.clamp((t % 1) * 4 - 3, 0, 1)):Lerp(WALL, 0.4 + 0.1 * math.sin(now * 9 + screenPart.offset))
	end
	local pulse = 0.5 + 0.5 * math.sin(now * 1.6)
	platform.parts.Neon.Color = CYAN:Lerp(PINK, pulse)
	rimLeftLight.Brightness, rimRightLight.Brightness = 2.4 + pulse * 1.4, 3.8 - pulse * 1.4
	rings.move(HOME * HOLO * CFrame.Angles(0, now * 0.3, 0))
	map.move(HOME * HOLO * CFrame.new(0, 0.4 + math.sin(now) * 0.3, 0) * CFrame.Angles(0, -now * 0.2, 0))
	emblem.move(HOME * HOLO * CFrame.new(0, 13 + math.sin(now * 0.9) * 0.6, 0) * CFrame.Angles(0, now * 0.6, 0))
	for _, flyer in flyers do
		local along = (now * flyer.speed + flyer.start) % 190 - 95
		flyer.model.move(HOME * CFrame.new(along * flyer.way, flyer.height + math.sin(now + flyer.start) * 0.8, flyer.far) * CFrame.Angles(0, if flyer.way > 0 then 0 else math.pi, 0))
	end
	sweepers[1].CFrame = eye * CFrame.new(math.sin(now * 0.55) * 3.8, 1 + math.cos(now * 0.4) * 1.2, -4.4)
	sweepers[2].CFrame = eye * CFrame.new(-math.sin(now * 0.47 + 1) * 3.8, -1 + math.cos(now * 0.6), -4.3)
	key.CFrame = eye * CFrame.new(-1.5, 2.5, -1.5)

	if showcase then fullHeight = showcase[4] end
	local pixel = 2 * math.tan(math.rad(20)) / (fullHeight or screenSize.Y)
	if showcase then
		showX += (showcase[1] - showX) * ease
		showY += (showcase[2] - showY) * ease
		showWide += (showcase[3] - showWide) * ease
	else
		showY += (screenSize.Y - showY) * ease
	end
	local depth = 9
	local wide = showWide * pixel * depth
	local center = eye * CFrame.new(showX * pixel * depth, -showY * pixel * depth, -depth)
	local under = center * CFrame.new(0, -wide * 0.36, 0) * CFrame.Angles(math.rad(8), now * 0.25, 0)
	local scale = math.max(wide * 0.05, 0.001)
	if math.abs(scale - baseScale) > 0.0005 then
		baseScale = scale
		for role, mesh in base.parts do mesh.Size = ReplicatedStorage.MenuKit.Platform[role].Size * scale end
	end
	for role, mesh in base.parts do mesh.CFrame = under * Kit.FLIP * CFrame.new(ReplicatedStorage.MenuKit.Platform[role]:GetAttribute("Offset") * scale) end
	spot.CFrame = center * CFrame.new(-0.8, 1.8, 2.4)
	if item then
		appear += (1 - appear) * (if still then 1 else 1 - math.exp(-9 * dt))
		-- long guns fill the width, tall gear stops between its name and the pad
		item:ScaleTo(math.max(math.min(wide * 0.8 / itemLength, wide * 0.52 / itemHeight) * (0.55 + 0.45 * appear), 0.01))
		local turn = math.pi / 2 + math.sin(now * 0.6) * 0.6 + (1 - appear) * 2.4
		item:PivotTo(center * CFrame.new(0, math.sin(now * 1.1) * wide * 0.012, 0) * CFrame.Angles(0, turn, 0) * UPRIGHT)
	end
end

function Stage.hide()
	folder.Parent = nil
	setNight(false)
end

return Stage
