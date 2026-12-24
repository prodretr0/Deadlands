-- Draws the admin panel, but only if the server says this player is an admin.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer

local remote = ReplicatedStorage:WaitForChild("AdminRemote")
local info = remote:InvokeServer()
if not info then return end

local Neon = require(script.Parent:WaitForChild("Neon"))
local Device = require(script.Parent:WaitForChild("Device"))
local make = Neon.make

local gui = make("ScreenGui", { Name = "AdminPanel", ResetOnSpawn = false, DisplayOrder = 20 }, player:WaitForChild("PlayerGui"))
local function button(parent, props)
	props.BackgroundColor3 = Neon.PANEL
	props.TextColor3 = Neon.WHITE
	props.Font = Enum.Font.Arcade
	props.BorderSizePixel = 0
	local item = make("TextButton", props, parent)
	Neon.edge(item, info.Color)
	return item
end

local open = button(gui, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(92, 30), Text = `ADMIN [{info.Key.Name}]`, TextSize = 14 })
local panel = make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -110, 0.5, 0), Size = UDim2.fromOffset(260, 420), BackgroundColor3 = Color3.fromRGB(12, 10, 30), BorderSizePixel = 0, Visible = false }, gui)
Neon.metal(panel, info.Color)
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

-- during a round on a touch screen, the button moves up out of the way of AIM
local function place()
	local touch = Device.touch()
	-- the other menu screens fill the space where the button sits, and the intro has no buttons
	open.Visible = player:GetAttribute("InMatch") == true or (player:GetAttribute("MenuScreen") or "home") == "home"
	open.Text = if touch then "ADMIN" else `ADMIN [{info.Key.Name}]`
	local inMatch = player:GetAttribute("InMatch") == true
	-- in the lobby it sits under the avatar, between the two columns
	open.AnchorPoint = if inMatch then Vector2.new(1, 0.5) else Vector2.new(0.5, 1)
	open.Position = if not inMatch then UDim2.new(0.5, 0, 1, -8) elseif touch then UDim2.new(1, -8, 0, 12) else UDim2.new(1, -8, 0.5, 0)
	panel.Size = UDim2.fromOffset(260, math.min(420, gui.AbsoluteSize.Y - 16))
end
player:GetAttributeChangedSignal("InMatch"):Connect(place)
player:GetAttributeChangedSignal("MenuScreen"):Connect(place)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
Device.watch(place)

-- while the panel is open the mouse is free and clicks do not shoot
local function toggle()
	panel.Visible = not panel.Visible
	if panel.Visible then
		panel.Position = UDim2.new(1, 280, 0.5, 0)
		Neon.tween(panel, 0.3, { Position = UDim2.new(1, -110, 0.5, 0) })
	end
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
