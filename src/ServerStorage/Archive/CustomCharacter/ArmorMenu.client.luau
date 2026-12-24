-- Press B (or the Armor button) to change armor.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Armor = ReplicatedStorage:WaitForChild("Armor")
local remote = ReplicatedStorage:WaitForChild("EquipArmor")
local player = Players.LocalPlayer
local gameplay = player:WaitForChild("GameplayContext")

local gui = Instance.new("ScreenGui")
gui.Name = "ArmorMenu"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function button(parent, text, size, position)
	local b = Instance.new("TextButton")
	b.Text = text
	b.Size = size
	b.Position = position or UDim2.new()
	b.BackgroundColor3 = Color3.fromRGB(40, 44, 58)
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 18
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 10)
	b.Parent = parent
	return b
end

local open = button(gui, "Armor [B]", UDim2.fromOffset(120, 40), UDim2.new(0, 16, 0.5, -20))
local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0, 0.5)
panel.Position = UDim2.new(0, 150, 0.5, 0)
panel.Size = UDim2.fromOffset(220, 160)
panel.BackgroundTransparency = 1
panel.Visible = false
panel.Parent = gui
Instance.new("UIListLayout", panel).Padding = UDim.new(0, 8)

for _, slot in { "Head", "Upper", "Lower" } do
	local names = {}
	for _, model in Armor:WaitForChild(slot):GetChildren() do table.insert(names, model.Name) end
	table.sort(names)
	local index = table.find(names, "Diver") or 1
	local row = button(panel, `{slot}: {names[index]}`, UDim2.fromOffset(220, 44))
	row.Activated:Connect(function()
		index = index % #names + 1
		row.Text = `{slot}: {names[index]}`
		remote:FireServer(slot, names[index])
	end)
end

local function toggle()
	panel.Visible = not panel.Visible
	player:SetAttribute("MenuOpen", panel.Visible) -- frees the mouse
	gameplay.Enabled = not panel.Visible -- no shooting while choosing
end

local context = Instance.new("InputContext")
context.Name = "MenuContext"
local action = Instance.new("InputAction")
action.Name = "ToggleArmor"
action.Parent = context
for _, key in { Enum.KeyCode.B, Enum.KeyCode.DPadUp } do
	local binding = Instance.new("InputBinding")
	binding.KeyCode = key
	binding.Parent = action
end
local tap = Instance.new("InputBinding")
tap.UIButton = open
tap.Parent = action
context.Parent = player
action.Pressed:Connect(toggle)
