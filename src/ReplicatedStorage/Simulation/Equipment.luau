-- Gadgets. Timers and buffs run in the simulation; grenades are thrown by the server.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local Gear = require(game:GetService("ReplicatedStorage").EquipmentConfig)

local group = {}

group.Actions = {
	{ Name = "EquipmentAction", Type = Enum.InputActionType.Bool, Keys = { Enum.KeyCode.E, Enum.KeyCode.ButtonL1 } },
}

local function held(context, name)
	local action = context:FindFirstChild(name)
	return action ~= nil and action:GetState() == true
end

function group.SimulatePlayer(player, humanoid, root, context, _dt)
	if humanoid.Health <= 0 then return end
	local now = time()
	local gear = Gear[player:GetAttribute("Equipment") or 1]
	local readyAt = humanoid:GetAttribute("EquipReadyAt") or 0
	local boostUntil = humanoid:GetAttribute("BoostUntil") or 0
	local shieldUntil = humanoid:GetAttribute("ShieldUntil") or 0
	local cloakUntil = humanoid:GetAttribute("CloakUntil") or 0
	local dashUntil = humanoid:GetAttribute("DashUntil") or 0

	local use = held(context, "EquipmentAction")
	if use and not humanoid:GetAttribute("EquipWasHeld") and now >= readyAt then
		readyAt = now + gear.Cooldown
		if gear.Name == "Damage Boost" then
			boostUntil = now + gear.Duration
		elseif gear.Name == "Shield" then
			shieldUntil = now + gear.Duration
			humanoid:SetAttribute("ShieldHP", gear.Health)
		elseif gear.Name == "Cloak" then
			cloakUntil = now + gear.Duration
		elseif gear.Name == "Light Dash" then
			local direction = humanoid.MoveDirection
			if direction.Magnitude < 0.1 then direction = root.CFrame.LookVector end
			humanoid:SetAttribute("DashDirection", (direction * Vector3.new(1, 0, 1)).Unit)
			dashUntil = now + gear.Duration
		elseif gear.Name == "Grenade" then
			local aim = context:FindFirstChild("AimAction")
			local origin = root.Position + Vector3.new(0, 2, 0)
			local point = aim and aim:GetState() or Vector3.zero
			local offset = point - origin
			local direction = if point ~= Vector3.zero and offset.Magnitude > 0.1 and offset.Magnitude < 5000 then offset.Unit else root.CFrame.LookVector
			humanoid:SetAttribute("GrenadeVelocity", direction * 80 + Vector3.new(0, 22, 0))
			humanoid:SetAttribute("GrenadeCount", (humanoid:GetAttribute("GrenadeCount") or 0) + 1)
		end
	end
	humanoid:SetAttribute("EquipWasHeld", use)

	if held(context, "FireAction") then cloakUntil = 0 end

	if now < dashUntil then
		local speed = Gear[4].Speed
		local direction = humanoid:GetAttribute("DashDirection")
		root.AssemblyLinearVelocity = direction * speed + Vector3.new(0, math.max(root.AssemblyLinearVelocity.Y, 0), 0)
		humanoid.WalkSpeed = speed
	end

	humanoid:SetAttribute("EquipReadyAt", readyAt)
	humanoid:SetAttribute("BoostUntil", boostUntil)
	humanoid:SetAttribute("ShieldUntil", shieldUntil)
	humanoid:SetAttribute("CloakUntil", cloakUntil)
	humanoid:SetAttribute("DashUntil", dashUntil)
	humanoid:SetAttribute("Boosted", now < boostUntil)
	humanoid:SetAttribute("Shielded", now < shieldUntil and (humanoid:GetAttribute("ShieldHP") or 0) > 0)
	humanoid:SetAttribute("Cloaked", now < cloakUntil)
	humanoid:SetAttribute("EquipCooldown", math.max(0, math.ceil(readyAt - now)))
end

local function effectPart(props)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Material = Enum.Material.Neon
	for key, value in props do part[key] = value end
	return part
end

local function explode(player, position, gear)
	local blast = effectPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * gear.Radius * 1.4, Position = position, Color = gear.Color, Transparency = 0.5 })
	blast.Parent = workspace
	Debris:AddItem(blast, 0.2)

	local fighters = {}
	for _, other in Players:GetPlayers() do
		if other.Character then table.insert(fighters, other.Character) end
	end
	local botFolder = workspace:FindFirstChild("Bots")
	if botFolder then
		for _, bot in botFolder:GetChildren() do table.insert(fighters, bot) end
	end
	local dummies = workspace:FindFirstChild("TargetDummies")
	if dummies then
		for _, dummy in dummies:GetChildren() do table.insert(fighters, dummy) end
	end
	local walls = RaycastParams.new()
	walls.FilterType = Enum.RaycastFilterType.Exclude
	walls.FilterDescendantsInstances = fighters

	for _, model in fighters do
		local root = model:FindFirstChild("HumanoidRootPart")
		if not root then continue end
		local offset = root.Position - position
		if offset.Magnitude > gear.Radius or workspace:Raycast(position, offset, walls) then continue end
		local victim = Players:GetPlayerFromCharacter(model)
		local victimTeam
		if victim then victimTeam = victim:GetAttribute("Team") else victimTeam = model:GetAttribute("Team") end
		if victim ~= player and player:GetAttribute("Team") and victimTeam == player:GetAttribute("Team") then continue end
		root:SetAttribute("LastAttacker", player.UserId)
		root:SetAttribute("DamageTaken", (root:GetAttribute("DamageTaken") or 0) + gear.Damage * (1 - 0.6 * offset.Magnitude / gear.Radius))
		local thrower = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if thrower and victim ~= player then
			thrower:SetAttribute("HitCount", (thrower:GetAttribute("HitCount") or 0) + 1)
		end
	end
end

function group.Start()
	if not RunService:IsServer() then return end
	local gear = Gear[2]
	local thrown = setmetatable({}, { __mode = "k" })
	local grenades = {}

	RunService.PostSimulation:Connect(function(dt)
		for _, player in Players:GetPlayers() do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if not root or not humanoid then continue end
			local count = humanoid:GetAttribute("GrenadeCount") or 0
			if count > (thrown[humanoid] or 0) then
				thrown[humanoid] = count
				local part = effectPart({ Name = "Grenade", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.9, Position = root.Position + Vector3.new(0, 2, 0), Color = gear.Color })
				part.Parent = workspace
				table.insert(grenades, { part = part, player = player, velocity = humanoid:GetAttribute("GrenadeVelocity"), fuse = gear.Fuse })
			end
		end

		for i = #grenades, 1, -1 do
			local grenade = grenades[i]
			grenade.fuse -= dt
			local position = grenade.part.Position
			grenade.velocity += Vector3.new(0, -workspace.Gravity * 0.6 * dt, 0)
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { grenade.part, grenade.player.Character }
			params.RespectCanCollide = true
			local step = grenade.velocity * dt
			local hit = workspace:Raycast(position, step, params)
			if hit then
				local v = grenade.velocity
				grenade.velocity = (v - 2 * v:Dot(hit.Normal) * hit.Normal) * 0.5
				grenade.part.Position = hit.Position + hit.Normal * 0.45
			else
				grenade.part.Position = position + step
			end
			if grenade.fuse <= 0 then
				explode(grenade.player, grenade.part.Position, gear)
				grenade.part:Destroy()
				table.remove(grenades, i)
			end
		end
	end)
end

return group
