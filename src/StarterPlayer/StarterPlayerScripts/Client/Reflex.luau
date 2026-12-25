--!strict
-- What a body still tries to do while it falls: step to keep its balance, hold the wound, reach for the ground.
-- Every joint has a muscle, a weak motor that turns it toward a pose worked out each frame. Physics does the rest.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rules = require(ReplicatedStorage:WaitForChild("Rules"):WaitForChild("FallRules"))
local Body = require(ReplicatedStorage:WaitForChild("Simulation"):WaitForChild("Body"))

local Reflex = {}

type Muscle = { align: AlignOrientation, target: Attachment, home: CFrame, most: number, set: number }
type Foot = { at: Vector3, from: Vector3, since: number? }
export type State = {
	kind: string, side: number, born: number, muscles: { [string]: Muscle }, parts: { [string]: BasePart },
	wound: BasePart?, spot: Vector3, way: Vector3, facing: CFrame, weight: number, stand: number, floor: number?,
	carry: AlignPosition, upright: AlignOrientation, drag: VectorForce, feet: { [string]: Foot }, low: boolean, done: boolean, seed: number,
}

-- each joint, and the most its muscle can turn
local JOINTS: { [string]: { any } } = {
	Waist = { "LowerTorso", "UpperTorso", 1500 }, Neck = { "UpperTorso", "Neck", 200 }, Head = { "Neck", "Head", 120 },
	LeftHip = { "LowerTorso", "LeftUpperLeg", 700 }, LeftKnee = { "LeftUpperLeg", "LeftLowerLeg", 450 }, LeftAnkle = { "LeftLowerLeg", "LeftFoot", 60 },
	RightHip = { "LowerTorso", "RightUpperLeg", 700 }, RightKnee = { "RightUpperLeg", "RightLowerLeg", 450 }, RightAnkle = { "RightLowerLeg", "RightFoot", 60 },
	LeftShoulder = { "UpperTorso", "LeftUpperArm", 320 }, LeftElbow = { "LeftUpperArm", "LeftLowerArm", 200 },
	RightShoulder = { "UpperTorso", "RightUpperArm", 320 }, RightElbow = { "RightUpperArm", "RightLowerArm", 200 },
}
local STEP, STRIDE = 0.24, 0.5 -- seconds for one stumbling step, and how far off balance a foot may be before it moves
local UPRIGHT, QUICK = 1800, 28

local function flat(v: Vector3): Vector3 return Vector3.new(v.X, 0, v.Z) end

-- Call while the joints still exist. `spot` is on the wounded part, `way` the bullet's direction.
function Reflex.new(copy: Model, part: string?, spot: Vector3, way: Vector3, killer: string?, low: boolean, gravity: number): State?
	local muscles, parts = {}, {}
	for name, spec in JOINTS do
		local a, b = copy:FindFirstChild(spec[1]) :: BasePart?, copy:FindFirstChild(spec[2]) :: BasePart?
		local joint = a and a:FindFirstChild(spec[2])
		if not a or not b or not joint or not joint:IsA("Motor6D") then return nil end
		parts[spec[1]], parts[spec[2]] = a, b
		local on, target = Instance.new("Attachment"), Instance.new("Attachment")
		on.Name, target.Name = "MuscleEnd", "MuscleGoal"
		on.CFrame = joint.C1
		target.CFrame = a.CFrame:ToObjectSpace(b.CFrame * joint.C1)
		on.Parent, target.Parent = b, a
		local align = Instance.new("AlignOrientation")
		align.Attachment0, align.Attachment1 = on, target
		align.ReactionTorqueEnabled, align.Responsiveness, align.MaxTorque = true, QUICK, spec[3]
		align.Parent = b
		muscles[name] = { align = align, target = target, home = joint.C0, most = spec[3], set = spec[3] }
	end
	local hips = parts.LowerTorso
	local middle = Instance.new("Attachment")
	middle.Parent = hips
	local carry = Instance.new("AlignPosition") -- the legs, holding the hips up
	carry.Mode, carry.Attachment0, carry.ForceLimitMode = Enum.PositionAlignmentMode.OneAttachment, middle, Enum.ForceLimitMode.PerAxis
	carry.ForceRelativeTo, carry.MaxAxesForce, carry.Responsiveness = Enum.ActuatorRelativeTo.World, Vector3.zero, 18
	carry.Position = hips.Position
	carry.Parent = hips
	local upright = Instance.new("AlignOrientation") -- balance
	upright.Mode, upright.Attachment0, upright.Responsiveness, upright.MaxTorque = Enum.OrientationAlignmentMode.OneAttachment, middle, 12, 0
	upright.CFrame = hips.CFrame.Rotation
	upright.Parent = hips
	local drag = Instance.new("VectorForce") -- feet on the floor slow the body down
	drag.Attachment0, drag.RelativeTo, drag.ApplyAtCenterOfMass, drag.Force = middle, Enum.ActuatorRelativeTo.World, true, Vector3.zero
	drag.Parent = hips
	local feet = {}
	for _, side in { "Left", "Right" } do feet[side] = { at = parts[side .. "Foot"].Position, from = parts[side .. "Foot"].Position } end
	local kind = Rules.kind(part)
	if Rules.kind(killer) == "Head" then kind = "Head" end -- wherever it began, that ends it
	local wound = if part then copy:FindFirstChild(part) :: BasePart? else nil
	local forward = flat(hips.CFrame.LookVector)
	local push = flat(way)
	return {
		kind = kind, side = Rules.side(part), born = os.clock(), muscles = muscles, parts = parts,
		wound = wound, spot = spot, way = if push.Magnitude > 0.05 then push.Unit else forward.Unit,
		facing = CFrame.lookAlong(Vector3.zero, if forward.Magnitude > 0.05 then forward else Vector3.zAxis),
		weight = gravity, stand = 0, floor = nil, carry = carry, upright = upright, drag = drag, feet = feet, low = low, done = false, seed = math.random() * 10,
	}
end

-- Call once the body is loose, when the parts have their weight.
function Reflex.begin(self: State)
	local mass = 0
	for _, part in self.parts do mass += part.AssemblyMass end
	self.weight *= mass
end

local function aim(self: State, name: string, frame: CFrame)
	self.muscles[name].target.WorldCFrame = frame
end

local function legs(self: State, age: number, share: number, power: { [string]: number })
	local hips = self.parts.LowerTorso
	local floor, speed = self.floor, flat(hips.AssemblyLinearVelocity)
	for index, side in { "Left", "Right" } do
		local sign = if index == 1 then -1 else 1
		local joint = hips.CFrame * self.muscles[side .. "Hip"].home
		if self.kind == "Leg" and self.side == sign then -- this one no longer holds
			for _, name in { "Hip", "Knee", "Ankle" } do power[side .. name] = 0.12 end
		end
		if share > 0.05 and floor then
			local foot = self.feet[side]
			local other = self.feet[if index == 1 then "Right" else "Left"]
			local under = flat(hips.Position) + self.facing.RightVector * 0.34 * sign + speed * 0.2
			local want = Vector3.new(under.X, floor + 0.2, under.Z)
			if foot.since then
				local k = (age - foot.since) / STEP
				foot.at = foot.from:Lerp(want, math.clamp(k, 0, 1)) + Vector3.new(0, 0.45 * math.sin(math.pi * math.clamp(k, 0, 1)), 0)
				if k >= 1 then foot.since = nil end
			elseif not other.since and flat(foot.at - want).Magnitude > STRIDE then
				foot.from, foot.since = foot.at, age
			end
			local thigh, shin = Body.bend(joint.Position, foot.at, Body.LEG.upper, Body.LEG.lower, hips.CFrame.RightVector:Cross(foot.at - joint.Position))
			aim(self, side .. "Hip", thigh)
			aim(self, side .. "Knee", shin)
			aim(self, side .. "Ankle", self.facing + foot.at)
		else -- down: knees draw up, one more than the other, and move a little
			local pull = 0.55 + 0.25 * sign * self.way:Dot(self.facing.RightVector) + 0.2 * math.sin(age * 2.6 + self.seed + index * 2)
			aim(self, side .. "Hip", joint * CFrame.Angles(math.rad(55) * pull, 0, math.rad(6) * sign))
			aim(self, side .. "Knee", self.parts[side .. "UpperLeg"].CFrame * self.muscles[side .. "Knee"].home * CFrame.Angles(math.rad(-85) * pull, 0, 0))
			self.muscles[side .. "Ankle"].target.CFrame = self.muscles[side .. "Ankle"].home
		end
	end
end

local function arms(self: State, age: number, share: number, power: { [string]: number })
	local chest = self.parts.UpperTorso
	local floor = self.floor
	local falling = not self.low and share < 0.45 and (floor == nil or chest.Position.Y - floor > 0.9)
	local lean = flat(chest.CFrame.UpVector)
	local toward = if lean.Magnitude > 0.2 then lean.Unit else self.way
	local wound = self.wound
	local spot = if wound then wound.CFrame:PointToWorldSpace(self.spot) else nil
	for index, side in { "Left", "Right" } do
		local sign = if index == 1 then -1 else 1
		local shoulder = (chest.CFrame * self.muscles[side .. "Shoulder"].home).Position
		local hurt = self.kind == "Arm" and self.side == sign
		if hurt then -- hangs
			power[side .. "Shoulder"], power[side .. "Elbow"] = 0.1, 0.1
			continue
		end
		-- one hand goes to the wound, the second a moment later. For a leg, only the one on that side.
		local late = if self.kind == "Body" and chest.CFrame:PointToObjectSpace(spot or chest.Position).X * sign < 0 then 0.35 else 0.1
		local holds = spot ~= nil and age > late and (self.kind ~= "Leg" or self.side == sign) and self.kind ~= "Head"
		local braces = falling and floor ~= nil and (not holds or late > 0.2 or self.kind == "Leg")
		local hand: Vector3
		if braces then
			local under = flat(chest.Position) + toward * 1.3 + chest.CFrame.RightVector * 0.45 * sign
			hand = Vector3.new(under.X, (floor :: number) + 0.1, under.Z)
		elseif holds then
			hand = (spot :: Vector3) + chest.CFrame.LookVector * 0.12 + Vector3.new(0, 0.05 * math.sin(age * 9 + index), 0)
		else -- thrown out for balance, waving as the body sways
			local wave = math.sin(age * 7 + self.seed + index * 1.7)
			hand = shoulder + chest.CFrame:VectorToWorldSpace(Vector3.new(1.05 * sign, -0.35 + 0.35 * wave, -0.55)) - self.way * 0.3
		end
		if (hand - shoulder).Magnitude > 0.05 then
			local upper, lower = Body.arm(shoulder, hand, sign, chest.CFrame:VectorToWorldSpace(Vector3.new(0.7 * sign, -1, 0.35)))
			aim(self, side .. "Shoulder", upper)
			aim(self, side .. "Elbow", lower)
		end
	end
end

function Reflex.update(self: State)
	if self.done then return end
	local age = os.clock() - self.born
	local strength = Rules.strength(self.kind, age)
	if strength <= 0 then -- gone. Nothing left to work out.
		self.done = true
		for _, muscle in self.muscles do muscle.align.Enabled = false end
		self.carry.Enabled, self.upright.Enabled, self.drag.Enabled = false, false, false
		return
	end
	local hips, chest = self.parts.LowerTorso, self.parts.UpperTorso
	local params = RaycastParams.new()
	params.CollisionGroup, params.RespectCanCollide = "Soldier", true
	local skip = {}
	for _, player in game:GetService("Players"):GetPlayers() do if player.Character then table.insert(skip, player.Character) end end
	params.FilterDescendantsInstances = skip
	local ground = workspace:Raycast(hips.Position, Vector3.new(0, -3.6, 0), params)
	self.floor = if ground then ground.Position.Y else nil
	local share = if ground and not self.low then Rules.support(self.kind, age) else 0
	if ground and self.stand == 0 then self.stand = hips.Position.Y - ground.Position.Y end

	-- the legs give slowly, and the body goes over the way the bullet pushed it
	local fight = math.max(Rules.fight(self.kind), 0.1)
	local over = self.way
	if self.kind == "Leg" then over = (self.way * 0.6 + self.facing.RightVector * self.side).Unit end
	local tilt = math.rad(8) + math.rad(62) * math.clamp(age / fight, 0, 1) ^ 2
	self.carry.MaxAxesForce = Vector3.new(0, self.weight * 1.6 * share, 0)
	self.carry.Position = Vector3.new(0, (self.floor or hips.Position.Y) + self.stand * (0.35 + 0.65 * share), 0)
	self.upright.MaxTorque = UPRIGHT * share
	self.upright.CFrame = CFrame.fromAxisAngle(Vector3.yAxis:Cross(over), tilt) * self.facing
	self.drag.Force = -flat(chest.AssemblyLinearVelocity) * self.weight * 0.018 * share

	-- the chest folds over a wound in front, and arches away from one in the back.
	-- Hit in the belly, it stays folded. Hit in the chest, it lets go as the legs do, and goes over with the bullet.
	local power: { [string]: number } = {}
	local fold = CFrame.identity
	if self.wound and self.kind == "Body" then
		local at = chest.CFrame:PointToObjectSpace(self.wound.CFrame:PointToWorldSpace(self.spot))
		local toward = Vector3.new(at.X, 0, at.Z)
		if toward.Magnitude > 0.05 then
			local deep = math.rad(if at.Z > 0 then 20 else 38) * math.min(age / 0.25, 1) * (1 + 0.2 * math.sin(age * 3.4 + self.seed))
			if self.wound == chest then deep *= 0.6 * share end
			fold = CFrame.fromAxisAngle(Vector3.yAxis:Cross(toward.Unit), deep)
		end
	end
	self.muscles.Waist.target.CFrame = self.muscles.Waist.home * fold
	legs(self, age, share, power)
	arms(self, age, share, power)
	for name, muscle in self.muscles do
		local most = muscle.most * strength * (power[name] or 1)
		if math.abs(most - muscle.set) > muscle.most * 0.02 then
			muscle.set, muscle.align.MaxTorque = most, most
		end
	end
end

return Reflex
