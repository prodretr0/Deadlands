--!strict
-- What shots look like: flash, tracer, impact puff. Real hits are decided by the server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local Keep = require(game:GetService("ReplicatedStorage"):WaitForChild("Rules"):WaitForChild("Keep"))
local Ballistics = require(ReplicatedStorage:WaitForChild("Rules"):WaitForChild("Ballistics"))
local Simulation = ReplicatedStorage:WaitForChild("Simulation")
local Weapon = require(Simulation:WaitForChild("Weapon"))
local Body = require(Simulation:WaitForChild("Body"))
local State = require(Simulation:WaitForChild("State"))
local Gun = require(Simulation:WaitForChild("Gun"))
local CameraController = require(script.Parent:WaitForChild("CameraController"))
local GunPose = require(script.Parent:WaitForChild("GunPose"))

local player = Players.LocalPlayer
local Effects = {}
local fired = Instance.new("BindableEvent")
Effects.Fired = fired.Event -- (player, root, muzzle position)
local impact = Instance.new("BindableEvent")
Effects.Impact = impact.Event -- (position, material)

local nearMiss = Instance.new("BindableEvent")
Effects.NearMiss = nearMiss.Event -- (closest position)

type Tracer = { pos: Vector3, vel: Vector3, age: number, part: Part, offset: Vector3, ignore: { Instance }, mine: boolean, gun: any, far: number }
local tracers: { Tracer } = {}
local LONG, THIN = 11, 0.0016 -- a tracer's length in studs, and its width for each stud away, so it never gets too thin to see
local seen: { [BasePart]: number } = Keep.new()
local folder = Instance.new("Folder")
folder.Name = "ShotEffects"
folder.Parent = workspace

local function piece(size: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Material = Enum.Material.Neon
	part.Size, part.Color = size, color
	part.Parent = folder
	return part
end

local function shoot(from: Player, root: BasePart, shot: number)
	local character = root.Parent :: Model
	local aim = root:GetAttribute("ShotAim") :: Vector3?
	if not aim then return end
	local eye = Body.eye(root, aim)
	local mine = from == player
	local gun = Gun.stats(root)
	local model = character:FindFirstChild(gun.Name) :: Model?
	local muzzle = (mine and CameraController.isFirstPerson() and GunPose.muzzle())
		or (model and model.PrimaryPart and (model.PrimaryPart :: any).Muzzle.WorldPosition) or eye
	local direction = Ballistics.spread(aim.Unit, Weapon.spread(root), shot)
	local flash = piece(Vector3.new(0.35, 0.35, 0.5), Color3.fromRGB(255, 214, 140))
	flash.Shape = Enum.PartType.Ball
	flash.Size = Vector3.one * (if gun.Quiet then 0.08 else 0.3)
	flash.Transparency = if gun.Quiet then 0.6 else 0.3
	flash.CFrame = CFrame.new(muzzle)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = Color3.fromRGB(255, 200, 120), if gun.Quiet then 3 else 12, if gun.Quiet then 0.5 else 2
	light.Parent = flash
	Debris:AddItem(flash, 0.04)
	table.insert(tracers, { pos = eye, vel = direction * gun.BulletSpeed, age = 0, gun = gun, far = 0, part = piece(Vector3.new(0.05, 0.05, 0.1), Color3.fromRGB(255, 225, 170)), offset = muzzle - eye, ignore = { character }, mine = mine })
	fired:Fire(from, root, muzzle)
	if mine then
		local rested = State.fresh(root) * 100
		CameraController.kick(Ballistics.recoil((root:GetAttribute("ShotIndex") or 1) :: number, (root:GetAttribute("Stance") or "Stand") :: string, root:GetAttribute("Aiming") == true, State.speed(root) > 1, rested, gun))
		GunPose.kick()
	end
end

local function update(dt: number)
	for _, other in Players:GetPlayers() do
		local root = other.Character and other.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local count = (root:GetAttribute("ShotCount") or 0) :: number
			if seen[root] == nil then seen[root] = count end
			-- a corrected prediction can count the same shot twice, so only go up
			if count > seen[root] then
				-- news of two quick shots can arrive together. Draw both, but not a whole burst after a long gap.
				for shot = if other == player then count else math.max(seen[root] + 1, count - 2), count do shoot(other, root, shot) end
				seen[root] = count
			end
		end
	end
	for i = #tracers, 1, -1 do
		local tracer = tracers[i]
		local pos, vel = Ballistics.step(tracer.pos, tracer.vel, math.min(dt, 1 / 30), tracer.gun)
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = tracer.ignore
		local hit = workspace:Raycast(tracer.pos, pos - tracer.pos, params)
		if not tracer.mine then
			local ear, along = workspace.CurrentCamera.CFrame.Position, pos - tracer.pos
			local t = (ear - tracer.pos):Dot(along) / along:Dot(along)
			local closest = tracer.pos + along * t
			if t >= 0 and t < 1 and (closest - ear).Magnitude < 8 and (not hit or (closest - tracer.pos).Magnitude < hit.Distance) then
				nearMiss:Fire(closest)
			end
		end
		tracer.age += dt
		-- drawn from the muzzle, joining the true path after a short way
		local shown = tracer.offset * math.max(1 - tracer.age * 12, 0)
		local tip = (if hit then hit.Position else pos) + shown
		tracer.far += (pos - tracer.pos).Magnitude
		local long = math.clamp(tracer.far - 1, 0.1, LONG) -- never sticks out behind the barrel
		local width = math.clamp((tip - workspace.CurrentCamera.CFrame.Position).Magnitude * THIN, 0.04, 0.6)
		tracer.part.Size = Vector3.new(width, width, long)
		tracer.part.CFrame = CFrame.lookAlong(tip - vel.Unit * long / 2, vel)
		tracer.pos, tracer.vel = pos, vel
		if hit then
			local puff = piece(Vector3.one * 0.18, Color3.fromRGB(190, 180, 165))
			puff.Material = Enum.Material.SmoothPlastic
			puff.CFrame = CFrame.new(hit.Position + hit.Normal * 0.05)
			Debris:AddItem(puff, 0.25)
			impact:Fire(hit.Position, hit.Material)
		end
		if hit or tracer.age > tracer.gun.BulletLife then
			tracer.part:Destroy()
			table.remove(tracers, i)
		end
	end
end

function Effects.Start()
	RunService:BindToRenderStep("SoldierShots", Enum.RenderPriority.Camera.Value + 3, update)
end

return Effects
