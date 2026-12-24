-- Neon arcade main menu: home, loadout and settings. Text and input live here; the metal and the
-- 3D arcade behind it come from Plates and ArcadeStage.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Match = ReplicatedStorage:WaitForChild("Match")
local Weapons = require(ReplicatedStorage:WaitForChild("WeaponConfig"))
local Gear = require(ReplicatedStorage:WaitForChild("EquipmentConfig"))
local Progress = require(ReplicatedStorage:WaitForChild("Progress"))
local Device = require(script.Parent:WaitForChild("Device"))
local Neon = require(script.Parent:WaitForChild("Neon"))
local Plates = require(script.Parent:WaitForChild("Plates"))
local Stage = require(script.Parent:WaitForChild("ArcadeStage"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local make, box = Neon.make, Neon.box
local BG, CYAN, PINK, YELLOW, LIME, WHITE = Neon.BG, Neon.CYAN, Neon.PINK, Neon.YELLOW, Neon.LIME, Neon.WHITE
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

local smallText = {} -- labels that need to grow on small screens
local function text(parent, value, size, color, props)
	local label = Neon.text(parent, value, size, color, props)
	if size < 24 then smallText[label] = size end
	return label
end

local menu = make("ScreenGui", { Name = "MainMenu", ResetOnSpawn = false, DisplayOrder = 5, ScreenInsets = Enum.ScreenInsets.None }, playerGui)
-- measures the part of the screen that is clear of notches and rounded corners
local safe = make("ScreenGui", { Name = "SafeArea", ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets }, playerGui)
local canvas = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1180, 640), BackgroundTransparency = 1, Name = "Canvas" }, menu)
local scale = make("UIScale", {}, canvas)

local function button(parent, x, y, w, h, value, textSize, color, onClick)
	local item = Neon.button(parent, x, y, w, h, value, textSize, color, onClick, Plates, { layer = 1 })
	if textSize < 24 then smallText[item.label] = textSize end
	return item
end
local function card(parent, x, y, w, h, color)
	local frame = make("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1 }, parent)
	Plates.add(frame, color)
	return frame
end

---------------------------------------------------------------- moving between screens

local AWAY = 2600
local screens, firstButton = {}, {}
for _, name in { "home", "loadout", "settings" } do
	screens[name] = make("Frame", { Name = name, Position = UDim2.fromOffset(if name == "home" then 0 else AWAY, 0), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = name == "home" }, canvas)
end
local home, loadout, settings = screens.home, screens.loadout, screens.settings
local current = "home"

local function focusScreen()
	if menu.Enabled and Device.mode() == "Gamepad" and firstButton[current] then
		GuiService.SelectedObject = firstButton[current].hit
	elseif GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(menu) then
		GuiService.SelectedObject = nil
	end
end

local function goTo(target)
	current = target
	player:SetAttribute("MenuScreen", target) -- the admin button only shows on the home screen
	for name, item in screens do
		item.Visible = item.Visible or name == target
		Neon.tween(item, 0.55, { Position = UDim2.fromOffset(if name == target then 0 elseif name == "home" then -AWAY else AWAY, 0) })
	end
	-- hidden screens are switched off so a gamepad cannot wander onto them
	task.delay(0.55, function()
		for name, item in screens do item.Visible = name == current end
	end)
	focusScreen()
end

local editing = "Primary"
local refresh
local function open(slot)
	if slot then
		editing = slot
		refresh()
	end
	goTo(if slot then "loadout" else "home")
end

---------------------------------------------------------------- home

local profile = card(home, 0, 0, 390, 124, CYAN)
local portrait = make("ImageLabel", { Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(96, 96), BackgroundColor3 = BG, BorderSizePixel = 0 }, profile)
Neon.edge(portrait, PINK)
task.spawn(function()
	local ok, image = pcall(Players.GetUserThumbnailAsync, Players, player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
	if ok then portrait.Image = image end
end)
text(profile, player.DisplayName, 26, WHITE, { Position = UDim2.fromOffset(126, 14), Size = UDim2.fromOffset(250, 30), TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd })
local readiness = text(profile, "", 18, YELLOW, { Position = UDim2.fromOffset(126, 45), Size = UDim2.fromOffset(250, 22), TextXAlignment = LEFT })
local level = text(profile, "", 18, CYAN, { Position = UDim2.fromOffset(126, 70), Size = UDim2.fromOffset(120, 22), TextXAlignment = LEFT })
local xpText = text(profile, "", 16, WHITE, { Position = UDim2.fromOffset(220, 70), Size = UDim2.fromOffset(156, 22), TextXAlignment = RIGHT })
local xpTrack = box(profile, 126, 98, 250, 10, BG)
local xpFill = box(xpTrack, 0, 0, 0, 10, WHITE)
Neon.flow(xpFill, PINK, CYAN)

local nextCard = card(home, 790, 0, 390, 170, PINK)
text(nextCard, "NEXT ROUND", 18, CYAN, { Position = UDim2.fromOffset(0, 12), Size = UDim2.fromOffset(390, 22) })
text(nextCard, "FFA  /  TDM", 30, WHITE, { Position = UDim2.fromOffset(0, 40), Size = UDim2.fromOffset(390, 36) })
local message = text(nextCard, "", 18, WHITE, { Position = UDim2.fromOffset(0, 84), Size = UDim2.fromOffset(390, 24) })
local timer = text(nextCard, "", 40, YELLOW, { Position = UDim2.fromOffset(0, 116), Size = UDim2.fromOffset(390, 44) })

-- the logo: a pink shadow that drifts, and a shine that sweeps across the letters
local LOGO = { Position = UDim2.fromOffset(0, 150), Size = UDim2.fromOffset(1180, 180) }
local ghost = Neon.text(home, "BLOCK\nBLASTERS", 80, PINK, LOGO)
ghost.TextTransparency = 0.45
ghost.TextStrokeTransparency = 1
make("UIStroke", { Color = PINK, Thickness = 4 }, Neon.text(home, "BLOCK\nBLASTERS", 80, PINK, LOGO))
local title = Neon.text(home, "BLOCK\nBLASTERS", 80, WHITE, LOGO) -- on its own, so the shine does not tint the outline
title.TextStrokeTransparency = 1
local shine = make("UIGradient", { Rotation = 15, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, CYAN), ColorSequenceKeypoint.new(0.42, CYAN), ColorSequenceKeypoint.new(0.5, WHITE), ColorSequenceKeypoint.new(0.58, CYAN), ColorSequenceKeypoint.new(1, CYAN) }) }, title)
Neon.onFrame(title, function(now)
	shine.Offset = Vector2.new((now % 3.5) / 3.5 * 2.4 - 1.2, 0)
	ghost.Position = UDim2.fromOffset(math.sin(now * 1.7) * 7, 156 + math.cos(now * 1.3) * 4)
end)

local ready = button(home, 0, 380, 300, 90, "DEPLOY", 38, LIME, function()
	Match.Menu:FireServer("Ready", not player:GetAttribute("Ready"))
end)
firstButton.home = ready
button(home, 0, 484, 300, 70, "LOADOUT", 30, CYAN, function() open("Primary") end)
button(home, 0, 568, 300, 70, "SETTINGS", 30, PINK, function() goTo("settings") end)

local summary = {}
for i, slot in { "Primary", "Secondary", "Equipment" } do
	local y = 414 + (i - 1) * 78
	summary[slot] = button(home, 880, y, 300, 68, "", 22, YELLOW, function() open(slot) end)
	summary[slot].label.Position, summary[slot].label.Size = UDim2.fromScale(0, 0.36), UDim2.fromScale(1, 0.6)
	summary[slot].face.Name = slot
	text(summary[slot].face, slot:upper(), 15, YELLOW, { Position = UDim2.fromScale(0, 0.06), Size = UDim2.fromScale(1, 0.32) })
end

---------------------------------------------------------------- settings

Neon.text(settings, "SETTINGS", 48, CYAN, { Size = UDim2.fromOffset(1180, 60) })
local settingsCard = card(settings, 150, 84, 880, 440, CYAN)
local dragging, pending = nil, {}
-- tells the server once a slider has settled, so it can be saved
local function saveSoon(attribute)
	local ticket = {}
	pending[attribute] = ticket
	task.delay(0.6, function()
		if pending[attribute] == ticket then Match.Menu:FireServer("Setting", attribute, player:GetAttribute(attribute)) end
	end)
end
local sliders = {}
local function slider(y, label, attribute, low, high)
	Neon.text(settingsCard, label, 24, WHITE, { Position = UDim2.fromOffset(40, y), Size = UDim2.fromOffset(500, 30), TextXAlignment = LEFT })
	local readout = Neon.text(settingsCard, "", 24, YELLOW, { Position = UDim2.fromOffset(540, y), Size = UDim2.fromOffset(300, 30), TextXAlignment = RIGHT })
	local track = box(settingsCard, 40, y + 44, 800, 16, BG)
	local _, paint = Neon.edge(track, PINK)
	local fill = box(track, 0, 0, 0, 16, WHITE)
	Neon.flow(fill, PINK, CYAN)
	local knob = box(track, 0, 8, 22, 36, WHITE)
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	make("UICorner", { CornerRadius = UDim.new(0, 4) }, knob)
	Neon.edge(knob, CYAN)
	local hit = make("TextButton", { Position = UDim2.fromOffset(-12, -20), Size = UDim2.new(1, 24, 1, 40), BackgroundTransparency = 1, Text = "", SelectionImageObject = make("Frame", { BackgroundTransparency = 1 }) }, track)
	hit.SelectionGained:Connect(function() paint(YELLOW) end)
	hit.SelectionLost:Connect(function() paint(PINK) end)
	hit.NextSelectionLeft, hit.NextSelectionRight = hit, hit
	local function show()
		local value = player:GetAttribute(attribute) or 1
		local alpha = math.clamp((value - low) / (high - low), 0, 1)
		fill.Size, knob.Position = UDim2.fromScale(alpha, 1), UDim2.fromScale(alpha, 0.5)
		readout.Text = `{math.round(value * 100)}%`
	end
	local function set(value)
		player:SetAttribute(attribute, math.clamp(math.round(value * 20) / 20, low, high))
		saveSoon(attribute)
	end
	sliders[hit] = function(step) set((player:GetAttribute(attribute) or 1) + step) end
	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = function(x) set(low + (high - low) * math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)) end
			dragging(input.Position.X)
		end
	end)
	player:GetAttributeChangedSignal(attribute):Connect(show)
	show()
end
slider(26, "BASE SENSITIVITY", "Sensitivity", 0.2, 3)
slider(128, "ZOOM SENSITIVITY", "ZoomSensitivity", 0.2, 2)
slider(230, "FIELD OF VIEW", "FovScale", 0.7, 1.3)
slider(332, "SOUND VOLUME", "SoundVolume", 0, 1)
UserInputService.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then dragging(input.Position.X) end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = nil end
end)
UserInputService.InputBegan:Connect(function(input)
	if not menu.Enabled then return end
	if input.KeyCode == Enum.KeyCode.ButtonB and current ~= "home" then open(nil) end
	local step = sliders[GuiService.SelectedObject]
	if step and input.KeyCode == Enum.KeyCode.DPadLeft then step(-0.05) elseif step and input.KeyCode == Enum.KeyCode.DPadRight then step(0.05) end
end)
firstButton.settings = button(settings, 0, 560, 240, 64, "BACK", 30, PINK, function() open(nil) end)
local settingsHint = text(settings, "", 18, CYAN, { Position = UDim2.fromOffset(260, 560), Size = UDim2.fromOffset(900, 64), TextWrapped = true })

---------------------------------------------------------------- loadout

local tabs = {}
for i, slot in { "Primary", "Secondary", "Equipment" } do
	tabs[slot] = button(loadout, (i - 1) * 397, 0, 386, 52, slot:upper(), 24, YELLOW, function()
		editing = slot
		refresh()
	end)
end
firstButton.loadout = tabs.Primary

local function choices(items, onPick)
	local list = {}
	for index, item in items do
		list[index] = button(loadout, 0, 80 + (index - 1) * 76, 250, 64, item.Name:upper(), 20, CYAN, function() onPick(index) end)
	end
	return list
end
local guns = choices(Weapons, function(index) Match.Menu:FireServer("Loadout", editing, index) end)
local gadgets = choices(Gear, function(index) Match.Menu:FireServer("Equipment", index) end)

local nameLabel = Neon.text(loadout, "", 42, WHITE, { Position = UDim2.fromOffset(270, 76), Size = UDim2.fromOffset(630, 56) })
make("UIStroke", { Color = PINK, Thickness = 2.5 }, nameLabel)

local STATS = {
	{ "DAMAGE", function(w) return w.Damage * w.Pellets end },
	{ "FIRE RATE", function(w) return 1 / w.FireInterval end },
	{ "MAGAZINE", function(w) return w.MagazineSize end },
	{ "RELOAD SPEED", function(w) return 1 / w.ReloadTime end },
	{ "RANGE", function(w) return w.Range end },
	{ "ACCURACY", function(w) return 1 / (w.Spread + 0.5) end },
	{ "ZOOM", function(w) return 70 - (w.Zoom or 52) end },
}
local side = card(loadout, 920, 80, 260, 444, PINK)
local statPanel = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, side)
local bars = {}
for i, stat in STATS do
	local y = 16 + (i - 1) * 60
	text(statPanel, stat[1], 18, WHITE, { Position = UDim2.fromOffset(16, y), Size = UDim2.fromOffset(228, 22), TextXAlignment = LEFT })
	local track = box(statPanel, 16, y + 28, 228, 12, BG)
	local fill = box(track, 0, 0, 0, 12, WHITE)
	Neon.flow(fill, PINK, CYAN)
	local best = 0
	for _, weapon in Weapons do best = math.max(best, stat[2](weapon)) end
	bars[i] = { fill = fill, value = stat[2], best = best }
end
local infoPanel = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, side)
local function info(y, height, size, color)
	return text(infoPanel, "", size, color, { Position = UDim2.fromOffset(16, y), Size = UDim2.fromOffset(228, height), TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top })
end
local infoText, infoCooldown, infoKey = info(20, 230, 20, WHITE), info(262, 50, 22, YELLOW), info(330, 100, 18, CYAN)

button(loadout, 0, 560, 240, 64, "BACK", 30, PINK, function() open(nil) end)
local status = text(loadout, "", 20, YELLOW, { Position = UDim2.fromOffset(250, 560), Size = UDim2.fromOffset(330, 64), TextWrapped = true })
local slots = {}
for i, slot in { "Primary", "Secondary", "Equipment" } do
	slots[slot] = button(loadout, 592 + (i - 1) * 198, 560, 192, 64, "", 16, YELLOW, function()
		editing = slot
		refresh()
	end)
	slots[slot].face.Name = "Slot" .. slot
	slots[slot].label.TextWrapped = true
end

---------------------------------------------------------------- showing the player's choices

function refresh()
	local chosen = player:GetAttribute(editing) or 1
	local gearTab = editing == "Equipment"
	local onLoadout = current == "loadout"
	if gearTab then Stage.show("gear", chosen) else Stage.show("gun", chosen) end
	local name = if gearTab then Gear[chosen].Name:upper() else Weapons[chosen].Name:upper()
	if nameLabel.Text ~= name then
		nameLabel.Text = name
		if onLoadout then Neon.pop(nameLabel, 1.25) end
	end
	statPanel.Visible, infoPanel.Visible = not gearTab, gearTab
	for index, item in guns do
		item.face.Visible = not gearTab
		item.set(index == chosen)
	end
	for index, item in gadgets do
		item.face.Visible = gearTab
		item.set(index == chosen)
	end
	if gearTab then
		infoText.Text = Gear[chosen].Description
		infoCooldown.Text = `COOLDOWN {Gear[chosen].Cooldown}s`
	else
		for _, bar in bars do Neon.tween(bar.fill, 0.5, { Size = UDim2.fromScale(bar.value(Weapons[chosen]) / bar.best, 1) }) end
	end
	for slot, item in tabs do item.set(slot == editing) end
	for i, slot in { "Primary", "Secondary", "Equipment" } do
		local index = player:GetAttribute(slot) or (if slot == "Secondary" then 2 else 1)
		local label = if slot == "Equipment" then Gear[index].Name:upper() else Weapons[index].Name:upper()
		slots[slot].label.Text = label
		slots[slot].set(slot == editing)
		summary[slot].label.Text = label
	end
	local isReady = player:GetAttribute("Ready") == true
	ready.label.Text = if isReady then "READY!" else "DEPLOY"
	ready.set(isReady)
	readiness.Text = if isReady then "WAITING TO DEPLOY" else "NOT READY"
	local now, xp = player:GetAttribute("Level") or 1, player:GetAttribute("TotalXP") or 0
	local from, to = Progress.needed(now), Progress.needed(now + 1)
	level.Text = `LEVEL {now}`
	xpText.Text = `{xp - from} / {to - from} XP`
	Neon.tween(xpFill, 0.6, { Size = UDim2.fromScale(math.clamp((xp - from) / (to - from), 0, 1), 1) })
end
for _, name in { "Primary", "Secondary", "Equipment", "Ready", "TotalXP", "Level" } do player:GetAttributeChangedSignal(name):Connect(refresh) end
refresh()

Device.watch(function()
	local mode = Device.mode()
	infoKey.Text = if mode == "Touch" then "TAP GEAR IN A ROUND TO USE IT" elseif mode == "Gamepad" then "PRESS L1 IN A ROUND TO USE IT" else "PRESS E IN A ROUND TO USE IT"
	settingsHint.Text = if mode == "Keyboard" then "L FREES YOUR MOUSE IN A ROUND.  HOLD TAB FOR SCORES." elseif mode == "Gamepad" then "HOLD D-PAD UP FOR SCORES.  D-PAD LEFT AND RIGHT MOVE A SLIDER." else ""
	focusScreen()
end)

-- Phones shrink the whole menu, so small labels are made bigger to stay readable.
local MIN_PIXELS = 11
local function fit()
	local area = safe.AbsoluteSize
	if area.X < 2 or area.Y < 2 then return end
	scale.Scale = math.min(area.X / 1220, area.Y / 676)
	for label, size in smallText do label.TextSize = math.max(size, math.ceil(MIN_PIXELS / scale.Scale)) end
end
safe:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()

---------------------------------------------------------------- every frame

-- where the 3D showcase goes on each screen: centre x, centre y and width, in canvas pixels
local SHOWCASE = { home = { 590, 470, 330 }, loadout = { 585, 292, 490 } }

local wasMenu
RunService:BindToRenderStep("MainMenu", Enum.RenderPriority.Camera.Value + 3, function(dt)
	local showMenu = player:GetAttribute("InMatch") ~= true
	local camera = workspace.CurrentCamera
	if showMenu ~= wasMenu then
		menu.Enabled = showMenu
		if showMenu then
			editing = "Primary"
			refresh()
			goTo("home")
		else
			if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(menu) then GuiService.SelectedObject = nil end
			dragging = nil
			Stage.hide()
			Plates.hide()
			camera.CameraType = Enum.CameraType.Custom
		end
		wasMenu = showMenu
	end
	if not showMenu then
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid and camera.CameraSubject ~= humanoid then camera.CameraSubject = humanoid end
		return
	end

	local seconds = Match:GetAttribute("TimeLeft") or 0
	local clock = if seconds > 0 then string.format("%d:%02d", seconds // 60, seconds % 60) else ""
	local say = if Match:GetAttribute("Phase") == "Playing" then (if player:GetAttribute("Ready") then "ROUND FULL OR ENDING" else "DEPLOY TO JOIN") else string.upper(Match:GetAttribute("Message") or "")
	if message.Text ~= say then message.Text = say end
	if timer.Text ~= clock then
		timer.Text = clock
		if clock ~= "" and Match:GetAttribute("Phase") == "Lobby" then Neon.pop(timer, 1.3) end
	end
	status.Text = `{say}  {clock}`

	local still = Neon.still()
	local place = SHOWCASE[current]
	local showcase = place and { (place[1] - 590) * scale.Scale, (place[2] - 320) * scale.Scale, place[3] * scale.Scale }
	Stage.update(camera, current, showcase, dt, still)
	Plates.update(menu, safe, camera, scale.Scale, dt, still)
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	UserInputService.MouseIconEnabled = Device.mode() ~= "Gamepad"
end)
