--!strict
-- Aiming, HUD and effects. Cosmetic only: the simulation decides what happens.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")
local Weapons = require(game:GetService("ReplicatedStorage"):WaitForChild("WeaponConfig"))

local player = Players.LocalPlayer
local context = player:WaitForChild("GameplayContext")
local aimBinding = context:WaitForChild("AimAction"):WaitForChild("Scriptable") :: InputBinding

local gui = Instance.new("ScreenGui")
gui.Name = "RifleHud"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local function label(position: UDim2, size: UDim2, textSize: number): TextLabel
	local text = Instance.new("TextLabel")
	text.AnchorPoint = Vector2.new(0.5, 0.5)
	text.Position = position
	text.Size = size
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.GothamBlack
	text.TextSize = textSize
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextStrokeTransparency = 0.4
	text.Parent = gui
	return text
end

local crosshair = label(UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(30, 30), 28)
crosshair.Text = "+"
local ammoText = label(UDim2.new(0.5, 0, 1, -110), UDim2.fromOffset(320, 40), 28)

local function touchButton(text: string, position: UDim2, actionName: string)
	local button = Instance.new("TextButton")
	button.Text = text
	button.Position = position
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Size = UDim2.fromOffset(72, 72)
	button.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	button.BackgroundTransparency = 0.35
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Font = Enum.Font.GothamBold
	button.TextSize = 16
	Instance.new("UICorner", button).CornerRadius = UDim.new(1, 0)
	button.Parent = gui
	local binding = Instance.new("InputBinding")
	binding.Name = "Touch"
	binding.UIButton = button
	binding.Parent = context:WaitForChild(actionName)
	local function update()
		button.Visible = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(update)
	update()
end
touchButton("FIRE", UDim2.new(1, -210, 1, -110), "FireAction")
touchButton("RELOAD", UDim2.new(1, -210, 1, -200), "ReloadAction")
touchButton("SWAP", UDim2.new(1, -210, 1, -290), "NextWeaponAction")
touchButton("GEAR", UDim2.new(1, -295, 1, -110), "EquipmentAction")

local function tracer(from: Vector3, to: Vector3)
	local distance = (to - from).Magnitude
	local beam = Instance.new("Part")
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.CanTouch = false
	beam.CastShadow = false
	beam.Material = Enum.Material.Neon
	beam.Color = Color3.fromRGB(255, 200, 60)
	beam.Size = Vector3.new(0.12, 0.12, distance)
	beam.CFrame = CFrame.lookAt(from:Lerp(to, 0.5), to)
	beam.Parent = workspace.CurrentCamera
	Debris:AddItem(beam, 0.06)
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
local SHOULDER_OFFSET = Vector3.new(1.75, 0.5, 0)
local MAX_KICK = 5
local RECOVERY = 12 -- higher settles faster

local recoil, appliedRecoil = 0, 0
local armKicks: { [Instance]: number } = {}

local function muzzleFlash(barrel: BasePart)
	local tip = barrel.CFrame * CFrame.new(0, 0, -barrel.Size.Z / 2 - 0.6)
	local flash = Instance.new("Part")
	flash.Shape = Enum.PartType.Ball
	flash.Size = Vector3.one * (0.45 + math.random() * 0.3)
	flash.CFrame = tip
	flash.Anchored = true
	flash.CanCollide = false
	flash.CanQuery = false
	flash.CanTouch = false
	flash.CastShadow = false
	flash.Material = Enum.Material.Neon
	flash.Color = Color3.fromRGB(255, 220, 120)
	local light = Instance.new("PointLight")
	light.Color = flash.Color
	light.Range = 10
	light.Brightness = 3
	light.Parent = flash
	flash.Parent = workspace.CurrentCamera
	Debris:AddItem(flash, 0.04)
end

local seenShots: { [Instance]: number } = {}
local seenHits = 0
local lastRoot: Instance? = nil
local hitUntil = 0

RunService:BindToRenderStep("RifleRender", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local camera = workspace.CurrentCamera
	local character = player.Character

	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 and not player:GetAttribute("MenuOpen") then
		-- while sprinting or sliding the body follows your movement, not the camera
		local root = character:FindFirstChild("HumanoidRootPart")
		local free = root and (root:GetAttribute("Sprinting") or root:GetAttribute("Sliding"))
		GameSettings.RotationType = if free then Enum.RotationType.MovementRelative else Enum.RotationType.CameraRelative
		if not player:GetAttribute("InMatch") then mouseFree = false end
		context.FireAction.Enabled = not mouseFree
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
	end

	-- Only the change is applied, so the view settles back to where it was.
	recoil *= math.exp(-RECOVERY * dt)
	camera.CFrame *= CFrame.Angles(math.rad(recoil - appliedRecoil), 0, 0)
	appliedRecoil = recoil

	local screen = camera.ViewportSize / 2
	local ray = camera:ViewportPointToRay(screen.X, screen.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = if character then { character } else {}
	local result = workspace:Raycast(ray.Origin, ray.Direction * 500, params)
	aimBinding:Fire(if result then result.Position else ray.Origin + ray.Direction * 500)
	crosshair.Position = UDim2.fromOffset(screen.X, screen.Y)

	local shooters = {}
	for _, other in Players:GetPlayers() do
		if other.Character then table.insert(shooters, other.Character) end
	end
	local bots = workspace:FindFirstChild("Bots")
	if bots then
		for _, bot in bots:GetChildren() do table.insert(shooters, bot) end
	end
	for _, shooter in shooters do
		local root = shooter:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") then continue end
		local count = root:GetAttribute("ShotCount") or 0
		if count > (seenShots[root] or 0) then
			seenShots[root] = count
						armKicks[shooter] = 10
			if shooter == character then
				local weapon = Weapons[root:GetAttribute("Weapon") or 1]
				recoil = math.min(recoil + weapon.Kick, MAX_KICK)
			end
			local rifle = shooter:FindFirstChild("Rifle")
			-- dual pistols take turns
			local barrel = rifle and ((count % 2 == 0 and rifle:FindFirstChild("BarrelLeft")) or rifle:FindFirstChild("Barrel"))
			if barrel and barrel:IsA("BasePart") then
				muzzleFlash(barrel)
				for pellet = 1, root:GetAttribute("Pellets") or 1 do
					local to = root:GetAttribute("ShotEnd" .. pellet)
					if to then
						tracer((barrel.CFrame * CFrame.new(0, 0, -barrel.Size.Z / 2)).Position, to)
					end
				end
			end
		end
	end

	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	if root ~= lastRoot then
		lastRoot, seenHits = root, 0
	end
	local hits = root:GetAttribute("HitCount") or 0
	if hits > seenHits then
		seenHits = hits
		hitUntil = os.clock() + 0.15
	end
	local hit = os.clock() < hitUntil
	crosshair.Text = if hit then "X" else "+"
	crosshair.TextColor3 = if hit then Color3.fromRGB(255, 80, 60) else Color3.new(1, 1, 1)
	local reloading = (root:GetAttribute("ReloadEndsAt") or 0) > 0
	local index = root:GetAttribute("Weapon") or 1
	local weapon = Weapons[index]
	if not root:GetAttribute("Weapon") then index = player:GetAttribute("Primary") or 1 weapon = Weapons[index] end
	ammoText.Text = if reloading then "RELOADING" elseif root:GetAttribute("Holstered") then "Holstered [H]" else `{weapon.Name}  {root:GetAttribute("Ammo" .. index) or weapon.MagazineSize} / {weapon.MagazineSize}`
end)
