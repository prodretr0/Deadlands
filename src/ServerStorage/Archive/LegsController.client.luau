--!nonstrict
-- Two-bone IK legs with knees and planted feet, drawn over the hidden R6 legs.
-- Cosmetic only: the real legs still provide the hitbox.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local UPPER, LOWER = 1.05, 1.05
local SIDES = { { name = "Left Leg", x = -0.5, phase = 0 }, { name = "Right Leg", x = 0.5, phase = math.pi } }
local rigs = {}

local function part(folder, size, color)
	local p = Instance.new("Part")
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Parent = folder
	return p
end

local function setRealLegs(character, hidden)
	for _, side in SIDES do
		local real = character:FindFirstChild(side.name)
		if real then real.LocalTransparencyModifier = if hidden then 1 else 0 end
	end
end

local function destroyRig(character)
	local rig = rigs[character]
	if rig then
		rig.folder:Destroy()
		rigs[character] = nil
		setRealLegs(character, false)
	end
end

-- Where each side of each leg sits on the classic 585x559 pants template.
local TEMPLATE_X = {
	["Right Leg"] = { Left = 19, Back = 85, Right = 151, Front = 217, Top = 217, Bottom = 217 },
	["Left Leg"] = { Front = 308, Left = 374, Back = 440, Right = 506, Top = 308, Bottom = 308 },
}

-- Wraps the top or bottom half of the pants around one leg segment.
local function dress(segmentPart, pants, side, half)
	if not pants or pants.PantsTemplate == "" then return end
	for face, x in TEMPLATE_X[side] do
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId[face]
		gui.LightInfluence = 1
		local image = Instance.new("ImageLabel")
		image.Size = UDim2.fromScale(1, 1)
		image.BackgroundTransparency = 1
		image.Image = pants.PantsTemplate
		image.ImageColor3 = pants.Color3
		local isEnd = face == "Top" or face == "Bottom"
		image.ImageRectOffset = Vector2.new(x, if isEnd then 355 else 355 + half * 64)
		image.ImageRectSize = Vector2.new(64, 64)
		image.Parent = gui
		gui.Parent = segmentPart
	end
end

local function buildRig(character, look)
	destroyRig(character)
	local folder = Instance.new("Folder")
	folder.Name = "IKLegs"
	folder.Parent = workspace.CurrentCamera
	local rig = { folder = folder, look = look, legs = {}, phase = 0, yaw = nil }
	local pants = character:FindFirstChildOfClass("Pants")
	for i, side in SIDES do
		local real = character:FindFirstChild(side.name)
		if not real then folder:Destroy() return nil end
		local leg = {
			thigh = part(folder, Vector3.new(1, UPPER, 1), real.Color),
			shin = part(folder, Vector3.new(0.98, LOWER, 0.98), real.Color),
		}
		dress(leg.thigh, pants, side.name, 0)
		dress(leg.shin, pants, side.name, 1)
		rig.legs[i] = leg
	end
	rigs[character] = rig
	return rig
end

-- Changes when the avatar finishes loading, so the legs are rebuilt to match.
local function appearance(character)
	local pants = character:FindFirstChildOfClass("Pants")
	local left, right = character:FindFirstChild("Left Leg"), character:FindFirstChild("Right Leg")
	return `{pants and pants.PantsTemplate}{pants and pants.Color3}{left and left.Color}{right and right.Color}`
end

local function segment(from, to, right)
	local up = (from - to).Unit
	local side = right - up * right:Dot(up)
	return CFrame.fromMatrix((from + to) / 2, side.Unit, up)
end

local function solve(hip, target, forward)
	local delta = target - hip
	local distance = math.clamp(delta.Magnitude, 0.35, UPPER + LOWER - 0.001)
	local direction = delta.Unit
	local cos = math.clamp((UPPER ^ 2 + distance ^ 2 - LOWER ^ 2) / (2 * UPPER * distance), -1, 1)
	local bend = forward - direction * forward:Dot(direction)
	bend = if bend.Magnitude > 0.01 then bend.Unit else Vector3.yAxis
	local knee = hip + direction * (UPPER * cos) + bend * (UPPER * math.sqrt(1 - cos * cos))
	return knee, hip + direction * distance
end

local function update(character, dt)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.Health <= 0 then
		destroyRig(character)
		return
	end
	local rig = rigs[character]
	local wanted = appearance(character)
	if not rig or rig.look ~= wanted then
		rig = buildRig(character, wanted)
		if not rig then return end
	end

	setRealLegs(character, true)

	local velocity = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	local speed = velocity.Magnitude
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	look = if look.Magnitude > 0.01 then look.Unit else Vector3.zAxis
	local grounded = humanoid.FloorMaterial ~= Enum.Material.Air
	local sliding = root:GetAttribute("Sliding") == true
	local torso = character:FindFirstChild("Torso")
	if not torso then return end
	-- the legs hang from the bottom of the torso
	local waist = torso.CFrame:PointToWorldSpace(Vector3.new(0, -1, 0))
	local drop = math.max(0, root.Position.Y - 1 - waist.Y)

	-- Legs face the way you walk. Standing still, they stay put until you turn far enough.
	rig.yaw = rig.yaw or look
	local goal = rig.yaw
	if speed > 2 then
		goal = velocity.Unit
		if goal:Dot(look) < -0.2 then goal = -goal end -- backpedal
		rig.turning = false
	else
		if rig.yaw:Dot(look) < math.cos(math.rad(55)) then rig.turning = true end
		if rig.turning then goal = look end
		if rig.yaw:Dot(look) > 0.99 then rig.turning = false end
	end
	local turned = rig.yaw:Lerp(goal, 1 - math.exp(-10 * dt))
	rig.yaw = if turned.Magnitude > 0.05 then turned.Unit else goal
	local forward = rig.yaw
	local right = forward:Cross(Vector3.yAxis)

	local moving = grounded and speed > 2 and not sliding
	if moving then rig.phase += dt * math.min(speed, 30) * 0.55 end
	local stride = math.min(speed / 22, 1)
	local travel = if moving then velocity.Unit else forward

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = {}
	for _, p in Players:GetPlayers() do
		if p.Character then table.insert(ignore, p.Character) end
	end
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true

	local floorY = root.Position.Y - 3
	for i, side in SIDES do
		local leg = rig.legs[i]
		local hip = root.Position + root.CFrame.RightVector * side.x + Vector3.new(0, -1 - drop, 0)
		local foot = Vector3.new(hip.X, floorY, hip.Z)
		local lift = 0
		if sliding then
			foot += forward * (if side.x > 0 then 1.8 else 0.9)
		elseif moving then
			local t = rig.phase + side.phase
			foot += travel * math.sin(t) * 0.85 * stride
			lift = math.max(0, math.cos(t)) * 0.8 * stride
		else
			foot += forward * (drop * (if side.x > 0 then 0.9 else -0.7))
		end
		if grounded then
			local hit = workspace:Raycast(Vector3.new(foot.X, hip.Y, foot.Z), Vector3.new(0, -4, 0), params)
			if hit then foot = Vector3.new(foot.X, hit.Position.Y, foot.Z) end
		else
			foot += Vector3.new(0, if side.x > 0 then 0.8 else 0.3, 0)
		end
		foot += Vector3.new(0, lift, 0)

		local ankle = foot + Vector3.new(0, 0.05, 0)
		local knee, reached = solve(hip, ankle, forward)
		leg.thigh.CFrame = segment(hip, knee, right)
		leg.shin.CFrame = segment(knee, reached, right)
	end
end

RunService.PreRender:Connect(function(dt)
	local alive = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character then
			alive[character] = true
			update(character, dt)
		end
	end
	for character in rigs do
		if not alive[character] then destroyRig(character) end
	end
end)
