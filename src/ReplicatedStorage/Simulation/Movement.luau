--!strict
-- Walking, sprinting, stances, sliding, vaulting, leaning and aiming down sights.
-- HipHeight, body size, Move and CFrame can all be written in the simulation (checked in Studio, 2026-12-24).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("Movement"))
local Rules = require(ReplicatedStorage:WaitForChild("Rules"):WaitForChild("MovementRules"))
local Momentum = require(ReplicatedStorage.Rules:WaitForChild("MomentumRules"))
local Sync = require(ReplicatedStorage.Rules:WaitForChild("SyncRules"))
local State = require(script.Parent:WaitForChild("State"))
local Gun = require(script.Parent:WaitForChild("Gun"))
local GROUP = "Soldier" -- queries hit what a soldier would, so nobody trips over the fallen

local group = {}
local BOOL, DIRECTION = Enum.InputActionType.Bool, Enum.InputActionType.Direction3D

group.Actions = {
	{ Name = "SprintAction", Type = BOOL, Keys = { Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3 } },
	{ Name = "CrouchAction", Type = BOOL, Keys = { Enum.KeyCode.C, Enum.KeyCode.ButtonB } },
	{ Name = "ProneAction", Type = BOOL, Keys = { Enum.KeyCode.Z, Enum.KeyCode.DPadDown } },
	{ Name = "LeanLeftAction", Type = BOOL, Keys = { Enum.KeyCode.Q, Enum.KeyCode.DPadLeft } },
	{ Name = "LeanRightAction", Type = BOOL, Keys = { Enum.KeyCode.E, Enum.KeyCode.DPadRight } },
	{ Name = "AimAction", Type = BOOL, Keys = { Enum.KeyCode.MouseRightButton, Enum.KeyCode.ButtonL2 } },
	{ Name = "LookDirection", Type = DIRECTION, Scriptable = true }, -- where the camera faces
}

local function state(context: Instance, name: string): any
	local action = context:FindFirstChild(name) :: InputAction?
	return if action then action:GetState() else nil
end

local function builtIn(player: Player, name: string): any
	local contexts = player:FindFirstChild("InputContexts")
	local character = contexts and contexts:FindFirstChild("CharacterContext")
	return if character then state(character, name) else nil
end

local function pressed(root: BasePart, name: string, held: boolean): boolean
	local key = "Was" .. name
	local before = root:GetAttribute(key) == true
	root:SetAttribute(key, held)
	return held and not before
end

local function toward(value: number, target: number, step: number): number
	return if value < target then math.min(value + step, target) else math.max(value - step, target)
end

local function raycastParams(character: Instance): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	params.CollisionGroup = GROUP
	return params
end

-- The cylinder stands in for the body against walls. Bullets still hit the real head, chest and limbs.
-- Joints can't change inside the simulation, so there is one cylinder for each shape.
local function shape(root: BasePart, stance: string, drop: number, climbing: boolean)
	local bodies = (root.Parent :: Instance):FindFirstChild("Collider")
	if not bodies then return end
	local wanted = Rules.solid(stance, drop, climbing)
	for _, body in bodies:GetChildren() do
		if body:IsA("BasePart") and body.CanCollide ~= (body.Name == wanted) then body.CanCollide = body.Name == wanted end
	end
end

local function roomFor(root: BasePart, feet: number, height: number): boolean
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { root.Parent :: Instance }
	params.RespectCanCollide = true
	params.CollisionGroup = GROUP
	local bottom = feet + 1
	local box = CFrame.new(root.Position.X, (bottom + feet + height) / 2, root.Position.Z)
	return #workspace:GetPartBoundsInBox(box, Vector3.new(0.85, height - 1, 0.85), params) == 0
end

-- Looks for something to climb in front, and returns where to go.
local function findVault(root: BasePart, feet: number, forward: Vector3): (Vector3?, number?)
	local params = raycastParams(root.Parent :: Instance)
	local from = Vector3.new(root.Position.X, feet + 1.2, root.Position.Z)
	local front = workspace:Raycast(from, forward * Config.VaultReach, params)
	if not front or math.abs(front.Normal.Y) > 0.3 then return nil end
	local function topAt(past: number): number?
		local at = Vector3.new(front.Position.X, feet + Config.VaultMax + 1, front.Position.Z) + forward * past
		local down = workspace:Raycast(at, Vector3.new(0, -Config.VaultMax - 3, 0), params)
		return if down then down.Position.Y - feet else nil
	end
	local height = topAt(0.2)
	if not height then return nil end
	local beyond = topAt(Config.VaultDeep + 0.2)
	local depth = if beyond and math.abs(beyond - height) < 0.4 then Config.VaultDeep + 1 else 1
	local spot = Vector3.new(front.Position.X, 0, front.Position.Z) + forward * (if depth > Config.VaultDeep then 1.2 else Config.VaultDeep + 0.2)
	local floor = if depth > Config.VaultDeep then feet + height else feet + math.min(beyond or 0, height)
	-- enough room to arrive crouched, and nothing in the way above the wall
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = { root.Parent :: Instance }
	overlap.RespectCanCollide = true
	overlap.CollisionGroup = GROUP
	local arrive = workspace:GetPartBoundsInBox(CFrame.new(spot.X, floor + Config.RoomCrouch / 2 + 0.3, spot.Z), Vector3.new(1, Config.RoomCrouch - 0.4, 1), overlap)
	local over = workspace:GetPartBoundsInBox(CFrame.new(front.Position.X, feet + height + 1.6, front.Position.Z), Vector3.new(1, 2.6, 1), overlap)
	if not Rules.vaultTarget(height, depth, #arrive == 0 and #over == 0) then return nil end
	return Vector3.new(spot.X, floor + Config.Center, spot.Z), feet + height + Config.SolidProne / 2 + 0.3
end

function group.SimulatePlayer(player: Player, humanoid: Humanoid, root: BasePart, context: Instance, dt: number)
	if humanoid.Health <= 0 then return end
	local now = time()
	local tookOffAt = (root:GetAttribute("TookOffAt") or -99) :: number
	local grounded = humanoid.FloorMaterial ~= Enum.Material.Air and now - tookOffAt > Config.TakeOff

	-- 1. input
	local move = builtIn(player, "MoveAction")
	if not Rules.validMove(move) then move = Vector2.zero end
	local look = state(context, "LookDirection")
	if not Rules.validDirection(look) or math.abs((look :: Vector3).Y) > 0.999 then look = root.CFrame.LookVector end
	local flat = Vector3.new(look.X, 0, look.Z).Unit
	local right = Vector3.new(-flat.Z, 0, flat.X)
	local jump = pressed(root, "Jump", builtIn(player, "JumpAction") == true)
	local crouch = pressed(root, "Crouch", state(context, "CrouchAction") == true)
	local prone = pressed(root, "Prone", state(context, "ProneAction") == true)
	local sprintHeld = state(context, "SprintAction") == true
	local sprintTapped = pressed(root, "Sprint", sprintHeld)
	local tacWanted = sprintHeld and root:GetAttribute("TacWanted") == true
	if sprintTapped then
		if Rules.doubleTap((root:GetAttribute("SprintTapAt") or -99) :: number, now) then tacWanted = true end
		root:SetAttribute("SprintTapAt", now)
	end

	-- 2. what was going on
	local stance = (root:GetAttribute("Stance") or "Stand") :: string
	local velocity = (root:GetAttribute("Velocity") or Vector3.zero) :: Vector3
	local stamina = State.stamina(root)
	local sprinting = root:GetAttribute("Sprinting") == true
	local tactical = root:GetAttribute("Tactical") == true
	local sprintedBefore, staminaBefore, tacBefore = sprinting, stamina, tactical
	local drop = (root:GetAttribute("Drop") or 0) :: number -- 0 upright, 1 lying down
	local slideEndsAt = (root:GetAttribute("SlideEndsAt") or -99) :: number
	local vaultEndsAt = (root:GetAttribute("VaultEndsAt") or -99) :: number
	local jumpReadyAt = (root:GetAttribute("JumpReadyAt") or 0) :: number
	local tiredAt = (root:GetAttribute("TiredAt") or -99) :: number
	local center = Config.Center + (Config.ProneCenter - Config.Center) * drop
	local feet = root.Position.Y - center
	humanoid.AutoRotate = false
	humanoid.Jump = false
	humanoid.JumpHeight = 0 -- Roblox's own jump runs before this step and cannot be called back, so it gets no height

	-- 3. vaulting takes over completely
	if now < vaultEndsAt then
		local from, to = root:GetAttribute("VaultFrom") :: Vector3, root:GetAttribute("VaultTo") :: Vector3
		local peak = root:GetAttribute("VaultPeak") :: number
		shape(root, "Stand", 0, true)
		local span = (root:GetAttribute("VaultSpan") or Config.VaultSlow) :: number
		local t = math.clamp(1 - (vaultEndsAt - now - dt) / span, 0, 1)
		local along = math.clamp((t - 0.2) / 0.8, 0, 1)
		local y = if t < 0.4 then from.Y + (peak - from.Y) * math.sin(t / 0.4 * math.pi / 2) else peak + (to.Y - peak) * ((t - 0.4) / 0.6) ^ 2
		local spot = from:Lerp(to, along)
		root.CFrame = CFrame.new(spot.X, y, spot.Z) * root.CFrame.Rotation
		root.AssemblyLinearVelocity = Vector3.zero
		root:SetAttribute("Velocity", flat * ((root:GetAttribute("VaultSpeed") or Config.Aim) :: number))
		root:SetAttribute("Fall", 0)
		root:SetAttribute("AimBlend", toward((root:GetAttribute("AimBlend") or 0) :: number, 0, dt / Gun.stats(root).AimTime))
		return
	end

	-- landing takes speed away, more from higher up, and the legs need a moment
	local fall = (root:GetAttribute("Fall") or 0) :: number
	local heavy = math.max(((root:GetAttribute("Heavy") or 0) :: number) - Config.LandRecover * dt, 0)
	if not grounded then
		fall = math.max(fall, -root.AssemblyLinearVelocity.Y, 0.01)
	elseif fall > 0 then
		local keep = Momentum.landing(fall)
		velocity *= keep
		heavy = math.max(heavy, 1 - keep)
		root:SetAttribute("LandSpeed", fall)
		root:SetAttribute("LandedAt", now)
		fall = 0
	end

	-- 4. stance changes, only when there is room
	local sliding = stance == "Slide"
	if sliding and (now >= slideEndsAt or not grounded) then
		stance, sliding = "Crouch", false
	end
	-- down, or caught on something and not falling any more
	if stance == "Dive" and (grounded or (now - tookOffAt > 0.6 and math.abs(root.AssemblyLinearVelocity.Y) < 0.5)) then stance = "Prone" end
	local wanted = stance
	if stance == "Dive" then
		jump = false -- nothing to do but land
	elseif prone then
		wanted = if stance == "Prone" then "Crouch" else "Prone"
		if sprinting and grounded and velocity.Magnitude >= Config.DiveNeedsSpeed and stamina >= Config.DiveCost then wanted = "Dive" end
	elseif crouch then
		if sprinting and grounded and velocity.Magnitude >= Config.SlideNeedsSpeed and stamina >= Config.SlideCost and now >= slideEndsAt + Config.SlideCooldown then
			wanted = "Slide"
		else
			wanted = if stance == "Crouch" then "Stand" else "Crouch"
		end
	elseif stance ~= "Stand" and not sliding and (jump or ((if stance == "Prone" then sprintTapped else sprintHeld) and move.Y > 0.3 and stamina > Config.SprintMinimum)) then
		wanted, jump = "Stand", false
	end
	if wanted == "Prone" and not grounded then wanted = stance end
	if wanted == "Stand" and stance ~= "Stand" and not roomFor(root, feet, Config.RoomStand) then wanted = "Crouch" end
	if wanted == "Crouch" and stance == "Prone" and not roomFor(root, feet, Config.RoomCrouch) then wanted = "Prone" end
	if wanted == "Slide" and stance ~= "Slide" then
		slideEndsAt = now + Config.SlideTime
		stamina -= Config.SlideCost
		tiredAt = now
		root:SetAttribute("SlideDirection", velocity.Unit)
		sliding = true
	end
	if wanted == "Dive" and stance ~= "Dive" then
		tookOffAt, grounded = now, false
		stamina -= Config.DiveCost
		tiredAt = now
		velocity = velocity.Unit * Momentum.dive(velocity.Magnitude)
		root.AssemblyLinearVelocity = velocity
	end
	stance = wanted
	local diving = stance == "Dive"
	drop = toward(drop, if stance == "Prone" or diving then 1 else 0, dt / (if diving then Config.DiveDown elseif stance == "Prone" then Config.ProneDown else Config.ProneUp))
	local low = toward((root:GetAttribute("Low") or 0) :: number, if stance == "Crouch" then 1 else 0, dt / Config.CrouchTime)
	local slideBlend = toward((root:GetAttribute("SlideBlend") or 0) :: number, if sliding then 1 else 0, dt / 0.15)

	-- 5. aiming and leaning
	local aiming = state(context, "AimAction") == true and not diving and (drop == 0 or drop == 1) and (root:GetAttribute("ReloadEndsAt") or 0) == 0 and not Gun.swapping(root)
	sprinting = sprintHeld and grounded and drop == 0 and Rules.canSprint(stance, move.Y, stamina, aiming, sprinting)
	tactical = tacWanted and Rules.canTac(sprinting, stamina, tactical)
	if tacBefore and sprinting and not tactical then tacWanted = false end -- run out: tap twice again once rested
	local lean = 0
	if stance ~= "Prone" and not sliding and not sprinting and grounded and drop == 0 then
		if state(context, "LeanLeftAction") == true then lean -= 1 end
		if state(context, "LeanRightAction") == true then lean += 1 end
	end
	if lean ~= 0 then -- do not lean into a wall
		local head = root.Position + Vector3.new(0, 1.3, 0)
		local wall = workspace:Raycast(head, right * lean * (Config.LeanOffset + 0.5), raycastParams(root.Parent :: Instance))
		if wall then lean *= math.clamp((wall.Distance - 0.5) / Config.LeanOffset, 0, 1) end
	end
	local leaned = toward((root:GetAttribute("Lean") or 0) :: number, lean, dt / Config.LeanTime)

	-- 6. speed
	local top = if stance == "Prone" or drop > 0 then Config.Prone
		elseif stance == "Crouch" then Config.Crouch
		elseif aiming then Config.Aim
		elseif lean ~= 0 then Config.LeanWalk
		elseif tactical then Config.Tactical
		elseif sprinting then Config.Sprint
		else Config.Walk
	if sliding then
		local left = math.clamp((slideEndsAt - now) / Config.SlideTime, 0, 1)
		velocity = (root:GetAttribute("SlideDirection") :: Vector3) * (Config.SlideEnd + (Config.SlideStart - Config.SlideEnd) * left)
	else
		local wish = right * move.X + flat * move.Y
		if grounded then
			local running = velocity.Magnitude > Config.Walk
			velocity = Rules.approachVelocity(velocity, wish * top * (1 - 0.7 * heavy),
				if running then Config.SprintAccel else Config.Accel, if running then Config.SprintBrake else Config.Brake, dt)
		else
			velocity = Momentum.air(velocity, wish, dt)
		end
	end
	humanoid.WalkSpeed = math.round(velocity.Magnitude * 100) / 100 -- tiny rounding noise would be sent every step
	humanoid:Move(if velocity.Magnitude > 0.05 then velocity.Unit else Vector3.zero)

	-- 7. jump or vault
	local staminaFrom = now
	if jump and grounded and stance == "Stand" and drop == 0 and low == 0 then
		local to, peak = findVault(root, feet, flat)
		if to and peak then
			root:SetAttribute("VaultFrom", root.Position)
			root:SetAttribute("VaultTo", to)
			root:SetAttribute("VaultPeak", peak)
			-- the real speed, not the wanted one: pushing against the wall is not a run-up
			local real = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
			local span, out = Momentum.vault(math.min(real, velocity.Magnitude))
			root:SetAttribute("VaultSpan", span)
			root:SetAttribute("VaultSpeed", out)
			vaultEndsAt = now + span
			staminaFrom = vaultEndsAt -- no change until the climb is over
		elseif now >= jumpReadyAt and stamina >= Config.JumpCost then
			-- Humanoid jumps went almost twice as high as asked with this body, so set the speed ourselves
			tookOffAt = now
			stamina -= Config.JumpCost
			tiredAt = now
			jumpReadyAt = now + Config.JumpCooldown
		end
	end

	-- the legs would pull the body straight back to the floor, so hold the jump until it is clear of it
	local rising = now - tookOffAt
	if diving then
		-- a dive falls slower than a jump, so give back some of what the game's gravity is about to take
		local v = root.AssemblyLinearVelocity
		local up = if rising < Config.TakeOff then Momentum.rise(rising) else v.Y
		root.AssemblyLinearVelocity = Vector3.new(v.X, up + (workspace.Gravity - Config.DiveGravity) * dt, v.Z)
		if rising < Config.TakeOff then humanoid:ChangeState(Enum.HumanoidStateType.Freefall) end
	elseif rising < Config.TakeOff then
		local v = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(v.X, math.sqrt(2 * workspace.Gravity * Config.JumpHeight) - workspace.Gravity * rising, v.Z)
		humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	end
	root:SetAttribute("TookOffAt", tookOffAt)

	-- 8. stamina: only written when what it does changes, and worked out from then on
	if sprintedBefore and not sprinting then tiredAt = now end
	if sprinting ~= sprintedBefore or tactical ~= tacBefore or stamina ~= staminaBefore or staminaFrom ~= now then
		root:SetAttribute("Stamina", stamina)
		root:SetAttribute("StaminaAt", staminaFrom)
	end

	-- 9. how high the body rides, the solid cylinder, and which way it faces
	local solid = if drop > 0 or diving then Config.SolidProne elseif stance == "Stand" then Config.SolidStand else Config.SolidCrouch
	if math.abs(root.Size.Y - solid) > 0.01 then root.Size = Vector3.new(root.Size.X, solid, root.Size.Z) end
	humanoid.HipHeight = Config.Center + (Config.ProneCenter - Config.Center) * (if diving then 1 else drop) - solid / 2
	shape(root, stance, drop, now < vaultEndsAt)
	local facing = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if facing.Magnitude > 0.01 then
		local off = math.atan2(facing.Unit:Cross(flat).Y, facing.Unit:Dot(flat))
		local turn = math.clamp(off, -math.rad(Config.TurnRate) * dt, math.rad(Config.TurnRate) * dt)
		-- every step, even without a turn: Humanoid twists the body back toward where it faced before if we skip one
		root.CFrame = CFrame.new(root.Position) * CFrame.lookAlong(Vector3.zero, facing.Unit).Rotation * CFrame.Angles(0, turn, 0)
		root.AssemblyAngularVelocity = Vector3.zero
	end

	root:SetAttribute("Fall", fall)
	root:SetAttribute("Heavy", heavy)
	root:SetAttribute("Stance", stance)
	root:SetAttribute("Velocity", velocity)
	root:SetAttribute("Sprinting", sprinting)
	root:SetAttribute("Tactical", tactical)
	root:SetAttribute("TacWanted", tacWanted)
	root:SetAttribute("Drop", drop)
	root:SetAttribute("Low", low)
	root:SetAttribute("SlideBlend", slideBlend)
	root:SetAttribute("SlideEndsAt", slideEndsAt)
	root:SetAttribute("VaultEndsAt", vaultEndsAt)
	root:SetAttribute("JumpReadyAt", jumpReadyAt)
	root:SetAttribute("TiredAt", tiredAt)
	root:SetAttribute("Lean", leaned)
	root:SetAttribute("Aiming", aiming)
	root:SetAttribute("AimBlend", toward((root:GetAttribute("AimBlend") or 0) :: number, if aiming then 1 else 0, dt / Gun.stats(root).AimTime))
	if Sync.due(now, dt, Sync.PITCH_RATE) then root:SetAttribute("Pitch", math.round(math.asin(math.clamp(look.Y, -1, 1)) * 500) / 500) end
end

-- Roblox takes the edge of any thin roof for a ladder rung and climbs it. We have our own climbing, so that goes.
-- States are not shared between machines, so the server and every player do this.
function group.Start()
	local function onCharacter(character: Model)
		local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
		if humanoid then humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, false) end
	end
	local function onPlayer(player: Player)
		player.CharacterAdded:Connect(onCharacter)
		if player.Character then task.spawn(onCharacter, player.Character) end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do onPlayer(player) end
end

return group
