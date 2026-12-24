--!strict
-- Guns: firing, ammo, reloading and swapping. The server decides every hit.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Weapons = require(ReplicatedStorage:WaitForChild("WeaponConfig")) :: { any }
local Gear = require(ReplicatedStorage:WaitForChild("EquipmentConfig")) :: { any }
local Rules = require(script.Parent:WaitForChild("CombatRules"))
local Hitboxes = require(script.Parent:WaitForChild("Hitboxes"))
local Damage = require(script.Parent:WaitForChild("Damage"))

local group = {}

group.Actions = {
	{ Name = "FireAction", Type = Enum.InputActionType.Bool, Keys = { Enum.KeyCode.MouseLeftButton, Enum.KeyCode.ButtonR2 } },
	{ Name = "ReloadAction", Type = Enum.InputActionType.Bool, Keys = { Enum.KeyCode.R, Enum.KeyCode.ButtonX } },
	{ Name = "Weapon1Action", Type = Enum.InputActionType.Bool, Keys = { Enum.KeyCode.One } },
	{ Name = "Weapon2Action", Type = Enum.InputActionType.Bool, Keys = { Enum.KeyCode.Two } },
	{ Name = "NextWeaponAction", Type = Enum.InputActionType.Bool, Keys = { Enum.KeyCode.ButtonY } },
	{ Name = "HolsterAction", Type = Enum.InputActionType.Bool, Keys = { Enum.KeyCode.H, Enum.KeyCode.DPadDown } },
	{ Name = "AimAction", Type = Enum.InputActionType.Direction3D, Keys = {}, Scriptable = true },
}

local function held(context: Instance, name: string): boolean
	local action = context:FindFirstChild(name) :: InputAction?
	return action ~= nil and action:GetState() == true
end

local function shoot(player: Player, humanoid: Humanoid, root: BasePart, aimPoint: Vector3, weapon: any)
	local character = root.Parent :: Instance
	local origin = Hitboxes.eye(root)
	local team = player:GetAttribute("Team") :: string?
	local boost = if humanoid:GetAttribute("Boosted") then Gear[1].Multiplier else 1

	-- Seeded from shared data, so client and server get the same spread.
	local step = math.floor(time() * 60 + 0.5)
	local random = Random.new(step * 1000003 + player.UserId)
	local aim = CFrame.lookAt(origin, aimPoint)
	local scene = Hitboxes.scene()
	local totals: { [BasePart]: { amount: number, head: boolean } } = {}

	for pellet = 1, weapon.Pellets do
		local angle = random:NextNumber(0, math.pi * 2)
		local tilt = math.rad(weapon.Spread) * math.sqrt(random:NextNumber())
		local direction = (aim * CFrame.Angles(0, 0, angle) * CFrame.Angles(tilt, 0, 0)).LookVector
		local stop, model, part = Hitboxes.cast(scene, origin, direction * weapon.Range, character)
		root:SetAttribute("ShotEnd" .. pellet, stop)
		if not RunService:IsServer() or not model or not part then continue end
		if Hitboxes.friends(team, Hitboxes.teamOf(model)) then continue end -- no friendly fire
		local targetRoot = Hitboxes.rootOf(model) :: BasePart
		local total = totals[targetRoot] or { amount = 0, head = false }
		total.amount += Rules.damage(weapon, part, boost)
		total.head = total.head or part == "Head"
		totals[targetRoot] = total
	end

	root:SetAttribute("Pellets", weapon.Pellets)
	root:SetAttribute("ShotCount", ((root:GetAttribute("ShotCount") or 0) :: number) + 1)
	root:SetAttribute("ProtectedUntil", 0) -- shooting ends spawn protection
	for targetRoot, total in totals do
		Damage.deal(targetRoot, player.UserId, total.amount, weapon.Name, total.head)
	end
end

function group.SimulatePlayer(player: Player, humanoid: Humanoid, root: BasePart, context: Instance, _dt: number)
	if humanoid.Health <= 0 then return end
	local now = time()
	local primary = (player:GetAttribute("Primary") or 1) :: number
	local secondary = (player:GetAttribute("Secondary") or 2) :: number
	local only = player:GetAttribute("OnlyGun") :: number? -- Gun Game hands out the gun; the loadout stays as it was
	if only then primary, secondary = only, only end
	local index = (root:GetAttribute("Weapon") or primary) :: number
	local swapReadyAt = (root:GetAttribute("SwapReadyAt") or 0) :: number
	local reloadEndsAt = (root:GetAttribute("ReloadEndsAt") or 0) :: number
	-- only the two chosen guns can ever be held
	if index ~= primary and index ~= secondary then
		index, reloadEndsAt, swapReadyAt = primary, 0, now + Rules.SWAP_DELAY
		root:SetAttribute("Holstered", false)
	end

	-- switching weapons cancels a reload
	local wanted = index
	if held(context, "Weapon1Action") then wanted = primary end
	if held(context, "Weapon2Action") then wanted = secondary end
	local cycle = held(context, "NextWeaponAction")
	if cycle and not root:GetAttribute("CycleWasHeld") then wanted = if index == primary then secondary else primary end
	root:SetAttribute("CycleWasHeld", cycle)
	local holster = held(context, "HolsterAction")
	local holstered = root:GetAttribute("Holstered") == true
	if holster and not root:GetAttribute("HolsterWasHeld") then
		holstered = not holstered
		if not holstered then swapReadyAt = now + Rules.SWAP_DELAY end
	end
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
		swapReadyAt = now + Rules.SWAP_DELAY
	end

	local weapon = Weapons[index]
	local ammoName, readyName = "Ammo" .. index, "ReadyAt" .. index
	local ammo = (root:GetAttribute(ammoName) or weapon.MagazineSize) :: number
	local gunReadyAt = (root:GetAttribute(readyName) or 0) :: number

	if reloadEndsAt > 0 and now >= reloadEndsAt then
		ammo = weapon.MagazineSize
		reloadEndsAt = 0
	end
	if reloadEndsAt == 0 and ammo < weapon.MagazineSize and (ammo == 0 or held(context, "ReloadAction")) then
		reloadEndsAt = now + weapon.ReloadTime
	end

	local fire = held(context, "FireAction")
	local trigger = fire and (weapon.Auto or not root:GetAttribute("FireWasHeld"))
	if trigger and Rules.canFire(now, gunReadyAt, swapReadyAt, ammo, reloadEndsAt > 0) then
		local aim = context:FindFirstChild("AimAction") :: InputAction?
		local point = aim and aim:GetState()
		if Rules.validAim(point, Hitboxes.eye(root)) then
			shoot(player, humanoid, root, point :: any, weapon)
			ammo -= 1
			gunReadyAt = now + weapon.FireInterval
		end
	end

	root:SetAttribute("FireWasHeld", fire)
	root:SetAttribute("Weapon", index)
	root:SetAttribute(ammoName, ammo)
	root:SetAttribute(readyName, gunReadyAt)
	root:SetAttribute("SwapReadyAt", swapReadyAt)
	root:SetAttribute("ReloadEndsAt", reloadEndsAt)
end

function group.Start()
	if not RunService:IsServer() then return end

	-- hats and hair should not block grenades or camera checks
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
	for _, player in Players:GetPlayers() do onPlayer(player) end

	-- Health may only be written outside the simulation.
	RunService.PostSimulation:Connect(function()
		Damage.flush(time())
	end)
end

return group
