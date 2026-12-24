--!strict
-- Over-the-shoulder camera and body poses. Cosmetic only; Movement decides what happens.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local context = player:WaitForChild("GameplayContext")

local Weapons = require(game:GetService("ReplicatedStorage"):WaitForChild("WeaponConfig"))
local side = 1 -- which shoulder
local offset = Vector3.new(2.2, 0.6, 0)
local fov, distance, roll, bobTime, dip = 70, 10, 0, 0, 0
local lastFall = 0
local turned: Instance? = nil -- the body the camera was last turned for

-- swap shoulders
local swapContext = Instance.new("InputContext")
swapContext.Name = "CameraKeys"
local swapAction = Instance.new("InputAction")
swapAction.Name = "SwapShoulder"
swapAction.Parent = swapContext
for _, key in { Enum.KeyCode.Q, Enum.KeyCode.ButtonR3 } do
	local binding = Instance.new("InputBinding")
	binding.KeyCode = key
	binding.Parent = swapAction
end
swapContext.Parent = player
swapAction.Pressed:Connect(function() side = -side end)

local function ease(current: number, target: number, speed: number, dt: number): number
	return current + (target - current) * (1 - math.exp(-speed * dt))
end

-- Roblox's camera ignores invisible walls, and the maps' collision is invisible, so this keeps the camera out of them.
local walls = RaycastParams.new()
walls.FilterType = Enum.RaycastFilterType.Exclude
walls.RespectCanCollide = true
local function clear(from: Vector3, to: Vector3): Vector3
	local ray = to - from
	if ray.Magnitude < 0.1 then return to end
	local hit = workspace:Spherecast(from, 0.35, ray, walls)
	return if hit then from + ray.Unit * hit.Distance else to
end

RunService:BindToRenderStep("DynamicCamera", Enum.RenderPriority.Camera.Value + 2, function(dt)
	local camera = workspace.CurrentCamera
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") or humanoid.Health <= 0 then return end

	-- start each life looking into the map
	local facing = root:GetAttribute("Facing")
	if turned ~= root and typeof(facing) == "Vector3" then
		turned = root
		local look = (facing - Vector3.new(0, 0.12, 0)).Unit
		camera.CFrame = CFrame.lookAlong(camera.Focus.Position - look * distance, look)
	end

	local aiming = root:GetAttribute("Aiming") == true
	local sprinting = root:GetAttribute("Sprinting") == true
	local sliding = root:GetAttribute("Sliding") == true
	local crouching = root:GetAttribute("Crouching") == true
	local velocity = root.AssemblyLinearVelocity
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude

	fov = ease(fov, if sliding then 90 elseif sprinting then 82 elseif aiming then (Weapons[root:GetAttribute("Weapon") or 1].Zoom or 52) else 70, 9, dt)
	distance = ease(distance, if aiming then 6 elseif sprinting then 11.5 else 9.5, 10, dt)
	camera.FieldOfView = math.clamp(fov * (player:GetAttribute("FovScale") or 1), 1, 120)
	local sensitivity = player:GetAttribute("Sensitivity") or 1
	if aiming then sensitivity *= player:GetAttribute("ZoomSensitivity") or 1 end
	game:GetService("UserInputService").MouseDeltaSensitivity = sensitivity
	player.CameraMaxZoomDistance = distance
	player.CameraMinZoomDistance = distance

	-- dip on landing
	if lastFall < -25 and velocity.Y > -5 then dip = math.min(-lastFall / 50, 1.4) end
	lastFall = velocity.Y
	dip = ease(dip, 0, 7, dt)

	-- footstep bob, faster and stronger when sprinting
	local grounded = humanoid.FloorMaterial ~= Enum.Material.Air
	local bob = 0
	if grounded and speed > 2 and not sliding and not aiming then
		bobTime += dt * speed * 0.6
		bob = math.sin(bobTime) * (if sprinting then 0.22 else 0.08)
	end

	local height = if sliding then -1.3 elseif crouching then -0.8 else 0.6
	local target = Vector3.new(side * (if aiming then 1.9 else 2.3), height, 0)
	offset = offset:Lerp(target, 1 - math.exp(-12 * dt))
	humanoid.CameraOffset = offset + Vector3.new(0, bob - dip, 0)

	walls.FilterDescendantsInstances = { character :: Instance, workspace:FindFirstChild("Bots") :: any }
	local shoulder = clear(root.Position + Vector3.new(0, 1.2, 0), camera.Focus.Position)
	local eye = clear(shoulder, camera.CFrame.Position)
	camera.CFrame = camera.CFrame.Rotation + eye

	-- lean into strafes and slides
	local strafe = camera.CFrame.RightVector:Dot(velocity)
	roll = ease(roll, math.clamp(-strafe * 0.12, -3, 3) + (if sliding then 5 * side else 0), 8, dt)
	camera.CFrame *= CFrame.Angles(0, 0, math.rad(roll))
end)

