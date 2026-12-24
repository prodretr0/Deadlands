-- Shield bubble, boost glow, cloak fading and the gadget readout.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Gear = require(game:GetService("ReplicatedStorage"):WaitForChild("EquipmentConfig"))
local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "GearHud"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0.5, 0.5)
label.Position = UDim2.new(0.5, 0, 1, -72)
label.Size = UDim2.fromOffset(360, 28)
label.BackgroundTransparency = 1
label.Font = Enum.Font.Arcade
label.TextSize = 20
label.TextStrokeTransparency = 0.3
label.Parent = gui
gui.Parent = player:WaitForChild("PlayerGui")

local states = {}

local function update(other, character)
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then return end
	local state = states[character]
	if not state then
		state = {}
		states[character] = state
	end

	local shielded = humanoid:GetAttribute("Shielded") == true
	if shielded and not state.bubble then
		local bubble = Instance.new("Part")
		bubble.Shape = Enum.PartType.Ball
		bubble.Size = Vector3.one * 8
		bubble.Material = Enum.Material.ForceField
		bubble.Color = Gear[3].Color
		bubble.Anchored = true
		bubble.CanCollide = false
		bubble.CanQuery = false
		bubble.CanTouch = false
		bubble.Parent = workspace.CurrentCamera
		state.bubble = bubble
	elseif not shielded and state.bubble then
		state.bubble:Destroy()
		state.bubble = nil
	end
	if state.bubble then state.bubble.CFrame = root.CFrame end

	local boosted = humanoid:GetAttribute("Boosted") == true
	if boosted and not state.glow then
		local glow = Instance.new("PointLight")
		glow.Color = Gear[1].Color
		glow.Brightness = 6
		glow.Range = 10
		glow.Parent = root
		state.glow = glow
	elseif not boosted and state.glow then
		state.glow:Destroy()
		state.glow = nil
	end

	local cloaked = humanoid:GetAttribute("Cloaked") == true
	if cloaked or state.cloaked then
		-- you can still faintly see yourself
		local fade = if not cloaked then 0 elseif other == player then 0.7 else 0.94
		for _, item in character:GetDescendants() do
			if item:IsA("BasePart") or item:IsA("Decal") then
				item.LocalTransparencyModifier = fade
			elseif item:IsA("Highlight") then
				item.Enabled = not cloaked
			end
		end
		humanoid.DisplayDistanceType = if cloaked then Enum.HumanoidDisplayDistanceType.None else Enum.HumanoidDisplayDistanceType.Viewer
		state.cloaked = cloaked
	end
end

RunService:BindToRenderStep("GearEffects", Enum.RenderPriority.Last.Value, function()
	for _, other in Players:GetPlayers() do
		if other.Character then update(other, other.Character) end
	end
	for character, state in states do
		if not character.Parent then
			if state.bubble then state.bubble:Destroy() end
			states[character] = nil
		end
	end

	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	label.Visible = root ~= nil and player:GetAttribute("InMatch") == true
	if root then
		local gear = Gear[player:GetAttribute("Equipment") or 1]
		local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
		local wait = humanoid and humanoid:GetAttribute("EquipCooldown") or 0
		label.Text = `[E] {gear.Name:upper()}  {if wait > 0 then wait .. "s" else "READY"}`
		label.TextColor3 = if wait > 0 then Color3.fromRGB(160, 160, 180) else gear.Color
	end
end)
