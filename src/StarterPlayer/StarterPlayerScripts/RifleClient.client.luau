--!strict
-- Aiming, touch controls and gun effects. Cosmetic only: the simulation decides what happens.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Weapons = require(ReplicatedStorage:WaitForChild("WeaponConfig")) :: { any }
local Sfx = require(script.Parent:WaitForChild("Sfx")) :: any
local Device = require(script.Parent:WaitForChild("Device")) :: any
local Neon = require(script.Parent:WaitForChild("Neon")) :: any

local player = Players.LocalPlayer
local context = player:WaitForChild("GameplayContext")
local Match = ReplicatedStorage:WaitForChild("Match")
local aimBinding = context:WaitForChild("AimAction"):WaitForChild("Scriptable") :: InputBinding
local fireAction = context:WaitForChild("FireAction") :: InputAction

local gui = Instance.new("ScreenGui")
gui.Name = "RifleHud"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

-- the crosshair opens with the gun's spread, recoil and movement; the X marks a hit
local function bar(parent: Instance, color: Color3): Frame
	local item = Instance.new("Frame")
	item.AnchorPoint = Vector2.new(0.5, 0.5)
	item.BackgroundColor3 = color
	item.BorderSizePixel = 0
	item.Parent = parent
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(12, 10, 30)
	stroke.Transparency = 0.3
	stroke.Parent = item
	return item
end
local cross = Instance.new("Frame")
cross.Name = "Crosshair"
cross.Size = UDim2.new()
cross.BackgroundTransparency = 1
cross.Parent = gui
local dot = bar(cross, Color3.new(1, 1, 1))
dot.Size = UDim2.fromOffset(3, 3)
local ticks: { Frame }, marks: { Frame } = {}, {}
for i = 1, 4 do
	ticks[i] = bar(cross, Color3.fromRGB(40, 235, 255))
	ticks[i].Size = if i <= 2 then UDim2.fromOffset(9, 2) else UDim2.fromOffset(2, 9)
	marks[i] = bar(cross, Color3.new(1, 1, 1))
	marks[i].Size = UDim2.fromOffset(12, 3)
	marks[i].Rotation = if i % 2 == 0 then -45 else 45
end
local gap, headHit = 8, false

---------------------------------------------------------------- touch controls

local isTouch = Device.touch

-- Offsets are from the bottom right corner, arranged around Roblox's jump button on a phone.
-- toggle: tap for on, tap again for off, so nobody needs three thumbs.
type Button = { text: string, x: number, y: number, size: number, action: string, toggle: boolean? }
local LAYOUT: { Button } = {
	{ text = "FIRE", x = -155, y = -70, size = 80, action = "FireAction" },
	{ text = "AIM", x = -60, y = -145, size = 64, action = "AimDownAction", toggle = true },
	{ text = "RELOAD", x = -137, y = -157, size = 60, action = "ReloadAction" },
	{ text = "CROUCH", x = -227, y = -112, size = 60, action = "CrouchAction", toggle = true },
	{ text = "GEAR", x = -240, y = -40, size = 60, action = "EquipmentAction" },
	{ text = "SPRINT", x = -60, y = -221, size = 60, action = "SprintAction", toggle = true },
	{ text = "SWAP", x = -133, y = -231, size = 60, action = "NextWeaponAction" },
}
local toggles: { [string]: (boolean) -> () } = {}
local toggled: { [string]: boolean } = {}
local touchButtons: { { button: TextButton, spec: Button } } = {}

for _, spec in LAYOUT do
	local button = Instance.new("TextButton")
	button.Name = spec.action
	button.Text = spec.text
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.BackgroundColor3 = Color3.fromRGB(24, 20, 54)
	button.BackgroundTransparency = 0.35
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Font = Enum.Font.Arcade
	button.AutoButtonColor = not spec.toggle
	button.Selectable = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = button
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(120, 110, 170))
	gradient.Parent = button
	button.Parent = gui
	local _, paint = Neon.edge(button, if spec.action == "FireAction" then Neon.PINK else Neon.CYAN)
	local action = context:WaitForChild(spec.action) :: InputAction
	if spec.toggle then
		local binding = action:WaitForChild("Scriptable") :: InputBinding
		toggles[spec.action] = function(on)
			if toggled[spec.action] == on then return end
			toggled[spec.action] = on
			binding:Fire(on)
			button.BackgroundColor3 = if on then Color3.fromRGB(255, 45, 170) else Color3.fromRGB(24, 20, 54)
			paint(if on then Neon.YELLOW else Neon.CYAN)
		end
		button.Activated:Connect(function()
			local on = not toggled[spec.action]
			-- aiming and sprinting cancel each other, as they do on a keyboard
			if on and spec.action == "SprintAction" then
				toggles.AimDownAction(false)
				toggles.CrouchAction(false)
			elseif on and spec.action == "AimDownAction" then
				toggles.SprintAction(false)
			end
			toggles[spec.action](on)
			-- crouching out of a sprint slides, then ends the sprint
			if on and spec.action == "CrouchAction" then task.delay(0.1, function() toggles.SprintAction(false) end) end
		end)
	else
		local binding = Instance.new("InputBinding")
		binding.Name = "Touch"
		binding.UIButton = button
		binding.Parent = action
	end
	table.insert(touchButtons, { button = button, spec = spec })
end

local function releaseToggles()
	for _, set in toggles do set(false) end
end

local function layout()
	-- the buttons make way for the results board
	local use = isTouch() and Match:GetAttribute("Phase") ~= "Results"
	local screen = gui.AbsoluteSize
	local small = Device.small(screen)
	local scale, lift = if small then 1 else 1.5, if small then 0 else -65
	for _, item in touchButtons do
		local spec = item.spec
		item.button.Position = UDim2.new(1, spec.x * scale, 1, spec.y * scale + lift)
		item.button.Size = UDim2.fromOffset(spec.size * scale, spec.size * scale)
		item.button.TextSize = 12 * scale
		item.button.Visible = use
	end
	if not use then releaseToggles() end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
Device.watch(layout)
Match:GetAttributeChangedSignal("Phase"):Connect(layout)

local SIDES = { Vector2.new(-1, 0), Vector2.new(1, 0), Vector2.new(0, -1), Vector2.new(0, 1) }
local CORNERS = { Vector2.new(-1, -1), Vector2.new(1, -1), Vector2.new(1, 1), Vector2.new(-1, 1) }
local hitUntil = 0
local kickNow = 0 -- current recoil, for the crosshair
local function drawCrosshair(root: BasePart?, screen: Vector2, hit: boolean, dt: number)
	local humanoid = root and root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
	local ready = root ~= nil and humanoid ~= nil and humanoid.Health > 0 and not root:GetAttribute("Holstered") and Match:GetAttribute("Phase") ~= "Results"
	cross.Visible = ready
	if not ready or not root then return end
	cross.Position = UDim2.fromOffset(screen.X, screen.Y)
	local weapon = Weapons[(root:GetAttribute("Weapon") or 1) :: number]
	local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
	local target = 6 + weapon.Spread * 3 + kickNow * 4 + math.min(speed, 25) * 0.15
	if root:GetAttribute("Aiming") then target *= 0.6 end
	gap += (target - gap) * (1 - math.exp(-18 * dt))
	for i, side in SIDES do ticks[i].Position = UDim2.fromOffset(side.X * (gap + 4), side.Y * (gap + 4)) end
	local fresh = math.clamp((hitUntil - os.clock()) / 0.15, 0, 1)
	for i, corner in CORNERS do
		marks[i].Visible = hit
		marks[i].Position = UDim2.fromOffset(corner.X * (8 + fresh * 6), corner.Y * (8 + fresh * 6))
		marks[i].BackgroundColor3 = if headHit then Color3.fromRGB(255, 225, 60) else Color3.fromRGB(255, 80, 90)
	end
end

---------------------------------------------------------------- effects

-- Tracers and flashes come from a small pool instead of being created for every shot.
local pool: { { part: Part, light: PointLight, until_: number } } = {}
local AWAY = CFrame.new(0, -5000, 0)

local function effect(now: number, lifetime: number): (Part, PointLight)
	local free
	for _, item in pool do
		if item.until_ <= now then
			free = item
			break
		end
	end
	if not free then
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.Neon
		local light = Instance.new("PointLight")
		light.Range = 10
		light.Brightness = 3
		light.Color = Color3.fromRGB(255, 220, 120)
		light.Parent = part
		part.Parent = workspace.CurrentCamera
		free = { part = part, light = light, until_ = 0 }
		table.insert(pool, free)
	end
	free.until_ = now + lifetime
	return free.part, free.light
end

local function clearEffects(now: number)
	for _, item in pool do
		if item.until_ > 0 and item.until_ <= now then
			item.until_ = 0
			item.part.CFrame = AWAY
			item.light.Enabled = false
		end
	end
end

local function tracer(from: Vector3, to: Vector3, now: number)
	local distance = (to - from).Magnitude
	if distance < 0.1 then return end
	local beam, light = effect(now, 0.06)
	light.Enabled = false
	beam.Shape = Enum.PartType.Block
	beam.Color = Color3.fromRGB(255, 200, 60)
	beam.Size = Vector3.new(0.12, 0.12, distance)
	beam.CFrame = CFrame.lookAt(from:Lerp(to, 0.5), to)
end

local function muzzleFlash(barrel: BasePart, now: number)
	local flash, light = effect(now, 0.04)
	light.Enabled = true
	flash.Shape = Enum.PartType.Ball
	flash.Color = Color3.fromRGB(255, 220, 120)
	flash.Size = Vector3.one * (0.45 + math.random() * 0.3)
	flash.CFrame = barrel.CFrame * CFrame.new(0, 0, -barrel.Size.Z / 2 - 0.6)
end

-- L frees the mouse (and holds fire) until pressed again
local mouseFree = false
local mouseContext = Instance.new("InputContext")
mouseContext.Name = "MouseKeys"
local mouseAction = Instance.new("InputAction")
mouseAction.Name = "UnlockMouse"
mouseAction.Parent = mouseContext
local mouseKey = Instance.new("InputBinding")
mouseKey.KeyCode = Enum.KeyCode.L
mouseKey.Parent = mouseAction
mouseContext.Parent = player
mouseAction.Pressed:Connect(function()
	if player:GetAttribute("InMatch") then mouseFree = not mouseFree end
end)

local GameSettings = UserSettings():GetService("UserGameSettings")
local MAX_KICK = 5
local RECOVERY = 12 -- higher settles faster
local recoil, appliedRecoil = 0, 0

local seenShots: { [Instance]: number } = {}
local seenHits, seenHeads = (player:GetAttribute("HitCount") or 0) :: number, (player:GetAttribute("HeadCount") or 0) :: number
local wasReloading, heldIndex = false, nil :: number?
local lastRoot: Instance? = nil

local aimParams = RaycastParams.new()
aimParams.FilterType = Enum.RaycastFilterType.Exclude

RunService:BindToRenderStep("RifleRender", Enum.RenderPriority.Camera.Value + 1, function(dt)
	gui.Enabled = player:GetAttribute("InMatch") == true
	local camera = workspace.CurrentCamera
	local character = player.Character
	local now = os.clock()
	clearEffects(now)

	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = (character and character:FindFirstChild("HumanoidRootPart")) :: BasePart?
	if humanoid and root and humanoid.Health > 0 and not player:GetAttribute("MenuOpen") then
		-- while sprinting or sliding the body follows your movement, not the camera
		local free = root:GetAttribute("Sprinting") or root:GetAttribute("Sliding")
		GameSettings.RotationType = if free then Enum.RotationType.MovementRelative else Enum.RotationType.CameraRelative
		if not player:GetAttribute("InMatch") then mouseFree = false end
		fireAction.Enabled = not mouseFree
		if mouseFree then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			UserInputService.MouseIconEnabled = true
		elseif UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
			UserInputService.MouseIconEnabled = false
		end
	else
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
		GameSettings.RotationType = Enum.RotationType.MovementRelative
		releaseToggles()
	end

	-- Only the change is applied, so the view settles back to where it was.
	recoil *= math.exp(-RECOVERY * dt)
	camera.CFrame *= CFrame.Angles(math.rad(recoil - appliedRecoil), 0, 0)
	appliedRecoil = recoil
	kickNow = recoil

	local screen = camera.ViewportSize / 2
	local ray = camera:ViewportPointToRay(screen.X, screen.Y)
	-- start level with the fighter, so a wall behind them cannot catch the shot
	local skip = if root then math.max((root.Position - ray.Origin):Dot(ray.Direction), 0) else 0
	local origin = ray.Origin + ray.Direction * skip
	aimParams.FilterDescendantsInstances = if character then { character } else {}
	local result = workspace:Raycast(origin, ray.Direction * 1000, aimParams)
	aimBinding:Fire(if result then result.Position else origin + ray.Direction * 1000)

	for gunner in seenShots do
		if not gunner.Parent then seenShots[gunner] = nil end
	end
	local shooters = {}
	for _, other in Players:GetPlayers() do
		if other.Character then table.insert(shooters, other.Character) end
	end
	local bots = workspace:FindFirstChild("Bots")
	if bots then
		for _, bot in bots:GetChildren() do table.insert(shooters, bot) end
	end
	for _, shooter in shooters do
		local gunner = shooter:FindFirstChild("HumanoidRootPart")
		if not gunner or not gunner:IsA("BasePart") then continue end
		local count = (gunner:GetAttribute("ShotCount") or 0) :: number
		local seen = seenShots[gunner]
		seenShots[gunner] = count
		-- shots fired before this fighter came into view are not replayed
		if seen == nil and shooter ~= character then continue end
		if count <= (seen or 0) then continue end
		local weapon = Weapons[(gunner:GetAttribute("Weapon") or 1) :: number]
		if shooter == character then recoil = math.min(recoil + weapon.Kick, MAX_KICK) end
		Sfx.play(weapon.Category, gunner.Position, weapon.Pitch, weapon.Loudness)
		local rifle = shooter:FindFirstChild("Rifle")
		-- two guns take turns
		local barrel = rifle and ((count % 2 == 0 and rifle:FindFirstChild("BarrelLeft")) or rifle:FindFirstChild("Barrel"))
		if barrel and barrel:IsA("BasePart") then
			muzzleFlash(barrel, now)
			local tip = (barrel.CFrame * CFrame.new(0, 0, -barrel.Size.Z / 2)).Position
			for pellet = 1, (gunner:GetAttribute("Pellets") or 1) :: number do
				local to = gunner:GetAttribute("ShotEnd" .. pellet)
				if typeof(to) == "Vector3" then tracer(tip, to, now) end
			end
		end
	end

	-- the server confirms hits by raising these counts
	local hits, heads = (player:GetAttribute("HitCount") or 0) :: number, (player:GetAttribute("HeadCount") or 0) :: number
	if hits > seenHits then
		hitUntil = now + 0.15
		headHit = heads > seenHeads
		Sfx.play(if headHit then "Headshot" else "Hit")
	end
	seenHits, seenHeads = hits, heads
	local hit = now < hitUntil
	drawCrosshair(root, screen, hit, dt)

	if not root then return end
	if root ~= lastRoot then
		lastRoot, heldIndex, wasReloading = root, nil, false
	end
	local index = (root:GetAttribute("Weapon") or player:GetAttribute("Primary") or 1) :: number
	local reloading = ((root:GetAttribute("ReloadEndsAt") or 0) :: number) > 0
	if reloading and not wasReloading then Sfx.play("Reload") end
	if heldIndex and heldIndex ~= index then Sfx.play("Swap") end
	wasReloading, heldIndex = reloading, index
end)
