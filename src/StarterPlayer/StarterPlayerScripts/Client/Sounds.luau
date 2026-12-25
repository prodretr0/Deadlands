--!strict
-- Shots, reloads, footsteps, impacts and near misses. Uses the Audio API.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local ContentProvider = game:GetService("ContentProvider")
local Keep = require(game:GetService("ReplicatedStorage"):WaitForChild("Rules"):WaitForChild("Keep"))
local Config = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("Sounds")) :: { [string]: { { number } } }
local Gun = require(ReplicatedStorage:WaitForChild("Simulation"):WaitForChild("Gun"))
local State = require(ReplicatedStorage:WaitForChild("Simulation"):WaitForChild("State"))
local ShotEffects = require(script.Parent:WaitForChild("ShotEffects"))
local Ragdoll = require(script.Parent:WaitForChild("Ragdoll"))

local player = Players.LocalPlayer
local Sounds = {}

local folder = Instance.new("Folder")
folder.Name = "Sounds"
folder.Parent = workspace
local output = Instance.new("AudioDeviceOutput")
output.Player = player
output.Parent = folder

local NEAR = { [0] = 1, [15] = 0.5, [60] = 0.06, [110] = 0 }
local FAR = { [0] = 1, [40] = 0.7, [200] = 0.3, [700] = 0.08, [1500] = 0 }
local QUIET = { [0] = 1, [20] = 0.4, [80] = 0.05, [160] = 0 }
local SOFT = { [Enum.Material.Grass] = true, [Enum.Material.Ground] = true, [Enum.Material.Mud] = true, [Enum.Material.Sand] = true, [Enum.Material.LeafyGrass] = true }
local WOOD = { [Enum.Material.Wood] = true, [Enum.Material.WoodPlanks] = true }

-- Without a position it plays straight to the player's ears. `muffled` is a shot through a suppressor.
function Sounds.play(name: string, position: Vector3?, volume: number?, far: boolean?, muffled: boolean?)
	local choices = Config[name]
	local pick = choices[math.random(#choices)]
	local source = Instance.new("AudioPlayer")
	source.Asset = "rbxassetid://" .. pick[1]
	source.Volume = math.min(pick[3] * (volume or 1), 3)
	source.PlaybackSpeed = 0.96 + math.random() * 0.08
	local wire = Instance.new("Wire")
	wire.SourceInstance = source
	if muffled then
		local filter = Instance.new("AudioFilter")
		filter.FilterType, filter.Frequency, filter.Q = Enum.AudioFilterType.Lowpass12dB, 1100, 0.7
		local first = Instance.new("Wire")
		first.SourceInstance, first.TargetInstance = source, filter
		first.Parent, filter.Parent = source, source
		wire.SourceInstance = filter
	end
	local holder: Instance = source
	if position then
		local part = Instance.new("Part")
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.Transparency = true, false, false, false, 1
		part.Size, part.CFrame = Vector3.one * 0.1, CFrame.new(position)
		local emitter = Instance.new("AudioEmitter")
		emitter:SetDistanceAttenuation(if muffled then QUIET elseif far then FAR else NEAR)
		emitter.Parent = part
		wire.TargetInstance = emitter
		source.Parent = part
		holder = part
	else
		wire.TargetInstance = output
	end
	wire.Parent = source
	holder.Parent = folder
	source.TimePosition = pick[2]
	source:Play()
	Debris:AddItem(holder, 3.5)
end

type Steps = { far: number, stance: string, reload: number, stage: number, air: boolean, inHands: number }
local steps: { [BasePart]: Steps } = Keep.new()

local function follow(other: Player, dt: number)
	local character = other.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not root then return end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health <= 0 then return end
	local mine = other == player
	local at = if mine then nil else root.Position - Vector3.new(0, 2, 0)
	local memory = steps[root]
	local stance = (root:GetAttribute("Stance") or "Stand") :: string
	if not memory then
		memory = { far = 0, stance = stance, reload = 0, stage = 0, air = false, inHands = 1 }
		steps[root] = memory
	end
	if stance ~= memory.stance then
		memory.stance = stance
		Sounds.play("Cloth", at, 0.8)
	end

	-- feet
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	params.CollisionGroup = "Soldier"
	local floor = workspace:Raycast(root.Position, Vector3.new(0, -4.3, 0), params)
	local speed = State.speed(root)
	local function step(loud: number)
		if not floor then return end
		Sounds.play(if WOOD[floor.Material] then "StepWood" elseif SOFT[floor.Material] then "StepSoft" else "Step", at, loud)
	end
	if not floor then
		memory.air = true
	else
		if memory.air then
			memory.air = false
			step(1)
		end
		if stance ~= "Slide" and stance ~= "Dive" then
			memory.far += speed * dt
			local length = if stance == "Prone" then 1.4 elseif speed > 11 then 3.47 else 2.4
			if speed > 0.5 and memory.far >= length then
				memory.far = 0
				if stance == "Prone" then Sounds.play("Cloth", at, 0.4) else step(if stance == "Crouch" then 0.35 elseif speed > 11 then 1 else 0.6) end
			end
		end
	end

	-- hands
	local inHands = Gun.hands(root)
	if inHands ~= memory.inHands then
		memory.inHands = inHands
		Sounds.play("Cloth", at, 0.7)
		Sounds.play("MagazineIn", at, 0.35)
	end
	local ends = (root:GetAttribute("ReloadEndsAt") or 0) :: number
	if ends ~= memory.reload then
		memory.reload, memory.stage = ends, 0
	end
	if ends > 0 then
		local total = (root:GetAttribute("ReloadTime") or Gun.stats(root).Reload) :: number
		local t = 1 - (ends - time()) / total
		local names = { { 0.2, "MagazineOut" }, { 0.66, "MagazineIn" }, { 0.84, "Bolt" } }
		local next = names[memory.stage + 1]
		if next and t >= (next[1] :: number) then
			memory.stage += 1
			if next[2] ~= "Bolt" or total == Gun.stats(root).ReloadEmpty then Sounds.play(next[2] :: string, at) end
		end
	end
end

function Sounds.Start()
	task.spawn(function()
		local list = {}
		for _, choices in Config do
			for _, pick in choices do
				local item = Instance.new("AudioPlayer")
				item.Asset = "rbxassetid://" .. pick[1]
				table.insert(list, item)
			end
		end
		ContentProvider:PreloadAsync(list)
	end)
	ShotEffects.Fired:Connect(function(from, root, muzzle)
		local gun = Gun.stats(root)
		Sounds.play(gun.Sound, if from == player then nil else muzzle, if gun.Quiet then 0.45 else 1, true, gun.Quiet)
	end)
	Ragdoll.Noise:Connect(function(name, position, volume) Sounds.play(name, position, volume) end)
	ShotEffects.Impact:Connect(function(position, material) Sounds.play(if WOOD[material] then "ImpactWood" else "Impact", position, 1, true) end)
	ShotEffects.NearMiss:Connect(function(position) Sounds.play("Whiz", position, 1, true) end)
	task.spawn(function()
		local context = player:WaitForChild("GameplayContext")
		local function click()
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root and root:GetAttribute("Ammo") == 0 and root:GetAttribute("ReloadEndsAt") == 0 then Sounds.play("Click") end
		end;
		(context:WaitForChild("FireAction") :: InputAction).Pressed:Connect(click);
		(context:WaitForChild("ModeAction") :: InputAction).Pressed:Connect(function() Sounds.play("Click", nil, 0.7) end)
	end)
	RunService.PreRender:Connect(function(dt)
		for _, other in Players:GetPlayers() do follow(other, dt) end
	end)
end

return Sounds
