-- The opening that plays when a player joins: studio card, the logo building itself from blocks, haze, then three
-- slow shots of the lobby with the player's own avatar, ending in the menu. Any key, click, tap or button skips it.
local ContentProvider = game:GetService("ContentProvider")
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Avatar = require(script.Parent:WaitForChild("LobbyAvatar"))
local Device = require(script.Parent:WaitForChild("Device"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Logo = require(script.Parent:WaitForChild("Logo"))
local Neon = require(script.Parent:WaitForChild("Neon"))
local Plates = require(script.Parent:WaitForChild("Plates"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))
local Stage = require(script.Parent:WaitForChild("ArcadeStage"))
local player = Players.LocalPlayer
local make = Neon.make

local Intro = { playing = false }

-- when each part starts, in seconds
local LOGO, HAZE, CORNER, SHOTS, FINISH = 3.2, 6.6, 7.6, 8.6, 19.4
local LONGEST_LOAD = 9 -- the card waits for models to load, but never longer than this

local loaded = false
task.spawn(function()
	pcall(ContentProvider.PreloadAsync, ContentProvider, { ReplicatedStorage:WaitForChild("MenuKit") })
	loaded = true
end)

local studio = "DEADLANDS"
task.spawn(function()
	if game.CreatorId <= 0 then return end
	local ok, name = pcall(function()
		return if game.CreatorType == Enum.CreatorType.Group then GroupService:GetGroupInfoAsync(game.CreatorId).Name else Players:GetNameFromUserIdAsync(game.CreatorId)
	end)
	if ok and name then studio = string.upper(name) end
end)

local function ramp(t, from, to) return math.clamp((t - from) / (to - from), 0, 1) end
local function smooth(x) return x * x * (3 - 2 * x) end
local function look(from, to) return CFrame.lookAt(from, to) end

-- the shots: where the camera starts and ends, and what the avatar does
local V = Vector3.new
local BODY = V(0, -0.2, -12.5)
local CUTS = {
	{ at = SHOTS, stop = 11.9, from = look(V(-5.6, -1.2, -5.6), BODY + V(1.2, 0.7, 0)), to = look(V(-4.4, -0.5, -6), BODY + V(0.9, 0.9, 0)), fov = { 40, 34 }, pose = "aim", yaw = math.pi + 0.95 },
	{ at = 11.9, stop = 15.3, from = look(V(15, 6.5, 2), V(-3, -2, -21)), to = look(V(9.5, 5, 0.5), V(-1, -1.5, -21)), fov = { 52, 48 }, pose = "hold", yaw = math.pi - 0.5 },
	{ at = 15.3, stop = FINISH, from = look(V(2.2, -1.6, -5), V(0.4, 0.9, -14)), to = look(V(0.6, -0.6, -3), V(0.3, 0.8, -14)), fov = { 48, 44 }, pose = "arms", yaw = 0 },
}

local gui, ui, wall, emblem
local t, waited, sounds, finishing = 0, 0, {}, nil

local function once(name, sound)
	if sounds[name] then return end
	sounds[name] = true
	Sfx.play(sound)
end

local function setCore(on)
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, on) end)
	pcall(function() StarterGui:SetCore("TopbarEnabled", on) end)
	if on then
		-- the menu and the round have their own versions of these
		pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
		end)
	end
end

function Intro.skip()
	if Intro.playing and not finishing and t > 0.8 then finishing = 0 end
end

function Intro.start()
	if Intro.playing then return end
	Intro.playing = true
	t, waited, sounds, finishing = 0, 0, {}, nil
	player:SetAttribute("MenuScreen", "intro") -- hides the admin button
	setCore(false)

	gui = make("ScreenGui", { Name = "Intro", ResetOnSpawn = false, DisplayOrder = 50, ScreenInsets = Enum.ScreenInsets.None }, player:WaitForChild("PlayerGui"))
	ui = { cells = {} }
	ui.cover = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), BorderSizePixel = 0 }, gui)
	ui.card = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(640, 200), BackgroundTransparency = 1 }, gui)
	ui.cardScale = make("UIScale", {}, ui.card)
	-- a brush stroke made of blocks, with ragged ends
	local random = Random.new(11)
	for column = 0, 19 do
		for row = 0, 3 do
			local ragged = (column < 3 or column > 16) and random:NextNumber() < 0.45
			if not ragged then
				local cell = Neon.box(ui.card, 80 + column * 24, 30 + row * 24, 24, 24, Neon.WHITE, 1)
				table.insert(ui.cells, { frame = cell, at = 0.3 + column * 0.028 + random:NextNumber() * 0.14 })
			end
		end
	end
	ui.name = Neon.text(ui.card, studio, 44, Neon.BG, { Position = UDim2.fromOffset(90, 30), Size = UDim2.fromOffset(460, 96), TextStrokeTransparency = 1, TextTransparency = 1, TextScaled = true })
	make("UITextSizeConstraint", { MaxTextSize = 44 }, ui.name)
	ui.presents = Neon.text(ui.card, "PRESENTS", 20, Neon.WHITE, { Position = UDim2.fromOffset(0, 146), Size = UDim2.fromOffset(640, 26), TextStrokeTransparency = 1, TextTransparency = 1 })

	ui.top = make("Frame", { Size = UDim2.fromScale(1, 0), BackgroundColor3 = Color3.new(), BorderSizePixel = 0, ZIndex = 2 }, gui)
	ui.bottom = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), BackgroundColor3 = Color3.new(), BorderSizePixel = 0, ZIndex = 2 }, gui)
	-- the logo is 3D; these two frames only mark where it goes
	ui.middle = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.57), BackgroundTransparency = 1 }, gui)
	ui.corner = make("Frame", { BackgroundTransparency = 1 }, gui)
	ui.playing = Neon.text(gui, `PLAYING AS {string.upper(player.DisplayName)}`, 20, Neon.WHITE, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.9, -34), Size = UDim2.new(1, 0, 0, 26), ZIndex = 3, TextTransparency = 1, TextStrokeTransparency = 1 })
	ui.prompt = Neon.text(gui, "", 22, Neon.YELLOW, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.9, -4), Size = UDim2.new(1, 0, 0, 28), ZIndex = 3, TextTransparency = 1, TextStrokeTransparency = 1 })
	ui.flash = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(190, 250, 255), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 5 }, gui)
	make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Selectable = false, ZIndex = 10 }, gui).Activated:Connect(Intro.skip)

	-- a black wall behind the logo, so the hall can fade in around it
	wall = make("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Size = V(60, 40, 0.1), Color = Color3.new(), Material = Enum.Material.Neon }, workspace)
	emblem = {}
	for role, color in { Metal = Color3.fromRGB(226, 232, 255), Neon = Neon.YELLOW } do
		local mesh = Kit.part("Emblem", role, color, workspace)
		table.insert(emblem, { mesh = mesh, size = mesh.Size })
	end

	local cover = player.PlayerGui:FindFirstChild("LoadingCover")
	if cover then cover:Destroy() end
	Sfx.music("Intro", 1)
end

local function finish()
	Intro.playing = false
	setCore(true)
	Logo.hide()
	Stage.haze = 0
	Stage.from(0, 1.1, -5, 0)
	wall:Destroy()
	for _, piece in emblem do piece.mesh:Destroy() end
	Sfx.play("Finale")
	-- the flash fades over the menu
	local old = gui
	for _, item in old:GetChildren() do if item ~= ui.flash then item:Destroy() end end
	ui.flash.BackgroundTransparency = if Neon.still() then 1 else 0.15
	Neon.tween(ui.flash, 0.9, { BackgroundTransparency = 1 })
	task.delay(1, function() old:Destroy() end)
end

UserInputService.InputBegan:Connect(function(input)
	local kind = input.UserInputType
	if input.KeyCode ~= Enum.KeyCode.Escape and (kind == Enum.UserInputType.Keyboard or string.find(kind.Name, "Gamepad")) then Intro.skip() end
end)

local ZERO = CFrame.new()
-- how each letter arrives: dropped in from above and in front, one after another
local function drop(i)
	local p = ramp(t, LOGO + 0.2 + i * 0.085, LOGO + 0.52 + i * 0.085)
	if p <= 0 then return nil end
	if p >= 1 then once("letter" .. i, "Block") end
	local left = (1 - p) ^ 2
	return CFrame.new(0, left * 9, left * 26) * CFrame.Angles(left * 1.4, 0, left * (if i % 2 == 0 then 0.8 else -0.8))
end

-- Draws one frame. Returns false on the frame the intro ends.
function Intro.step(camera, safe, dt)
	local still = Neon.still()
	dt = math.min(dt, 0.1) -- a loading hitch should not skip part of the show
	waited += dt
	if not (t > 2.4 and t < 2.7 and waited < LONGEST_LOAD and not (loaded and Avatar.ready)) then t += dt end
	t = RunService:IsStudio() and player:GetAttribute("IntroTime") or t -- tests can hold the intro at one moment
	if finishing then finishing += dt end
	if player:GetAttribute("InMatch") or t >= FINISH or (still and t >= HAZE) or (finishing and finishing > 0.3) then
		finish()
		return false
	end

	local screen = gui.AbsoluteSize
	-- the card
	ui.cardScale.Scale = math.min(screen.X / 720, screen.Y / 330, 1.6)
	if ui.name.Text ~= studio then ui.name.Text = studio end
	local gone = ramp(t, 2.75, 3.1)
	ui.card.Visible = t < LOGO
	for _, cell in ui.cells do
		local p = if still then 1 else ramp(t, cell.at, cell.at + 0.12)
		cell.frame.BackgroundTransparency = 1 - p * (1 - gone)
	end
	ui.name.TextTransparency = 1 - ramp(t, 0.75, 1.05) * (1 - gone)
	ui.presents.TextTransparency = 1 - ramp(t, 1.2, 1.6) * (1 - gone)
	if t > 0.3 then once("card", "Impact") end

	-- the camera
	local shot, dip = nil, 0
	if not still then
		for _, cut in CUTS do
			dip = math.max(dip, 1 - math.abs(t - cut.at) / 0.22)
			if t >= cut.at and t < cut.stop then
				local p = smooth(ramp(t, cut.at, cut.stop))
				shot = { at = cut.from:Lerp(cut.to, p), fov = cut.fov[1] + (cut.fov[2] - cut.fov[1]) * p, pose = cut.pose, yaw = cut.yaw }
			end
		end
	end
	if not shot then
		local shake = if still then 0 else math.max(0, 1 - math.abs(t - (LOGO + 1.75)) * 4) * 0.05
		shot = { at = CFrame.new(math.sin(t * 91) * shake, 0.6 + math.sin(t * 77) * shake, 1), fov = 44, pose = "arms", yaw = 0 }
	end
	Stage.haze = 1 - smooth(ramp(t, HAZE, SHOTS + 2))
	Stage.update(camera, "home", nil, dt, still, shot)

	-- the logo
	local wide = math.min(screen.X * 0.6, screen.Y * 0.74)
	ui.middle.Size = UDim2.fromOffset(wide, wide * Logo.HEIGHT / Logo.WIDTH)
	local small = math.clamp(screen.X * 0.12, 84, 190)
	local inset = safe.AbsolutePosition - gui.AbsolutePosition
	ui.corner.Position = UDim2.fromOffset(inset.X + 22, inset.Y + screen.Y * 0.1 + 14)
	ui.corner.Size = UDim2.fromOffset(small, small * Logo.HEIGHT / Logo.WIDTH)
	wall.CFrame = camera.CFrame * CFrame.new(0, 0, -5.2)
	wall.Transparency = if t < LOGO then 0 else smooth(ramp(t, HAZE, HAZE + 1.6))
	if t >= LOGO then
		local a, pixelA = Plates.project(ui.middle, gui, camera, 4)
		local b, pixelB = Plates.project(ui.corner, gui, camera, 4)
		local p = smooth(ramp(t, CORNER, SHOTS))
		local unitA, unitB = wide * pixelA / Logo.WIDTH, small * pixelB / Logo.WIDTH
		local unit = unitA + (unitB - unitA) * p
		Logo.place(a:Lerp(b, p), unit, 1 - p, 0, if still or t > LOGO + 2.5 then function() return ZERO end else drop)
		if t > LOGO + 1.75 then once("logo", "Impact") end
		-- the emblem spins in above it
		local arrive = if still then 1 else 1 - (1 - ramp(t, LOGO + 1.5, LOGO + 2.1)) ^ 3
		local leave = smooth(ramp(t, HAZE, HAZE + 0.8))
		for _, piece in emblem do
			piece.mesh.Transparency = if arrive <= 0 then 1 else leave
			piece.mesh.Size = piece.size * unitA * math.max(arrive, 0.01) * 1.15
			piece.mesh.CFrame = a * CFrame.new(0, unitA * 14.6, 0) * CFrame.Angles(0, 0, (1 - arrive) * 5 + (if still then 0 else t * 0.25)) * Kit.FLIP
		end
	else
		Logo.hide()
		for _, piece in emblem do piece.mesh.Transparency = 1 end
	end
	if t > HAZE then Sfx.music("Lobby", 2.5) end

	-- black over everything: the card, the cuts and leaving
	local cover = if t < LOGO then 1 else math.max(dip, if finishing then finishing / 0.25 else 0)
	ui.cover.BackgroundTransparency = 1 - math.clamp(cover, 0, 1)
	ui.cover.ZIndex = if t < LOGO then 0 else 4
	local bars = 0.1 * smooth(ramp(t, CORNER, SHOTS))
	ui.top.Size, ui.bottom.Size = UDim2.fromScale(1, bars), UDim2.fromScale(1, bars)

	local mode = Device.mode()
	local act = if mode == "Touch" then "TAP" elseif mode == "Gamepad" then "PRESS A" else "CLICK"
	ui.prompt.Text = `{act} TO {if t < SHOTS then "SKIP" else "CONTINUE"}`
	local faint = if t < SHOTS then 0.55 else 0.15 + 0.35 * (0.5 + 0.5 * math.sin(t * 4))
	ui.prompt.TextTransparency = 1 - ramp(t, 1.4, 2) * (1 - faint)
	ui.playing.TextTransparency = 1 - ramp(t, SHOTS + 0.3, SHOTS + 1)
	ui.playing.TextStrokeTransparency, ui.prompt.TextStrokeTransparency = ui.playing.TextTransparency, ui.playing.TextTransparency
	return true
end

return Intro
