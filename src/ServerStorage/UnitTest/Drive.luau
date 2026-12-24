--!strict
-- Studio testing only. Lets a test press this player's keys from a script. Nothing in the game calls this.
return function(player: Player)
	assert(game:GetService("RunService"):IsStudio(), "testing only")
	local contexts = { player:WaitForChild("GameplayContext"), player:WaitForChild("InputContexts"):WaitForChild("CharacterContext") }
	for _, context in contexts do
		for _, action in context:GetChildren() do
			if action:IsA("InputAction") and not action:FindFirstChild("Test") then
				local binding = Instance.new("InputBinding")
				binding.Name = "Test"
				binding.Type = Enum.InputBindingType.Scriptable
				binding.Parent = action
			end
		end
	end
	local storage = game:GetService("ReplicatedStorage")
	if not storage:FindFirstChild("TestMove") then
		local event = Instance.new("RemoteEvent")
		event.Name = "TestMove"
		event.Parent = storage
		event.OnServerEvent:Connect(function(from, x, y, z)
			((from.Character :: any).HumanoidRootPart :: BasePart).CFrame = CFrame.new(x, y, z)
		end)
	end
end
