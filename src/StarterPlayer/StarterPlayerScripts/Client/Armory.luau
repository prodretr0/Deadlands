--!strict
-- The attachments menu (B). It only asks: the server decides what is fitted (ServerScriptService.Armory).
-- You can walk with it open, but not shoot.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Loadout = require(ReplicatedStorage:WaitForChild("Rules"):WaitForChild("Loadout"))
local Gun = require(ReplicatedStorage:WaitForChild("Simulation"):WaitForChild("Gun"))
local CameraController = require(script.Parent:WaitForChild("CameraController"))
local ChangeFit = ReplicatedStorage:WaitForChild("ChangeFit") :: RemoteEvent

local player = Players.LocalPlayer
local Armory = {}

local WHITE, WARN = Color3.fromRGB(236, 238, 235), Color3.fromRGB(240, 176, 72)
local PANEL, CARD = Color3.fromRGB(18, 20, 20), Color3.fromRGB(44, 48, 47)
local FONT = Font.fromEnum(Enum.Font.BuilderSansMedium)
local WIDE, HIGH = 900, 540
local BARE = { Sight = "Iron sights", Muzzle = "Bare barrel", Grip = "Nothing" }
-- each bar is 0 to 1, longer is better
local BARS: { { any } } = {
	{ "Recoil control", function(s: any) return 0.45 / (s.RecoilUp + s.RecoilSide * 0.5) end },
	{ "Hip accuracy", function(s: any) return 1 / s.HipSpread end },
	{ "Aiming speed", function(s: any) return 0.15 / s.AimTime end },
	{ "Bullet speed", function(s: any) return s.BulletSpeed / 1000 end },
	{ "Range", function(s: any) return s.FullRange / 170 end },
	{ "Reload speed", function(s: any) return 1.2 / s.Reload end },
}
-- keys the game must not hear while the menu is open
local MUTED = { Enum.KeyCode.MouseLeftButton, Enum.KeyCode.MouseRightButton, Enum.KeyCode.ButtonR2, Enum.KeyCode.ButtonL2, Enum.KeyCode.ButtonX, Enum.KeyCode.R, Enum.KeyCode.X, Enum.KeyCode.One, Enum.KeyCode.Two }

local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local item = Instance.new(class) :: any
	if item:IsA("GuiObject") then item.BorderSizePixel = 0 end
	for key, value in props do item[key] = value end
	item.Parent = parent
	return item
end

local function label(text: string, size: number, props: { [string]: any }, parent: Instance): TextLabel
	local item = make("TextLabel", { Text = text, TextSize = size, FontFace = FONT, TextColor3 = WHITE, BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, parent)
	for key, value in props do item[key] = value end
	return item
end

function Armory.Start()
	local gui = make("ScreenGui", { Name = "Armory", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 10, Enabled = false }, player:WaitForChild("PlayerGui"))
	local panel = make("Frame", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(WIDE, HIGH), BackgroundColor3 = PANEL, BackgroundTransparency = 0.08, Active = true }, gui)
	local scale = make("UIScale", {}, panel)

	local mute = make("InputContext", { Name = "MenuContext", Priority = 2000, Sink = true, Enabled = false }, nil)
	local silent = make("InputAction", { Name = "Muted", Type = Enum.InputActionType.Bool }, mute)
	for _, key in MUTED do make("InputBinding", { KeyCode = key }, silent) end
	mute.Parent = player

	local slot = 1
	local refresh: () -> ()

	-- which gun
	local tabs = {}
	for i, name in Gun.SLOTS do
		local tab = make("TextButton", { Name = name, Text = Loadout.GUNS[name].Title, TextSize = 22, FontFace = FONT, TextColor3 = WHITE, BackgroundTransparency = 1, AutoButtonColor = false, Position = UDim2.fromOffset(28 + (i - 1) * 150, 20), Size = UDim2.fromOffset(140, 36) }, panel)
		tabs[i] = { button = tab, line = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = WHITE }, tab) }
		tab.Activated:Connect(function()
			slot = i
			refresh()
		end)
	end
	local done = make("TextButton", { Name = "Done", Text = "Done (B)", TextSize = 18, FontFace = FONT, TextColor3 = WHITE, BackgroundColor3 = CARD, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -28, 0, 20), Size = UDim2.fromOffset(110, 36) }, panel)

	-- left: the gun, turning slowly, and its numbers
	local window = make("ViewportFrame", { Name = "Gun", Position = UDim2.fromOffset(28, 72), Size = UDim2.fromOffset(330, 230), BackgroundColor3 = Color3.fromRGB(58, 63, 62), Ambient = Color3.fromRGB(150, 152, 150), LightColor = Color3.fromRGB(255, 246, 230), LightDirection = Vector3.new(-1, -1.4, -0.6) }, panel)
	local lens = make("Camera", { FieldOfView = 30 }, window)
	window.CurrentCamera = lens
	local shown: Model? = nil
	local middle, size = Vector3.zero, 1
	local bars = {}
	for i, spec in BARS do
		local y = 320 + (i - 1) * 32
		label(spec[1], 16, { Position = UDim2.fromOffset(28, y), Size = UDim2.fromOffset(130, 20) }, panel)
		local track = make("Frame", { Position = UDim2.fromOffset(164, y + 7), Size = UDim2.fromOffset(194, 6), BackgroundColor3 = CARD }, panel)
		local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE }, track)
		-- where the bar ends with nothing fitted
		local mark = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0, 2, 0, 14), BackgroundColor3 = WARN, ZIndex = 2 }, track)
		bars[i] = { fill = fill, mark = mark }
	end

	-- right: a row for each place on the gun
	local places = make("Frame", { Name = "Places", Position = UDim2.fromOffset(386, 72), Size = UDim2.fromOffset(WIDE - 386 - 28, HIGH - 100), BackgroundTransparency = 1 }, panel)

	function refresh()
		local name, fit = Gun.SLOTS[slot], Gun.fit(player, slot)
		local stats, bare, fitted = Loadout.stats(name, fit), Loadout.stats(name, ""), Loadout.fitted(name, fit)
		for i, tab in tabs do
			tab.line.Visible = i == slot
			tab.button.TextTransparency = if i == slot then 0 else 0.4
		end
		for i, spec in BARS do
			bars[i].fill.Size = UDim2.fromScale(math.clamp(spec[2](stats), 0, 1), 1)
			bars[i].mark.Position = UDim2.fromScale(math.clamp(spec[2](bare), 0, 1), 0.5)
		end
		if shown then shown:Destroy() end
		local model = Gun.build(name, fit)
		for _, part in model:GetChildren() do if part:IsA("BasePart") then part.Anchored = true end end
		model.Parent = window
		shown = model
		local box, extent = model:GetBoundingBox()
		middle, size = box.Position, math.max(extent.X, extent.Y, extent.Z)

		places:ClearAllChildren()
		for row, place in Loadout.PLACES do
			local y = (row - 1) * 150
			label(place, 16, { Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(200, 20), TextTransparency = 0.3 }, places)
			local options: { any } = { { Id = "", Name = BARE[place], Good = "", Bad = "" } }
			for _, item in Loadout.choices(name, place) do table.insert(options, item) end
			for i, item in options do
				local on = (if fitted[place] then fitted[place].Id else "") == item.Id
				local card = make("TextButton", { Name = if item.Id == "" then "None" .. place else item.Id, Text = "", AutoButtonColor = true, BackgroundColor3 = CARD, BackgroundTransparency = if on then 0 else 0.45, Position = UDim2.fromOffset((i - 1) * 163, y + 24), Size = UDim2.fromOffset(155, 110) }, places)
				if on then make("UIStroke", { Color = WHITE, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card) end
				label(item.Name, 18, { Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -20, 0, 20) }, card)
				label(item.Good, 14, { Position = UDim2.fromOffset(12, 34), Size = UDim2.new(1, -20, 0, 32), TextWrapped = true }, card)
				label(item.Bad, 14, { Position = UDim2.fromOffset(12, 70), Size = UDim2.new(1, -20, 0, 32), TextWrapped = true, TextColor3 = WARN }, card)
				card.Activated:Connect(function() ChangeFit:FireServer(slot, place, item.Id) end)
			end
		end
	end
	for i in Gun.SLOTS do
		player:GetAttributeChangedSignal("Fit" .. i):Connect(function() if gui.Enabled and i == slot then refresh() end end)
	end

	local function open(on: boolean)
		if gui.Enabled == on then return end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if on and not root then return end
		gui.Enabled, mute.Enabled = on, on
		CameraController.setPointer(on)
		if on then
			slot = Gun.slot(root :: Instance)
			refresh()
		end
	end
	done.Activated:Connect(function() open(false) end)
	player.CharacterAdded:Connect(function() open(false) end)
	task.spawn(function()
		local action = player:WaitForChild("GameplayContext"):WaitForChild("FittingAction") :: InputAction
		action.Pressed:Connect(function() open(not gui.Enabled) end)
	end)

	RunService.PreRender:Connect(function()
		if not gui.Enabled then return end
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then
			open(false)
			return
		end
		local screen = workspace.CurrentCamera.ViewportSize
		scale.Scale = math.min(1, screen.X / (WIDE + 40), screen.Y / (HIGH + 40))
		local turn = CFrame.Angles(0, math.pi / 2 + 0.5 * math.sin(os.clock() * 0.5), 0) * CFrame.Angles(-0.2, 0, 0)
		lens.CFrame = CFrame.new(middle) * turn * CFrame.new(0, 0, size * 1.55)
	end)
end

return Armory
