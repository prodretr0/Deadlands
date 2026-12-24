-- Plays the animations in ReplicatedStorage.Animations on every fighter.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Animations = game:GetService("ReplicatedStorage"):WaitForChild("Animations")
local Rig = require(Animations:WaitForChild("Rig"))
local Pose = require(Animations:WaitForChild("Pose")) -- shared with the server's hitboxes
local buildWeapon = require(game:GetService("ReplicatedStorage"):WaitForChild("WeaponModels"))

local sets = {}
for _, folder in { "Unarmed", "Armed" } do
	sets[folder] = {}
	for _, name in { "Idle", "Walk", "Run" } do
		sets[folder][name] = require(Animations:WaitForChild(folder):WaitForChild(name))
	end
end

local Weapons = require(game:GetService("ReplicatedStorage"):WaitForChild("WeaponConfig"))
local RUN_SPEED = 21

local states = {}

-- Puts the right gun in a fighter's hand. The server only sends which gun it is, not its 30 to 60 parts.
local function holdWeapon(player, character, root)
	local hand = character:FindFirstChild("Right Arm")
	local current = character:FindFirstChild("Rifle")
	local index = root:GetAttribute("Weapon") or (player and player:GetAttribute("Primary")) or 1
	if root:GetAttribute("Holstered") or not hand or not Weapons[index] then
		if current then current:Destroy() end
		return
	end
	if current and current:GetAttribute("Index") == index then return end
	if current then current:Destroy() end
	buildWeapon(index, hand).Parent = character
end

local function joint(parent, name, relative)
	local motor = parent:FindFirstChild(name)
	if motor then
		-- cancels the default animation so only this pose shows
		motor.C0 = relative * motor.C1 * motor.Transform:Inverse()
	end
end

local function ease(a, b, speed, dt)
	return a + (b - a) * (1 - math.exp(-speed * dt))
end

local function update(player, character, dt)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	local torso = character:FindFirstChild("Torso")
	if not humanoid or not root or not torso or humanoid.Health <= 0 then return end
	holdWeapon(player, character, root)

	-- nobody can see a fighter behind the camera, and hits do not depend on the visible body
	local camera = workspace.CurrentCamera.CFrame
	local offset = root.Position - camera.Position
	if player ~= Players.LocalPlayer and offset.Magnitude > 15 and offset.Unit:Dot(camera.LookVector) < 0.2 then return end

	local state = states[character]
	if not state then
		state = { phase = 0, crouch = 0, slide = 0, pitch = 0, kick = 0, shots = 0 }
		states[character] = state
	end

	local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
	local rifle = character:FindFirstChild("Rifle")
	local motion = if speed < 1 then "Idle" elseif speed < RUN_SPEED then "Walk" else "Run"
	local backwards = root.CFrame.LookVector:Dot(root.AssemblyLinearVelocity) < -1
	state.phase += dt * math.min(speed, 30) * 0.5 * (if backwards then -1 else 1)
	state.name = (if rifle then "Armed " else "Unarmed ") .. motion

	local shots = root:GetAttribute("ShotCount") or 0
	if shots > state.shots then state.kick = 10 end
	state.shots = shots
	state.kick *= math.exp(-18 * dt)

	local pose = sets[if rifle then "Armed" else "Unarmed"][motion](os.clock(), state.phase)
	local target = { RightArm = pose.RightArm, LeftArm = pose.LeftArm, RightLeg = pose.RightLeg, LeftLeg = pose.LeftLeg }
	local weapon = rifle and Weapons[rifle:GetAttribute("Index")]
	if weapon and weapon.OneHanded then
		target.LeftArm = sets.Unarmed[motion](os.clock(), state.phase).LeftArm
	end
	-- aiming or shooting always raises the gun
	if rifle and (root:GetAttribute("Aiming") or state.kick > 0.5) then
		target.RightArm = Rig.arm(1, 90 + state.kick)
		if not weapon.OneHanded and not weapon.Dual then target.LeftArm = Rig.support(0.2) end
	end
	if weapon and weapon.Dual then target.LeftArm = Pose.mirror(target.RightArm) end
	if humanoid.FloorMaterial == Enum.Material.Air then
		target.RightLeg, target.LeftLeg = Rig.leg(1, 30), Rig.leg(-1, -15)
	end

	state.crouch = ease(state.crouch, if root:GetAttribute("Crouching") then 1 else 0, 14, dt)
	state.slide = ease(state.slide, if root:GetAttribute("Sliding") then 1 else 0, 14, dt)
	local c, s = state.crouch, state.slide
	if c > 0.02 or s > 0.02 then
		local amount = math.clamp(c + s, 0, 1)
		local step = math.sin(state.phase) * 15 * c * math.min(speed / 8, 1)
		local right, left = Pose.legs(c, s, step)
		target.RightLeg = target.RightLeg:Lerp(right, amount)
		target.LeftLeg = target.LeftLeg:Lerp(left, amount)
	end

	-- blend so changes between animations are smooth
	local alpha = 1 - math.exp(-18 * dt)
	for name, goal in target do
		state[name] = if state[name] then state[name]:Lerp(goal, alpha) else goal
	end

	local pitch = root:GetAttribute("AimPitch") or 0
	if player == Players.LocalPlayer then pitch = math.asin(workspace.CurrentCamera.CFrame.LookVector.Y) end
	state.pitch = ease(state.pitch, Pose.pitch(pitch, rifle ~= nil and not root:GetAttribute("Sprinting") and not root:GetAttribute("Sliding")), 20, dt)
	state.lean = ease(state.lean or 0, math.rad(pose.Lean), 10, dt)

	local lean = Pose.lean(state.lean, s, state.pitch)
	joint(root, "RootJoint", Pose.torso(Pose.drop(c, s) - pose.Bob, lean))
	local level = Pose.level(lean)
	joint(torso, "Right Hip", level * state.RightLeg)
	joint(torso, "Left Hip", level * state.LeftLeg)
	joint(torso, "Right Shoulder", state.RightArm)
	joint(torso, "Left Shoulder", state.LeftArm)
	joint(torso, "Neck", Pose.neck(state.pitch))
	character:SetAttribute("AnimationState", state.name)
end

RunService.PreRender:Connect(function(dt)
	for _, player in Players:GetPlayers() do
		if player.Character then update(player, player.Character, dt) end
	end
	local bots = workspace:FindFirstChild("Bots")
	if bots then
		for _, bot in bots:GetChildren() do update(nil, bot, dt) end
	end
	for character in states do
		if not character.Parent then states[character] = nil end
	end
end)
