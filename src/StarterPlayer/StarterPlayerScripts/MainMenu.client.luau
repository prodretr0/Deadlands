-- The lobby: home, loadout and settings. Text and input live here; the metal panels, the logo and the 3D hall
-- with the player's avatar come from Plates, Logo and ArcadeStage. Intro plays once before it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Match = ReplicatedStorage:WaitForChild("Match")
local Weapons = require(ReplicatedStorage:WaitForChild("WeaponConfig"))
local Categories = require(ReplicatedStorage:WaitForChild("WeaponCategories"))
local Gear = require(ReplicatedStorage:WaitForChild("EquipmentConfig"))
local Progress = require(ReplicatedStorage:WaitForChild("Progress"))
local Device = require(script.Parent:WaitForChild("Device"))
local Neon = require(script.Parent:WaitForChild("Neon"))
local Plates = require(script.Parent:WaitForChild("Plates"))
local Stage = require(script.Parent:WaitForChild("ArcadeStage"))
local Avatar = require(script.Parent:WaitForChild("LobbyAvatar"))
local Intro = require(script.Parent:WaitForChild("Intro"))
local Logo = require(script.Parent:WaitForChild("Logo"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local make, box = Neon.make, Neon.box
local ORANGE = Color3.fromRGB(255, 140, 40)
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
local category = Categories[1].Name
local refresh
-- starts editing a slot, at the category of the gun that is in it
local function edit(slot)
	editing = slot
	if slot ~= "Equipment" then category = Weapons[player:GetAttribute(slot) or (if slot == "Secondary" then 2 else 1)].Category end
	refresh()
end
local function open(slot)
	if slot then edit(slot) end
	goTo(if slot then "loadout" else "home")
end

---------------------------------------------------------------- home

-- left: the logo, the menu and the next round. Middle: the avatar. Right: you, the lobby and your loadout.
local logoSpot = make("Frame", { Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(300, 300 * Logo.HEIGHT / Logo.WIDTH), BackgroundTransparency = 1 }, home)

local ready = button(home, 0, 138, 340, 88, "DEPLOY", 40, ORANGE, function()
	local on = not player:GetAttribute("Ready")
	Match.Menu:FireServer("Ready", on)
	if on then Avatar.raise(1.6) end
end)
firstButton.home = ready
ready.set(true) -- the one lit item: orange to deploy, green once ready
local toLoadout = button(home, 0, 244, 300, 64, "LOADOUT", 28, CYAN, function() open("Primary") end)
local toSettings = button(home, 0, 324, 300, 64, "SETTINGS", 28, PINK, function() goTo("settings") end)

local nextCard = card(home, 0, 500, 340, 140, PINK)
text(nextCard, "NEXT ROUND", 18, CYAN, { Position = UDim2.fromOffset(26, 14), Size = UDim2.fromOffset(200, 22), TextXAlignment = LEFT })
local nextMap = text(nextCard, "", 18, WHITE, { Position = UDim2.fromOffset(160, 14), Size = UDim2.fromOffset(156, 22), TextXAlignment = RIGHT })
local nextMode = text(nextCard, "", 15, YELLOW, { Position = UDim2.fromOffset(136, 92), Size = UDim2.fromOffset(180, 24), TextXAlignment = RIGHT })
local message = text(nextCard, "", 18, WHITE, { Position = UDim2.fromOffset(26, 42), Size = UDim2.fromOffset(290, 24), TextXAlignment = LEFT })
local timer = text(nextCard, "", 42, YELLOW, { Position = UDim2.fromOffset(26, 74), Size = UDim2.fromOffset(120, 50), TextXAlignment = LEFT })

local profile = card(home, 840, 0, 340, 118, CYAN)
local portrait = make("ImageLabel", { Position = UDim2.fromOffset(22, 20), Size = UDim2.fromOffset(78, 78), BackgroundColor3 = BG, BorderSizePixel = 0 }, profile)
Neon.edge(portrait, PINK)
task.spawn(function()
	local ok, image = pcall(Players.GetUserThumbnailAsync, Players, player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
	if ok then portrait.Image = image end
end)
text(profile, player.DisplayName, 22, WHITE, { Position = UDim2.fromOffset(114, 14), Size = UDim2.fromOffset(204, 28), TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd })
local level = text(profile, "", 18, CYAN, { Position = UDim2.fromOffset(114, 42), Size = UDim2.fromOffset(204, 22), TextXAlignment = LEFT })
local xpText = text(profile, "", 14, WHITE, { Position = UDim2.fromOffset(114, 82), Size = UDim2.fromOffset(204, 22), TextXAlignment = LEFT })
local xpTrack = box(profile, 114, 68, 204, 10, BG)
local xpFill = box(xpTrack, 0, 0, 0, 10, WHITE)
Neon.flow(xpFill, PINK, CYAN)

local lobbyCard = card(home, 840, 136, 340, 218, PINK)
text(lobbyCard, "LOBBY", 20, CYAN, { Position = UDim2.fromOffset(24, 14), Size = UDim2.fromOffset(150, 24), TextXAlignment = LEFT })
local lobbyCount = text(lobbyCard, "", 18, YELLOW, { Position = UDim2.fromOffset(166, 14), Size = UDim2.fromOffset(150, 24), TextXAlignment = RIGHT })
local LOBBY_ROWS = 5
local lobbyRows = {}
for i = 1, LOBBY_ROWS do
	local y = 46 + (i - 1) * 31
	local back = box(lobbyCard, 18, y, 304, 28, CYAN, 1)
	lobbyRows[i] = {
		back = back,
		level = text(back, "", 16, YELLOW, { Position = UDim2.fromOffset(6, 0), Size = UDim2.new(0, 34, 1, 0), TextXAlignment = LEFT }),
		name = text(back, "", 16, WHITE, { Position = UDim2.fromOffset(42, 0), Size = UDim2.new(0, 166, 1, 0), TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd }),
		state = text(back, "", 14, WHITE, { Position = UDim2.fromOffset(210, 0), Size = UDim2.new(0, 88, 1, 0), TextXAlignment = RIGHT }),
	}
end
local lobbyHint = text(lobbyCard, "2 PLAYERS NEEDED TO START", 14, CYAN, { Position = UDim2.fromOffset(18, 176), Size = UDim2.fromOffset(304, 24) })
-- everyone in the server: you first, then whoever is ready
local function showLobby()
	local list = Players:GetPlayers()
	table.sort(list, function(a, b)
		if (a == player) ~= (b == player) then return a == player end
		local x, y = a:GetAttribute("Ready") == true, b:GetAttribute("Ready") == true
		if x ~= y then return x end
		return a.DisplayName < b.DisplayName
	end)
	lobbyHint.Visible = #list < (Match:GetAttribute("Needed") or 2)
	lobbyCount.Text = if #list == 1 then "1 PLAYER" else `{#list} PLAYERS`
	for i, row in lobbyRows do
		local other = list[i]
		local more = i == LOBBY_ROWS and #list > LOBBY_ROWS
		row.back.BackgroundTransparency = if not other then 1 elseif other == player and not more then 0.72 else 0.9
		row.level.Text = if other and not more then tostring(other:GetAttribute("Level") or 1) else ""
		row.name.Text = if more then `+ {#list - LOBBY_ROWS + 1} MORE` elseif other then other.DisplayName else ""
		row.name.TextColor3 = if other == player then YELLOW else WHITE
		local state = if not other or more then "" elseif other:GetAttribute("InMatch") then "PLAYING" elseif other:GetAttribute("Ready") then "READY" else "IN LOBBY"
		row.state.Text = state
		row.state.TextColor3 = if state == "READY" then LIME elseif state == "PLAYING" then PINK else CYAN
	end
end

local summary = {}
for i, slot in { "Primary", "Secondary", "Equipment" } do
	local y = 404 + (i - 1) * 82
	summary[slot] = button(home, 880, y, 300, 72, "", 22, YELLOW, function() open(slot) end)
	summary[slot].label.Position, summary[slot].label.Size = UDim2.fromScale(0, 0.4), UDim2.fromScale(1, 0.48)
	summary[slot].face.Name = slot
	text(summary[slot].face, slot:upper(), 14, YELLOW, { Position = UDim2.fromScale(0, 0.12), Size = UDim2.fromScale(1, 0.3) })
end

-- drag the avatar to turn it
local turnFrom
local turner = make("TextButton", { Name = "TurnAvatar", Position = UDim2.fromOffset(420, 40), Size = UDim2.fromOffset(400, 560), BackgroundTransparency = 1, Text = "", Selectable = false }, home)
turner.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then turnFrom = { input.Position.X, Stage.spin } end
end)

-- the panels slide in from both sides when the lobby opens
local arrivals = { ready, toLoadout, toSettings, { face = nextCard }, { face = profile }, { face = lobbyCard }, summary.Primary, summary.Secondary, summary.Equipment }
for _, item in arrivals do item.rest = item.face.Position end
local function arrive()
	for i, item in arrivals do
		local left = item.rest.X.Offset < 590
		item.face.Position = item.rest + UDim2.fromOffset(if left then -700 else 700, 0)
		task.delay(if Neon.still() then 0 else 0.05 * ((i - 1) % 4), function() Neon.tween(item.face, 0.6, { Position = item.rest }) end)
	end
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
	if turnFrom and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then Stage.spin = turnFrom[2] + (input.Position.X - turnFrom[1]) * 0.012 end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging, turnFrom = nil, nil end
end)
UserInputService.InputBegan:Connect(function(input)
	if not menu.Enabled then return end
	if input.KeyCode == Enum.KeyCode.ButtonB and current ~= "home" then open(nil) end
	local step = sliders[GuiService.SelectedObject]
	if step and input.KeyCode == Enum.KeyCode.DPadLeft then step(-0.05) elseif step and input.KeyCode == Enum.KeyCode.DPadRight then step(0.05) end
end)
firstButton.settings = button(settings, 0, 560, 240, 64, "BACK", 30, PINK, function() open(nil) end)
local settingsHint = text(settings, "", 18, CYAN, { Position = UDim2.fromOffset(260, 560), Size = UDim2.fromOffset(640, 64), TextWrapped = true })
button(settings, 940, 560, 240, 64, "INTRO", 28, CYAN, function() Intro.start() end)

---------------------------------------------------------------- loadout

local tabs = {}
for i, slot in { "Primary", "Secondary", "Equipment" } do
	tabs[slot] = button(loadout, (i - 1) * 397, 0, 386, 52, slot:upper(), 24, YELLOW, function() edit(slot) end)
end
firstButton.loadout = tabs.Primary

local kinds = {}
for i, kind in Categories do
	kinds[kind.Name] = button(loadout, (i - 1) * 198, 64, 190, 42, kind.Name:upper(), 18, PINK, function()
		category = kind.Name
		refresh()
	end)
end

-- the guns of one category share the same places in the list
local guns, gadgets, taken = {}, {}, {}
for index, weapon in Weapons do
	local place = taken[weapon.Category] or 0
	taken[weapon.Category] = place + 1
	guns[index] = button(loadout, 0, 122 + place * 104, 250, 88, weapon.Name:upper(), 22, CYAN, function() Match.Menu:FireServer("Loadout", editing, index) end)
end
for index, item in Gear do
	gadgets[index] = button(loadout, 0, 80 + (index - 1) * 76, 250, 64, item.Name:upper(), 20, CYAN, function() Match.Menu:FireServer("Equipment", index) end)
end

local nameLabel = Neon.text(loadout, "", 42, WHITE, { Position = UDim2.fromOffset(270, 118), Size = UDim2.fromOffset(630, 56) })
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
local side = card(loadout, 920, 122, 260, 420, PINK)
local statPanel = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, side)
local bars = {}
for i, stat in STATS do
	local y = 14 + (i - 1) * 57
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
	slots[slot] = button(loadout, 592 + (i - 1) * 198, 560, 192, 64, "", 16, YELLOW, function() edit(slot) end)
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
	for name, item in kinds do
		item.face.Visible = not gearTab
		item.set(name == category)
	end
	for index, item in guns do
		item.face.Visible = not gearTab and Weapons[index].Category == category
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
	ready.plate.color = if isReady then LIME else ORANGE
	ready.wash.BackgroundColor3 = ready.plate.color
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

-- where the gun or gadget goes on the loadout screen: centre x, centre y and width, in canvas pixels
local SHOWCASE = { loadout = { 585, 335, 470 } }

-- back from a round: the hall fades in while its lamps come on
local dark = make("Frame", { Name = "Dark", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0 }, menu)

local wasMenu, nextLobby = nil, 0
local introDone = false
player:SetAttribute("MenuScreen", "intro")

RunService:BindToRenderStep("MainMenu", Enum.RenderPriority.Camera.Value + 3, function(dt)
	local camera = workspace.CurrentCamera
	if not introDone and not Intro.playing then
		introDone = true
		if player:GetAttribute("InMatch") ~= true then
			Intro.start()
		elseif playerGui:FindFirstChild("LoadingCover") then
			playerGui.LoadingCover:Destroy()
		end
	end
	if Intro.playing then
		menu.Enabled, wasMenu = false, nil
		Plates.hide()
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		if Intro.step(camera, safe, dt) then return end
	end

	local showMenu = player:GetAttribute("InMatch") ~= true
	if showMenu ~= wasMenu then
		menu.Enabled = showMenu
		if showMenu then
			editing = "Primary"
			refresh()
			goTo("home")
			arrive()
			Stage.spin = 0
			if wasMenu == false then
				dark.BackgroundTransparency = 0
				Neon.tween(dark, 2.2, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
			end
			Sfx.music("Lobby", 2)
		else
			if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(menu) then GuiService.SelectedObject = nil end
			dragging, turnFrom = nil, nil
			Sfx.music(nil, 1.5)
			Stage.hide()
			Plates.hide()
			Logo.hide()
			camera.CameraType = Enum.CameraType.Custom
			camera.FieldOfView = 70
		end
		wasMenu = showMenu
	end
	if not showMenu then
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid and camera.CameraSubject ~= humanoid then camera.CameraSubject = humanoid end
		return
	end

	if os.clock() > nextLobby then
		nextLobby = os.clock() + 0.5
		showLobby()
	end
	if not turnFrom then Stage.spin *= math.exp(-0.6 * dt) end -- the avatar slowly turns back

	local seconds = Match:GetAttribute("TimeLeft") or 0
	local clock = if seconds > 0 then string.format("%d:%02d", seconds // 60, seconds % 60) else "-:--"
	local say = if Match:GetAttribute("Phase") == "Playing" then (if player:GetAttribute("Ready") then "ROUND FULL OR ENDING" else "DEPLOY TO JOIN") else string.upper(Match:GetAttribute("Message") or "")
	if message.Text ~= say then message.Text = say end
	nextMap.Text = string.upper(Match:GetAttribute("MapName") or "")
	nextMode.Text = string.upper(Match:GetAttribute("NextMode") or "")
	if timer.Text ~= clock then
		timer.Text = clock
		if seconds > 0 and Match:GetAttribute("Phase") == "Lobby" then Neon.pop(timer, 1.3) end
	end
	status.Text = if seconds > 0 then `{say}  {clock}` else say

	local still = Neon.still()
	local place = SHOWCASE[current]
	local showcase = place and { (place[1] - 590) * scale.Scale, (place[2] - 320) * scale.Scale, place[3] * scale.Scale, menu.AbsoluteSize.Y }
	Stage.update(camera, current, showcase, dt, still)
	Plates.update(menu, camera, scale.Scale, dt, still)
	if home.Visible then
		local center, pixel = Plates.project(logoSpot, menu, camera, 5.8)
		local now = if still then 0 else os.clock()
		-- a wave runs through the letters
		Logo.place(center, logoSpot.AbsoluteSize.X * pixel / Logo.WIDTH, 0, 0, function(i)
			local wave = math.max(0, math.sin(now * 1.6 - i * 0.35) - 0.7) * 3
			return CFrame.new(0, wave * 0.5, wave * 1.5) * CFrame.Angles(0, math.sin(now * 0.9 + i * 0.4) * 0.12, 0)
		end)
	else
		Logo.hide()
	end
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	UserInputService.MouseIconEnabled = Device.mode() ~= "Gamepad"
end)
