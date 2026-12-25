--!strict
-- Fits attachments when a player asks from the menu. Only the server does this, and only what the rules allow.
-- Choices last until the player leaves.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Loadout = require(ReplicatedStorage.Rules.Loadout)
local Gun = require(ReplicatedStorage.Simulation.Gun)

local LEAST = 0.05 -- seconds between changes
local last: { [Player]: number } = {}

ReplicatedStorage.ChangeFit.OnServerEvent:Connect(function(player: Player, slot: any, place: any, id: any)
	if slot ~= 1 and slot ~= 2 then return end
	if os.clock() - (last[player] or 0) < LEAST then return end
	last[player] = os.clock()
	local name = Loadout.SLOTS[slot]
	local before = Gun.fit(player, slot)
	local after = Loadout.change(name, before, place, id)
	if not after or after == before then return end
	player:SetAttribute("Fit" .. slot, after)
	local model = player.Character and player.Character:FindFirstChild(name)
	if model and model:IsA("Model") then Gun.dress(model, name, after) end
end)

game:GetService("Players").PlayerRemoving:Connect(function(player) last[player] = nil end)
