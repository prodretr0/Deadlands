--!strict
-- Your own arms and guns in first person. They follow the camera exactly, so the sight never lags behind it.
-- Everyone else's guns, and yours over the shoulder, are posed in Simulation.Pose.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Simulation = ReplicatedStorage:WaitForChild("Simulation")
local Body = require(Simulation:WaitForChild("Body"))
local Hold = require(Simulation:WaitForChild("Hold"))
local Gun = require(Simulation:WaitForChild("Gun"))
local State = require(Simulation:WaitForChild("State"))
local Weight = require(script.Parent:WaitForChild("Weight"))
local CameraController = require(script.Parent:WaitForChild("CameraController"))

local player = Players.LocalPlayer
local GunPose = {}

-- `slides` are the parts that jump back with each shot. `glass` is what shows only when the eye is behind the sight.
type Held = { model: Model, root: BasePart, magazine: Weld?, magazineHome: CFrame, slides: { { weld: Weld, home: CFrame } }, glass: { BasePart } }
type Arm = { upper: BasePart, lower: BasePart, upperC1: CFrame, lowerC1: CFrame, sign: number }
local view: Model? = nil
local arms: { Arm } = {}
local owner: Instance? = nil
local kick, sway, dip = 0, Vector2.zero, 0
local moving = 0
local lastLook = CFrame.identity
local guns: { Held } = {}
local shown = 1
local wasGrounded, lastY = true, 0

function GunPose.muzzle(): Vector3?
	local gun = guns[shown]
	if view and view.Parent and gun then return (gun.root :: any).Muzzle.WorldPosition end
	return nil
end

function GunPose.kick() kick = math.min(kick + 1, 1.6) end

local function make(slot: number)
	if guns[slot] then guns[slot].model:Destroy() end
	local model = Gun.build(Gun.SLOTS[slot], Gun.fit(player, slot))
	local root = model.PrimaryPart :: BasePart
	root.Anchored = true
	local held: Held = { model = model, root = root, magazine = nil, magazineHome = CFrame.identity, slides = {}, glass = {} }
	for _, part in model:GetChildren() do
		if not part:IsA("BasePart") then continue end
		part.CastShadow = false
		local weld = part:FindFirstChildOfClass("Weld")
		if weld and part.Name == "Magazine" then held.magazine, held.magazineHome = weld, weld.C0 end
		if weld and part:GetAttribute("Slide") then table.insert(held.slides, { weld = weld, home = weld.C0 }) end
		if part.Name == "Dot" or part:GetAttribute("Lens") then table.insert(held.glass, part) end
	end
	guns[slot] = held
end

local function build(character: Model)
	if view then view:Destroy() end
	arms, owner = {}, character
	local model = Instance.new("Model")
	model.Name = "FirstPerson"
	for slot in Gun.SLOTS do make(slot) end
	for _, side in { "Left", "Right" } do
		local made = {}
		for _, name in { "UpperArm", "LowerArm" } do
			local source = character:WaitForChild(side .. name) :: BasePart
			local copy = source:Clone()
			copy:ClearAllChildren()
			local mesh = source:FindFirstChildWhichIsA("DataModelMesh")
			if mesh then mesh:Clone().Parent = copy end
			copy.Anchored, copy.CanCollide, copy.CanQuery, copy.CanTouch, copy.LocalTransparencyModifier = true, false, false, false, 0
			copy.Parent = model
			made[name] = copy
		end
		local shoulder = character:WaitForChild("UpperTorso"):WaitForChild(side .. "UpperArm") :: Motor6D
		local elbow = character:WaitForChild(side .. "UpperArm"):WaitForChild(side .. "LowerArm") :: Motor6D
		table.insert(arms, { upper = made.UpperArm, lower = made.LowerArm, upperC1 = shoulder.C1, lowerC1 = elbow.C1, sign = if side == "Left" then -1 else 1 })
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then part.CastShadow = false end
	end
	view = model
end

local function update(dt: number)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local camera = workspace.CurrentCamera
	if not character or not root or not view or owner ~= character then return end
	local show = CameraController.isFirstPerson()
	view.Parent = if show then camera else nil
	if not show then lastLook = camera.CFrame return end

	-- small movements on top. Aiming calms them, so the sight stays honest.
	local function number(name: string): number return (root:GetAttribute(name) or 0) :: number end
	local aim, speed = number("AimBlend"), State.speed(root)
	local calm = 1 - 0.92 * aim
	local stance = root:GetAttribute("Stance")
	local step, still = Weight.stride(), stance == "Slide" or stance == "Dive"
	local walk = if still then 0 else math.clamp(speed / 17, 0, 1) * (1 + 0.5 * Weight.tactical())
	moving += (walk - moving) * (1 - math.exp(-10 * dt))
	-- drops onto each footfall and springs back off it, tipping from side to side
	local hop = math.abs(math.sin(step)) - 0.6
	local bob = Vector3.new(math.sin(step) * 0.065, hop * 0.095, 0) * moving * calm
	local tip = CFrame.Angles(hop * 0.03 * moving * calm, 0, -math.sin(step) * 0.035 * moving * calm)
	local tired = 1 - State.fresh(root)
	local clock = os.clock()
	local breath = Vector2.new(math.sin(clock * 0.9), math.sin(clock * 1.7)) * (0.004 + 0.01 * tired) * calm
	local turned = lastLook:ToObjectSpace(camera.CFrame).LookVector
	lastLook = camera.CFrame
	sway = sway:Lerp(Vector2.new(math.clamp(turned.X, -0.05, 0.05), math.clamp(turned.Y, -0.05, 0.05)) * -1.4 * calm, 1 - math.exp(-12 * dt))
	kick *= math.exp(-16 * dt)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local grounded = humanoid ~= nil and humanoid.FloorMaterial ~= Enum.Material.Air
	if grounded and not wasGrounded then dip = math.clamp((lastY - root.Position.Y) * 0.6, 0.05, 0.22) end
	if not wasGrounded or not grounded then lastY = math.max(lastY, root.Position.Y) end
	if grounded then lastY = root.Position.Y end
	wasGrounded = grounded
	dip *= math.exp(-8 * dt)

	local eye = camera.CFrame * CFrame.new(bob - Vector3.new(0, dip * calm, 0) + Weight.push * calm) * CFrame.Angles(breath.Y + sway.Y, breath.X - sway.X, 0) * tip
	local gun, right, left, free, over = Hold.pose(root, eye, eye * CFrame.new(0, -1, 0.9), dt, math.sin(step))
	shown = Gun.hands(root)
	for slot, item in guns do
		local parent = if slot == shown then view else nil
		if item.model.Parent ~= parent then item.model.Parent = parent end
	end
	local held = guns[shown]
	local elbows = Gun.stats(root, shown).Elbows
	-- straight back when aiming, so the dot stays in the middle
	local push = CFrame.new(0, 0, 0.09 * kick) * CFrame.Angles(math.rad(1.6) * kick * (1 - aim), 0, 0)
	local moved = gun * push
	held.root.CFrame = moved
	if held.magazine then held.magazine.C0 = CFrame.new(Hold.magazineOffset(root)) * held.magazineHome end
	for _, item in held.slides do item.weld.C0 = item.home + Vector3.new(0, 0, 0.13 * math.min(kick, 1)) end
	for _, part in held.glass do part.Transparency = 1 - math.clamp((aim - 0.6) / 0.4, 0, 1) end
	for _, arm in arms do
		local hand = moved * gun:PointToObjectSpace(if arm.sign > 0 then right else left)
		local shoulder = camera.CFrame:PointToWorldSpace(Vector3.new(0.62 * arm.sign, -0.85, 0.25))
		local elbow = camera.CFrame:VectorToWorldSpace(Vector3.new(elbows * arm.sign, -1, 0.1))
		if arm.sign < 0 then
			-- held higher than others see it, so it comes into view
			hand = hand:Lerp(Body.freeHand(shoulder, camera.CFrame.Rotation, 45, math.sin(step)), free)
			elbow = elbow:Lerp(Body.behind(shoulder, hand, camera.CFrame.RightVector), free)
		else
			elbow = elbow:Lerp(camera.CFrame:VectorToWorldSpace(Vector3.new(1, 0.6, -0.3)), over)
		end
		local upper, lower = Body.arm(shoulder, hand, arm.sign, elbow)
		arm.upper.CFrame = upper * arm.upperC1:Inverse()
		arm.lower.CFrame = lower * arm.lowerC1:Inverse()
	end
end

function GunPose.Start()
	player.CharacterAdded:Connect(build)
	if player.Character then task.spawn(build, player.Character) end
	for slot in Gun.SLOTS do
		player:GetAttributeChangedSignal("Fit" .. slot):Connect(function() if view then make(slot) end end)
	end
	RunService:BindToRenderStep("SoldierGun", Enum.RenderPriority.Camera.Value + 2, update)
end

return GunPose
