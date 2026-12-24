-- Carries out orders from MatchTest, the way a player (or a cheater) would.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
if not game:GetService("RunService"):IsStudio() then return end
local order = ReplicatedStorage:WaitForChild("TestOrder", 30)
if not order then return end
local menu = ReplicatedStorage:WaitForChild("Match"):WaitForChild("Menu")
order.OnClientEvent:Connect(function(what)
	if what == "Ready" then
		menu:FireServer("Ready", true)
	elseif what == "Cheat" then
		menu:FireServer("Loadout", "Primary", 4)
		menu:FireServer("Ready", false)
		menu:FireServer("Setting", "Kills", 50)
		menu:FireServer("Loadout", {}, 0 / 0)
		for _ = 1, 500 do menu:FireServer("Loadout", "Primary", 4) end
	end
end)
order:FireServer()
