-- Low poly main menu: ready up, choose a loadout, and the in-round scoreboard.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Match = ReplicatedStorage:WaitForChild("Match")
local Weapons = require(ReplicatedStorage:WaitForChild("WeaponConfig"))
local buildWeapon = require(ReplicatedStorage:WaitForChild("WeaponModels"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local NAVY, DEEP = Color3.fromRGB(32, 38, 72), Color3.fromRGB(22, 26, 50)
local TEAL, CORAL, GOLD = Color3.fromRGB(40, 220, 190), Color3.fromRGB(255, 95, 110), Color3.fromRGB(245, 190, 70)
local CREAM = Color3.fromRGB(245, 238, 215)

local function make(class, props, parent)
	local item = Instance.new(class)
	for key, value in props do item[key] = value end
	item.Parent = parent
	return item
end

-- flat faceted block: solid face over a darker offset "side"
local function block(parent, position, size, color)
	local holder = make("Frame", { Position = position, Size = size, BackgroundTransparency = 1 }, parent)
	make("Frame", { Position = UDim2.fromOffset(6, 7), Size = UDim2.fromScale(1, 1), BackgroundColor3 = color:Lerp(Color3.new(), 0.45), BorderSizePixel = 0 }, holder)
	local face = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BorderSizePixel = 0 }, holder)
	make("UIGradient", { Rotation = 35, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(0.55, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.551, Color3.fromRGB(218, 218, 225)), ColorSequenceKeypoint.new(1, Color3.fromRGB(218, 218, 225)),
	}) }, face)
	return face, holder
end

local function text(parent, value, size, color, props)
	local label = make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, Text = value, TextSize = size, TextColor3 = color or CREAM }, parent)
	for key, v in props or {} do label[key] = v end
	return label
end

local function button(parent, position, size, color, value, textSize, textColor)
	local face, holder = block(parent, position, size, color)
	local label = text(face, value, textSize, textColor)
	local hit = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, face)
	return hit, label, face, holder
end

local menu = make("ScreenGui", { Name = "MainMenu", ResetOnSpawn = false, DisplayOrder = 5 }, playerGui)
local root = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(760, 440), BackgroundTransparency = 1 }, menu)
local scale = make("UIScale", {}, root)

local title = block(root, UDim2.fromOffset(0, 0), UDim2.fromOffset(330, 74), CORAL)
text(title, "BLOCK BLASTERS", 34)

local status = block(root, UDim2.fromOffset(0, 94), UDim2.fromOffset(330, 110), NAVY)
local message = text(status, "", 24, CREAM, { Size = UDim2.fromScale(1, 0.55) })
local timer = text(status, "", 30, GOLD, { Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromScale(1, 0.45) })

local readyHit, readyLabel, readyFace = button(root, UDim2.fromOffset(0, 330), UDim2.fromOffset(330, 90), TEAL, "READY UP", 36, DEEP)
readyHit.Activated:Connect(function()
	Match.Menu:FireServer("Ready", not player:GetAttribute("Ready"))
end)

local loadout = block(root, UDim2.fromOffset(360, 0), UDim2.fromOffset(400, 420), DEEP)
text(loadout, "LOADOUT", 28, CREAM, { Size = UDim2.new(1, 0, 0, 46) })
local rows = {}
for i, slot in { "Primary", "Secondary" } do
	local y = 48 + (i - 1) * 186
	text(loadout, slot:upper(), 18, GOLD, { Position = UDim2.fromOffset(20, y), Size = UDim2.fromOffset(120, 22), TextXAlignment = Enum.TextXAlignment.Left })
	local view = make("ViewportFrame", { Position = UDim2.fromOffset(20, y + 24), Size = UDim2.fromOffset(360, 105), BackgroundColor3 = NAVY, BorderSizePixel = 0, Ambient = Color3.fromRGB(190, 190, 200) }, loadout)
	local camera = make("Camera", { FieldOfView = 30 }, view)
	view.CurrentCamera = camera
	local buttons = {}
	for index, weapon in Weapons do
		local hit, _, face = button(loadout, UDim2.fromOffset(20 + (index - 1) * 123, y + 138), UDim2.fromOffset(112, 34), NAVY, weapon.Name, 18)
		hit.Activated:Connect(function() Match.Menu:FireServer("Loadout", slot, index) end)
		buttons[index] = face
	end
	rows[slot] = { view = view, camera = camera, buttons = buttons }
end

local function preview(row, index)
	for _, child in row.view:GetChildren() do
		if child:IsA("Model") then child:Destroy() end
	end
	local hand = make("Part", { Size = Vector3.new(1, 2, 1), CFrame = CFrame.new(), Anchored = true }, nil)
	local model = buildWeapon(index, hand)
	model.Parent = row.view
	local center, size = model:GetBoundingBox()
	-- view from the gun's side, so its whole profile shows
	local side = (hand.CFrame * CFrame.Angles(math.rad(-90), 0, 0)).RightVector
	local up = (hand.CFrame * CFrame.Angles(math.rad(-90), 0, 0)).UpVector
	row.camera.CFrame = CFrame.lookAt(center.Position + side * (size.Magnitude * 1.5), center.Position, up)
end

local function refresh()
	for slot, row in rows do
		local chosen = player:GetAttribute(slot) or 1
		preview(row, chosen)
		for index, face in row.buttons do
			face.BackgroundColor3 = if index == chosen then CORAL else NAVY
		end
	end
	local ready = player:GetAttribute("Ready")
	readyLabel.Text = if ready then "READY!" else "READY UP"
	readyFace.BackgroundColor3 = if ready then GOLD else TEAL
end
for _, name in { "Primary", "Secondary", "Ready" } do
	player:GetAttributeChangedSignal(name):Connect(refresh)
end
refresh()

-- in-round banner
local hud = make("ScreenGui", { Name = "MatchHud", ResetOnSpawn = false, DisplayOrder = 4 }, playerGui)
local banner, bannerHolder = block(hud, UDim2.new(0.5, -170, 0, 8), UDim2.fromOffset(340, 64), NAVY)
local modeText = text(banner, "", 20, CREAM, { Size = UDim2.fromScale(1, 0.5) })
local scoreText = text(banner, "", 22, GOLD, { Position = UDim2.fromScale(0, 0.48), Size = UDim2.fromScale(1, 0.5), RichText = true })

local wasMenu = false
RunService:BindToRenderStep("MainMenu", Enum.RenderPriority.Camera.Value + 3, function()
	local phase = Match:GetAttribute("Phase")
	local inMatch = player:GetAttribute("InMatch") == true
	local showMenu = not inMatch
	local camera = workspace.CurrentCamera
	menu.Enabled = showMenu
	local rifleHud = playerGui:FindFirstChild("RifleHud")
	if rifleHud then rifleHud.Enabled = not showMenu end
	scale.Scale = math.min(1, camera.ViewportSize.X / 820, camera.ViewportSize.Y / 520)

	local seconds = Match:GetAttribute("TimeLeft")
	local clock = string.format("%d:%02d", seconds // 60, seconds % 60)
	message.Text = if phase == "Playing" then "Round in progress" else Match:GetAttribute("Message")
	timer.Text = if seconds > 0 then clock else ""

	bannerHolder.Visible = inMatch
	if inMatch then
		modeText.Text = if phase == "Results" then Match:GetAttribute("Message") else `{Match:GetAttribute("Mode")}   {clock}`
		if player:GetAttribute("Team") then
			scoreText.Text = `<font color="#ff505a">RED {Match:GetAttribute("RedScore")}</font>   -   <font color="#4696ff">{Match:GetAttribute("BlueScore")} BLUE</font>`
		else
			local top = 0
			for _, other in Players:GetPlayers() do top = math.max(top, other:GetAttribute("Kills") or 0) end
			scoreText.Text = `You {player:GetAttribute("Kills") or 0}   -   Leader {top}`
		end
	end

	if showMenu then
		-- slow flyover of the arena behind the menu
		local angle = os.clock() * 0.08
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = 60
		camera.CFrame = CFrame.lookAt(Vector3.new(math.cos(angle) * 120, 70, math.sin(angle) * 120), Vector3.new(0, 0, 0))
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	elseif wasMenu or (camera.CameraType == Enum.CameraType.Scriptable and player.Character) then
		camera.CameraType = Enum.CameraType.Custom
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then camera.CameraSubject = humanoid end
	end
	wasMenu = showMenu
end)
