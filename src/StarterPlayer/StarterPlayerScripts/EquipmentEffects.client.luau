-- Shield bubble, boost glow, cloak fading and gadget sounds.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Gear = require(game:GetService("ReplicatedStorage"):WaitForChild("EquipmentConfig"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))
local player = Players.LocalPlayer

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
	-- a white bubble means just spawned and cannot be hurt yet
	local protected = time() < (root:GetAttribute("ProtectedUntil") or 0) and humanoid.Health > 0
	local bubbleColor = if shielded then Gear[3].Color else Color3.new(1, 1, 1)
	shielded = shielded or protected
	if state.bubble then state.bubble.Color = bubbleColor end
	if shielded and not state.bubble then
		local bubble = Instance.new("Part")
		bubble.Shape = Enum.PartType.Ball
		bubble.Size = Vector3.one * 8
		bubble.Material = Enum.Material.ForceField
		bubble.Color = bubbleColor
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

	-- a gadget was used when its ready time moves later
	local readyAt = humanoid:GetAttribute("EquipReadyAt") or 0
	if state.readyAt and readyAt > state.readyAt + 0.5 then Sfx.play("Gadget", root.Position) end
	state.readyAt = readyAt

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

workspace.ChildAdded:Connect(function(item)
	if item.Name == "Blast" and item:IsA("BasePart") then Sfx.play("Explosion", item.Position) end
end)

RunService:BindToRenderStep("GearEffects", Enum.RenderPriority.Last.Value, function()
	for _, other in Players:GetPlayers() do
		if other.Character then update(other, other.Character) end
	end
	local bots = workspace:FindFirstChild("Bots")
	for _, bot in if bots then bots:GetChildren() else {} do update(nil, bot) end
	for character, state in states do
		if not character.Parent then
			if state.bubble then state.bubble:Destroy() end
			states[character] = nil
		end
	end
end)
