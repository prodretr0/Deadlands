--!strict
-- Animates soldiers. The user's own clips move the body; this adds what they do not cover:
-- a deeper crouch, prone, leaning, moving sideways, looking up and down, feet on the ground, and holding the rifle.
-- Runs on the server too, so bullets meet the same body everyone sees.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("Movement"))
local Body = require(script.Parent:WaitForChild("Body"))
local Keep = require(ReplicatedStorage:WaitForChild("Rules"):WaitForChild("Keep"))
local Hold = require(script.Parent:WaitForChild("Hold"))
local Gun = require(script.Parent:WaitForChild("Gun"))
local Sync = require(ReplicatedStorage.Rules:WaitForChild("SyncRules"))
local Footing = require(script.Parent:WaitForChild("Footing"))
local Clips = ReplicatedStorage:WaitForChild("Animations"):WaitForChild("Movement")

local group = {}

local WALK_STRIDE, RUN_STRIDE, CROUCH_STRIDE = 4.24, 6.94, 4.82 -- studs covered by one loop, measured from the clips
local RUN_FROM = 7 -- studs a second
local FADE = 0.15
local LEAST_LEG = 0.8 -- the least height of a hip above its foot
local CLIPS: { [string]: Animation } = {
	Idle = Clips.Idle.Main, Walk = Clips.Walk.Main, Run = Clips.Run.Main,
	CrouchStand = Clips.Crouch.Stand, CrouchMove = Clips.Crouch.Move,
	Slide = Clips.Slide.Main, Jump = Clips.Jump.Main,
}

---------------------------------------------------------------- the clips, in the simulation

function group.SimulatePlayer(_player: Player, humanoid: Humanoid, root: BasePart, _context: Instance, _dt: number)
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then return end
	local velocity = (root:GetAttribute("Velocity") or Vector3.zero) :: Vector3
	local speed = velocity.Magnitude
	local stance = root:GetAttribute("Stance")
	local wanted, rate = "Idle", 1
	if humanoid.FloorMaterial == Enum.Material.Air or time() < ((root:GetAttribute("VaultEndsAt") or -99) :: number) then
		wanted = "Jump"
	elseif stance == "Slide" then
		wanted = "Slide"
	elseif stance == "Prone" then
		wanted = "Idle"
	elseif stance == "Crouch" then
		if speed > 0.5 then wanted, rate = "CrouchMove", speed / CROUCH_STRIDE else wanted = "CrouchStand" end
	elseif speed > RUN_FROM then
		wanted, rate = "Run", math.min(speed / RUN_STRIDE, 2.1)
	elseif speed > 0.5 then
		wanted, rate = "Walk", speed / WALK_STRIDE
	end
	if speed > 0.5 and velocity.Unit:Dot(root.CFrame.LookVector) < -0.3 then rate = -rate end
	rate = math.round(rate * 20) / 20 -- small changes are not worth sending
	for name, clip in CLIPS do
		-- looked up every step: a rollback can replace a track, and Roblox drops the ones that are not playing
		local track = animator:GetTrackByAnimationId(clip.AnimationId)
		if name == wanted then
			if not track then track = animator:LoadAnimation(clip) end
			if track then
				if not track.IsPlaying then
					track.Looped = true
					track:Play(FADE)
				end
				if track.Speed ~= rate then track:AdjustSpeed(rate) end
			end
		elseif track and track.IsPlaying then
			track:Stop(FADE)
		end
	end
end

---------------------------------------------------------------- everything else, after the clips

type Rig = {
	root: BasePart, joints: { [string]: Motor6D }, base: { [Motor6D]: CFrame }, wrote: { [Motor6D]: CFrame }, grips: { [Motor6D]: CFrame },
	yaw: number, back: number, crawl: number, footing: Footing.State, pitch: number, skipped: number, waited: number,
	clip: { [string]: Vector3 }, jump: { [string]: Vector3 },
}
local rigs: { [Model]: Rig } = Keep.new()

local function motor(character: Instance, part: string, name: string): Motor6D?
	local holder = character:FindFirstChild(part)
	local joint = holder and holder:FindFirstChild(name)
	return if joint and joint:IsA("Motor6D") then joint else nil
end

local JOINTS = {
	Pelvis = { "HumanoidRootPart", "LowerTorso" }, Waist = { "LowerTorso", "UpperTorso" },
	Neck = { "UpperTorso", "Neck" }, Head = { "Neck", "Head" },
	LeftHip = { "LowerTorso", "LeftUpperLeg" }, LeftKnee = { "LeftUpperLeg", "LeftLowerLeg" }, LeftAnkle = { "LeftLowerLeg", "LeftFoot" },
	RightHip = { "LowerTorso", "RightUpperLeg" }, RightKnee = { "RightUpperLeg", "RightLowerLeg" }, RightAnkle = { "RightLowerLeg", "RightFoot" },
	LeftShoulder = { "UpperTorso", "LeftUpperArm" }, LeftElbow = { "LeftUpperArm", "LeftLowerArm" },
	RightShoulder = { "UpperTorso", "RightUpperArm" }, RightElbow = { "RightUpperArm", "RightLowerArm" },
}

local function rigFor(character: Model): Rig?
	local known = rigs[character]
	if known then return known end
	local joints = {}
	for name, path in JOINTS do
		local joint = motor(character, path[1], path[2])
		if not joint then return nil end
		joints[name] = joint
	end
	local rig: Rig = { root = character:FindFirstChild("HumanoidRootPart") :: BasePart, joints = joints, base = {}, wrote = {}, grips = {}, yaw = 0, back = 1, crawl = 0, footing = Footing.new(), clip = {}, jump = {}, pitch = 0, skipped = 99, waited = 0 }
	rigs[character] = rig
	return rig
end

local function ease(from: number, to: number, speed: number, dt: number): number
	return from + (to - from) * (1 - math.exp(-speed * dt))
end

local function pose(character: Model, dt: number)
	local rig = rigFor(character)
	if not rig then return end
	local root, joints = rig.root, rig.joints
	local function attribute(name: string): number return (root:GetAttribute(name) or 0) :: number end

	-- what the clips asked for. If the animator skipped this frame, use what it said last.
	local T: { [string]: CFrame } = {}
	for name, joint in joints do
		if rig.wrote[joint] == nil or joint.Transform ~= rig.wrote[joint] then rig.base[joint] = joint.Transform end
		T[name] = rig.base[joint]
	end
	local function child(parent: CFrame, name: string): CFrame -- joint frame of the child
		return parent * joints[name].C0 * T[name]
	end
	local function part(frame: CFrame, name: string): CFrame return frame * joints[name].C1:Inverse() end
	local function solve(parent: CFrame, name: string, frame: CFrame) T[name] = (parent * joints[name].C0):Inverse() * frame end

	local low, drop, lean, slide = attribute("Low"), attribute("Drop"), attribute("Lean"), attribute("SlideBlend")
	rig.pitch = ease(rig.pitch, attribute("Pitch"), 22, dt) -- it arrives in small jumps
	local pitch = rig.pitch
	local velocity = root.CFrame:VectorToObjectSpace((root:GetAttribute("Velocity") or Vector3.zero) :: Vector3)

	-- everything below is relative to HumanoidRootPart
	local pelvis = part(child(CFrame.identity, "Pelvis"), "Pelvis")
	local feet: { [string]: CFrame } = {}
	for _, side in { "Left", "Right" } do
		local thigh = part(child(pelvis, side .. "Hip"), side .. "Hip")
		local shin = part(child(thigh, side .. "Knee"), side .. "Knee")
		local foot = child(shin, side .. "Ankle")
		-- one clip can take over from another in a single step. Hide the jump, then let it fade out.
		local at, before = foot.Position, rig.clip[side]
		local jump = rig.jump[side] or Vector3.zero
		if before and (at - before).Magnitude > 0.4 + 0.03 * velocity.Magnitude then jump += before - at end
		rig.clip[side], rig.jump[side] = at, jump * math.exp(-14 * dt)
		feet[side] = foot + rig.jump[side]
	end

	-- moving sideways: turn the hips and legs toward the way we are going
	local wantYaw = 0
	if velocity.Magnitude > 1 and slide < 0.5 and drop < 0.5 then
		local forward = if velocity.Z > velocity.Magnitude * 0.3 then -1 else 1
		wantYaw = math.clamp(math.atan2(-velocity.X * forward, -velocity.Z * forward), -math.pi / 4, math.pi / 4)
	end
	rig.yaw = ease(rig.yaw, wantYaw, 10, dt)
	local turn = CFrame.Angles(0, rig.yaw, 0)
	pelvis = turn * pelvis
	for side, foot in feet do feet[side] = turn * foot end

	-- a deeper crouch, and shifting the hips when leaning. Feet stay where they are, and never under the floor.
	pelvis = pelvis + Vector3.new(lean * 0.65, -Config.CrouchDepth * low * (1 - drop), 0)
	local floor = -Config.Center + 0.17
	if slide < 0.01 and drop < 0.01 then
		for side, foot in feet do
			if foot.Position.Y < floor then feet[side] = foot + Vector3.new(0, floor - foot.Position.Y, 0) end
		end
	end

	-- feet on the real ground, planted while turning, and the body's weight
	local hips, tip = Footing.update(rig.footing, root, feet, slide < 0.01 and drop < 0.01, 1 - 0.7 * attribute("AimBlend"), dt)
	local climb = Body.climb(root)
	tip = CFrame.Angles(-math.rad(16) * climb, 0, -math.rad(9) * climb) * tip
	pelvis = CFrame.new(pelvis.Position + Vector3.new(0, hips, 0)) * CFrame.identity:Lerp(tip, 0.5) * pelvis.Rotation

	-- a foot too close to its hip leaves the knee nowhere to go: raise the hips a little, then lower the foot
	local tight = 0
	for side, foot in feet do tight = math.max(tight, LEAST_LEG - ((pelvis * joints[side .. "Hip"].C0).Position.Y - foot.Position.Y)) end
	pelvis += Vector3.new(0, math.min(tight, 0.3) * rig.footing.on, 0)
	for side, foot in feet do
		local over = foot.Position.Y - ((pelvis * joints[side .. "Hip"].C0).Position.Y - LEAST_LEG)
		if over > 0 then feet[side] = foot - Vector3.new(0, over * rig.footing.on, 0) end
	end

	-- lying down
	local crawl = 0
	if drop > 0 then
		rig.crawl += velocity.Magnitude * dt * 2.4
		crawl = math.sin(rig.crawl) * math.min(velocity.Magnitude, 1)
		pelvis = pelvis:Lerp(CFrame.new(0, -0.62, 0.75) * CFrame.Angles(math.rad(-86), 0, math.rad(4) * crawl), drop)
	end
	solve(CFrame.identity, "Pelvis", pelvis * joints.Pelvis.C1)

	for _, side in { "Left", "Right" } do
		local sign = if side == "Left" then -1 else 1
		local hip = pelvis * joints[side .. "Hip"].C0
		if drop < 1 and (rig.footing.on > 0.01 or low > 0 or math.abs(lean) > 0.01 or math.abs(rig.yaw) > 0.01) then
			-- knees are hinges across the body, so they point forward, or up when the foot is in front. Never sideways.
			local across = turn:VectorToWorldSpace(Vector3.new(1, 0, 0.15 * sign))
			local thigh, shin = Body.bend(hip.Position, feet[side].Position, Body.LEG.upper, Body.LEG.lower, across:Cross(feet[side].Position - hip.Position))
			solve(pelvis, side .. "Hip", thigh)
			local thighPart = part(thigh, side .. "Hip")
			solve(thighPart, side .. "Knee", shin)
			solve(part(shin, side .. "Knee"), side .. "Ankle", feet[side])
		end
		if drop > 0 then
			local pull = math.max(crawl * sign, 0)
			T[side .. "Hip"] = T[side .. "Hip"]:Lerp(CFrame.Angles(math.rad(3), 0, math.rad(7 + 30 * pull) * sign), drop)
			T[side .. "Knee"] = T[side .. "Knee"]:Lerp(CFrame.Angles(math.rad(-10 - 45 * pull), 0, 0), drop)
			T[side .. "Ankle"] = T[side .. "Ankle"]:Lerp(CFrame.Angles(math.rad(-55), 0, 0), drop)
		end
	end

	-- chest: faces where we aim, turned a little side-on to the gun
	local waist = (pelvis * joints.Waist.C0).Position
	local clipChest = child(pelvis, "Waist").Rotation
	-- the chest tips further than the view, so the head others see is out as far as the eye
	local upright = CFrame.Angles(0, 0, -math.rad(Config.LeanAngle) * 1.25 * lean) * tip * CFrame.Angles(pitch * 0.45 - 0.06, math.rad(-12), 0)
	local lying = CFrame.Angles(math.rad(-72) + math.max(pitch, 0) * 0.5, 0, 0)
	local chestTurn = clipChest:Lerp(upright, if root:GetAttribute("Sprinting") then 0.45 else 0.9):Lerp(lying, drop)
	local chest = chestTurn + waist
	solve(pelvis, "Waist", chest)
	local chestPart = part(chest, "Waist")

	-- the head looks where the camera looks
	T.Neck = CFrame.identity
	local neckPart = part(child(chestPart, "Neck"), "Neck")
	local look = CFrame.Angles(0, 0, -math.rad(Config.LeanAngle) * lean * 0.4) * CFrame.Angles(pitch, 0, 0)
	local bent = neckPart.Rotation:ToObjectSpace(look)
	local headTurn = joints.Head.C0.Rotation
	T.Head = headTurn:Inverse() * bent * headTurn

	-- arms and guns
	-- the arms work against the legs, and the rifle bounces with each step
	local swing = math.clamp((feet.Left.Position.Z - feet.Right.Position.Z) / 3.5, -1, 1) * (1 - drop)
	local bounce = math.clamp(velocity.Magnitude / Config.Sprint, 0, 1) * (1 - 0.9 * attribute("AimBlend")) * (1 - slide)
	local view = CFrame.new(Body.eyeLocal(root) + Vector3.new(0.05 * swing, 0.03 - 0.08 * math.abs(swing), 0) * bounce) * look
	local gun, right, left, free, over = Hold.pose(root, view, chestPart, dt, swing, pelvis)
	for _, item in { { "Right", right, 1 }, { "Left", left, -1 } } :: { any } do
		local side, hand, sign = item[1], item[2], item[3]
		local shoulder = (chestPart * joints[side .. "Shoulder"].C0).Position
		local elbow = Vector3.new(0.5 * sign, -1, 0.35)
		if sign < 0 then
			hand = hand:Lerp(Body.freeHand(shoulder, CFrame.identity, 20, swing), free)
			elbow = elbow:Lerp(Body.behind(shoulder, hand, Vector3.xAxis), free)
		else
			elbow = elbow:Lerp(Vector3.new(0.8, 1, -0.4), over) -- up and out, to reach the back
		end
		local upper, lower = Body.arm(shoulder, hand, sign, elbow)
		solve(chestPart, side .. "Shoulder", upper)
		solve(part(upper, side .. "Shoulder"), side .. "Elbow", lower)
	end
	local inHands = Gun.hands(root)
	for slot in Gun.SLOTS do
		local grip = joints.Waist.Part1 and joints.Waist.Part1:FindFirstChild("Hold" .. slot)
		if grip and grip:IsA("Motor6D") then
			grip.Transform = chestPart:ToObjectSpace(if slot == inHands then gun else Hold.stowed(slot, chestPart, pelvis))
			rig.grips[grip] = grip.Transform
		end
	end

	for name, joint in joints do
		joint.Transform = T[name]
		rig.wrote[joint] = joint.Transform
	end
end

-- How many steps to go between poses of this soldier. The server needs every one, for bullets.
local function detail(player: Player, character: Model): number
	if RunService:IsServer() then return 1 end
	local me = Players.LocalPlayer
	local test = RunService:IsStudio() and me:GetAttribute("TestDetail")
	if typeof(test) == "number" then return test end
	local camera, root = workspace.CurrentCamera, character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if player == me or not camera or not root then return 1 end
	local offset = camera.CFrame:PointToObjectSpace(root.Position)
	local half = math.tan(math.rad(camera.FieldOfView / 2))
	local wide = half * camera.ViewportSize.X / math.max(camera.ViewportSize.Y, 1)
	local inView = offset.Z < 0 and math.abs(offset.X) < -offset.Z * wide + 8 and math.abs(offset.Y) < -offset.Z * half + 8
	return Sync.detail(offset.Magnitude * half / math.tan(math.rad(37.5)), inView) -- zooming in counts as being closer
end

local function update(player: Player, character: Model, dt: number)
	local rig = rigs[character]
	if not rig then pose(character, dt) return end
	rig.skipped += 1
	rig.waited += dt
	if rig.skipped >= detail(player, character) then
		local waited = rig.waited
		rig.skipped, rig.waited = 0, 0
		pose(character, waited)
	else
		-- the clips have just moved the joints, so put the last pose back
		for joint, last in rig.wrote do joint.Transform = last end
	end
end

local function dressed(character: Model)
	-- Roblox adds its own animation script to every body, which would fight this one
	local function remove(item: Instance)
		if item.Name == "Animate" then task.defer(item.Destroy, item) end
	end
	character.ChildAdded:Connect(remove)
	for _, item in character:GetChildren() do remove(item) end
	local chest = character:WaitForChild("UpperTorso", 10)
	if not chest then return end
	-- the body everyone sees fall is made on each player's machine (Client.Ragdoll). This one just stops.
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.BreakJointsOnDeath = false
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") then part.CollisionGroup = "Soldier" end
	end
	humanoid.Died:Connect(function()
		local root, solid = character:FindFirstChild("HumanoidRootPart") :: BasePart?, character:FindFirstChild("Collider")
		if root then root.Anchored = true end
		if solid then for _, part in solid:GetChildren() do (part :: BasePart).CanCollide = false end end
	end)
	local player = Players:GetPlayerFromCharacter(character)
	for slot, name in Gun.SLOTS do
		local model = Gun.build(name, Gun.fit(player, slot))
		local joint = Instance.new("Motor6D")
		joint.Name = "Hold" .. slot
		joint.Part0 = chest :: BasePart
		joint.Part1 = model.PrimaryPart
		model:PivotTo((chest :: BasePart).CFrame)
		model.Parent = character
		joint.Parent = chest
	end
end

function group.Start()
	if RunService:IsServer() then
		local clips = {}
		for _, clip in CLIPS do table.insert(clips, clip) end
		task.spawn(function() ContentProvider:PreloadAsync(clips) end) -- bullets meet the server's pose
		for _, name in { "Soldier", "Fallen" } do
			if not PhysicsService:IsCollisionGroupRegistered(name) then PhysicsService:RegisterCollisionGroup(name) end
		end
		PhysicsService:CollisionGroupSetCollidable("Soldier", "Fallen", false)
		PhysicsService:CollisionGroupSetCollidable("Fallen", "Fallen", false)
		local function onPlayer(player: Player)
			player.CharacterAdded:Connect(dressed)
			if player.Character then dressed(player.Character) end
		end
		Players.PlayerAdded:Connect(onPlayer)
		for _, player in Players:GetPlayers() do task.spawn(onPlayer, player) end
	end
	-- Animators run inside the simulation step, so poses written in PreSimulation would be overwritten.
	-- This runs after them. It is only for looks and hit checks, so replayed steps can skip it.
	RunService:BindToSimulation(function(dt)
		if RunService:IsResimulating() then return end
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if not character or not humanoid or not character:IsDescendantOf(workspace) then continue end
			if humanoid.Health > 0 then
				update(player, character, dt)
			elseif rigs[character] then
				for joint, last in rigs[character].wrote do joint.Transform = last end
				for joint, last in rigs[character].grips do joint.Transform = last end
			end
		end
	end, Enum.StepFrequency.Hz60, 4000)
end

return group
