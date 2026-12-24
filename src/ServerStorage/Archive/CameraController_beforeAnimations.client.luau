--!strict
-- Over-the-shoulder camera and body poses. Cosmetic only; Movement decides what happens.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local context = player:WaitForChild("GameplayContext")

local side = 1 -- which shoulder
local offset = Vector3.new(2.2, 0.6, 0)
local fov, distance, roll, bobTime, dip = 70, 10, 0, 0, 0
local lastFall = 0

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

RunService:BindToRenderStep("DynamicCamera", Enum.RenderPriority.Camera.Value + 2, function(dt)
	local camera = workspace.CurrentCamera
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") or humanoid.Health <= 0 then return end

	local aiming = root:GetAttribute("Aiming") == true
	local sprinting = root:GetAttribute("Sprinting") == true
	local sliding = root:GetAttribute("Sliding") == true
	local crouching = root:GetAttribute("Crouching") == true
	local velocity = root.AssemblyLinearVelocity
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude

	fov = ease(fov, if sliding then 90 elseif sprinting then 82 elseif aiming then 52 else 70, 9, dt)
	distance = ease(distance, if aiming then 6 elseif sprinting then 11.5 else 9.5, 10, dt)
	camera.FieldOfView = fov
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

	-- lean into strafes and slides
	local strafe = camera.CFrame.RightVector:Dot(velocity)
	roll = ease(roll, math.clamp(-strafe * 0.12, -3, 3) + (if sliding then 5 * side else 0), 8, dt)
	camera.CFrame *= CFrame.Angles(0, 0, math.rad(roll))
end)

-- Crouch and slide poses for every fighter.
local blends: { [Instance]: { crouch: number, slide: number, pitch: number } } = {}

local originalC0: { [Instance]: CFrame } = {}
local function pose(joint: Instance?, relative: CFrame?)
	if not joint or not joint:IsA("Motor6D") then return end
	local base = originalC0[joint] or joint.C0
	originalC0[joint] = base
	joint.C0 = if relative then relative * joint.C1 * joint.Transform:Inverse() else base
end

-- Upper body: crouch, slide and aim. LegsController draws the legs.
RunService.PreRender:Connect(function(dt)
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not character or not humanoid or not root then continue end
		local rootJoint = root:FindFirstChild("RootJoint")
		if humanoid.Health <= 0 then
			pose(rootJoint)
			continue
		end
		local blend = blends[character] or { crouch = 0, slide = 0, pitch = 0 }
		blends[character] = blend
		local pitch = root:GetAttribute("AimPitch") or 0
		if other == player then
			pitch = math.asin(workspace.CurrentCamera.CFrame.LookVector.Y)
		end
		blend.crouch = ease(blend.crouch, if root:GetAttribute("Crouching") then 1 else 0, 14, dt)
		blend.slide = ease(blend.slide, if root:GetAttribute("Sliding") then 1 else 0, 14, dt)
		blend.pitch = ease(blend.pitch, math.clamp(pitch, -1.1, 1.1), 20, dt)
		local drop = 0.7 * blend.crouch + 1.2 * blend.slide
		-- bend at the waist, so the hips stay where the legs are
		pose(rootJoint, CFrame.new(0, -drop - 1, 0)
			* CFrame.Angles(math.rad(22) * blend.slide + blend.pitch * 0.6, 0, 0)
			* CFrame.new(0, 1, 0))
		local torso = character:FindFirstChild("Torso")
		if torso then
			local lean = math.rad(22) * blend.slide + blend.pitch * 0.6
			-- undo the torso tilt around the hip line, so the legs stay under the body
			local level = CFrame.new(0, -1, 0) * CFrame.Angles(-lean, 0, 0) * CFrame.new(0, 1, 0)
			for _, side in { { "Right Hip", 0.5, 50, 70 }, { "Left Hip", -0.5, -50, 55 } } do
				local hip = torso:FindFirstChild(side[1])
				if hip and hip:IsA("Motor6D") then
					local base = originalC0[hip] or hip.C0
					originalC0[hip] = base
					if blend.crouch < 0.02 and blend.slide < 0.02 then
						hip.C0 = level * base -- the walk animation still plays
					else
						local angle = math.rad(side[3] * blend.crouch + side[4] * blend.slide)
						pose(hip, level * CFrame.new(side[2], -1, 0) * CFrame.Angles(angle, 0, 0) * CFrame.new(0, -1, 0))
					end
				end
			end
		end

		local neck = character:FindFirstChild("Torso") and character.Torso:FindFirstChild("Neck")
		if neck and neck:IsA("Motor6D") then
			pose(neck, CFrame.new(0, 1.5, 0) * CFrame.Angles(blend.pitch * 0.4, 0, 0))
		end
	end
end)
