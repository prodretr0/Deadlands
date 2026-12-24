--!strict
-- Rifle: firing, ammo, reloading and damage.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Config = require(game:GetService("ReplicatedStorage").RifleConfig)

local group = {}

group.Actions = {
	{ Name = "FireAction", Type = Enum.InputActionType.Bool, Keys = { Enum.KeyCode.MouseLeftButton, Enum.KeyCode.ButtonR2 } },
	{ Name = "ReloadAction", Type = Enum.InputActionType.Bool, Keys = { Enum.KeyCode.R, Enum.KeyCode.ButtonX } },
	{ Name = "AimAction", Type = Enum.InputActionType.Direction3D, Keys = {}, Scriptable = true },
}

local function held(context: Instance, name: string): boolean
	local action = context:FindFirstChild(name) :: InputAction?
	return action ~= nil and action:GetState() == true
end

local function shoot(root: BasePart, aimPoint: Vector3)
	local character = root.Parent :: Instance
	local origin = root.Position + Vector3.new(0, 1.5, 0)
	local offset = aimPoint - origin
	if offset.Magnitude < 0.1 then return end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local result = workspace:Raycast(origin, offset.Unit * Config.Range, params)

	root:SetAttribute("ShotEnd", if result then result.Position else origin + offset.Unit * Config.Range)
	root:SetAttribute("ShotCount", (root:GetAttribute("ShotCount") or 0) + 1)

	-- Damage is decided by the server only, so it never has to be undone.
	if not RunService:IsServer() or result == nil then return end
	local model = result.Instance:FindFirstAncestorOfClass("Model")
	if model == nil then return end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local targetRoot = model:FindFirstChild("HumanoidRootPart")
	if humanoid == nil or targetRoot == nil or humanoid.Health <= 0 then return end
	local damage = Config.Damage
	if result.Instance.Name == "Head" then
		damage *= Config.HeadshotMultiplier
	end
	targetRoot:SetAttribute("DamageTaken", (targetRoot:GetAttribute("DamageTaken") or 0) + damage)
	root:SetAttribute("HitCount", (root:GetAttribute("HitCount") or 0) + 1)
end

function group.SimulatePlayer(_player: Player, humanoid: Humanoid, root: BasePart, context: Instance, _dt: number)
	if humanoid.Health <= 0 then return end
	local now = time()
	local ammo = root:GetAttribute("Ammo") or Config.MagazineSize
	local nextShotAt = root:GetAttribute("NextShotAt") or 0
	local reloadEndsAt = root:GetAttribute("ReloadEndsAt") or 0

	if reloadEndsAt > 0 and now >= reloadEndsAt then
		ammo = Config.MagazineSize
		reloadEndsAt = 0
	end

	if reloadEndsAt == 0 and ammo < Config.MagazineSize and (ammo == 0 or held(context, "ReloadAction")) then
		reloadEndsAt = now + Config.ReloadTime
	end

	if reloadEndsAt == 0 and ammo > 0 and now >= nextShotAt and held(context, "FireAction") then
		local aim = context:FindFirstChild("AimAction") :: InputAction?
		if aim then
			local point = aim:GetState() :: Vector3
			-- Reject broken or absurd values sent by a client. NaN fails this comparison.
			if point.Magnitude < 5000 and point ~= Vector3.zero then
				shoot(root, point)
				ammo -= 1
				nextShotAt = now + Config.FireInterval
			end
		end
	end

	root:SetAttribute("Ammo", ammo)
	root:SetAttribute("NextShotAt", nextShotAt)
	root:SetAttribute("ReloadEndsAt", reloadEndsAt)
end

-- A simple original block rifle, welded to the right hand.
local function giveRifle(character: Model)
	local hand = character:WaitForChild("Right Arm", 5) or character:FindFirstChild("RightHand")
	if not hand or not hand:IsA("BasePart") or character:FindFirstChild("Rifle") then return end
	local model = Instance.new("Model")
	model.Name = "Rifle"
	local function piece(name: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?): Part
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.Color = color
		part.Material = material or Enum.Material.SmoothPlastic
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Massless = true
		part.CFrame = hand.CFrame * CFrame.new(0, -1, 0) * CFrame.Angles(math.rad(-90), 0, 0) * offset
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = hand
		weld.Part1 = part
		weld.Parent = part
		part.Parent = model
		return part
	end
	-- "Bubble Cannon": forward is -Z, up is +Y, the grip is at the origin.
	local navy = Color3.fromRGB(38, 52, 96)
	local cream = Color3.fromRGB(242, 232, 205)
	local teal = Color3.fromRGB(40, 240, 205)
	local coral = Color3.fromRGB(255, 95, 110)
	local glow = Enum.Material.Neon
	local V = Vector3.new
	local function at(x, y, z) return CFrame.new(x, y, z) end

	piece("Body", V(0.9, 0.9, 2.2), at(0, 0.15, -0.5), navy)
	piece("Stock", V(0.6, 0.7, 0.7), at(0, 0.05, 0.9), cream)
	piece("Grip", V(0.35, 0.7, 0.4), at(0, -0.55, 0), cream)
	piece("Foregrip", V(0.4, 0.6, 0.4), at(0, -0.55, -1.25), cream)
	-- round energy tank on top
	local tank = piece("Tank", V(1.3, 0.8, 0.8), at(0, 0.9, -0.3) * CFrame.Angles(0, math.rad(90), 0), teal, glow)
	tank.Shape = Enum.PartType.Cylinder
	piece("CapFront", V(0.95, 0.95, 0.2), at(0, 0.85, -1.05), coral)
	piece("CapBack", V(0.95, 0.95, 0.2), at(0, 0.85, 0.45), coral)
	piece("Barrel", V(0.55, 0.55, 1.5), at(0, 0.15, -2.3), cream)
	piece("Collar", V(0.95, 0.95, 0.25), at(0, 0.15, -1.75), coral)
	piece("Muzzle", V(1.05, 1.05, 0.4), at(0, 0.15, -3.0), navy)
	for _, x in { -0.48, 0.48 } do
		piece("Stripe", V(0.08, 0.18, 1.5), at(x, 0.15, -0.6), teal, glow)
	end
	model.Parent = character
end

function group.Start()
	if not RunService:IsServer() then return end

	local function ignoreAccessory(item: Instance)
		if item:IsA("BasePart") and item:FindFirstAncestorOfClass("Accessory") then
			item.CanQuery = false
		end
	end

	local function onPlayer(player: Player)
		player.CharacterAdded:Connect(function(character)
			character.DescendantAdded:Connect(ignoreAccessory)
			for _, item in character:GetDescendants() do ignoreAccessory(item) end
		end)
		player.CharacterAdded:Connect(giveRifle)
		if player.Character then
			task.spawn(giveRifle, player.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end

	-- Apply damage outside the simulation, where Humanoid health may be written.
	RunService.PostSimulation:Connect(function()
		local targets = {}
		for _, player in Players:GetPlayers() do
			if player.Character then table.insert(targets, player.Character) end
		end
		local dummies = workspace:FindFirstChild("TargetDummies")
		if dummies then
			for _, dummy in dummies:GetChildren() do table.insert(targets, dummy) end
		end
		for _, model in targets do
			local root = model:FindFirstChild("HumanoidRootPart")
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			if not root or not humanoid then continue end
			local total = root:GetAttribute("DamageTaken") or 0
			local new = total - (root:GetAttribute("DamageApplied") or 0)
			if new > 0 then
				root:SetAttribute("DamageApplied", total)
				humanoid:TakeDamage(new)
				-- Practice dummies refill instead of dying.
				if model.Parent == dummies and humanoid.Health <= 0 then
					humanoid.Health = humanoid.MaxHealth
				end
			end
		end
	end)
end

return group
