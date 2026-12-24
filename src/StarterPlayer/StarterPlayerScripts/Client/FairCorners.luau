--!strict
-- In third person the camera can see round corners the soldier cannot. Anyone only the camera sees is hidden.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Keep = require(game:GetService("ReplicatedStorage"):WaitForChild("Rules"):WaitForChild("Keep"))
local Sight = require(ReplicatedStorage:WaitForChild("Rules"):WaitForChild("Sight"))
local Body = require(ReplicatedStorage:WaitForChild("Simulation"):WaitForChild("Body"))
local CameraController = require(script.Parent:WaitForChild("CameraController"))

local player = Players.LocalPlayer
local FairCorners = {}
local EVERY, FADE = 0.1, 0.1
local hidden: { [Model]: number } = Keep.new() -- 0 shown, 1 hidden
local wanted: { [Model]: boolean } = Keep.new()
local since = 0

local function check()
	local mine = player.Character
	local root = mine and mine:FindFirstChild("HumanoidRootPart") :: BasePart?
	local skip: { Instance } = {}
	for _, other in Players:GetPlayers() do if other.Character then table.insert(skip, other.Character) end end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = skip
	params.RespectCanCollide = true
	params.CollisionGroup = "Soldier"
	local function blocked(from: Vector3, to: Vector3): boolean return workspace:Raycast(from, to - from, params) ~= nil end
	for _, other in Players:GetPlayers() do
		local model = other.Character
		if other == player or not model or not root then continue end
		local points = {}
		for _, name in { "Head", "UpperTorso", "LeftFoot", "RightFoot" } do
			local part = model:FindFirstChild(name) :: BasePart?
			if part then table.insert(points, part.Position) end
		end
		local eye = Body.eye(root, root.CFrame.LookVector)
		local side = root.CFrame.RightVector * 0.8 - Vector3.new(0, 0.6, 0)
		local other_side = -root.CFrame.RightVector * 0.8 - Vector3.new(0, 0.6, 0)
		wanted[model] = not CameraController.isFirstPerson() and #points > 0 and not Sight.visible({ eye, eye + side, eye + other_side }, points, blocked)
	end
end

local function update(dt: number)
	since += dt
	if since >= EVERY then
		since = 0
		check()
	end
	for model, hide in wanted do
		local before = hidden[model] or 0
		local now = if hide then math.min(before + dt / FADE, 1) else 0
		if now ~= before or now > 0 then
			hidden[model] = now
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") then part.LocalTransparencyModifier = now end
			end
		end
	end
end

function FairCorners.Start()
	RunService:BindToRenderStep("SoldierCorners", Enum.RenderPriority.Camera.Value + 4, update)
end

return FairCorners
