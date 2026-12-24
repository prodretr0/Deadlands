-- Draws the admin panel, but only if the server says this player is an admin.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer

local remote = ReplicatedStorage:WaitForChild("AdminRemote")
local info = remote:InvokeServer()
if not info then return end

local function make(class, props, parent)
	local item = Instance.new(class)
	for key, value in props do item[key] = value end
	item.Parent = parent
	return item
end

local gui = make("ScreenGui", { Name = "AdminPanel", ResetOnSpawn = false, DisplayOrder = 20 }, player:WaitForChild("PlayerGui"))
local function button(parent, props)
	props.BackgroundColor3 = Color3.fromRGB(24, 20, 54)
	props.TextColor3 = Color3.new(1, 1, 1)
	props.Font = Enum.Font.Arcade
	props.BorderSizePixel = 0
	local item = make("TextButton", props, parent)
	make("UIStroke", { Color = info.Color, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, item)
	return item
end

local open = button(gui, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(92, 30), Text = `ADMIN [{info.Key.Name}]`, TextSize = 14 })
local panel = make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -110, 0.5, 0), Size = UDim2.fromOffset(260, 420), BackgroundColor3 = Color3.fromRGB(12, 10, 30), BorderSizePixel = 0, Visible = false }, gui)
make("UIStroke", { Color = info.Color, Thickness = 3 }, panel)
make("TextLabel", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Text = info.Title, Font = Enum.Font.Arcade, TextSize = 20, TextColor3 = info.Color }, panel)
local list = make("ScrollingFrame", { Position = UDim2.fromOffset(10, 38), Size = UDim2.new(1, -20, 1, -90), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, panel)
make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, list)
make("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 9) }, list)
local status = make("TextLabel", { Position = UDim2.new(0, 10, 1, -48), Size = UDim2.new(1, -20, 0, 42), BackgroundTransparency = 1, Text = "", TextWrapped = true, Font = Enum.Font.Arcade, TextSize = 14, TextColor3 = Color3.fromRGB(255, 225, 60) }, panel)

for index, name in info.Commands do
	button(list, { LayoutOrder = index, Size = UDim2.new(1, 0, 0, 32), Text = name, TextSize = 15 }).Activated:Connect(function()
		status.Text = remote:InvokeServer(index) or ""
	end)
end

-- while the panel is open the mouse is free and clicks do not shoot
local function toggle()
	panel.Visible = not panel.Visible
	player:SetAttribute("MenuOpen", panel.Visible)
	local context = player:FindFirstChild("GameplayContext")
	local fire = context and context:FindFirstChild("FireAction")
	if fire then fire.Enabled = not panel.Visible end
end
open.Activated:Connect(toggle)

local context = make("InputContext", { Name = "AdminKeys" }, player)
local action = make("InputAction", { Name = "TogglePanel" }, context)
make("InputBinding", { KeyCode = info.Key }, action)
action.Pressed:Connect(toggle)
