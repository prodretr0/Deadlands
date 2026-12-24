--!strict
-- When a soldier dies, a loose copy of their body falls on this player's machine, and the real one is hidden.
-- The copy is only for looks: nothing on the server knows about it, and soldiers walk through it.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Keep = require(game:GetService("ReplicatedStorage"):WaitForChild("Rules"):WaitForChild("Keep"))

local Ragdoll = {}
local noise = Instance.new("BindableEvent")
Ragdoll.Noise = noise.Event -- (sound name, position, volume)
local GRAVITY = 85 -- the game's own gravity is made for quick jumps, and drops a body too fast to see it fold
local LIFE, FADE, SETTLED, MOST = 20, 1, 6, 6 -- seconds, seconds, seconds, bodies

-- where each joint is kept, how far it bends from straight, and how far it twists, in degrees
local BALLS: { { any } } = {
	{ "LowerTorso", "UpperTorso", 22, 15 }, { "UpperTorso", "Neck", 15, 20 }, { "Neck", "Head", 25, 35 },
	{ "LowerTorso", "LeftUpperLeg", 70, 15 }, { "LowerTorso", "RightUpperLeg", 70, 15 },
	{ "UpperTorso", "LeftUpperArm", 100, 50 }, { "UpperTorso", "RightUpperArm", 100, 50 },
	{ "LeftLowerLeg", "LeftFoot", 25, 10 }, { "RightLowerLeg", "RightFoot", 25, 10 },
}
local HINGES: { { any } } = {
	{ "LeftUpperLeg", "LeftLowerLeg", -130, 3 }, { "RightUpperLeg", "RightLowerLeg", -130, 3 },
	{ "LeftUpperArm", "LeftLowerArm", -3, 130 }, { "RightUpperArm", "RightLowerArm", -3, 130 },
}
local DOWN = CFrame.Angles(0, 0, -math.pi / 2) -- turns an attachment so its axis points along the limb

type Fallen = { model: Model, torso: BasePart, born: number, landed: boolean, still: boolean }
local fallen: { Fallen } = {}
local of: { [Model]: Fallen } = Keep.new()

local folder = Instance.new("Folder")
folder.Name = "Fallen"
folder.Parent = workspace

-- Where a dead soldier's body is now.
function Ragdoll.where(character: Model): Vector3?
	local body = of[character]
	return if body and body.torso.Parent then body.torso.Position else nil
end

local function attach(joint: Motor6D, turned: CFrame): (Attachment, Attachment)
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.CFrame, b.CFrame = joint.C0 * turned, joint.C1 * turned
	a.Parent, b.Parent = joint.Part0, joint.Part1
	return a, b
end

local function loosen(copy: Model)
	for _, spec in BALLS do
		local joint = copy:FindFirstChild(spec[1]) and (copy :: any)[spec[1]]:FindFirstChild(spec[2])
		if joint and joint:IsA("Motor6D") and joint.Part0 and joint.Part1 then
			local ball = Instance.new("BallSocketConstraint")
			ball.Attachment0, ball.Attachment1 = attach(joint, DOWN)
			ball.LimitsEnabled, ball.TwistLimitsEnabled = true, true
			ball.UpperAngle, ball.TwistLowerAngle, ball.TwistUpperAngle = spec[3], -spec[4], spec[4]
			ball.MaxFrictionTorque = 2.5
			ball.Parent = joint.Part0
			joint:Destroy()
		end
	end
	for _, spec in HINGES do
		local joint = copy:FindFirstChild(spec[1]) and (copy :: any)[spec[1]]:FindFirstChild(spec[2])
		if joint and joint:IsA("Motor6D") and joint.Part0 and joint.Part1 then
			local hinge = Instance.new("HingeConstraint")
			hinge.Attachment0, hinge.Attachment1 = attach(joint, CFrame.identity)
			hinge.LimitsEnabled, hinge.LowerAngle, hinge.UpperAngle = true, spec[3], spec[4]
			hinge.Parent = joint.Part0
			joint:Destroy()
		end
	end
end

local function remove(index: number)
	local body = table.remove(fallen, index)
	if body then body.model:Destroy() end
end

local function fall(character: Model, root: BasePart)
	character.Archivable = true
	local copy = character:Clone()
	copy.Name = character.Name
	local torso = copy:FindFirstChild("UpperTorso") :: BasePart?
	if not torso then return end
	for _, name in { "HumanoidRootPart", "Collider" } do
		local item = copy:FindFirstChild(name)
		if item then item:Destroy() end
	end
	loosen(copy)
	local hold = torso:FindFirstChild("Hold")
	if hold then hold:Destroy() end
	local heavy = PhysicalProperties.new(1, 0.9, 0.02, 1, 1)
	for _, item in copy:GetDescendants() do
		if item:IsA("Humanoid") or item:IsA("LuaSourceContainer") or item:IsA("Animator") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.Anchored, item.CanTouch, item.LocalTransparencyModifier = false, false, 0
			item.CollisionGroup = "Fallen"
			local limb = string.find(item.Name, "Upper") or string.find(item.Name, "Lower") or string.find(item.Name, "Foot") or item.Name == "Head"
			local gun = item:FindFirstAncestor("Rifle") and math.max(item.Size.X, item.Size.Y, item.Size.Z) > 0.4
			item.CanCollide = (limb and not string.find(item.Name, "Joint") or gun) and true or false
			item.CanQuery = false
			item.CustomPhysicalProperties = heavy
		end
	end
	-- hold some of the weight up, on every limb that is its own piece now
	for _, item in copy:GetDescendants() do
		if item:IsA("BasePart") and (item.CanCollide and not item:FindFirstAncestor("Rifle") or item.Name == "Root") then
			local middle = Instance.new("Attachment")
			local lift = Instance.new("VectorForce")
			lift.Attachment0, lift.RelativeTo, lift.ApplyAtCenterOfMass = middle, Enum.ActuatorRelativeTo.World, true
			lift.Name, lift.Force = "Lift", Vector3.zero
			middle.Parent, lift.Parent = item, item
		end
	end
	copy.Parent = folder
	-- when the server corrects the player, Roblox replays the last steps, and would throw the body back with them
	for _, item in copy:GetDescendants() do
		if item:IsA("BasePart") then RunService:SetPredictionMode(item, Enum.PredictionMode.Off) end
	end
	for _, item in copy:GetDescendants() do
		if item:IsA("VectorForce") and item.Name == "Lift" then
			item.Force = Vector3.new(0, (item.Parent :: BasePart).AssemblyMass * (workspace.Gravity - GRAVITY), 0)
		end
	end

	-- keep moving the way they were going, then the bullet's push
	local velocity = ((root:GetAttribute("Velocity") or Vector3.zero) :: Vector3) - Vector3.new(0, (root:GetAttribute("Fall") or 0) :: number, 0)
	local shot = time() - ((root:GetAttribute("HurtAt") or -99) :: number) < 0.5
	local push = if shot then (root:GetAttribute("HurtPush") or Vector3.zero) :: Vector3 else root.CFrame.LookVector * 0.5
	local where = if shot then root:GetAttribute("HurtPart") else "UpperTorso"
	for _, item in copy:GetDescendants() do
		if item:IsA("BasePart") then item.AssemblyLinearVelocity = velocity + push * 5 end
	end
	local struck = copy:FindFirstChild(tostring(where)) :: BasePart?
	if struck then struck.AssemblyLinearVelocity += push * 22 end
	torso.AssemblyLinearVelocity += push * 8
	local rifle = copy:FindFirstChild("Rifle")
	local gun = rifle and rifle:IsA("Model") and rifle.PrimaryPart
	if gun then
		gun.AssemblyLinearVelocity = velocity * 0.8 + root.CFrame.RightVector * (2 + math.random() * 4) + Vector3.new(0, 10, 0) + push * 4
		gun.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 14
	end

	local body: Fallen = { model = copy, torso = torso, born = os.clock(), landed = false, still = false }
	table.insert(fallen, body)
	of[character] = body
	while #fallen > MOST do remove(1) end
	noise:Fire("Cloth", torso.Position, 1)
end

local function update()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not character or not humanoid or not root or humanoid.Health > 0 then continue end
		if not of[character] then fall(character, root) end
		for _, part in character:GetDescendants() do
			if part:IsA("BasePart") then part.LocalTransparencyModifier = 1 end
		end
	end
	for i = #fallen, 1, -1 do
		local body = fallen[i]
		local age = os.clock() - body.born
		if age > LIFE or body.torso.Position.Y < workspace.FallenPartsDestroyHeight + 5 or not body.torso.Parent then
			remove(i)
			continue
		end
		if not body.landed and age > 0.2 and math.abs(body.torso.AssemblyLinearVelocity.Y) < 3 then
			body.landed = true
			noise:Fire("Cloth", body.torso.Position, 1.5)
			noise:Fire("Step", body.torso.Position, 1)
		end
		if not body.still and age > SETTLED then
			body.still = true -- no more physics to pay for
			for _, part in body.model:GetDescendants() do if part:IsA("BasePart") then part.Anchored = true end end
		end
		if age > LIFE - FADE then
			for _, part in body.model:GetDescendants() do if part:IsA("BasePart") then part.LocalTransparencyModifier = (age - LIFE + FADE) / FADE end end
		end
	end
end

function Ragdoll.Start()
	RunService:BindToRenderStep("SoldierFallen", Enum.RenderPriority.Camera.Value - 1, update)
end

return Ragdoll
