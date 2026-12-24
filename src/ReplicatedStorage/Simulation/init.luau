--!strict
-- The one entry point for gameplay, run by the server and predicted by each player's own machine.
-- Mechanics live in the group modules. State lives in attributes on HumanoidRootPart, so a new body starts fresh.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local CONTEXT_NAME = "GameplayContext"
local AFTER_DEFAULTS = 3000 -- run after Roblox's own movement step, so ours has the last word
local GROUPS: { any } = {
	require(script:WaitForChild("Movement")),
	require(script:WaitForChild("Weapon")),
	require(script:WaitForChild("Pose")),
}

local module = {}

local function ensureInputContext(player: Player)
	if player:FindFirstChild(CONTEXT_NAME) then return end
	local context = Instance.new("InputContext")
	context.Name = CONTEXT_NAME
	for _, group in GROUPS do
		for _, spec in group.Actions or {} do
			local action = Instance.new("InputAction")
			action.Name = spec.Name
			action.Type = spec.Type
			for _, key in spec.Keys or {} do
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
	context.Parent = player
end

function module.Simulate(dt: number)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character == nil then continue end
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local context = player:FindFirstChild(CONTEXT_NAME)
		if root == nil or humanoid == nil or context == nil then continue end
		if RunService:GetPredictionStatus(root) == Enum.PredictionStatus.None then continue end
		for _, group in GROUPS do
			if group.SimulatePlayer then group.SimulatePlayer(player, humanoid, root, context, dt) end
		end
	end
end

function module.Start()
	for _, group in GROUPS do
		if group.Start then group.Start() end
	end
	if RunService:IsServer() then
		Players.PlayerAdded:Connect(ensureInputContext)
		for _, player in Players:GetPlayers() do ensureInputContext(player) end
	end
	RunService:BindToSimulation(module.Simulate, Enum.StepFrequency.Hz60, AFTER_DEFAULTS)
end

return module
