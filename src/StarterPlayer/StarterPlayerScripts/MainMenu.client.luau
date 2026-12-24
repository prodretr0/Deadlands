-- Neon arcade main menu: loadout screen, ready up, and the in-round scoreboard.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Match = ReplicatedStorage:WaitForChild("Match")
local Weapons = require(ReplicatedStorage:WaitForChild("WeaponConfig"))
local buildWeapon = require(ReplicatedStorage:WaitForChild("WeaponModels"))
local Gear = require(ReplicatedStorage:WaitForChild("EquipmentConfig"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local BG, PANEL = Color3.fromRGB(12, 10, 30), Color3.fromRGB(24, 20, 54)
local CYAN, PINK = Color3.fromRGB(40, 235, 255), Color3.fromRGB(255, 45, 170)
local YELLOW, LIME = Color3.fromRGB(255, 225, 60), Color3.fromRGB(120, 255, 120)
local WHITE = Color3.fromRGB(240, 244, 255)

local function make(class, props, parent)
	local item = Instance.new(class)
	for key, value in props do item[key] = value end
	item.Parent = parent
	return item
end

local function box(parent, x, y, w, h, color, transparency)
	return make("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color, BackgroundTransparency = transparency or 0, BorderSizePixel = 0 }, parent)
end

local function neon(item, color, thickness)
	return make("UIStroke", { Color = color, Thickness = thickness or 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, item)
end

local function text(parent, value, size, color, props)
	local label = make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.Arcade, Text = value, TextSize = size, TextColor3 = color or WHITE }, parent)
	for key, v in props or {} do label[key] = v end
	return label
end

local function button(parent, x, y, w, h, value, textSize, color, onClick)
	local face = box(parent, x, y, w, h, PANEL)
	local stroke = neon(face, color)
	local label = text(face, value, textSize)
	local hit = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, face)
	hit.Activated:Connect(onClick)
	hit.MouseEnter:Connect(function() stroke.Thickness = 4 end)
	hit.MouseLeave:Connect(function() stroke.Thickness = 2 end)
	return { face = face, label = label, stroke = stroke, color = color }
end

local function highlight(item, on)
	item.face.BackgroundColor3 = if on then item.color else PANEL
	item.label.TextColor3 = if on then BG else WHITE
end

local function line(parent, a, b, color, thickness, transparency)
	local mid, delta = (a + b) / 2, b - a
	local bar = box(parent, mid.X, mid.Y, delta.Magnitude, thickness, color, transparency)
	bar.AnchorPoint = Vector2.new(0.5, 0.5)
	bar.Rotation = math.deg(math.atan2(delta.Y, delta.X))
	return bar
end

local menu = make("ScreenGui", { Name = "MainMenu", ResetOnSpawn = false, DisplayOrder = 5, IgnoreGuiInset = true }, playerGui)
local backdrop = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = BG, BorderSizePixel = 0, Active = true }, menu)
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 160, 255)) }, backdrop)
-- synthwave floor grid
local floor = make("Frame", { Position = UDim2.fromScale(0, 0.68), Size = UDim2.fromScale(1, 0.32), BackgroundTransparency = 1, ClipsDescendants = true }, backdrop)
local gridLines = {}
for i = 1, 8 do
	gridLines[i] = make("Frame", { Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = PINK, BackgroundTransparency = 0.7, BorderSizePixel = 0 }, floor)
end

local canvas = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(1180, 640), BackgroundTransparency = 1 }, menu)
local scale = make("UIScale", {}, canvas)

local editing = "Primary"
local refresh

-- two screens side by side; opening the loadout slides across
local AWAY = 2600
local function screen(x)
	return make("Frame", { Position = UDim2.fromOffset(x, 0), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, canvas)
end
local home, loadout, settings = screen(0), screen(AWAY), screen(AWAY)

local function showSettings(on)
	local info = TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	TweenService:Create(home, info, { Position = UDim2.fromOffset(if on then -AWAY else 0, 0) }):Play()
	TweenService:Create(settings, info, { Position = UDim2.fromOffset(if on then 0 else AWAY, 0) }):Play()
end

local function open(slot)
	if slot then editing = slot refresh() end
	local info = TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	TweenService:Create(home, info, { Position = UDim2.fromOffset(if slot then -AWAY else 0, 0) }):Play()
	TweenService:Create(loadout, info, { Position = UDim2.fromOffset(if slot then 0 else AWAY, 0) }):Play()
	TweenService:Create(settings, info, { Position = UDim2.fromOffset(AWAY, 0) }):Play()
end

-- home: player card
local card = box(home, 0, 0, 390, 110, PANEL, 0.2)
neon(card, CYAN)
local portrait = make("ImageLabel", { Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(86, 86), BackgroundColor3 = BG, BorderSizePixel = 0 }, card)
neon(portrait, PINK)
task.spawn(function()
	local ok, image = pcall(Players.GetUserThumbnailAsync, Players, player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
	if ok then portrait.Image = image end
end)
text(card, player.DisplayName, 26, WHITE, { Position = UDim2.fromOffset(116, 26), Size = UDim2.fromOffset(260, 30), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
local readiness = text(card, "", 18, YELLOW, { Position = UDim2.fromOffset(116, 62), Size = UDim2.fromOffset(260, 24), TextXAlignment = Enum.TextXAlignment.Left })

-- home: next round card
local nextCard = box(home, 790, 0, 390, 170, PANEL, 0.2)
neon(nextCard, PINK)
text(nextCard, "NEXT ROUND", 18, CYAN, { Position = UDim2.fromOffset(0, 12), Size = UDim2.fromOffset(390, 22) })
text(nextCard, "FFA  /  TDM", 30, WHITE, { Position = UDim2.fromOffset(0, 40), Size = UDim2.fromOffset(390, 36) })
local message = text(nextCard, "", 18, WHITE, { Position = UDim2.fromOffset(0, 86), Size = UDim2.fromOffset(390, 24) })
local timer = text(nextCard, "", 36, YELLOW, { Position = UDim2.fromOffset(0, 118), Size = UDim2.fromOffset(390, 40) })

local title = text(home, "BLOCK\nBLASTERS", 76, CYAN, { Position = UDim2.fromOffset(0, 180), Size = UDim2.fromOffset(1180, 180) })
make("UIStroke", { Color = PINK, Thickness = 4 }, title)

-- home: main buttons
local ready = button(home, 0, 380, 300, 90, "DEPLOY", 38, LIME, function()
	Match.Menu:FireServer("Ready", not player:GetAttribute("Ready"))
end)
button(home, 0, 484, 300, 70, "LOADOUT", 30, CYAN, function() open("Primary") end)
button(home, 0, 564, 300, 70, "SETTINGS", 30, PINK, function() showSettings(true) end)

-- home: what you are taking in
local summary = {}
for i, slot in { "Primary", "Secondary", "Equipment" } do
	local y = 432 + (i - 1) * 66
	text(home, slot:upper(), 20, WHITE, { Position = UDim2.fromOffset(620, y), Size = UDim2.fromOffset(245, 56), TextXAlignment = Enum.TextXAlignment.Right })
	summary[slot] = button(home, 880, y, 300, 56, "", 22, YELLOW, function() open(slot) end)
end

-- settings screen
text(settings, "SETTINGS", 48, CYAN, { Size = UDim2.fromOffset(1180, 60) })
box(settings, 0, 76, 1180, 3, CYAN)
local dragging
local function slider(y, label, attribute, low, high)
	text(settings, label, 24, WHITE, { Position = UDim2.fromOffset(190, y), Size = UDim2.fromOffset(500, 30), TextXAlignment = Enum.TextXAlignment.Left })
	local readout = text(settings, "", 24, YELLOW, { Position = UDim2.fromOffset(690, y), Size = UDim2.fromOffset(300, 30), TextXAlignment = Enum.TextXAlignment.Right })
	local track = box(settings, 190, y + 48, 800, 16, PANEL)
	neon(track, PINK)
	local fill = box(track, 0, 0, 0, 16, CYAN)
	local knob = box(track, 0, 8, 22, 36, WHITE)
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	local hit = make("TextButton", { Position = UDim2.fromOffset(-12, -16), Size = UDim2.new(1, 24, 1, 32), BackgroundTransparency = 1, Text = "" }, track)
	local function show()
		local value = player:GetAttribute(attribute) or 1
		local alpha = (value - low) / (high - low)
		fill.Size = UDim2.new(alpha, 0, 1, 0)
		knob.Position = UDim2.new(alpha, 0, 0.5, 0)
		readout.Text = `{math.round(value * 100)}%`
	end
	local function set(x)
		local alpha = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		player:SetAttribute(attribute, math.round((low + (high - low) * alpha) * 20) / 20)
	end
	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = set
			set(input.Position.X)
		end
	end)
	player:GetAttributeChangedSignal(attribute):Connect(show)
	show()
end
slider(130, "BASE SENSITIVITY", "Sensitivity", 0.2, 3)
slider(240, "ZOOM SENSITIVITY", "ZoomSensitivity", 0.2, 2)
slider(350, "FIELD OF VIEW", "FovScale", 0.7, 1.3)
UserInputService.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		dragging(input.Position.X)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = nil end
end)
text(settings, "PRESS L IN A ROUND TO FREE YOUR MOUSE", 20, CYAN, { Position = UDim2.fromOffset(0, 470), Size = UDim2.fromOffset(1180, 30) })
button(settings, 0, 560, 240, 64, "BACK", 30, PINK, function() showSettings(false) end)

-- loadout: tabs
local tabs = {}
for i, slot in { "Primary", "Secondary", "Equipment" } do
	tabs[slot] = button(loadout, (i - 1) * 397, 0, 386, 48, slot:upper(), 24, YELLOW, function()
		editing = slot
		refresh()
	end)
end
box(loadout, 0, 60, 1180, 3, CYAN)

-- loadout: weapon list
local list = {}
for index, weapon in Weapons do
	list[index] = button(loadout, 0, 86 + (index - 1) * 58, 240, 48, weapon.Name:upper(), 20, CYAN, function()
		Match.Menu:FireServer("Loadout", editing, index)
	end)
end

local gearList = {}
for index, gear in Gear do
	gearList[index] = button(loadout, 0, 86 + (index - 1) * 58, 240, 48, gear.Name:upper(), 18, CYAN, function()
		Match.Menu:FireServer("Equipment", index)
	end)
end

-- hexagon stage behind the gun
local stage = box(loadout, 260, 80, 640, 440, BG, 1)
local center = Vector2.new(320, 225)
for ring, radius in { 215, 180 } do
	local points = {}
	for i = 0, 5 do
		local angle = math.rad(60 * i)
		points[i] = center + Vector2.new(math.cos(angle) * radius * 1.3, math.sin(angle) * radius)
	end
	for i = 0, 5 do
		line(stage, points[i], points[(i + 1) % 6], if ring == 1 then PINK else CYAN, if ring == 1 then 3 else 1, if ring == 1 then 0.25 else 0.7)
	end
end
local nameLabel = text(stage, "", 40, WHITE, { Size = UDim2.fromOffset(640, 60), ZIndex = 3 })
make("UIStroke", { Color = CYAN, Thickness = 1.5 }, nameLabel)
local view = make("ViewportFrame", { Position = UDim2.fromOffset(20, 60), Size = UDim2.fromOffset(600, 370), BackgroundTransparency = 1, Ambient = Color3.fromRGB(170, 165, 200), LightColor = Color3.fromRGB(255, 255, 255), LightDirection = Vector3.new(-1, -1, -0.5) }, stage)
local camera = make("Camera", { FieldOfView = 30 }, view)
view.CurrentCamera = camera

-- stats
local STATS = {
	{ "DAMAGE", function(w) return w.Damage * w.Pellets end },
	{ "FIRE RATE", function(w) return 1 / w.FireInterval end },
	{ "MAGAZINE", function(w) return w.MagazineSize end },
	{ "RELOAD SPEED", function(w) return 1 / w.ReloadTime end },
	{ "RANGE", function(w) return w.Range end },
	{ "ACCURACY", function(w) return 1 / (w.Spread + 0.5) end },
	{ "ZOOM", function(w) return 70 - (w.Zoom or 52) end },
}
local statPanel = box(loadout, 920, 100, 260, 416, PANEL, 0.25)
neon(statPanel, PINK)
local bars = {}
for i, stat in STATS do
	local y = 14 + (i - 1) * 56
	text(statPanel, stat[1], 18, WHITE, { Position = UDim2.fromOffset(16, y), Size = UDim2.fromOffset(228, 20), TextXAlignment = Enum.TextXAlignment.Right })
	local track = box(statPanel, 16, y + 26, 228, 12, BG)
	local fill = box(track, 0, 0, 0, 12, CYAN)
	fill.AnchorPoint, fill.Position = Vector2.new(1, 0), UDim2.fromScale(1, 0)
	make("UIGradient", { Color = ColorSequence.new(PINK, CYAN) }, fill)
	fill.BackgroundColor3 = WHITE
	local best = 0
	for _, weapon in Weapons do best = math.max(best, stat[2](weapon)) end
	bars[i] = { fill = fill, value = stat[2], best = best }
end

local infoPanel = box(loadout, 920, 100, 260, 416, PANEL, 0.25)
neon(infoPanel, PINK)
local function info(y, height, size, color)
	return text(infoPanel, "", size, color, { Position = UDim2.fromOffset(16, y), Size = UDim2.fromOffset(228, height), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top })
end
local infoText = info(20, 200, 20, WHITE)
local infoCooldown = info(240, 30, 22, YELLOW)
info(300, 90, 18, CYAN).Text = "PRESS E IN A ROUND TO USE IT"

button(loadout, 0, 560, 240, 64, "BACK", 30, PINK, function() open(nil) end)
local status = text(loadout, "", 22, YELLOW, { Position = UDim2.fromOffset(260, 560), Size = UDim2.fromOffset(340, 64) })

-- loadout: the two slots
local slots = {}
for i, slot in { "Primary", "Secondary", "Equipment" } do
	slots[slot] = button(loadout, 620 + (i - 1) * 189, 560, 182, 64, "", 14, YELLOW, function()
		editing = slot
		refresh()
	end)
end

local gun, shown, focus, distance
local function preview(index)
	if shown == index then return end
	shown = index
	if gun then gun:Destroy() end
	local hand = make("Part", { Size = Vector3.new(1, 2, 1), CFrame = CFrame.new(), Anchored = true }, nil)
	gun = buildWeapon(index, hand)
	gun.Parent = view
	local box3, size = gun:GetBoundingBox()
	focus, distance = box3.Position, size.Magnitude * 1.55
end

-- gadget icons built from blocks; on screen, up is -Z and across is Y
local function gadgetModel(index)
	local model = Instance.new("Model")
	local color, black, pale = Gear[index].Color, Color3.fromRGB(20, 28, 38), Color3.fromRGB(168, 164, 150)
	local function add(size, position, tint, glow, roll)
		make("Part", { Size = size, CFrame = CFrame.new(position) * CFrame.Angles(math.rad(roll or 0), 0, 0), Color = tint, Anchored = true,
			Material = if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic }, model)
	end
	local name = Gear[index].Name
	if name == "Grenade" then
		add(Vector3.new(1, 1.3, 1.3), Vector3.zero, black)
		add(Vector3.new(1.1, 1.4, 0.3), Vector3.zero, color, true)
		add(Vector3.new(0.6, 0.6, 0.35), Vector3.new(0, 0, -0.8), pale)
		add(Vector3.new(0.2, 0.9, 0.2), Vector3.new(0, 0.35, -1), pale, false, 20)
	elseif name == "Damage Boost" then
		add(Vector3.new(0.7, 0.9, 1.8), Vector3.zero, black)
		add(Vector3.new(0.8, 0.45, 1.3), Vector3.zero, color, true)
		add(Vector3.new(0.6, 0.6, 0.35), Vector3.new(0, 0, -1.05), pale)
		add(Vector3.new(0.6, 0.6, 0.35), Vector3.new(0, 0, 1.05), pale)
	elseif name == "Shield" then
		for _, roll in { 0, 60, 120 } do
			add(Vector3.new(0.3, 2.3, 1.3), Vector3.zero, black, false, roll)
		end
		add(Vector3.new(0.5, 1, 1), Vector3.zero, color, true)
	elseif name == "Light Dash" then
		for i = -1, 1 do
			add(Vector3.new(0.4, 0.3, 1.1), Vector3.new(0, i * 0.75, -0.33), color, true, 40)
			add(Vector3.new(0.4, 0.3, 1.1), Vector3.new(0, i * 0.75, 0.33), color, true, -40)
		end
	else
		add(Vector3.new(0.8, 1.2, 2), Vector3.zero, black)
		add(Vector3.new(0.9, 0.35, 1.5), Vector3.zero, color, true)
		for i = -2, 2 do
			add(Vector3.new(0.95, 1.4, 0.12), Vector3.new(0, 0, i * 0.42), pale)
		end
	end
	return model
end

local function previewGear(index)
	local key = "gear" .. index
	if shown == key then return end
	shown = key
	if gun then gun:Destroy() end
	gun = gadgetModel(index)
	gun.Parent = view
	local box3, size = gun:GetBoundingBox()
	focus, distance = box3.Position, size.Magnitude * 2
end

function refresh()
	local chosen = player:GetAttribute(editing) or 1
	local gearTab = editing == "Equipment"
	if gearTab then previewGear(chosen) else preview(chosen) end
	nameLabel.Text = if gearTab then Gear[chosen].Name:upper() else Weapons[chosen].Name:upper()
	statPanel.Visible, infoPanel.Visible = not gearTab, gearTab
	for index, item in list do
		item.face.Visible = not gearTab
		highlight(item, index == chosen)
	end
	for index, item in gearList do
		item.face.Visible = gearTab
		highlight(item, index == chosen)
	end
	if gearTab then
		infoText.Text = Gear[chosen].Description
		infoCooldown.Text = `COOLDOWN {Gear[chosen].Cooldown}s`
	end
	for slot, item in tabs do highlight(item, slot == editing) end
	for i, slot in { "Primary", "Secondary", "Equipment" } do
		local name = if slot == "Equipment" then Gear[player:GetAttribute(slot) or 1].Name:upper() else Weapons[player:GetAttribute(slot) or i].Name:upper()
		slots[slot].label.Text = if slot == "Equipment" then `E  {name}` else `{i}  {name}`
		summary[slot].label.Text = name
		highlight(slots[slot], slot == editing)
	end
	for _, bar in bars do
		if gearTab then break end
		bar.fill.Size = UDim2.new(bar.value(Weapons[chosen]) / bar.best, 0, 1, 0)
	end
	local isReady = player:GetAttribute("Ready")
	ready.label.Text = if isReady then "READY!" else "DEPLOY"
	readiness.Text = if isReady then "WAITING TO DEPLOY" else "NOT READY"
	highlight(ready, isReady == true)
end
for _, name in { "Primary", "Secondary", "Equipment", "Ready" } do
	player:GetAttributeChangedSignal(name):Connect(refresh)
end
refresh()

-- in-round banner
local hud = make("ScreenGui", { Name = "MatchHud", ResetOnSpawn = false, DisplayOrder = 4 }, playerGui)
local banner = box(hud, 0, 0, 360, 64, BG, 0.15)
banner.AnchorPoint, banner.Position = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 8)
neon(banner, CYAN)
local modeText = text(banner, "", 20, WHITE, { Size = UDim2.fromScale(1, 0.5) })
local scoreText = text(banner, "", 22, YELLOW, { Position = UDim2.fromScale(0, 0.48), Size = UDim2.fromScale(1, 0.5), RichText = true })

local wasMenu = false
RunService:BindToRenderStep("MainMenu", Enum.RenderPriority.Camera.Value + 3, function()
	local phase = Match:GetAttribute("Phase")
	local inMatch = player:GetAttribute("InMatch") == true
	local showMenu = not inMatch
	local worldCamera = workspace.CurrentCamera
	menu.Enabled = showMenu
	local rifleHud = playerGui:FindFirstChild("RifleHud")
	if rifleHud then rifleHud.Enabled = not showMenu end
	scale.Scale = math.min(worldCamera.ViewportSize.X / 1220, worldCamera.ViewportSize.Y / 720)

	local seconds = Match:GetAttribute("TimeLeft")
	local clock = string.format("%d:%02d", seconds // 60, seconds % 60)
	message.Text = if phase == "Playing" then "ROUND IN PROGRESS" else string.upper(Match:GetAttribute("Message"))
	timer.Text = if seconds > 0 then clock else ""
	status.Text = `{message.Text}  {timer.Text}`

	banner.Visible = inMatch
	if inMatch then
		modeText.Text = if phase == "Results" then Match:GetAttribute("Message") else `{Match:GetAttribute("Mode")}   {clock}`
		if player:GetAttribute("Team") then
			scoreText.Text = `<font color="#ff505a">RED {Match:GetAttribute("RedScore")}</font>   -   <font color="#4696ff">{Match:GetAttribute("BlueScore")} BLUE</font>`
		else
			local top = 0
			for _, other in Players:GetPlayers() do top = math.max(top, other:GetAttribute("Kills") or 0) end
			local bots = workspace:FindFirstChild("Bots")
			if bots then
				for _, bot in bots:GetChildren() do top = math.max(top, bot:GetAttribute("Kills") or 0) end
			end
			scoreText.Text = `You {player:GetAttribute("Kills") or 0}   -   Leader {top}`
		end
	end

	if showMenu and wasMenu == false then open(nil) end
	if showMenu then
		-- slowly turn the gun, swinging around its side profile
		local swing = math.sin(os.clock() * 0.6) * 0.75
		local direction = Vector3.new(math.cos(swing), 0.18, math.sin(swing)).Unit
		-- the preview gun is built pointing down, so its "up" is -Z
		camera.CFrame = CFrame.lookAt(focus + Vector3.new(direction.X, direction.Z, -direction.Y) * distance, focus, Vector3.new(0, 0, -1))
		for i, gridLine in gridLines do
			local depth = ((i + os.clock() * 0.5) % 8) / 8
			gridLine.Position = UDim2.fromScale(0, depth * depth)
		end
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	elseif wasMenu then
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		worldCamera.CameraType = Enum.CameraType.Custom
		if humanoid then worldCamera.CameraSubject = humanoid end
	end
	wasMenu = showMenu
end)
