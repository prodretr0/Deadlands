-- Everything on screen during a round except the crosshair and touch buttons:
-- score banner, health, ammo, gadget, kill feed, damage direction, death screen and scoreboard.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local Match = ReplicatedStorage:WaitForChild("Match")
local Weapons = require(ReplicatedStorage:WaitForChild("WeaponConfig"))
local Gear = require(ReplicatedStorage:WaitForChild("EquipmentConfig"))
local Ladder = require(ReplicatedStorage:WaitForChild("GunLadder"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))
local Device = require(script.Parent:WaitForChild("Device"))
local Neon = require(script.Parent:WaitForChild("Neon"))
local player = Players.LocalPlayer

local make, box, text = Neon.make, Neon.box, Neon.text
local BG, CYAN, PINK, YELLOW, WHITE, RED = Neon.BG, Neon.CYAN, Neon.PINK, Neon.YELLOW, Neon.WHITE, Neon.RED
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local TEAM = Neon.TEAM

local function safe(name) return (string.gsub(string.gsub(string.gsub(name, "&", "&amp;"), "<", "&lt;"), ">", "&gt;")) end
local function tint(name, team) return `<font color="#{(TEAM[team] or WHITE):ToHex()}">{safe(name)}</font>` end
local function put(label, value) if label.Text ~= value then label.Text = value return true end return false end

local gui = make("ScreenGui", { Name = "BattleHud", ResetOnSpawn = false, DisplayOrder = 3, IgnoreGuiInset = true }, player:WaitForChild("PlayerGui"))

---------------------------------------------------------------- score banner

local banner = make("Frame", { Name = "Banner", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(440, 84) }, gui)
Neon.metal(banner, CYAN)
local bannerScale = make("UIScale", {}, banner)
local modeText = text(banner, "", 16, CYAN, { Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 18) })
local clockText = text(banner, "", 30, YELLOW, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 24), Size = UDim2.fromOffset(120, 34) })
local sides = {}
for i, align in { LEFT, RIGHT } do
	local x = if i == 1 then 14 else 280
	sides[i] = {
		name = text(banner, "", 15, WHITE, { Position = UDim2.fromOffset(x, 28), Size = UDim2.fromOffset(86, 26), TextXAlignment = if i == 1 then LEFT else RIGHT }),
		score = text(banner, "0", 30, WHITE, { Position = UDim2.fromOffset(if i == 1 then 104 else 280, 24), Size = UDim2.fromOffset(56, 34) }),
		track = box(banner, x, 64, 200, 8, BG),
	}
	if i == 2 then
		sides[i].name.Position = UDim2.fromOffset(340, 28)
		sides[i].track.Position = UDim2.fromOffset(226, 64)
	end
	local fill = box(sides[i].track, 0, 0, 0, 8, WHITE)
	-- the bars grow outward from the middle
	fill.AnchorPoint = Vector2.new(if i == 1 then 1 else 0, 0)
	fill.Position = UDim2.fromScale(if i == 1 then 1 else 0, 0)
	sides[i].fill = fill
end

---------------------------------------------------------------- health, ammo and gadget

local panel = make("Frame", { Name = "Status", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(340, 104) }, gui)
local _, panelColor = Neon.metal(panel, PINK)
local panelScale = make("UIScale", {}, panel)
local gunText = text(panel, "", 18, WHITE, { Position = UDim2.fromOffset(14, 8), Size = UDim2.fromOffset(180, 28), TextXAlignment = LEFT })
local ammoText = text(panel, "", 28, WHITE, { Position = UDim2.fromOffset(170, 6), Size = UDim2.fromOffset(156, 32), TextXAlignment = RIGHT })
local healthTrack = box(panel, 14, 42, 312, 20, BG)
local healthLag = box(healthTrack, 0, 0, 312, 20, Color3.fromRGB(255, 240, 200)) -- shows what was just lost
healthLag.Size = UDim2.fromScale(1, 1)
local healthFill = box(healthTrack, 0, 0, 312, 20, WHITE)
healthFill.Size = UDim2.fromScale(1, 1)
local healthFlow = Neon.flow(healthFill, Color3.fromRGB(0, 170, 220), CYAN)
local shieldFill = box(healthTrack, 0, 0, 0, 5, Gear[3].Color)
local healthText = text(healthTrack, "", 17, WHITE, { ZIndex = 3, TextStrokeTransparency = 0 })
local gearText = text(panel, "", 16, WHITE, { Position = UDim2.fromOffset(14, 70), Size = UDim2.fromOffset(312, 18), TextXAlignment = LEFT })
local gearWait = text(panel, "", 16, WHITE, { Position = UDim2.fromOffset(14, 70), Size = UDim2.fromOffset(312, 18), TextXAlignment = RIGHT })
local gearTrack = box(panel, 14, 91, 312, 5, BG)
local gearFill = box(gearTrack, 0, 0, 0, 5, WHITE)

---------------------------------------------------------------- kill feed and messages

local feed = make("Frame", { Name = "Feed", Position = UDim2.new(1, -12, 0, 64), Size = UDim2.fromOffset(420, 140), BackgroundTransparency = 1 }, gui)
local rows, order = {}, 0
local notice = text(gui, "", 28, YELLOW, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.64), Size = UDim2.fromOffset(600, 34), Visible = false })
local noticeUntil = 0

Match:WaitForChild("Feed").OnClientEvent:Connect(function(killer, victim, source, head, killerTeam, victimTeam, killerId, victimId)
	order += 1
	local touch = Device.touch()
	local mine = killerId == player.UserId or victimId == player.UserId
	local line = if killer then `{tint(killer, killerTeam)}  <font color="#28ebff">{safe(source)}{if head then " HEADSHOT" else ""}</font>  {tint(victim, victimTeam)}` else `{tint(victim, victimTeam)} is out`
	local row = make("Frame", { BackgroundColor3 = BG, BackgroundTransparency = 0.25, BorderSizePixel = 0, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 22), AnchorPoint = Vector2.new(if touch then 0 else 1, 0) }, nil)
	make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, row)
	if mine then make("UIStroke", { Color = YELLOW, Thickness = 1.5 }, row) end
	text(row, line, if touch then 13 else 16, WHITE, { RichText = true, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1) })
	row.Position = UDim2.new(if touch then 0 else 1, if touch then -200 else 200, 0, #rows * 26)
	row.Parent = feed
	table.insert(rows, { row = row, gone = os.clock() + 5 })
	if #rows > (if touch then 3 else 5) then table.remove(rows, 1).row:Destroy() end
	for i, item in rows do Neon.tween(item.row, 0.3, { Position = UDim2.new(if touch then 0 else 1, 0, 0, (i - 1) * 26) }) end
	if killerId == player.UserId and victimId ~= player.UserId then
		notice.Text = `{if head then "HEADSHOT" else "ELIMINATED"}  {victim}`
		noticeUntil = os.clock() + 1.6
		Neon.pop(notice, 1.6)
		Sfx.play("Kill")
	end
end)

local function gunGame() return Match:GetAttribute("Mode") == "Gun Game" end
local function rungOf(item) return item:GetAttribute("Rung") or 1 end
player:GetAttributeChangedSignal("Rung"):Connect(function()
	local rung = player:GetAttribute("Rung")
	if not rung or rung == 1 then return end
	local name = string.upper(Weapons[Ladder[rung]].Name)
	notice.Text = if rung >= (Match:GetAttribute("Goal") or #Ladder) then `LAST GUN  {name}` else `NEXT GUN  {name}`
	noticeUntil = os.clock() + 2.2
	Neon.pop(notice, 1.6)
end)

local hurt = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(110, 9), BackgroundColor3 = RED, BorderSizePixel = 0, Visible = false }, gui)
make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }, hurt)
-- red closing in from the edges when hurt
local edges = {}
for i, rotation in { 0, 180, 90, 270 } do
	local tall = i <= 2
	local edge = make("Frame", { AnchorPoint = Vector2.new(if i == 2 then 1 else 0, if i == 4 then 1 else 0), Position = UDim2.fromScale(if i == 2 then 1 else 0, if i == 4 then 1 else 0),
		Size = if tall then UDim2.fromScale(0.16, 1) else UDim2.fromScale(1, 0.2), BackgroundColor3 = RED, BorderSizePixel = 0, ZIndex = 0, BackgroundTransparency = 1 }, gui)
	make("UIGradient", { Rotation = rotation, Transparency = NumberSequence.new(0, 1) }, edge)
	edges[i] = edge
end
local seenHurt, hurtUntil = player:GetAttribute("HurtCount") or 0, 0

---------------------------------------------------------------- death screen

local death = make("Frame", { Name = "Death", Size = UDim2.fromScale(1, 1), BackgroundColor3 = BG, BackgroundTransparency = 0.35, BorderSizePixel = 0, Visible = false }, gui)
local deathTitle = text(death, "ELIMINATED", 54, WHITE, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromOffset(620, 60) })
make("UIStroke", { Color = PINK, Thickness = 3 }, deathTitle)
local deathBy = text(death, "", 24, WHITE, { Position = UDim2.new(0, 0, 0.4, 38), Size = UDim2.new(1, 0, 0, 30) })
local deathWait = text(death, "", 22, YELLOW, { Position = UDim2.new(0, 0, 0.4, 72), Size = UDim2.new(1, 0, 0, 28) })
local deathTrack = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.4, 108), Size = UDim2.fromOffset(260, 8), BackgroundColor3 = BG, BorderSizePixel = 0 }, death)
local deathFill = make("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0 }, deathTrack)
Neon.flow(deathFill, PINK, CYAN)

---------------------------------------------------------------- scoreboard: hold Tab or D-pad up; everyone sees it at the end

local board = make("Frame", { Name = "Board", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.54), Size = UDim2.fromOffset(620, 470), Visible = false, ZIndex = 5 }, gui)
local _, boardColor = Neon.metal(board, CYAN)
local boardScale = make("UIScale", {}, board)
local boardTitle = text(board, "", 32, YELLOW, { Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, 0, 0, 38), ZIndex = 6 })
local COLUMNS = { { "PLAYER", 28, 290, LEFT }, { "KILLS", 330, 80 }, { "DEATHS", 415, 90 }, { "ASSISTS", 505, 95 } }
local function boardRow(y, color)
	local row = { back = box(board, 14, y, 592, 26, Color3.new(1, 1, 1), 1) }
	row.back.ZIndex = 5
	for i, column in COLUMNS do
		row[i] = text(board, "", 18, color, { Position = UDim2.fromOffset(column[2], y), Size = UDim2.fromOffset(column[3], 26), TextXAlignment = column[4] or Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6 })
	end
	return row
end
local header = boardRow(54, CYAN)
for i, column in COLUMNS do header[i].Text = column[1] end
local boardRows = {}
for i = 1, 16 do boardRows[i] = boardRow(84 + (i - 1) * 28, WHITE) end
local footer = text(board, "", 18, YELLOW, { Position = UDim2.new(0, 0, 1, -40), Size = UDim2.new(1, 0, 0, 28), ZIndex = 6 })

local holding = false
local keys = make("InputContext", { Name = "HudKeys" }, player)
local show = make("InputAction", { Name = "Scoreboard" }, keys)
make("InputBinding", { KeyCode = Enum.KeyCode.Tab }, show)
make("InputBinding", { KeyCode = Enum.KeyCode.DPadUp }, show)
show.StateChanged:Connect(function(on) holding = on == true end)
-- touch: tap the score banner to open the scoreboard, tap the board to close it
for item, opens in { [banner] = true, [board] = false } do
	local tap = make("TextButton", { Name = "Tap", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Selectable = false }, item)
	tap.Activated:Connect(function()
		if Device.touch() then holding = opens end
	end)
end
player:GetAttributeChangedSignal("InMatch"):Connect(function() holding = false end)

local function everyone()
	local list = {}
	for _, other in Players:GetPlayers() do
		if other:GetAttribute("InMatch") then table.insert(list, { name = other.DisplayName, item = other }) end
	end
	local bots = workspace:FindFirstChild("Bots")
	for _, bot in if bots then bots:GetChildren() else {} do table.insert(list, { name = bot:GetAttribute("DisplayName") or bot.Name, item = bot }) end
	local ladder = gunGame()
	table.sort(list, function(a, b)
		if ladder and rungOf(a.item) ~= rungOf(b.item) then return rungOf(a.item) > rungOf(b.item) end
		local x, y = a.item:GetAttribute("Kills") or 0, b.item:GetAttribute("Kills") or 0
		if x == y then return a.name < b.name end
		return x > y
	end)
	return list
end

local STATS, LADDER_STATS = { "", "Kills", "Deaths", "Assists" }, { "", "Rung", "Kills", "Deaths" }
local function fillBoard(list)
	local stats = if gunGame() then LADDER_STATS else STATS
	for c = 2, 4 do put(header[c], if stats[c] == "Rung" then "GUN" else string.upper(stats[c])) end
	for i, row in boardRows do
		local entry = list[i]
		local team = entry and entry.item:GetAttribute("Team")
		local mine = entry and entry.item == player
		row.back.BackgroundColor3 = if mine then YELLOW else TEAM[team] or CYAN
		row.back.BackgroundTransparency = if not entry then 1 elseif mine then 0.7 else 0.82
		for c, cell in ipairs(row) do
			put(cell, if not entry then "" elseif c == 1 then entry.name else tostring(entry.item:GetAttribute(stats[c]) or 0))
			cell.TextColor3 = if mine then YELLOW else TEAM[team] or WHITE
		end
	end
end

---------------------------------------------------------------- layout

local function layout()
	local screen = gui.AbsoluteSize
	local touch, small = Device.touch(), Device.small(screen)
	bannerScale.Scale = if small then 0.62 else 1
	banner.Position = UDim2.new(0.5, 0, 0, if small then 10 else 14)
	panelScale.Scale = if small then 0.7 elseif touch then 0.95 else 1
	panel.Position = UDim2.new(0.5, Device.shift(screen), 1, if small then -8 else -14)
	-- the buttons are on the right of a touch screen, so the kill feed goes on the left
	feed.AnchorPoint = Vector2.new(if touch then 0 else 1, 0)
	feed.Position = if touch then UDim2.new(0, 12, 0, if small then 78 else 120) else UDim2.new(1, -12, 0, 64)
	boardScale.Scale = math.min(1, screen.Y / math.max(560, board.Size.Y.Offset + 90), screen.X / 680)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
Device.watch(layout)

---------------------------------------------------------------- every frame

local GEAR_KEY = { Keyboard = "[E] ", Gamepad = "[L1] ", Touch = "" }
local wasPlaying, lastPhase, lastCount, nextList = nil, nil, 0, 0
local list, lag, wasAlive, wasBoard = {}, 1, true, false

RunService:BindToRenderStep("BattleHud", Enum.RenderPriority.Camera.Value + 4, function(dt)
	local now = os.clock()
	local inMatch = player:GetAttribute("InMatch") == true
	if inMatch ~= wasPlaying then
		wasPlaying = inMatch
		gui.Enabled = inMatch
		-- this HUD and the lobby replace Roblox's health bar and player list
		pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
		end)
	end

	local phase, left = Match:GetAttribute("Phase"), Match:GetAttribute("TimeLeft") or 0
	if left ~= lastCount and left > 0 and ((phase == "Lobby" and player:GetAttribute("Ready") and left <= 3) or (phase == "Playing" and inMatch and left <= 5)) then
		Sfx.play("Countdown")
		if inMatch then Neon.pop(clockText, 1.4) end
	end
	lastCount = left
	if phase ~= lastPhase then
		if phase == "Results" and inMatch then Sfx.play(if player:GetAttribute("Result") == "Won" then "Win" else "Lose") end
		lastPhase = phase
	end
	for i = #rows, 1, -1 do
		if now > rows[i].gone then table.remove(rows, i).row:Destroy() end
	end
	local hurtCount = player:GetAttribute("HurtCount") or 0
	if hurtCount > seenHurt and inMatch then
		hurtUntil = now + 0.9
		Sfx.play("Hurt")
	end
	seenHurt = hurtCount
	if not inMatch then return end
	if now >= nextList then
		nextList = now + 0.25
		list = everyone()
	end

	-- banner
	local team = player:GetAttribute("Team")
	local goal = math.max(Match:GetAttribute("Goal") or 1, 1)
	local ladder = gunGame()
	put(modeText, string.upper(`{Match:GetAttribute("Mode") or ""}  -  {if ladder then "gun" else "first to"} {if ladder then `{rungOf(player)} of ` else ""}{goal}`))
	put(clockText, string.format("%d:%02d", left // 60, left % 60))
	clockText.TextColor3 = if phase == "Playing" and left <= 10 then RED else YELLOW
	local a, b
	if team then
		a, b = Match:GetAttribute("RedScore") or 0, Match:GetAttribute("BlueScore") or 0
		put(sides[1].name, "RED")
		put(sides[2].name, "BLUE")
	else
		local function points(item) return if ladder then rungOf(item) else item:GetAttribute("Kills") or 0 end
		a, b = points(player), 0
		for _, entry in list do
			if entry.item ~= player then b = points(entry.item) break end -- the list is sorted
		end
		put(sides[1].name, "YOU")
		put(sides[2].name, "BEST")
	end
	for i, score in { a, b } do
		local item, color = sides[i], if team then (if i == 1 then RED else Neon.BLUE) else (if i == 1 then CYAN else PINK)
		if put(item.score, tostring(score)) then
			Neon.pop(item.score, 1.6)
			Neon.tween(item.fill, 0.4, { Size = UDim2.fromScale(math.clamp(score / goal, 0, 1), 1) })
		end
		item.name.TextColor3, item.score.TextColor3, item.fill.BackgroundColor3 = color, WHITE, color
	end

	-- status panel
	local camera = workspace.CurrentCamera
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local alive = humanoid ~= nil and root ~= nil and humanoid.Health > 0
	panel.Visible = alive and phase == "Playing"
	if alive then
		local share = math.clamp(humanoid.Health / math.max(humanoid.MaxHealth, 1), 0, 1)
		lag = math.max(share, lag - dt * 0.5)
		healthFill.Size, healthLag.Size = UDim2.fromScale(share, 1), UDim2.fromScale(lag, 1)
		local shield = if humanoid:GetAttribute("Shielded") then humanoid:GetAttribute("ShieldHP") or 0 else 0
		shieldFill.Size = UDim2.new(math.clamp(shield / Gear[3].Health, 0, 1), 0, 0, 5)
		put(healthText, if shield > 0 then `{math.ceil(humanoid.Health)} + {math.ceil(shield)}` else tostring(math.ceil(humanoid.Health)))
		local low = share < 0.35
		if low ~= panel:GetAttribute("Low") then
			panel:SetAttribute("Low", low)
			panelColor(if low then RED else PINK)
			local from, to = if low then Color3.fromRGB(150, 20, 40) else Color3.fromRGB(0, 170, 220), if low then RED else CYAN
			healthFlow.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, from), ColorSequenceKeypoint.new(0.5, to), ColorSequenceKeypoint.new(1, from) })
		end

		local index = root:GetAttribute("Weapon") or player:GetAttribute("Primary") or 1
		local weapon = Weapons[index]
		local ammo = root:GetAttribute("Ammo" .. index) or weapon.MagazineSize
		local ends = root:GetAttribute("ReloadEndsAt") or 0
		local holstered = root:GetAttribute("Holstered")
		put(gunText, if holstered then "HOLSTERED" else string.upper(weapon.Name))
		put(ammoText, if holstered then "" elseif ends > 0 then "RELOAD" else `{ammo} / {weapon.MagazineSize}`)
		ammoText.TextColor3 = if ends > 0 then YELLOW elseif ammo <= weapon.MagazineSize * 0.25 then RED else WHITE

		local gear = Gear[player:GetAttribute("Equipment") or 1]
		local wait = humanoid:GetAttribute("EquipCooldown") or 0
		local remaining = math.max((humanoid:GetAttribute("EquipReadyAt") or 0) - time(), 0)
		put(gearText, `{GEAR_KEY[Device.mode()]}{string.upper(gear.Name)}`)
		if put(gearWait, if wait > 0 then `{wait}s` else "READY") and wait == 0 then Neon.pop(gearWait, 1.3) end
		gearText.TextColor3 = if wait > 0 then Color3.fromRGB(170, 168, 195) else gear.Color
		gearWait.TextColor3 = gearText.TextColor3
		gearFill.Size = UDim2.fromScale(if wait > 0 then 1 - math.clamp(remaining / gear.Cooldown, 0, 1) else 1, 1)
		gearFill.BackgroundColor3 = gear.Color
	else
		lag = 1
	end

	notice.Visible = now < noticeUntil
	local from = player:GetAttribute("HurtFrom")
	local pain = if alive then math.clamp((hurtUntil - now) / 0.9, 0, 1) else 0
	for _, edge in edges do edge.BackgroundTransparency = 1 - pain * 0.45 end
	hurt.Visible = pain > 0 and typeof(from) == "Vector3"
	if hurt.Visible then
		local flat = camera.CFrame:PointToObjectSpace(from)
		local angle = math.atan2(flat.X, -flat.Z)
		hurt.Position = UDim2.new(0.5, math.sin(angle) * 130, 0.5, -math.cos(angle) * 130)
		hurt.Rotation = math.deg(angle)
		hurt.BackgroundTransparency = 1 - pain
	end

	local respawn = player:GetAttribute("RespawnAt") or 0
	local back = respawn - workspace:GetServerTimeNow()
	death.Visible = not alive and phase == "Playing" and respawn > 0
	if death.Visible then
		if wasAlive then Neon.pop(deathTitle, 1.8) end
		local killer = player:GetAttribute("KilledBy") or ""
		put(deathBy, if killer ~= "" then `BY {killer}` else "")
		put(deathWait, if back > 0 then `BACK IN {math.ceil(back)}` else "GET READY")
		deathFill.Size = UDim2.fromScale(1 - math.clamp(back / 2, 0, 1), 1)
	end
	wasAlive = not death.Visible

	board.Visible = phase == "Results" or holding
	if board.Visible then
		if not wasBoard then
			nextList = 0
			local result = player:GetAttribute("Result")
			boardColor(if phase ~= "Results" then CYAN elseif result == "Won" then Neon.LIME else PINK)
			board.Position = UDim2.fromScale(0.5, 0.62)
			Neon.tween(board, 0.35, { Position = UDim2.fromScale(0.5, 0.54) })
		end
		put(boardTitle, string.upper(if phase == "Results" then Match:GetAttribute("Message") or "" else Match:GetAttribute("Mode") or ""))
		put(footer, `LEVEL {player:GetAttribute("Level") or 1}   -   {player:GetAttribute("TotalXP") or 0} XP`)
		fillBoard(list)
		local height = 134 + math.clamp(#list, 1, 16) * 28
		if board.Size.Y.Offset ~= height then
			board.Size = UDim2.fromOffset(620, height)
			layout()
		end
	end
	banner.Visible, feed.Visible = not board.Visible, not board.Visible
	wasBoard = board.Visible
end)
