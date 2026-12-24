--!strict
-- Rifle: firing, ammo, reloading and damage.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Weapons = require(game:GetService("ReplicatedStorage").WeaponConfig)
local buildWeapon = require(game:GetService("ReplicatedStorage").WeaponModels)

local Gear = require(game:GetService("ReplicatedStorage").EquipmentConfig)

local group = {}

group.Actions = {
	{ Name = "FireAction", Type = Enum.InputActionType.Bool, Keys = { Enum.KeyCode.MouseLeftButton, Enum.KeyCode.ButtonR2 } },
	{ Name = "ReloadAction", Type = Enum.InputActionType.Bool, Keys = { Enum.KeyCode.R, Enum.KeyCode.ButtonX } },
	{ Name = "Weapon1Action", Type = Enum.InputActionType.Bool, Keys = { Enum.KeyCode.One } },
	{ Name = "Weapon2Action", Type = Enum.InputActionType.Bool, Keys = { Enum.KeyCode.Two } },
	{ Name = "Weapon3Action", Type = Enum.InputActionType.Bool, Keys = { Enum.KeyCode.Three } },
	{ Name = "NextWeaponAction", Type = Enum.InputActionType.Bool, Keys = { Enum.KeyCode.ButtonY } },
	{ Name = "HolsterAction", Type = Enum.InputActionType.Bool, Keys = { Enum.KeyCode.H, Enum.KeyCode.DPadDown } },
	{ Name = "AimAction", Type = Enum.InputActionType.Direction3D, Keys = {}, Scriptable = true },
}

local function held(context: Instance, name: string): boolean
	local action = context:FindFirstChild(name) :: InputAction?
	return action ~= nil and action:GetState() == true
end

local function shoot(player: Player, root: BasePart, aimPoint: Vector3, weapon)
	local character = root.Parent :: Instance
	local origin = root.Position + Vector3.new(0, 1.5, 0)
	local offset = aimPoint - origin
	if offset.Magnitude < 0.1 then return end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }

	-- Seeded from shared data, so client and server get the same spread.
	local step = math.floor(time() * 60 + 0.5)
	local random = Random.new(step * 1000003 + player.UserId)
	local aim = CFrame.lookAt(origin, aimPoint)
	local damageByTarget = {}

	for pellet = 1, weapon.Pellets do
		local angle = random:NextNumber(0, math.pi * 2)
		local tilt = math.rad(weapon.Spread) * math.sqrt(random:NextNumber())
		local direction = (aim * CFrame.Angles(0, 0, angle) * CFrame.Angles(tilt, 0, 0)).LookVector
		local result = workspace:Raycast(origin, direction * weapon.Range, params)
		root:SetAttribute("ShotEnd" .. pellet, if result then result.Position else origin + direction * weapon.Range)

		if not RunService:IsServer() or result == nil then continue end
		local model = result.Instance:FindFirstAncestorOfClass("Model")
		if model == nil then continue end
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		local targetRoot = model:FindFirstChild("HumanoidRootPart")
		if humanoid == nil or targetRoot == nil or humanoid.Health <= 0 then continue end
		local victim = Players:GetPlayerFromCharacter(model)
		-- no friendly fire in team modes
		local victimTeam
		if victim then victimTeam = victim:GetAttribute("Team") else victimTeam = model:GetAttribute("Team") end
		if player:GetAttribute("Team") and victimTeam == player:GetAttribute("Team") then continue end
		targetRoot:SetAttribute("LastAttacker", player.UserId)
		local damage = weapon.Damage
		if result.Instance.Name == "Head" then damage *= weapon.HeadshotMultiplier end
		local shooter = character:FindFirstChildOfClass("Humanoid")
		if shooter and shooter:GetAttribute("Boosted") then damage *= Gear[1].Multiplier end
		damageByTarget[targetRoot] = (damageByTarget[targetRoot] or 0) + damage
	end

	root:SetAttribute("Pellets", weapon.Pellets)
	root:SetAttribute("ShotCount", (root:GetAttribute("ShotCount") or 0) + 1)
	for targetRoot, damage in damageByTarget do
		targetRoot:SetAttribute("DamageTaken", (targetRoot:GetAttribute("DamageTaken") or 0) + damage)
		root:SetAttribute("HitCount", (root:GetAttribute("HitCount") or 0) + 1)
	end
end

function group.SimulatePlayer(player: Player, humanoid: Humanoid, root: BasePart, context: Instance, _dt: number)
	if humanoid.Health <= 0 then return end
	local now = time()
	local primary = player:GetAttribute("Primary") or 1
	local secondary = player:GetAttribute("Secondary") or 2
	local index = root:GetAttribute("Weapon") or primary
	local nextShotAt = root:GetAttribute("NextShotAt") or 0
	local reloadEndsAt = root:GetAttribute("ReloadEndsAt") or 0

	-- switching weapons cancels a reload
	local wanted = index
	if held(context, "Weapon1Action") then wanted = primary end
	if held(context, "Weapon2Action") then wanted = secondary end
	local cycle = held(context, "NextWeaponAction")
	if cycle and not root:GetAttribute("CycleWasHeld") then wanted = if index == primary then secondary else primary end
	root:SetAttribute("CycleWasHeld", cycle)
	local holster = held(context, "HolsterAction")
	local holstered = root:GetAttribute("Holstered") == true
	if holster and not root:GetAttribute("HolsterWasHeld") then holstered = not holstered end
	root:SetAttribute("HolsterWasHeld", holster)
	-- picking a different gun also draws it
	if wanted ~= index then holstered = false end
	root:SetAttribute("Holstered", holstered)
	if holstered then
		root:SetAttribute("ReloadEndsAt", 0)
		return
	end
	if wanted ~= index then
		index = wanted
		reloadEndsAt = 0
		nextShotAt = now + 0.3
	end

	local weapon = Weapons[index]
	local ammoName = "Ammo" .. index
	local ammo = root:GetAttribute(ammoName) or weapon.MagazineSize

	if reloadEndsAt > 0 and now >= reloadEndsAt then
		ammo = weapon.MagazineSize
		reloadEndsAt = 0
	end
	if reloadEndsAt == 0 and ammo < weapon.MagazineSize and (ammo == 0 or held(context, "ReloadAction")) then
		reloadEndsAt = now + weapon.ReloadTime
	end

	local fire = held(context, "FireAction")
	local pressed = fire and not root:GetAttribute("FireWasHeld")
	local trigger = if weapon.Auto then fire else pressed
	if reloadEndsAt == 0 and ammo > 0 and now >= nextShotAt and trigger then
		local aim = context:FindFirstChild("AimAction") :: InputAction?
		if aim then
			local point = aim:GetState() :: Vector3
			if point.Magnitude < 5000 and point ~= Vector3.zero then
				shoot(player, root, point, weapon)
				ammo -= 1
				nextShotAt = now + weapon.FireInterval
			end
		end
	end

	root:SetAttribute("FireWasHeld", fire)
	root:SetAttribute("Weapon", index)
	root:SetAttribute(ammoName, ammo)
	root:SetAttribute("NextShotAt", nextShotAt)
	root:SetAttribute("ReloadEndsAt", reloadEndsAt)
end

-- Puts the selected weapon in the fighter's hand.
local function giveWeapon(character: Model)
	local hand = character:FindFirstChild("Right Arm")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not hand or not hand:IsA("BasePart") or not root then return end
	local owner = Players:GetPlayerFromCharacter(character)
	local index = root:GetAttribute("Weapon") or (owner and owner:GetAttribute("Primary")) or 1
	local current = character:FindFirstChild("Rifle")
	if root:GetAttribute("Holstered") then
		if current then current:Destroy() end
		return
	end
	if current and current:GetAttribute("Index") == index then return end
	if current then current:Destroy() end
	buildWeapon(index, hand).Parent = character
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
			end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end

	-- Apply damage outside the simulation, where Humanoid health may be written.
	RunService.PostSimulation:Connect(function()
		for _, player in Players:GetPlayers() do
			if player.Character and player.Character:IsDescendantOf(workspace) then giveWeapon(player.Character) end
		end
		local targets = {}
		for _, player in Players:GetPlayers() do
			if player.Character then table.insert(targets, player.Character) end
		end
		local botFolder = workspace:FindFirstChild("Bots")
		if botFolder then
			for _, bot in botFolder:GetChildren() do table.insert(targets, bot) end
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
				local alive = humanoid.Health > 0
				-- a shield soaks damage first
				local shield = if humanoid:GetAttribute("Shielded") then humanoid:GetAttribute("ShieldHP") or 0 else 0
				local absorbed = math.min(shield, new)
				if absorbed > 0 then
					humanoid:SetAttribute("ShieldHP", shield - absorbed)
				end
				humanoid:TakeDamage(new - absorbed)
				if alive and humanoid.Health <= 0 then
					game:GetService("ServerStorage").Eliminated:Fire(Players:GetPlayerFromCharacter(model) or model, root:GetAttribute("LastAttacker"))
				end
				-- Practice dummies refill instead of dying.
				if model.Parent == dummies and humanoid.Health <= 0 then
					humanoid.Health = humanoid.MaxHealth
				end
			end
		end
	end)
end

return group
