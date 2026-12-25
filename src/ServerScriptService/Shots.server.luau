--!strict
-- Turns shots into bullets, and decides what they hit. Only the server does this.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Ballistics = require(ReplicatedStorage.Rules.Ballistics)
local Rewind = require(ReplicatedStorage.Rules.Rewind)
local FallRules = require(ReplicatedStorage.Rules.FallRules)
local Weapon = require(ReplicatedStorage.Simulation.Weapon)
local Gun = require(ReplicatedStorage.Simulation.Gun)
local Feedback = ReplicatedStorage.ShotFeedback

local MAX_REWIND = 0.25
-- When a shot arrives, its shooter was looking at the world this long ago, plus most of their ping.
-- Measured on the rail target: 165 ms at 0 ping, 260 at 103, 290 at 153.
local VIEW_DELAY, PING_SHARE = 0.16, 0.9

type Bullet = { from: Vector3, player: Player, character: Instance?, pos: Vector3, vel: Vector3, age: number, travelled: number, share: number, delay: number, gun: any }
local bullets: { Bullet } = {}
local histories: { [Model]: Rewind.History } = {}

local function soldiers(): { Model }
	local list = CollectionService:GetTagged("Target") :: { any }
	for _, player in Players:GetPlayers() do
		if player.Character then table.insert(list, player.Character) end
	end
	return list
end

-- `from` is where the shooter stood, `push` the bullet's direction, `spot` the place on the part.
-- Each player's machine uses them to show the hit. They are kept on the model: attributes on one thing may
-- add up to 1024 bytes, and the root is nearly full of the soldier's own state.
local function hurt(model: Model, amount: number, from: Vector3, push: Vector3, part: string, spot: Vector3): boolean
	local root = model:FindFirstChild("HumanoidRootPart")
	if root then
		if FallRules.isFirst(time(), model:GetAttribute("HurtAt") :: number?) then -- a body falls from the hit that began it
			model:SetAttribute("FirstPart", part)
			model:SetAttribute("FirstPush", push)
			model:SetAttribute("FirstSpot", spot)
		end
		model:SetAttribute("HurtFrom", from)
		model:SetAttribute("HurtPush", push)
		model:SetAttribute("HurtPart", part)
		model:SetAttribute("HurtAt", time())
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		if humanoid.Health <= 0 then return false end
		humanoid.Health = math.max(humanoid.Health - amount, 0)
		return humanoid.Health <= 0
	end
	local left = math.max(((model:GetAttribute("Health") or 100) :: number) - amount, 0)
	model:SetAttribute("Health", left)
	return left <= 0
end

local function alive(model: Model): boolean
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	return if humanoid then humanoid.Health > 0 else ((model:GetAttribute("Health") or 0) :: number) > 0
end

local function fire(shot: Weapon.Shot)
	local character = shot.root.Parent
	if not character then return end
	local body = shot.root.CFrame.LookVector
	local flat = Vector3.new(shot.aim.X, 0, shot.aim.Z)
	if flat.Magnitude > 0.01 and math.deg(body:Angle(flat)) > shot.gun.MaxAimFromBody then return end
	local direction = Ballistics.spread(shot.aim, shot.spread, shot.count)
	-- the eye can see past an edge that the barrel is still behind. Then the shot hits that edge.
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	local muzzle = shot.eye + CFrame.lookAlong(Vector3.zero, shot.aim):VectorToWorldSpace(Vector3.new(0, -0.3, -shot.gun.Reach))
	if workspace:Raycast(shot.eye, muzzle - shot.eye, params) and not workspace:Raycast(shot.eye, shot.aim * (shot.gun.Reach + 0.2), params) then direction = (muzzle - shot.eye).Unit end
	table.insert(bullets, {
		from = shot.eye, player = shot.player, character = character, pos = shot.eye, vel = direction * shot.gun.BulletSpeed, age = 0, travelled = 0, share = 1, gun = shot.gun,
		delay = math.clamp(shot.player:GetNetworkPing() * PING_SHARE + VIEW_DELAY, 0, MAX_REWIND),
	})
end

-- Arms hold the gun across the chest, so an arm doesn't shield what is behind it: the bullet goes on into the body.
local function behindArm(arm: BasePart, model: Model, seen: CFrame, at: Vector3, dir: Vector3, params: RaycastParams): BasePart
	if not (string.find(arm.Name, "Arm") or string.find(arm.Name, "Hand")) then return arm end
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	local best, found = 1, arm
	for _, name in { "UpperTorso", "LowerTorso", "Neck", "Head" } do
		local part = model:FindFirstChild(name) :: BasePart?
		local t = part and Ballistics.hitBox(seen * root.CFrame:ToObjectSpace(part.CFrame), part.Size, at, dir * 3)
		if t and t < best then best, found = t, part :: BasePart end
	end
	return if workspace:Raycast(at, dir * 3 * best, params) then arm else found
end

-- Moves one bullet a step. Returns false when it is spent.
local function advance(bullet: Bullet, dt: number, all: { Model }): boolean
	local nextPos, nextVel = Ballistics.step(bullet.pos, bullet.vel, dt, bullet.gun)
	local from, ray = bullet.pos, nextPos - bullet.pos
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = all :: any
	params.RespectCanCollide = true
	for _ = 1, 4 do -- a step can pass through a few thin walls
		local wall = workspace:Raycast(from, ray, params)
		local reach = if wall then wall.Distance / ray.Magnitude else 1
		local best: number, hitPart: BasePart?, hitModel: Model?, hitSeen: CFrame = reach, nil, nil, CFrame.identity
		for _, model in all do
			local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
			if model == bullet.character or not root or not alive(model) then continue end
			local seen = Rewind.at(histories[model] or {}, time() - bullet.delay) or root.CFrame
			-- far from the line: skip the detailed check
			local along = math.clamp((seen.Position - from):Dot(ray) / ray:Dot(ray), 0, 1)
			if (from + ray * along - seen.Position).Magnitude > 6 then continue end
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") and part ~= root and part.Transparency < 1 and not Gun.isPart(part) then
					local t = Ballistics.hitBox(seen * root.CFrame:ToObjectSpace(part.CFrame), part.Size, from, ray)
					if t and t < best then best, hitPart, hitModel, hitSeen = t, part, model, seen end
				end
			end
		end
		if hitPart and hitModel then
			local at = from + ray * best
			hitPart = behindArm(hitPart, hitModel, hitSeen, at, ray.Unit, params)
			local distance = bullet.travelled + (at - bullet.pos).Magnitude
			local amount = Ballistics.damage(distance, (hitPart :: BasePart).Name, bullet.gun)
			local root, half = hitModel:FindFirstChild("HumanoidRootPart") :: BasePart, (hitPart :: BasePart).Size / 2
			local spot = (hitSeen * root.CFrame:ToObjectSpace((hitPart :: BasePart).CFrame)):PointToObjectSpace(at)
			local killed = hurt(hitModel, amount * bullet.share, bullet.from, ray.Unit, (hitPart :: BasePart).Name, spot:Max(-half):Min(half))
			if bullet.player.Parent then -- they may have left while it flew
				Feedback:FireClient(bullet.player, { part = (hitPart :: BasePart).Name, head = amount > bullet.gun.Body, killed = killed, at = at, damage = amount * bullet.share })
			end
			return false
		end
		if not wall then break end
		-- how thick is it? Look back from the far side.
		local dir = ray.Unit
		local behind = RaycastParams.new()
		behind.FilterType = Enum.RaycastFilterType.Include
		behind.FilterDescendantsInstances = { wall.Instance }
		local most = bullet.gun.SoftThickness + 0.05
		local back = workspace:Raycast(wall.Position + dir * most, -dir * most, behind)
		local thickness = if back then (back.Position - wall.Position).Magnitude else math.huge
		local kept = Ballistics.penetrate(wall.Material, thickness, bullet.gun)
		if not kept then return false end
		bullet.share *= kept
		local out = wall.Position + dir * (thickness + 0.01)
		ray = nextPos - out
		from = out
		if ray:Dot(dir) <= 0 then break end
	end
	bullet.travelled += (nextPos - bullet.pos).Magnitude
	bullet.pos, bullet.vel = nextPos, nextVel
	bullet.age += dt
	return bullet.age < bullet.gun.BulletLife
end

RunService.PostSimulation:Connect(function(dt)
	local all, now = soldiers(), time()
	local current: { [Model]: Rewind.History } = {}
	for _, model in all do
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local history = histories[model] or {}
			Rewind.record(history, now, root.CFrame)
			current[model] = history
		end
	end
	histories = current
	for _, shot in Weapon.Fired do fire(shot) end
	table.clear(Weapon.Fired)
	for i = #bullets, 1, -1 do
		if not advance(bullets[i], dt, all) then table.remove(bullets, i) end
	end
end)
