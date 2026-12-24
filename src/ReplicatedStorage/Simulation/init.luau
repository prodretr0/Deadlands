--!strict
-- The one entry point for Server Authority gameplay. Mechanics live in the group modules.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local CONTEXT_NAME = "GameplayContext"
local GROUPS: { any } = {
	require(script:WaitForChild("Movement")),
	require(script:WaitForChild("Combat")),
	require(script:WaitForChild("Equipment")),
}

local module = {}

local function ensureInputContext(player: Player)
	local context = player:FindFirstChild(CONTEXT_NAME)
	local isNew = context == nil
	if context == nil then
		context = Instance.new("InputContext")
		context.Name = CONTEXT_NAME
	end
	assert(context ~= nil)
	for _, group in GROUPS do
		for _, spec in group.Actions or {} do
			if context:FindFirstChild(spec.Name) == nil then
				local action = Instance.new("InputAction")
				action.Name = spec.Name
				action.Type = spec.Type
				for _, key in spec.Keys do
					local binding = Instance.new("InputBinding")
					binding.KeyCode = key
					binding.Parent = action
				end
				if spec.Scriptable then
					local binding = Instance.new("InputBinding")
					binding.Name = "Scriptable"
					binding.Type = Enum.InputBindingType.Scriptable
					binding.Parent = action
				end
				action.Parent = context
			end
		end
	end
	if isNew then
		context.Parent = player
	end
end

function module.Simulate(deltaTime: number)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character == nil then continue end
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local context = player:FindFirstChild(CONTEXT_NAME)
		if root == nil or humanoid == nil or context == nil then continue end
		if RunService:GetPredictionStatus(root) == Enum.PredictionStatus.None then continue end
		for _, group in GROUPS do
			if group.SimulatePlayer then
				group.SimulatePlayer(player, humanoid, root, context, deltaTime)
			end
		end
	end
end

function module.Start()
	for _, group in GROUPS do
		if group.Start then
			group.Start()
		end
	end
	if RunService:IsServer() then
		Players.PlayerAdded:Connect(ensureInputContext)
		for _, player in Players:GetPlayers() do
			ensureInputContext(player)
		end
	end
	RunService:BindToSimulation(module.Simulate, Enum.StepFrequency.Hz60)
end

return module
