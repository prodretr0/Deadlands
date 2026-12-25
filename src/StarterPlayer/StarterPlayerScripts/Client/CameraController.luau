--!strict
-- The camera: over the shoulder or from the eyes. Aiming always goes to the eyes.
-- It also tells the simulation where the player is looking, and applies recoil to that.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Config = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("Camera"))
local Movement = require(ReplicatedStorage.Config:WaitForChild("Movement"))
local Gun = require(ReplicatedStorage:WaitForChild("Simulation"):WaitForChild("Gun"))
local Body = require(ReplicatedStorage:WaitForChild("Simulation"):WaitForChild("Body"))
local Glide = require(script.Parent:WaitForChild("Glide"))
local Weight = require(script.Parent:WaitForChild("Weight"))
local Ragdoll = require(script.Parent:WaitForChild("Ragdoll"))

local player = Players.LocalPlayer
local Controller = {}

local yaw, pitch = 0, 0
local wantsFirst = false
local first = 0 -- 0 over the shoulder, 1 from the eyes
local back = 1 -- how much of the way back the camera has room for
local eased = 0
local climb, lastKick = 0, 0 -- recoil still to give back, in degrees
local correct = Vector2.zero -- turn left to do so aiming keeps the same target
local wasAiming = false
local ray = Ray.new(Vector3.zero, -Vector3.zAxis)
local currentRoot: BasePart? = nil
local aimFov = 55
local pointer = false -- a menu is using the mouse
local dying: { at: number, from: CFrame, focus: Vector3 }? = nil

function Controller.isFirstPerson(): boolean
	return eased > 0.8 and not dying
end

function Controller.getAimRay(): Ray
	return ray
end

-- Gives the mouse to a menu, or takes it back.
function Controller.setPointer(on: boolean)
	pointer = on
end

function Controller.kick(amount: Vector2)
	pitch += math.rad(amount.Y)
	yaw -= math.rad(amount.X)
	climb += amount.Y
	lastKick = os.clock()
end

local function smooth(t: number): number
	return t * t * (3 - 2 * t)
end

local function send(context: Instance?, name: string, direction: Vector3)
	local action = context and context:FindFirstChild(name)
	local binding = action and action:FindFirstChild("Scriptable")
	if not binding then return end
	-- only when it has moved: 0.0002 is 0.1 studs at 500
	local before = (action :: InputAction):GetState() :: any
	if typeof(before) ~= "Vector3" or (before - direction).Magnitude > 0.0002 then (binding :: any):Fire(direction) end
end

local function turn(context: Instance?, dt: number, fov: number)
	local behavior = if pointer then Enum.MouseBehavior.Default else Enum.MouseBehavior.LockCenter
	if UserInputService.MouseBehavior ~= behavior then UserInputService.MouseBehavior = behavior end
	UserInputService.MouseIconEnabled = pointer
	local zoom = math.tan(math.rad(fov / 2)) / math.tan(math.rad(Config.Fov / 2))
	local mouse = if pointer then Vector2.zero else UserInputService:GetMouseDelta() * Config.MouseTurn * zoom
	local stick = context and context:FindFirstChild("LookStick") :: InputAction?
	local push = if stick then stick:GetState() :: any else nil
	if typeof(push) == "Vector2" and push.Magnitude > 0.1 then
		mouse += Vector2.new(push.X, -push.Y) * push.Magnitude * Config.StickTurn * zoom * dt
	end
	yaw -= mouse.X
	pitch -= mouse.Y
	-- pulling down against recoil counts as having given it back
	if mouse.Y > 0 then climb = math.max(climb - math.deg(mouse.Y), 0) end
	if climb > 0 and os.clock() - lastKick > 0.15 then
		local step = math.min((if currentRoot then Gun.stats(currentRoot).RecoilRecover else 9) * dt, climb)
		climb -= step
		pitch -= math.rad(step)
	end
	local test = RunService:IsStudio() and player:GetAttribute("TestLook") -- lets a test point the camera
	if typeof(test) == "Vector2" then yaw, pitch = math.rad(test.X), math.rad(test.Y) end
	local limit = math.rad(Config.MaxPitch)
	pitch = math.clamp(pitch, -limit, limit)
end

local function hideHead(character: Instance, hide: boolean)
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") then
			local arm = string.find(part.Name, "Arm") or Gun.isPart(part)
			local torso = string.find(part.Name, "Leg") or string.find(part.Name, "Foot") or part.Name == "LowerTorso"
			part.LocalTransparencyModifier = if hide and (arm or not torso) then 1 else 0
		end
	end
end

-- How much of a move there is room for, 0 to 1. A ball cast ignores a wall it already touches, so a line is checked too.
local function room(from: Vector3, move: Vector3, params: RaycastParams): number
	local length = move.Magnitude
	if length < 0.01 then return 1 end
	local reach = length
	local ball = workspace:Spherecast(from, 0.3, move, params)
	if ball then reach = math.min(reach, ball.Distance - 0.05) end
	local line = workspace:Raycast(from, move, params)
	if line then reach = math.min(reach, line.Distance - 0.3 / math.max(-move.Unit:Dot(line.Normal), 0.2)) end
	return math.max(reach, 0) / length
end

-- Out of the body and behind it, slowly turning. The player can still look round.
local function deathView(dt: number, camera: Camera, character: Model, root: BasePart, params: RaycastParams)
	local body = Ragdoll.where(character) or root.Position
	local view = dying
	if not view then
		view = { at = os.clock(), from = camera.CFrame, focus = body }
		dying = view
	end
	assert(view)
	turn(player:FindFirstChild("GameplayContext"), dt, Config.Fov)
	yaw += math.rad(4) * dt
	pitch += (math.rad(-22) - pitch) * (1 - math.exp(-2 * dt))
	view.focus = view.focus:Lerp(body, 1 - math.exp(-6 * dt))
	local look = CFrame.fromOrientation(pitch, yaw, 0)
	local from = view.focus + Vector3.new(0, Config.DeathUp * room(view.focus, Vector3.new(0, Config.DeathUp, 0), params), 0)
	local behind = -look.LookVector * Config.DeathBack
	local to = CFrame.new(from + behind * room(from, behind, params)) * look.Rotation
	camera.CFrame = view.from:Lerp(to, smooth(math.clamp((os.clock() - view.at) / 0.6, 0, 1)))
	camera.Focus = CFrame.new(view.focus)
	camera.FieldOfView += (Config.Fov - camera.FieldOfView) * (1 - math.exp(-6 * dt))
	local watch = RunService:IsStudio() and player:GetAttribute("TestCamera")
	if typeof(watch) == "CFrame" then camera.CFrame = watch end
end

local function update(dt: number)
	local camera = workspace.CurrentCamera
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not root or not camera then return end
	if camera.CameraType ~= Enum.CameraType.Scriptable then camera.CameraType = Enum.CameraType.Scriptable end
	if root ~= currentRoot then
		currentRoot = root
		dying = nil
		local _, y = root.CFrame:ToOrientation()
		yaw, pitch, climb, correct, wasAiming = y, 0, 0, Vector2.zero, false
	end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	params.CollisionGroup = "Soldier" -- the fallen do not push the camera about
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health <= 0 then
		deathView(dt, camera, character, root, params)
		return
	end
	local context = player:FindFirstChild("GameplayContext")
	local aim = smooth((root:GetAttribute("AimBlend") or 0) :: number)
	local aiming = root:GetAttribute("Aiming") == true
	local stats = Gun.stats(root)
	aimFov += (stats.AimFov - aimFov) * (if aim < 0.01 then 1 else 1 - math.exp(-14 * dt)) -- no jump when the gun changes while aiming

	-- when aiming starts from over the shoulder, turn a little so the same spot stays in the middle
	if aiming and not wasAiming and eased < 0.2 then
		local to = ray.Direction
		local wantYaw, wantPitch = math.atan2(-to.X, -to.Z), math.asin(math.clamp(to.Y, -1, 1))
		correct = Vector2.new((wantYaw - yaw + math.pi) % (2 * math.pi) - math.pi, wantPitch - pitch)
	end
	wasAiming = aiming
	if correct.Magnitude > 1e-5 then
		local part = correct * math.min(dt / stats.AimTime * 2, 1)
		yaw += part.X
		pitch += part.Y
		correct -= part
	end
	turn(context, dt, Config.Fov + (aimFov - Config.Fov) * aim)

	first = math.clamp(first + (if wantsFirst then dt else -dt) / Config.SwitchTime, 0, 1)
	eased = math.max(smooth(first), aim)
	local look = CFrame.fromOrientation(pitch, yaw, 0)
	local eye = Glide.eye(root, look.LookVector) -- where it is drawn
	local from = Body.eye(root, look.LookVector) -- where bullets start

	-- over the shoulder, moving in when something is in the way
	local position = eye
	if eased < 0.999 then
		local side = look:VectorToWorldSpace(Vector3.new(Config.Offset.X, Config.Offset.Y, 0)) * (1 - eased)
		local shoulder = eye + side * room(eye, side, params)
		local behind = -look.LookVector * Config.Offset.Z * (1 - eased)
		local free = room(shoulder, behind, params)
		back = if free < back then free else math.min(back + dt * 3, free)
		position = shoulder + behind * back
	end
	local shift, roll = Weight.update(root, yaw, eased, dt)
	local sum = shift.X + shift.Y + shift.Z + roll
	if sum ~= sum then -- not a number. A camera given that never moves again, so start over instead.
		Weight.reset()
		shift, roll = Vector3.zero, 0
	end
	position += CFrame.Angles(0, yaw, 0):VectorToWorldSpace(shift)
	local lean = (root:GetAttribute("Lean") or 0) :: number
	camera.CFrame = CFrame.new(position) * look.Rotation * CFrame.Angles(0, 0, -math.rad(Movement.LeanAngle) * 0.5 * lean * eased + roll)
	camera.Focus = CFrame.new(eye)
	local watch = RunService:IsStudio() and player:GetAttribute("TestCamera") -- lets a test look from elsewhere
	if typeof(watch) == "CFrame" then camera.CFrame = watch end
	camera.FieldOfView = Config.Fov + (aimFov - Config.Fov) * aim + (Config.SprintFov * Weight.running() + Config.TacFov * Weight.tactical()) * (1 - aim)

	-- where a bullet from the eye has to go to land under the middle of the screen
	local direction = look.LookVector
	if eased < 0.5 or (position - from).Magnitude > 0.02 then
		local ahead = (eye - position):Dot(direction)
		local start = position + direction * math.max(ahead, 0)
		local hit = workspace:Raycast(start, direction * 1000, params)
		local point = if hit then hit.Position else start + direction * 1000
		if (point - from):Dot(direction) > 4 then direction = (point - from).Unit end
	end
	ray = Ray.new(from, direction)
	send(context, "LookDirection", look.LookVector)
	send(context, "AimDirection", direction)
	hideHead(character, (position - eye).Magnitude < Config.HideHeadWithin)
end

function Controller.Start()
	task.spawn(function()
		local action = player:WaitForChild("GameplayContext"):WaitForChild("ViewAction") :: InputAction
		action.Pressed:Connect(function() wantsFirst = not wantsFirst end)
	end)
	RunService:BindToRenderStep("SoldierCamera", Enum.RenderPriority.Camera.Value + 1, update)
end

return Controller
