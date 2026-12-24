-- The look of the whole UI: colours, text, metal panels, buttons and their animations.
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Sfx = require(script.Parent:WaitForChild("Sfx"))

local Neon = {
	BG = Color3.fromRGB(12, 10, 30), PANEL = Color3.fromRGB(24, 20, 54),
	CYAN = Color3.fromRGB(40, 235, 255), PINK = Color3.fromRGB(255, 45, 170),
	YELLOW = Color3.fromRGB(255, 225, 60), LIME = Color3.fromRGB(120, 255, 120),
	WHITE = Color3.fromRGB(240, 244, 255), RED = Color3.fromRGB(255, 80, 90), BLUE = Color3.fromRGB(70, 150, 255),
}
Neon.TEAM = { Red = Neon.RED, Blue = Neon.BLUE }

function Neon.make(class, props, parent)
	local item = Instance.new(class)
	for key, value in props do item[key] = value end
	item.Parent = parent
	return item
end
local make = Neon.make

-- Players who turn on Reduced Motion get still panels.
function Neon.still() return GuiService.ReducedMotionEnabled end

function Neon.tween(item, seconds, goal, style)
	local tween = TweenService:Create(item, TweenInfo.new(if Neon.still() then 0 else seconds, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), goal)
	tween:Play()
	return tween
end

function Neon.box(parent, x, y, w, h, color, transparency)
	return make("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color, BackgroundTransparency = transparency or 0, BorderSizePixel = 0 }, parent)
end

function Neon.text(parent, value, size, color, props)
	local label = make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.Arcade, Text = value, TextSize = size, TextColor3 = color or Neon.WHITE, TextStrokeColor3 = Neon.BG, TextStrokeTransparency = 0.35 }, nil)
	for key, v in props or {} do label[key] = v end
	label.Parent = parent
	return label
end

---------------------------------------------------------------- one loop animates everything

local moving = {} -- [instance] = function(now)
local function drive(item, update)
	moving[item] = update
	item.Destroying:Once(function() moving[item] = nil end)
end
local function shown(item)
	while item and item:IsA("GuiObject") do
		if not item.Visible then return false end
		item = item.Parent
	end
	return item ~= nil and item:IsA("LayerCollector") and item.Enabled
end
Neon.shown = shown
RunService.PreRender:Connect(function()
	if Neon.still() then return end
	local now = os.clock()
	for item, update in moving do
		if shown(item) then update(now) end
	end
end)

-- light running around an outline
function Neon.edge(item, color, thickness)
	local stroke = make("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = thickness or 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, item)
	local gradient = make("UIGradient", {}, stroke)
	local function paint(tint)
		gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, tint:Lerp(Neon.BG, 0.35)), ColorSequenceKeypoint.new(0.42, tint),
			ColorSequenceKeypoint.new(0.5, tint:Lerp(Color3.new(1, 1, 1), 0.75)), ColorSequenceKeypoint.new(0.58, tint),
			ColorSequenceKeypoint.new(1, tint:Lerp(Neon.BG, 0.35)),
		})
	end
	paint(color)
	local start = math.random() * 360
	drive(item, function(now) gradient.Rotation = (start + now * 70) % 360 end)
	return stroke, paint
end

-- A flat metal panel for the HUD. The surface is a real PBR part seen through a small viewport,
-- and a light passes slowly over it.
function Neon.metal(item, color, material)
	item.BackgroundColor3, item.BackgroundTransparency = Neon.BG, 0.1
	local view = make("ViewportFrame", { Name = "Metal", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ImageTransparency = 0.1, ZIndex = 0,
		Ambient = Color3.fromRGB(62, 56, 96), LightColor = Color3.fromRGB(150, 145, 190), LightDirection = Vector3.new(-0.3, -0.5, -1) }, item)
	make("Part", { Anchored = true, Size = Vector3.new(40, 40, 1), CFrame = CFrame.new(0, 0, -9), Color = Color3.fromRGB(62, 54, 122), Material = material or Enum.Material.DiamondPlate }, view)
	view.CurrentCamera = make("Camera", { FieldOfView = 34, CFrame = CFrame.new() }, view)
	local start, nextAt = math.random() * 5, 0
	drive(view, function(now)
		if now < nextAt then return end
		nextAt = now + 1 / 15 -- moving the light redraws the panel, so not every frame
		view.LightDirection = Vector3.new(math.sin((now + start) * 0.9) * 0.55, -0.12 + math.cos((now + start) * 0.7) * 0.15, -1)
	end)
	return Neon.edge(item, color)
end

-- colour flowing along a bar
function Neon.flow(bar, from, to)
	bar.BackgroundColor3 = Color3.new(1, 1, 1)
	local gradient = make("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, from), ColorSequenceKeypoint.new(0.5, to), ColorSequenceKeypoint.new(1, from) }) }, bar)
	drive(bar, function(now) gradient.Offset = Vector2.new(math.sin(now * 1.6) * 0.45, 0) end)
	return gradient
end

-- a quick grow and settle
function Neon.pop(item, from)
	local scale = item:FindFirstChildOfClass("UIScale") or make("UIScale", {}, item)
	scale.Scale = from or 1.35
	Neon.tween(scale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
end

function Neon.onFrame(item, update) drive(item, update) end

-- A menu button. Its metal plate is a real part (see Plates); this is the text and the input.
function Neon.button(parent, x, y, w, h, value, textSize, color, onClick, Plates, options)
	local face = make("Frame", { Name = if value ~= "" then value else "Slot", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1 }, parent)
	local plate = Plates.add(face, color, options)
	local label = Neon.text(face, value, textSize)
	local hit = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", SelectionImageObject = make("Frame", { BackgroundTransparency = 1 }) }, face)
	local item = { face = face, label = label, hit = hit, color = color, plate = plate, on = false }
	local inside = false
	local function show() plate.hover = inside end
	hit.Activated:Connect(function()
		Sfx.play("Click")
		plate.kick = 1
		onClick()
	end)
	hit.MouseEnter:Connect(function() inside = true show() end)
	hit.MouseLeave:Connect(function() inside = false show() end)
	hit.SelectionGained:Connect(function() inside = true show() Sfx.play("Click") end)
	hit.SelectionLost:Connect(function() inside = false show() end)
	function item.set(on)
		item.on = on
		plate.lit = on
		label.TextColor3 = if on then Neon.BG else Neon.WHITE
		label.TextStrokeTransparency = if on then 1 else 0.35
	end
	return item
end

return Neon
