--!strict
-- Leg IK on top of the clips: feet meet the ground, stay planted while turning on the spot, and the body carries weight.
-- Looks only. Nothing here moves the player, the eye or the gun.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("Movement"))
local Rules = require(ReplicatedStorage:WaitForChild("Rules"):WaitForChild("FootingRules"))

local Footing = {}

local REACH = 1.4 -- how far above and below the standing level to look for ground
local SETTLE = 0.25 -- seconds of standing still before feet are planted, so the walk has faded out
local STEP_TIME, STEP_LIFT = 0.2, 0.22
local LAND_TIME = 0.4
local TOE = 0.5 -- from the ankle
local SIDES = { "Left", "Right" }

type Spot = { x: number, z: number, yaw: number }
type Foot = { offset: number, normal: Vector3, plant: Spot?, from: Spot?, step: number, slip: Spot }
export type State = {
	feet: { [string]: Foot }, on: number, still: number, air: boolean, fall: number, lastY: number?,
	land: number, landed: number, velocity: Vector3?, push: Vector3,
}

function Footing.new(): State
	local function foot(): Foot return { offset = 0, normal = Vector3.yAxis, plant = nil, from = nil, step = 1, slip = { x = 0, z = 0, yaw = 0 } } end
	return { feet = { Left = foot(), Right = foot() }, on = 0, still = 0, air = false, fall = 0, lastY = nil, land = 0, landed = 99, velocity = nil, push = Vector3.zero }
end

local function ease(from: number, to: number, speed: number, dt: number): number
	return from + (to - from) * (1 - math.exp(-speed * dt))
end

local function wrap(angle: number): number
	return (angle + math.pi) % (2 * math.pi) - math.pi
end

-- `feet` holds ankle frames relative to the root, as the clips want them. They are changed in place.
-- Returns how far to move the hips, and how to tip the body, both relative to the root.
function Footing.update(state: State, root: BasePart, feet: { [string]: CFrame }, upright: boolean, calm: number, dt: number): (number, CFrame)
	local level = root.Position.Y - Config.Center
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { root.Parent :: Instance }
	params.RespectCanCollide = true
	params.CollisionGroup = "Soldier"
	local function ground(x: number, z: number): (number?, Vector3)
		local hit = workspace:Raycast(Vector3.new(x, level + REACH, z), Vector3.new(0, -2 * REACH, 0), params)
		if not hit or hit.Normal.Y < 0.5 then return nil, Vector3.yAxis end
		return hit.Position.Y - level, hit.Normal
	end

	local velocity = (root:GetAttribute("Velocity") or Vector3.zero) :: Vector3
	local speed = velocity.Magnitude
	local _, yaw = root.CFrame:ToOrientation()

	-- where each foot goes: planted when still, otherwise where the clip has it
	state.still = if upright and speed < 0.3 and not state.air then state.still + dt else 0
	local want: { [string]: CFrame } = {}
	for _, side in SIDES do
		local foot = state.feet[side]
		local world = root.CFrame * feet[side]
		local here: Spot = { x = world.X, z = world.Z, yaw = yaw }
		if state.still > SETTLE then
			local plant = foot.plant or { x = here.x + foot.slip.x, z = here.z + foot.slip.z, yaw = here.yaw + foot.slip.yaw }
			foot.plant = plant
			local other = state.feet[if side == "Left" then "Right" else "Left"]
			local apart = math.sqrt((plant.x - here.x) ^ 2 + (plant.z - here.z) ^ 2)
			if foot.step >= 1 and other.step >= 1 and Rules.needsStep(apart, wrap(here.yaw - plant.yaw)) then
				foot.from, foot.step = plant, 0
			end
			if foot.step < 1 and foot.from then
				foot.step = math.min(foot.step + dt / STEP_TIME, 1)
				local t = foot.step * foot.step * (3 - 2 * foot.step)
				local from = foot.from
				plant = { x = from.x + (here.x - from.x) * t, z = from.z + (here.z - from.z) * t, yaw = from.yaw + wrap(here.yaw - from.yaw) * t }
				foot.plant = plant
			end
			foot.slip = { x = plant.x - here.x, z = plant.z - here.z, yaw = wrap(plant.yaw - here.yaw) }
		else
			-- let go smoothly
			foot.plant, foot.from, foot.step = nil, nil, 1
			local keep = math.exp(-14 * dt)
			foot.slip = { x = foot.slip.x * keep, z = foot.slip.z * keep, yaw = foot.slip.yaw * keep }
		end
		local lift = if foot.step < 1 then math.sin(foot.step * math.pi) * STEP_LIFT else 0
		want[side] = CFrame.new(world.X + foot.slip.x, world.Y + lift, world.Z + foot.slip.z) * CFrame.Angles(0, foot.slip.yaw, 0) * world.Rotation
	end

	-- find the ground
	local found: { [string]: number } = {}
	local under = ground(root.Position.X, root.Position.Z)
	local touching = under ~= nil and math.abs(under) < 0.6
	for _, side in SIDES do
		local at = want[side].Position
		local offset, normal = ground(at.X, at.Z)
		if offset and math.abs(offset) < 0.6 then touching = true end
		if state.still > 0 and (not offset or offset < -Rules.MAX_DROP) then
			-- standing over an edge: bring the foot in until there is something to stand on
			for _, t in { 0.35, 0.7, 1 } do
				local x, z = at.X + (root.Position.X - at.X) * t, at.Z + (root.Position.Z - at.Z) * t
				local nearer, slope = ground(x, z)
				if nearer and nearer >= -Rules.MAX_DROP then
					offset, normal = nearer, slope
					want[side] = want[side] + Vector3.new(x - at.X, 0, z - at.Z)
					break
				end
			end
		end
		-- the toe may already be over the next step up
		local spot, ahead = want[side].Position, want[side].LookVector * Vector3.new(1, 0, 1)
		if ahead.Magnitude > 0.1 then
			local toe = spot + ahead.Unit * TOE
			local higher = ground(toe.X, toe.Z)
			if higher and higher > (offset or -REACH) + 0.25 then offset, normal = higher, Vector3.yAxis end
		end
		found[side] = math.clamp(offset or -Rules.MAX_DROP, -Rules.MAX_DROP, 1)
		state.feet[side].normal = state.feet[side].normal:Lerp(normal, 1 - math.exp(-16 * dt))
	end

	-- falling and landing
	local fallSpeed = if state.lastY then (state.lastY - root.Position.Y) / dt else 0
	state.lastY = root.Position.Y
	local busy = time() < ((root:GetAttribute("VaultEndsAt") or -99) :: number) or time() - ((root:GetAttribute("TookOffAt") or -99) :: number) < 0.15
	local grounded = touching and not busy
	if not grounded then
		if state.air then state.fall = math.max(state.fall, fallSpeed) else state.fall = 0 end
		state.air = true
	elseif state.air then
		state.air = false
		state.land, state.landed = Rules.landing(math.min(state.fall, 200)), 0
	end
	state.landed += dt

	state.on = ease(state.on, if upright and grounded then 1 else 0, 14, dt)
	local on = state.on
	for _, side in SIDES do
		local foot = state.feet[side]
		foot.offset = ease(foot.offset, found[side], 20, dt)
	end
	local hips = Rules.hips(state.feet.Left.offset, state.feet.Right.offset) * on
	if state.landed < LAND_TIME and upright then hips -= state.land * math.sin(math.pi * (state.landed / LAND_TIME) ^ 0.6) end

	for _, side in SIDES do
		local foot = state.feet[side]
		local placed = want[side]
		local above = math.clamp((placed.Y - level - 0.2) / 0.5, 0, 1) -- a foot in the air hangs as the clip has it
		local tilt = CFrame.identity:Lerp(Rules.tilt(foot.normal), 1 - above)
		placed = CFrame.new(placed.Position + Vector3.new(0, foot.offset, 0)) * tilt * placed.Rotation
		feet[side] = feet[side]:Lerp(root.CFrame:ToObjectSpace(placed), on)
	end

	-- leaning into starts, stops and turns
	local change = if state.velocity then (velocity - state.velocity) / dt else Vector3.zero
	state.velocity = velocity
	if change.Magnitude > 60 then change = change.Unit * 60 end
	state.push = state.push:Lerp(if upright and grounded then change else Vector3.zero, 1 - math.exp(-9 * dt))
	local push = root.CFrame:VectorToObjectSpace(state.push) * calm
	return hips, CFrame.Angles(math.rad(math.clamp(push.Z * 0.16, -7, 7)), 0, -math.rad(math.clamp(push.X * 0.14, -6, 6)))
end

return Footing
