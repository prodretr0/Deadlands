--!strict
-- Small, quiet HUD: stance, stamina, magazines, fire mode, crosshair and hit marker. F1 lists the keys.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local State = require(ReplicatedStorage:WaitForChild("Simulation"):WaitForChild("State"))
local Weapon = require(ReplicatedStorage:WaitForChild("Simulation"):WaitForChild("Weapon"))
local Gun = require(ReplicatedStorage:WaitForChild("Simulation"):WaitForChild("Gun"))

local player = Players.LocalPlayer
local Hud = {}

local WHITE, WARN, KILL = Color3.fromRGB(236, 238, 235), Color3.fromRGB(240, 176, 72), Color3.fromRGB(226, 72, 60)
local QUIET_AFTER = 4
local FONT = Font.fromEnum(Enum.Font.BuilderSansMedium)
local KEYS = {
	{ "W A S D", "Move" }, { "Shift", "Sprint" }, { "Shift twice", "Tactical sprint" }, { "C", "Crouch, or slide while sprinting" }, { "Z", "Lie down, or dive while sprinting" },
	{ "Space", "Jump, climb a low wall, or stand up" }, { "Q / E", "Lean" }, { "Right mouse", "Aim" }, { "Left mouse", "Fire" },
	{ "1 / 2", "Main gun or pistol" }, { "B", "Attachments" },
	{ "R", "Reload" }, { "X", "Automatic or single shots" }, { "V", "First or third person" }, { "F1", "Show or hide this list" },
}

local function make(class: string, props: { [string]: any }, parent: Instance): any
	local item = Instance.new(class) :: any
	for key, value in props do item[key] = value end
	if item:IsA("GuiObject") then item.BorderSizePixel = 0 end
	item.Parent = parent
	return item
end

local function label(text: string, size: number, props: { [string]: any }, parent: Instance): TextLabel
	local item = make("TextLabel", { Text = text, TextSize = size, FontFace = FONT, TextColor3 = WHITE, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.XY }, parent)
	for key, value in props do item[key] = value end
	make("UIStroke", { Color = Color3.new(), Transparency = 0.6, Thickness = 1 }, item)
	return item
end

function Hud.Start()
	local gui = make("ScreenGui", { Name = "Hud", ResetOnSpawn = false, IgnoreGuiInset = true }, player:WaitForChild("PlayerGui"))
	local status = make("CanvasGroup", { Name = "Status", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui)

	-- bottom left: stance and stamina
	local stance = label("Standing", 20, { Name = "Stance", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 32, 1, -44) }, status)
	local track = make("Frame", { Name = "Stamina", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 32, 1, -32), Size = UDim2.fromOffset(150, 4), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.5 }, status)
	local fill = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE }, track)

	-- bottom right: gun, fire mode and magazines
	local title = label("", 20, { Name = "Gun", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -32, 1, -88) }, status)
	local mode = label("Auto", 20, { Name = "Mode", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -32, 1, -64) }, status)
	local pouch = make("Frame", { Name = "Pouch", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -32, 1, -32), Size = UDim2.fromOffset(120, 24), BackgroundTransparency = 1 }, status)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, pouch)
	local slots = {}
	for i = 1, 6 do
		local slot = make("Frame", { LayoutOrder = i, Size = UDim2.fromOffset(12, 24), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.5 }, pouch)
		slots[i] = { slot = slot, fill = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE }, slot) }
	end
	local hint = label("", 20, { Name = "Hint", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -120), TextColor3 = WARN }, gui)

	-- middle: crosshair and hit marker
	local middle = make("Frame", { Name = "Middle", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1 }, gui)
	local ticks = {}
	for i, way in { Vector2.new(1, 0), Vector2.new(-1, 0), Vector2.new(0, 1), Vector2.new(0, -1) } do
		local tick = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = if way.X ~= 0 then UDim2.fromOffset(8, 2) else UDim2.fromOffset(2, 8), BackgroundColor3 = WHITE }, middle)
		make("UIStroke", { Color = Color3.new(), Transparency = 0.6, Thickness = 1 }, tick)
		ticks[i] = { tick = tick, way = way }
	end
	local marks = {}
	for i, angle in { 45, 135, 225, 315 } do
		local way = Vector2.new(math.cos(math.rad(angle)), math.sin(math.rad(angle)))
		marks[i] = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(way.X * 13, way.Y * 13), Size = UDim2.fromOffset(10, 2), Rotation = angle, BackgroundTransparency = 1 }, middle)
	end
	local hitAt = -99
	ReplicatedStorage:WaitForChild("ShotFeedback").OnClientEvent:Connect(function(hit)
		hitAt = os.clock()
		for _, mark in marks do
			mark.BackgroundColor3 = if hit.killed then KILL else WHITE
			mark.Size = UDim2.fromOffset(if hit.head then 14 else 10, 2)
		end
	end)

	-- keys
	local help = make("Frame", { Name = "Keys", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 32, 0.5, 0), AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = Color3.fromRGB(18, 20, 20), BackgroundTransparency = 0.15, Visible = false }, gui)
	make("UIPadding", { PaddingTop = UDim.new(0, 18), PaddingBottom = UDim.new(0, 18), PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 24) }, help)
	make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, help)
	for i, pair in KEYS do
		local row = make("Frame", { LayoutOrder = i, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20), BackgroundTransparency = 1 }, help)
		label(pair[1], 18, { TextColor3 = WARN }, row)
		label(pair[2], 18, { Position = UDim2.fromOffset(120, 0) }, row)
	end
	local welcome = label("F1 for keys", 18, { Name = "Welcome", AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0, 32, 0, 72) }, status)
	task.spawn(function()
		local action = player:WaitForChild("GameplayContext"):WaitForChild("HelpAction") :: InputAction
		action.Pressed:Connect(function()
			help.Visible = not help.Visible
			welcome.Visible = false
		end)
	end)

	local last, changedAt = "", os.clock()
	RunService.PreRender:Connect(function()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then return end
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local alive = humanoid ~= nil and humanoid.Health > 0
		status.Visible, middle.Visible, hint.Visible = alive, alive, alive
		local function number(name: string): number return (root:GetAttribute(name) or 0) :: number end
		local now = os.clock()
		local pose = (root:GetAttribute("Stance") or "Stand") :: string
		local fresh, ammo, reloading = State.fresh(root), number("Ammo"), number("ReloadEndsAt") > 0
		local bag = (root:GetAttribute("Pouch") or "") :: string
		local gun = Gun.stats(root)
		local auto = gun.Auto and root:GetAttribute("Auto") ~= false

		-- anything that changes wakes the HUD for a few seconds
		local key = gun.Name .. pose .. bag .. tostring(auto) .. tostring(fresh >= 0.999) .. ammo .. tostring(reloading)
		if key ~= last or fresh < 0.999 then last, changedAt = key, now end
		status.GroupTransparency = math.clamp((now - changedAt - QUIET_AFTER) / 0.5, 0, 1)
		stance.Text = if pose == "Stand" then "Standing" elseif pose == "Crouch" then "Crouched" elseif pose == "Prone" then "Lying down" elseif pose == "Dive" then "Diving" else "Sliding"
		fill.Size = UDim2.fromScale(fresh, 1)
		fill.BackgroundColor3 = if fresh < 0.25 then WARN else WHITE
		title.Text = gun.Title
		mode.Text = if auto then "Auto" else "Single"
		local list = string.split(bag, ",")
		for i, item in slots do
			local rounds = tonumber(list[i])
			item.slot.Visible = rounds ~= nil
			item.fill.Size = UDim2.fromScale(1, (rounds or 0) / gun.Magazine)
		end
		hint.Text = if reloading then "" elseif ammo == 0 then (if bag == "" then "No magazines left" else "Empty. Press R") elseif ammo <= gun.Magazine * 0.27 then "Magazine nearly empty" else ""

		local aim = number("AimBlend")
		local show = aim < 0.5 and root:GetAttribute("Sprinting") ~= true and pose ~= "Dive" and not reloading and not Gun.swapping(root)
		local camera = workspace.CurrentCamera
		local gap = math.tan(math.rad(Weapon.spread(root))) / math.tan(math.rad(camera.FieldOfView / 2)) * camera.ViewportSize.Y / 2 + 4
		for _, item in ticks do
			item.tick.Visible = show
			item.tick.Position = UDim2.fromOffset(item.way.X * gap, item.way.Y * gap)
		end
		local fade = math.clamp((now - hitAt - 0.12) / 0.15, 0, 1)
		for _, mark in marks do mark.BackgroundTransparency = fade end
	end)
end

return Hud
