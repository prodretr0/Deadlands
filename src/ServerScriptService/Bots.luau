-- Server-run opponents that fill empty places in a match.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local PathfindingService = game:GetService("PathfindingService")
local ServerStorage = game:GetService("ServerStorage")
local Weapons = require(ReplicatedStorage.WeaponConfig)
local FIGHT_RANGE = {} -- how far away each kind of gun is used
for _, kind in require(ReplicatedStorage.WeaponCategories) do FIGHT_RANGE[kind.Name] = kind.BotRange end
local Hitboxes = require(ReplicatedStorage.Simulation.Hitboxes)
local CombatRules = require(ReplicatedStorage.Simulation.CombatRules)
local Damage = require(ReplicatedStorage.Simulation.Damage)
local Settings = require(script.Parent.BotSettings)

-- the admin panel overrides settings through ServerStorage attributes
local function setting(name)
	local level = Settings.Levels[ServerStorage:GetAttribute("BotDifficulty") or Settings.Difficulty] or {}
	return (ServerStorage:GetAttribute("Bot" .. name) or Settings[name]) * (level[name] or 1)
end
local WALK, SPRINT = 17, 24
local FLAT = Vector3.new(1, 0, 1)
local NAMES = { "Pixel", "Turbo", "Glitch", "Nova", "Zigzag", "Cobalt", "Mango", "Static", "Rocket", "Bingo", "Quartz", "Fizz", "Comet", "Jinx", "Rivet", "Echo" }

local Bots = {}
local folder = Instance.new("Folder")
folder.Name = "Bots"
folder.Parent = workspace

local brains = {} -- [model] = brain
local byId = {}
local noises = {} -- [model] = { count, at }
local template, preparing
local area = { x = 70, z = 70, hunt = 0 } -- where bots wander on the current map

-- hunt is how often a bot with nothing to do walks toward an enemy instead of somewhere random
function Bots.setArea(sizeX, sizeZ, hunt)
	area = { x = sizeX / 2 - 10, z = sizeZ / 2 - 10, hunt = hunt }
end

-- The body comes from a web call, so it can fail. Returns true once a body is ready.
function Bots.prepare()
	if template then return true end
	if preparing then return false end
	preparing = true
	local ok, model = pcall(function()
		local description = Instance.new("HumanoidDescription")
		local skin = Color3.fromRGB(230, 190, 150)
		description.HeadColor, description.LeftArmColor, description.RightArmColor = skin, skin, skin
		description.TorsoColor = Color3.fromRGB(60, 66, 90)
		description.LeftLegColor, description.RightLegColor = Color3.fromRGB(30, 34, 48), Color3.fromRGB(30, 34, 48)
		return Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R6)
	end)
	preparing = false
	if not ok then
		warn(`[Bots] could not create the bot body, will retry: {model}`)
		return false
	end
	for _, item in model:GetDescendants() do
		if item:IsA("LocalScript") or item:IsA("Script") then item:Destroy() end
	end
	template = model
	return true
end

local function spawnModel(attributes, at)
	local model = template:Clone()
	model.Name = attributes.DisplayName
	for key, value in attributes do model:SetAttribute(key, value) end
	local root, humanoid = model.HumanoidRootPart, model.Humanoid
	local weaponIndex = attributes.OnlyGun or math.random(#Weapons)
	local weapon = Weapons[weaponIndex]
	root:SetAttribute("Weapon", weaponIndex)
	root:SetAttribute("Holstered", false)
	root:SetAttribute("ProtectedUntil", time() + 1.5)
	humanoid.WalkSpeed = WALK
	humanoid.AutoRotate = true
	model:PivotTo(at)
	model.Parent = folder
	byId[attributes.BotId] = model
	local now = os.clock()
	brains[model] = {
		awareness = {}, hurtAt = 0, thoughtAt = now, patrolUntil = 0,
		weapon = weapon, ammo = weapon.MagazineSize, nextShot = 0, reloadEnds = 0, strafe = 1,
		nextThink = now + math.random() * 0.1, -- spread out so bots do not all think on one frame
		nextPath = 0, movedAt = now, movedFrom = at.Position,
		path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true }),
	}
	return model
end

-- Returns nil if no body is ready yet; the match loop simply asks again.
function Bots.spawn(team, at, extra)
	if not template then return nil end
	local number = 1
	while byId[-1000 - number] do number += 1 end
	local name = NAMES[(number - 1) % #NAMES + 1]
	local attributes = { BotId = -1000 - number, DisplayName = "[BOT] " .. name, Team = team, Kills = 0, Deaths = 0, Assists = 0 }
	for key, value in extra or {} do attributes[key] = value end
	return spawnModel(attributes, at)
end

-- hands a living bot a different gun
function Bots.arm(model, weaponIndex)
	local brain, root = brains[model], model:FindFirstChild("HumanoidRootPart")
	if not brain or not root then return end
	local weapon = Weapons[weaponIndex]
	brain.weapon, brain.ammo, brain.reloadEnds, brain.nextShot = weapon, weapon.MagazineSize, 0, os.clock() + 0.5
	root:SetAttribute("Weapon", weaponIndex)
end

-- a fresh body that keeps the old name, team and score
function Bots.respawn(old, at)
	if old.Parent ~= folder then return nil end
	local attributes = old:GetAttributes()
	Bots.remove(old)
	return spawnModel(attributes, at)
end

function Bots.remove(model)
	brains[model] = nil
	local id = model:GetAttribute("BotId")
	if byId[id] == model then byId[id] = nil end
	model:Destroy()
end

function Bots.get(id) return byId[id] end
function Bots.list() return folder:GetChildren() end

function Bots.clear()
	table.clear(brains)
	table.clear(byId)
	folder:ClearAllChildren()
end

local function headOf(root, model)
	local head = model:FindFirstChild("Head")
	return Hitboxes.eye(root), head ~= nil
end

local function canSee(model, other, walls)
	local root, otherRoot = model.HumanoidRootPart, other.HumanoidRootPart
	local eye = Hitboxes.eye(root)
	local offset = Hitboxes.center(otherRoot) - eye
	if offset.Magnitude > setting("ViewRange") then return false end
	-- only what is inside the cone, except someone right on top of them
	if offset.Magnitude > 8 then
		local flat = (offset * FLAT).Unit
		if root.CFrame.LookVector:Dot(flat) < math.cos(math.rad(setting("ViewAngle") / 2)) then return false end
	end
	-- head or body showing is enough
	if workspace:Raycast(eye, offset, walls) == nil then return true end
	local head, exists = headOf(otherRoot, other)
	return exists and workspace:Raycast(eye, head - eye, walls) == nil
end

local function remember(brain, other, now)
	brain.target = other
	brain.lastKnown = other.HumanoidRootPart.Position
	brain.knownAt = now
end

-- updates what this bot knows: sight builds up awareness, gunfire and pain give a location
local function perceive(model, brain, scene, now, dt)
	local root = model.HumanoidRootPart
	local team = model:GetAttribute("Team")
	local best, bestDistance
	for other in brain.awareness do
		if not other.Parent then brain.awareness[other] = nil end
	end
	for _, other in scene.models do
		if other == model or not Hitboxes.alive(other) or Hitboxes.friends(team, Hitboxes.teamOf(other)) then continue end
		if other:FindFirstChildOfClass("Humanoid"):GetAttribute("Cloaked") then
			brain.awareness[other] = nil
			continue
		end
		local distance = (other.HumanoidRootPart.Position - root.Position).Magnitude
		local level = brain.awareness[other] or 0
		if canSee(model, other, scene.params) then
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
	local attackerId, hurtAt = Damage.lastAttacker(root, time())
	if attackerId and hurtAt > brain.hurtAt then
		brain.hurtAt = hurtAt
		local player = Players:GetPlayerByUserId(attackerId)
		local attacker = byId[attackerId] or (player and player.Character)
		if attacker and Hitboxes.alive(attacker) and not brain.visible and not Hitboxes.friends(team, Hitboxes.teamOf(attacker)) then
			remember(brain, attacker, now)
		end
	end

	brain.visible = best ~= nil
	if best then
		remember(brain, best, now)
	elseif brain.knownAt and (now - brain.knownAt > setting("MemoryTime") or not brain.target or not Hitboxes.alive(brain.target)) then
		brain.target, brain.lastKnown, brain.knownAt = nil, nil, nil
	end
end

-- turns at a limited speed and returns how many degrees are still left
local function turnToward(root, position, dt)
	local flat = (position - root.Position) * FLAT
	if flat.Magnitude < 0.1 then return 0 end
	local look = root.CFrame.LookVector * FLAT
	local angle = math.atan2(look:Cross(flat).Y, look:Dot(flat))
	local step = math.clamp(angle, -math.rad(setting("TurnSpeed")) * dt, math.rad(setting("TurnSpeed")) * dt)
	-- eases in as it lines up, so it does not stop dead
	step *= math.clamp(math.abs(angle) / math.rad(35), 0.25, 1)
	root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, step, 0) * root.CFrame.Rotation
	return math.deg(math.abs(angle - step))
end

-- Returns false if a teammate is in the way, so the bot can step aside instead.
local function shoot(model, brain, target, scene)
	local root, targetRoot = model.HumanoidRootPart, target.HumanoidRootPart
	local weapon = brain.weapon
	local origin = Hitboxes.eye(root)
	local center = Hitboxes.center(targetRoot)
	local team = model:GetAttribute("Team")
	local _, first = Hitboxes.cast(scene, origin, center - origin, model)
	if first and first ~= target and Hitboxes.friends(team, Hitboxes.teamOf(first)) then return false end

	-- imperfect aim: worse at range and against a moving target
	local miss = (0.6 + (center - origin).Magnitude * 0.025 + targetRoot.AssemblyLinearVelocity.Magnitude * 0.04) * setting("AimError")
	local point = center + Vector3.new(math.random() - 0.5, math.random() - 0.3, math.random() - 0.5) * miss * 2
	local aim = CFrame.lookAt(origin, point)
	local totals = {}
	for pellet = 1, weapon.Pellets do
		local tilt = math.rad(weapon.Spread) * math.sqrt(math.random())
		local direction = (aim * CFrame.Angles(0, 0, math.random() * math.pi * 2) * CFrame.Angles(tilt, 0, 0)).LookVector
		local stop, hit, part = Hitboxes.cast(scene, origin, direction * weapon.Range, model)
		root:SetAttribute("ShotEnd" .. pellet, stop)
		if not hit or Hitboxes.friends(team, Hitboxes.teamOf(hit)) then continue end
		local total = totals[hit] or { amount = 0, head = false }
		total.amount += CombatRules.damage(weapon, part, setting("DamageScale"))
		total.head = total.head or part == "Head"
		totals[hit] = total
	end
	root:SetAttribute("Pellets", weapon.Pellets)
	root:SetAttribute("ShotCount", (root:GetAttribute("ShotCount") or 0) + 1)
	root:SetAttribute("ProtectedUntil", 0)
	for hit, total in totals do
		Damage.deal(hit.HumanoidRootPart, model:GetAttribute("BotId"), total.amount, weapon.Name, total.head)
	end
	return true
end

-- Walks a path. A new path is only worked out when the goal has moved or the old one is used up.
local function travel(model, brain, goal, now)
	local humanoid, root = model.Humanoid, model.HumanoidRootPart
	local point = brain.points and brain.points[brain.index]
	local stale = not point or not brain.pathGoal or (brain.pathGoal - goal).Magnitude > 6
	if stale and now >= brain.nextPath and not brain.computing then
		brain.nextPath = now + 0.8
		brain.computing = true
		task.spawn(function()
			local ok = pcall(brain.path.ComputeAsync, brain.path, root.Position, goal)
			if ok and brain.path.Status == Enum.PathStatus.Success then
				brain.points, brain.index, brain.pathGoal = brain.path:GetWaypoints(), 2, goal
			else
				brain.points, brain.patrol = nil, nil -- cannot get there: pick somewhere else
			end
			brain.computing = false
		end)
	end
	if point and ((point.Position - root.Position) * FLAT).Magnitude < 3 then
		brain.index += 1
		point = brain.points[brain.index]
	end
	if point and point.Action == Enum.PathWaypointAction.Jump then humanoid.Jump = true end
	humanoid:MoveTo(if point then point.Position else goal)
end

-- Notices when a bot is walking but not getting anywhere, and shakes it loose.
local function unstick(model, brain, now)
	local position = model.HumanoidRootPart.Position
	if (position - brain.movedFrom).Magnitude > 2 then
		brain.movedFrom, brain.movedAt = position, now
	elseif now - brain.movedAt > 1.2 then
		brain.movedFrom, brain.movedAt = position, now
		brain.points, brain.patrol, brain.nextPath = nil, nil, 0
		brain.strafe = -brain.strafe
		model.Humanoid.Jump = true
	end
end

local function wander(model, scene)
	if math.random() < area.hunt then
		local enemies = {}
		for _, other in scene.models do
			if other ~= model and Hitboxes.alive(other) and not Hitboxes.friends(model:GetAttribute("Team"), Hitboxes.teamOf(other)) then table.insert(enemies, Hitboxes.rootOf(other).Position) end
		end
		if #enemies > 0 then return enemies[math.random(#enemies)] end
	end
	return Vector3.new((math.random() * 2 - 1) * area.x, 4, (math.random() * 2 - 1) * area.z)
end

local function think(model, brain, scene, now, dt)
	if not Hitboxes.alive(model) then return end
	local humanoid, root, weapon = model.Humanoid, model.HumanoidRootPart, brain.weapon
	if brain.reloadEnds > 0 and now >= brain.reloadEnds then
		brain.ammo, brain.reloadEnds = weapon.MagazineSize, 0
	end

	if now >= brain.nextThink then
		perceive(model, brain, scene, now, now - brain.thoughtAt)
		brain.thoughtAt, brain.nextThink = now, now + 0.1
	end
	unstick(model, brain, now)

	local target = brain.target
	if target and not Hitboxes.alive(target) then
		brain.target, brain.lastKnown, brain.visible, target = nil, nil, false, nil
	end
	local offset = target and target.HumanoidRootPart.Position - root.Position
	local fighting = target ~= nil and brain.visible and offset.Magnitude < math.min(weapon.Range, 90)
	root:SetAttribute("Aiming", fighting)
	humanoid.AutoRotate = not fighting

	if not fighting then
		brain.linedUpAt = nil
		root:SetAttribute("AimPitch", 0)
		-- a quiet moment is a good time to reload
		if brain.reloadEnds == 0 and brain.ammo < weapon.MagazineSize * 0.5 then brain.reloadEnds = now + weapon.ReloadTime end
		if brain.lastKnown and (brain.lastKnown - root.Position).Magnitude > 4 then
			-- hunt where they were last seen or heard, not where they are now
			humanoid.WalkSpeed = SPRINT
			travel(model, brain, brain.lastKnown, now)
		else
			if not brain.patrol or (brain.patrol - root.Position).Magnitude < 6 or now > brain.patrolUntil then
				brain.patrol = wander(model, scene)
				brain.patrolUntil = now + math.max(8, (brain.patrol - root.Position).Magnitude / WALK * 1.2)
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
	local flat = offset * FLAT
	local toward = if flat.Magnitude > 0.1 then flat.Unit else root.CFrame.LookVector
	if now >= (brain.nextStrafe or 0) then
		brain.nextStrafe = now + 0.6 + math.random()
		brain.strafe = if math.random() < 0.5 then -1 else 1
		if math.random() < 0.2 then humanoid.Jump = true end
	end
	local ideal = FIGHT_RANGE[weapon.Category]
	local approach = if flat.Magnitude > ideal + 6 then 1 elseif flat.Magnitude < ideal - 6 then -1 else 0
	local direction = toward:Cross(Vector3.yAxis) * brain.strafe + toward * approach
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
	if shoot(model, brain, target, scene) then
		brain.ammo -= 1
		brain.nextShot = now + weapon.FireInterval * (1.2 + math.random() * 0.6)
	else
		brain.nextShot = now + 0.25
	end
end

RunService.Heartbeat:Connect(function(dt)
	if next(brains) == nil or ReplicatedStorage.Match:GetAttribute("Phase") ~= "Playing" then return end
	local scene = Hitboxes.scene() -- shared by every bot this frame
	local now = os.clock()
	for model in noises do
		if not model.Parent then noises[model] = nil end
	end
	-- note who has just fired
	for _, model in scene.models do
		local root = Hitboxes.rootOf(model)
		if not root then continue end
		local count = root:GetAttribute("ShotCount") or 0
		local noise = noises[model]
		if not noise then
			noises[model] = { count = count, at = 0 }
		elseif count > noise.count then
			noise.count, noise.at = count, now
		end
	end
	for model, brain in brains do
		if not model.Parent then continue end
		-- one confused bot must not stop the others
		local ok, problem = pcall(think, model, brain, scene, now, dt)
		if not ok and not brain.warned then
			brain.warned = true
			warn(`[Bots] {model.Name}: {problem}`)
		end
	end
end)

return Bots
