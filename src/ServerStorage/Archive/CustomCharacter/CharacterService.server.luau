-- Gives every player the same base fighter and welds on the armor they picked.
-- Armor is looks only: it never collides, blocks shots or changes health.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Armor = ReplicatedStorage:WaitForChild("Armor")

local SLOTS = { Head = true, Upper = true, Lower = true }
local SUIT_COLORS = {
	Color3.fromRGB(230, 60, 60), Color3.fromRGB(50, 120, 235), Color3.fromRGB(60, 185, 90),
	Color3.fromRGB(150, 80, 220), Color3.fromRGB(240, 110, 180), Color3.fromRGB(30, 180, 180),
}
local SKIN = Color3.fromRGB(245, 205, 120)

local function equip(character: Model, slot: string, setName: string)
	local template = Armor[slot]:FindFirstChild(setName)
	if not template then return end
	local old = character:FindFirstChild("Armor" .. slot)
	if old then old:Destroy() end
	local model = Instance.new("Model")
	model.Name = "Armor" .. slot
	for _, source in template:GetChildren() do
		local limb = character:FindFirstChild(source:GetAttribute("Limb"))
		if limb then
			local part = source:Clone()
			part.CFrame = limb.CFrame * source:GetAttribute("Offset")
			part.Anchored = false
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = limb
			weld.Part1 = part
			weld.Parent = part
			part.Parent = model
		end
	end
	model.Parent = character
end

local function dress(player: Player, character: Model)
	if not character:WaitForChild("Torso", 5) then return end
	if not character:IsDescendantOf(workspace) then character.AncestryChanged:Wait() end
	local suit = SUIT_COLORS[player.UserId % #SUIT_COLORS + 1]
	local colors = character:FindFirstChildOfClass("BodyColors") or Instance.new("BodyColors")
	colors.HeadColor3 = SKIN
	colors.TorsoColor3 = suit
	colors.LeftArmColor3 = suit
	colors.RightArmColor3 = suit
	colors.LeftLegColor3 = Color3.fromRGB(55, 60, 75)
	colors.RightLegColor3 = Color3.fromRGB(55, 60, 75)
	colors.Parent = character
	for slot in SLOTS do
		equip(character, slot, player:GetAttribute("Armor" .. slot) or "Diver")
	end
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function(character) dress(player, character) end)
	if player.Character then task.spawn(dress, player, player.Character) end
end
Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do onPlayer(player) end

ReplicatedStorage.EquipArmor.OnServerEvent:Connect(function(player, slot, setName)
	-- Clients can send anything, so check both values.
	if type(slot) ~= "string" or type(setName) ~= "string" or not SLOTS[slot] then return end
	if not Armor[slot]:FindFirstChild(setName) then return end
	player:SetAttribute("Armor" .. slot, setName)
	if player.Character then equip(player.Character, slot, setName) end
end)
