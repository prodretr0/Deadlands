--!strict
-- What being shot looks like: red edges, a mark toward the shooter, and the picture draining when you die.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local Hurt = {}
local RED = Color3.fromRGB(120, 14, 10)
local MARK = 1.2 -- seconds

local function frame(props: { [string]: any }, parent: Instance): Frame
	local item = Instance.new("Frame") :: any
	item.BorderSizePixel = 0
	for key, value in props do item[key] = value end
	item.Parent = parent
	return item
end

function Hurt.Start()
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder = "Hurt", false, true, -1
	gui.Parent = player:WaitForChild("PlayerGui")
	local edges = {}
	for _, spec in { { 0, 0, 0.22, 1, 0 }, { 0.78, 0, 0.22, 1, 180 }, { 0, 0, 1, 0.28, 90 }, { 0, 0.72, 1, 0.28, 270 } } do
		local edge = frame({ Position = UDim2.fromScale(spec[1], spec[2]), Size = UDim2.fromScale(spec[3], spec[4]), BackgroundColor3 = RED, BackgroundTransparency = 1 }, gui)
		local fade = Instance.new("UIGradient")
		fade.Rotation, fade.Transparency = spec[5], NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, 0.65), NumberSequenceKeypoint.new(1, 1) })
		fade.Parent = edge
		table.insert(edges, edge)
	end
	local pointer = frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(340, 340), BackgroundTransparency = 1 }, gui)
	local mark = frame({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(90, 6), BackgroundColor3 = Color3.fromRGB(226, 72, 60), BackgroundTransparency = 1 }, pointer)
	local taper = Instance.new("UIGradient")
	taper.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) })
	taper.Parent = mark
	local top = Instance.new("ScreenGui")
	top.Name, top.ResetOnSpawn, top.IgnoreGuiInset, top.DisplayOrder = "DeathFade", false, true, 10
	top.Parent = player.PlayerGui
	local black = frame({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), BackgroundTransparency = 1 }, top)
	local drain = Instance.new("ColorCorrectionEffect")
	drain.Name = "Death"
	drain.Parent = Lighting

	local health, flash, gone, dark, diedAt = 100, 0, 0, 0, nil :: number?
	local seen: Instance? = nil
	RunService.PreRender:Connect(function(dt)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if humanoid and character ~= seen then
			seen, health, flash, diedAt = character, humanoid.Health, 0, nil
		end
		if humanoid then
			if humanoid.Health < health then flash = math.clamp(flash + 0.3 + (health - humanoid.Health) / 80, 0, 1) end
			health = humanoid.Health
			if health <= 0 and not diedAt then diedAt = os.clock() end
		end
		flash = math.max(flash - dt * 1.4, 0)
		local dead = diedAt ~= nil
		gone += ((if dead then 1 else 0) - gone) * (1 - math.exp(-5 * dt))
		local red = math.max(flash, math.clamp((45 - health) / 45, 0, 1) * 0.6, gone * 0.55)
		for _, edge in edges do edge.BackgroundTransparency = 1 - red * 0.85 end
		drain.Enabled = gone > 0.01 -- nothing to draw, nothing to pay for
		drain.Saturation, drain.TintColor = -0.45 * gone, Color3.new(1, 1, 1):Lerp(Color3.fromRGB(255, 208, 200), gone)

		local from, at = character and character:GetAttribute("HurtFrom"), character and character:GetAttribute("HurtAt")
		local age = if typeof(at) == "number" then time() - at else 99
		if typeof(from) == "Vector3" and age < MARK and root and not dead then
			local way = workspace.CurrentCamera.CFrame:VectorToObjectSpace(from - (root :: BasePart).Position)
			pointer.Rotation = math.deg(math.atan2(way.X, -way.Z))
			mark.BackgroundTransparency = math.clamp(age / MARK, 0, 1)
		else
			mark.BackgroundTransparency = 1
		end

		-- to black just before the new body, and back quickly
		local ending = dead and os.clock() - (diedAt :: number) > Players.RespawnTime - 0.5
		dark = math.clamp(dark + (if ending then dt / 0.4 else -dt / 0.5), 0, 1)
		black.BackgroundTransparency = 1 - dark
		top.Enabled = dark > 0
		gui.Enabled = red > 0.005 or age < MARK
	end)
end

return Hurt
