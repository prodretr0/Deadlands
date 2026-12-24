-- Server-run opponents that fill a solo match.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local PathfindingService = game:GetService("PathfindingService")
local Weapons = require(ReplicatedStorage.WeaponConfig)
local buildWeapon = require(ReplicatedStorage.WeaponModels)

local ServerStorage = game:GetService("ServerStorage")
local Settings = require(script.Parent.BotSettings)

-- the admin panel overrides settings through ServerStorage attributes
local function setting(name)
	return ServerStorage:GetAttribute("Bot" .. name) or Settings[name]
end
local WALK, SPRINT = 17, 24
local NAMES = { "Pixel", "Turbo", "Glitch", "Nova", "Zigzag", "Cobalt", "Mango", "Static" }

local Bots = {}
local folder = Instance.new("Folder")
folder.Name = "Bots"
folder.Parent = workspace

local brains = {} -- [model] = brain
local byId = {}
local noises = {} -- [model] = { count, at }
local template

local function makeTemplate()
	local description = Instance.new("HumanoidDescription")
	local skin = Color3.fromRGB(230, 190, 150)
	description.HeadColor, description.LeftArmColor, description.RightArmColor = skin, skin, skin
	description.TorsoColor = Color3.fromRGB(60, 66, 90)
	description.LeftLegColor, description.RightLegColor = Color3.fromRGB(30, 34, 48), Color3.fromRGB(30, 34, 48)
	local model = Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R6)
	for _, item in model:GetDescendants() do
		if item:IsA("LocalScript") or item:IsA("Script") then item:Destroy() end
	end
	return model
end

local function spawnModel(attributes, at)
	template = template or makeTemplate()
	local model = template:Clone()
	model.Name = attributes.DisplayName
	for key, value in attributes do model:SetAttribute(key, value) end
	local root = model.HumanoidRootPart
	local humanoid = model.Humanoid
	local weaponIndex = math.random(#Weapons)
	root:SetAttribute("Weapon", weaponIndex)
	root:SetAttribute("Holstered", false)
	humanoid.WalkSpeed = WALK
	humanoid.AutoRotate = true
	model:PivotTo(at)
	model.Parent = folder
	buildWeapon(weaponIndex, model["Right Arm"]).Parent = model
	byId[attributes.BotId] = model
	brains[model] = {
		awareness = {}, taken = 0, thoughtAt = os.clock(), patrolUntil = 0,
		weapon = Weapons[weaponIndex], ammo = Weapons[weaponIndex].MagazineSize,
		nextShot = 0, reloadEnds = 0, seenAt = nil, strafe = 1, nextThink = 0, nextPath = 0,
		path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true }),
	}
	return model
end

function Bots.spawn(number, team, at)
	local id = -1000 - number
	return spawnModel({ BotId = id, DisplayName = "[BOT] " .. NAMES[(number - 1) % #NAMES + 1], Team = team, Kills = 0, Deaths = 0 }, at)
end

-- a fresh body that keeps the old name, team and score
function Bots.respawn(old, at)
	if old.Parent ~= folder then return nil end
	local attributes = old:GetAttributes()
	brains[old] = nil
	old:Destroy()
	return spawnModel(attributes, at)
end

function Bots.get(id) return byId[id] end
function Bots.list() return folder:GetChildren() end

function Bots.clear()
	table.clear(brains)
	table.clear(byId)
	table.clear(noises)
	folder:ClearAllChildren()
end

local function fighters()
	local list = {}
	for _, player in Players:GetPlayers() do
		if player.Character then table.insert(list, { model = player.Character, team = player:GetAttribute("Team") }) end
	end
	for _, model in folder:GetChildren() do
		table.insert(list, { model = model, team = model:GetAttribute("Team") })
	end
	return list
end

local function alive(model)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0 and model:FindFirstChild("HumanoidRootPart") ~= nil
end


local function sightParams(all)
	local bodies = {}
	for _, f in all do table.insert(bodies, f.model) end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = bodies
	return params
end

local function canSee(model, other, walls)
	local root = model.HumanoidRootPart
	local eye = root.Position + Vector3.new(0, 1.5, 0)
	local offset = other.HumanoidRootPart.Position - eye
	if offset.Magnitude > setting("ViewRange") then return false end
	-- only what is inside the cone, except someone right on top of them
	if offset.Magnitude > 8 then
		local flat = (offset * Vector3.new(1, 0, 1)).Unit
		if root.CFrame.LookVector:Dot(flat) < math.cos(math.rad(setting("ViewAngle") / 2)) then return false end
	end
	-- head or body showing is enough
	local head = other:FindFirstChild("Head")
	return workspace:Raycast(eye, offset, walls) == nil
		or (head ~= nil and workspace:Raycast(eye, head.Position - eye, walls) == nil)
end

local function remember(brain, other, now)
	brain.target = other
	brain.lastKnown = other.HumanoidRootPart.Position
	brain.knownAt = now
end

-- updates what this bot knows: sight builds up awareness, gunfire and pain give a location
local function perceive(model, brain, all, now, dt)
	local root = model.HumanoidRootPart
	local team = model:GetAttribute("Team")
	local walls = sightParams(all)
	local best, bestDistance
	for _, f in all do
		local other = f.model
		if other == model or not alive(other) or (team and f.team == team) then continue end
		if other.Humanoid:GetAttribute("Cloaked") then
			brain.awareness[other] = nil
			continue
		end
		local distance = (other.HumanoidRootPart.Position - root.Position).Magnitude
		local level = brain.awareness[other] or 0
		if canSee(model, other, walls) then
			local needed = setting("NoticeTime") * math.clamp(distance / 60, 0.25, 1.5)
			if other.HumanoidRootPart:GetAttribute("Crouching") then needed *= 1.6 end
			level = math.min(level + dt / needed, 1)
			if level >= 1 and (not bestDistance or distance < bestDistance) then best, bestDistance = other, distance end
		else
			level = math.max(level - dt * 0.6, 0)
		end
		brain.awareness[other] = level

		local noise = noises[other]
		if noise and now - noise.at < 0.3 and distance < setting("HearingRange") and not brain.visible then
			remember(brain, other, now)
		end
	end

	-- being shot tells them where from
	local taken = root:GetAttribute("DamageTaken") or 0
	if taken > brain.taken then
		local attackerId = root:GetAttribute("LastAttacker")
		local attacker = byId[attackerId]
		local player = not attacker and attackerId and Players:GetPlayerByUserId(attackerId)
		if player then attacker = player.Character end
		if attacker and alive(attacker) and not brain.visible then remember(brain, attacker, now) end
	end
	brain.taken = taken

	brain.visible = best ~= nil
	if best then
		remember(brain, best, now)
	elseif brain.knownAt and (now - brain.knownAt > setting("MemoryTime") or not brain.target or not alive(brain.target)) then
		brain.target, brain.lastKnown, brain.knownAt = nil, nil, nil
	end
end

-- turns at a limited speed and returns how many degrees are still left
local function turnToward(root, position, dt)
	local flat = (position - root.Position) * Vector3.new(1, 0, 1)
	if flat.Magnitude < 0.1 then return 0 end
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	local angle = math.atan2(look:Cross(flat).Y, look:Dot(flat))
	local step = math.clamp(angle, -math.rad(setting("TurnSpeed")) * dt, math.rad(setting("TurnSpeed")) * dt)
	-- eases in as it lines up, so it does not stop dead
	step *= math.clamp(math.abs(angle) / math.rad(35), 0.25, 1)
	root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, step, 0) * root.CFrame.Rotation
	return math.deg(math.abs(angle - step))
end

local function shoot(model, brain, target)
	local root = model.HumanoidRootPart
	local weapon = brain.weapon
	local origin = root.Position + Vector3.new(0, 1.5, 0)
	local distance = (target.HumanoidRootPart.Position - origin).Magnitude
	-- imperfect aim: worse at range and against a moving target
	local miss = 0.6 + distance * 0.025 + target.HumanoidRootPart.AssemblyLinearVelocity.Magnitude * 0.04
	local point = target.HumanoidRootPart.Position + Vector3.new(math.random() - 0.5, math.random() - 0.3, math.random() - 0.5) * miss * 2
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { model }
	local aim = CFrame.lookAt(origin, point)
	local totals = {}
	local team = model:GetAttribute("Team")
	for pellet = 1, weapon.Pellets do
		local tilt = math.rad(weapon.Spread) * math.sqrt(math.random())
		local direction = (aim * CFrame.Angles(0, 0, math.random() * math.pi * 2) * CFrame.Angles(tilt, 0, 0)).LookVector
		local result = workspace:Raycast(origin, direction * weapon.Range, params)
		root:SetAttribute("ShotEnd" .. pellet, if result then result.Position else origin + direction * weapon.Range)
		local hit = result and result.Instance:FindFirstAncestorOfClass("Model")
		if not hit or not alive(hit) then continue end
		local player = Players:GetPlayerFromCharacter(hit)
		local hitTeam
		if player then hitTeam = player:GetAttribute("Team") else hitTeam = hit:GetAttribute("Team") end
		if team and hitTeam == team then continue end
		local damage = weapon.Damage * setting("DamageScale")
		if result.Instance.Name == "Head" then damage *= weapon.HeadshotMultiplier end
		totals[hit.HumanoidRootPart] = (totals[hit.HumanoidRootPart] or 0) + damage
	end
	root:SetAttribute("Pellets", weapon.Pellets)
	root:SetAttribute("ShotCount", (root:GetAttribute("ShotCount") or 0) + 1)
	for targetRoot, damage in totals do
		targetRoot:SetAttribute("LastAttacker", model:GetAttribute("BotId"))
		targetRoot:SetAttribute("DamageTaken", (targetRoot:GetAttribute("DamageTaken") or 0) + damage)
	end
end

local function travel(model, brain, goal, now)
	local humanoid = model.Humanoid
	local root = model.HumanoidRootPart
	if now >= brain.nextPath and not brain.computing then
		brain.nextPath = now + 1.2
		brain.computing = true
		task.spawn(function()
			local ok = pcall(function() brain.path:ComputeAsync(root.Position, goal) end)
			if ok and brain.path.Status == Enum.PathStatus.Success then
				brain.points, brain.index = brain.path:GetWaypoints(), 2
			else
				brain.points = nil
			end
			brain.computing = false
		end)
	end
	local point = brain.points and brain.points[brain.index]
	if point and (point.Position - root.Position) * Vector3.new(1, 0, 1) and ((point.Position - root.Position) * Vector3.new(1, 0, 1)).Magnitude < 3 then
		brain.index += 1
		point = brain.points[brain.index]
	end
	if point and point.Action == Enum.PathWaypointAction.Jump then humanoid.Jump = true end
	humanoid:MoveTo(if point then point.Position else goal)
end

local function think(model, brain, all, now, dt)
	if not alive(model) then return end
	local humanoid = model.Humanoid
	local root = model.HumanoidRootPart
	local weapon = brain.weapon
	if brain.reloadEnds > 0 and now >= brain.reloadEnds then
		brain.ammo, brain.reloadEnds = weapon.MagazineSize, 0
	end

	if now >= brain.nextThink then
		perceive(model, brain, all, now, now - brain.thoughtAt)
		brain.thoughtAt, brain.nextThink = now, now + 0.1
	end

	local target = brain.target
	if target and not alive(target) then
		brain.target, brain.lastKnown, target = nil, nil, nil
	end
	local offset = target and target.HumanoidRootPart.Position - root.Position
	local fighting = target ~= nil and brain.visible and offset.Magnitude < math.min(weapon.Range, 90)
	root:SetAttribute("Aiming", fighting)
	humanoid.AutoRotate = not fighting

	if not fighting then
		brain.linedUpAt = nil
		root:SetAttribute("AimPitch", 0)
		if brain.lastKnown and (brain.lastKnown - root.Position).Magnitude > 4 then
			-- hunt where they were last seen or heard, not where they are now
			humanoid.WalkSpeed = SPRINT
			travel(model, brain, brain.lastKnown, now)
		else
			if not brain.patrol or (brain.patrol - root.Position).Magnitude < 6 or now > brain.patrolUntil then
				brain.patrol = Vector3.new(math.random(-70, 70), root.Position.Y, math.random(-70, 70))
				brain.patrolUntil = now + 8
			end
			humanoid.WalkSpeed = WALK
			travel(model, brain, brain.patrol, now)
		end
		return
	end

	-- in a fight: swing round to face them, strafe, hop now and then
	humanoid.WalkSpeed = WALK
	local remaining = turnToward(root, target.HumanoidRootPart.Position, dt)
	root:SetAttribute("AimPitch", math.asin(math.clamp(offset.Unit.Y, -0.9, 0.9)))
	local flat = offset * Vector3.new(1, 0, 1)
	if now >= (brain.nextStrafe or 0) then
		brain.nextStrafe = now + 0.6 + math.random()
		brain.strafe = if math.random() < 0.5 then -1 else 1
		if math.random() < 0.2 then humanoid.Jump = true end
	end
	local ideal = if weapon.Name == "Shotgun" then 14 elseif weapon.Name == "Sniper" then 55 else 28
	local approach = if flat.Magnitude > ideal + 6 then 1 elseif flat.Magnitude < ideal - 6 then -1 else 0
	local direction = flat.Unit:Cross(Vector3.yAxis) * brain.strafe + flat.Unit * approach
	humanoid:MoveTo(root.Position + direction.Unit * 6)

	if remaining > setting("AimTolerance") then
		brain.linedUpAt = nil
		return
	end
	brain.linedUpAt = brain.linedUpAt or now
	if now - brain.linedUpAt < setting("ReactionTime") or brain.reloadEnds > 0 or now < brain.nextShot then return end
	if brain.ammo <= 0 then
		brain.reloadEnds = now + weapon.ReloadTime
		return
	end
	brain.ammo -= 1
	brain.nextShot = now + weapon.FireInterval * (1.2 + math.random() * 0.6)
	shoot(model, brain, target)
end

RunService.Heartbeat:Connect(function(dt)
	if ReplicatedStorage.Match:GetAttribute("Phase") ~= "Playing" or next(brains) == nil then return end
	local all = fighters()
	local now = os.clock()
	-- note who has just fired
	for _, f in all do
		local root = f.model:FindFirstChild("HumanoidRootPart")
		if not root then continue end
		local count = root:GetAttribute("ShotCount") or 0
		local noise = noises[f.model]
		if not noise then
			noises[f.model] = { count = count, at = 0 }
		elseif count > noise.count then
			noise.count, noise.at = count, now
		end
	end
	for model, brain in brains do
		if model.Parent then think(model, brain, all, now, dt) end
	end
end)

return Bots
