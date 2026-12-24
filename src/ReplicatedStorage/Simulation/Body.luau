--!strict
-- The soldier's skeleton: where the eyes are, and how to bend arms and legs to reach a point.
-- Every joint in this rig has straight axes except Head, whose C0 is turned.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("Movement"))

local Body = {}

local function number(root: Instance, name: string): number
	return (root:GetAttribute(name) or 0) :: number
end

-- Eye position relative to HumanoidRootPart. The server, the camera and the gun all use this one.
function Body.eyeLocal(root: Instance): Vector3
	local low, slide, drop, lean = number(root, "Low"), number(root, "SlideBlend"), number(root, "Drop"), number(root, "Lean")
	local y = 1.6 - (0.6 + Config.CrouchDepth) * low
	y += (0.1 - y) * slide
	y += (0.4 - y) * drop
	local z = -0.3 - 1.1 * drop
	return Vector3.new(lean * Config.LeanOffset, y - math.abs(lean) * 0.12, z)
end

-- `look` is where the player looks. The body can lag behind it on a fast turn, the eye does not.
function Body.eye(root: BasePart, look: Vector3): Vector3
	local turned = CFrame.Angles(0, math.atan2(-look.X, -look.Z), 0)
	return root.Position + turned * Body.eyeLocal(root)
end

-- How far into climbing a wall, 0 to 1 and back to 0.
function Body.climb(root: Instance): number
	local span, left = number(root, "VaultSpan"), number(root, "VaultEndsAt") - time()
	if span <= 0 or left <= 0 then return 0 end
	return math.sin(math.pi * math.clamp(1 - left / span, 0, 1))
end

-- A frame at `from` whose down axis points at `to`. `hinge` is roughly the axis the limb bends around.
local function bone(from: Vector3, to: Vector3, hinge: Vector3): CFrame
	local y = (from - to).Unit
	local z = hinge:Cross(y)
	z = if z.Magnitude > 1e-3 then z.Unit else Vector3.zAxis
	return CFrame.fromMatrix(from, y:Cross(z), y, z)
end

-- Bends a two-part limb from `from` to `to`, with the middle joint pushed toward `pole`.
function Body.bend(from: Vector3, to: Vector3, upper: number, lower: number, pole: Vector3): (CFrame, CFrame, Vector3)
	local reach = to - from
	local distance = math.clamp(reach.Magnitude, math.abs(upper - lower) + 0.02, upper + lower - 0.01)
	local dir = if reach.Magnitude > 1e-3 then reach.Unit else -Vector3.yAxis
	local side = pole - dir * pole:Dot(dir)
	side = if side.Magnitude > 1e-3 then side.Unit else Vector3.zAxis
	local along = (upper * upper - lower * lower + distance * distance) / (2 * distance)
	local out = math.sqrt(math.max(upper * upper - along * along, 0))
	local middle = from + dir * along + side * out
	return bone(from, middle, dir:Cross(side)), bone(middle, from + dir * distance, dir:Cross(side)), middle
end

Body.LEG = { upper = 1.196, lower = 1.224 }
Body.ARM = { upper = 0.918, lower = 1.15, side = 0.18 }

-- Where the elbow of a swinging arm goes: behind it, whichever way the arm points. `across` is the body's right.
function Body.behind(shoulder: Vector3, hand: Vector3, across: Vector3): Vector3
	return (hand - shoulder).Unit:Cross(across)
end

-- The left hand of a swinging arm, on an arc round the shoulder so the elbow keeps its bend.
-- `swing` is 1 forward, -1 back. `middle` is the angle halfway, in degrees up from hanging straight down.
function Body.freeHand(shoulder: Vector3, level: CFrame, middle: number, swing: number): Vector3
	local angle = math.rad(middle + 48 * swing)
	return shoulder + level:VectorToWorldSpace(Vector3.new(0.1 + 0.12 * swing, -math.cos(angle), -math.sin(angle)) * 1.55)
end

-- Arms hang a little outside the shoulder joint, so the elbow is found twice to allow for it.
-- Returns frames at the shoulder and elbow joints.
function Body.arm(shoulder: Vector3, hand: Vector3, sign: number, pole: Vector3): (CFrame, CFrame)
	local from = shoulder
	local frame: CFrame
	for _ = 1, 2 do
		-- arms bend the other way to legs, so flip to keep the elbow facing back
		local upper = Body.bend(from, hand, Body.ARM.upper, Body.ARM.lower, pole)
		frame = upper * CFrame.Angles(0, math.pi, 0)
		from = shoulder + frame.RightVector * Body.ARM.side * sign
	end
	frame = frame.Rotation + shoulder
	local elbow = frame:PointToWorldSpace(Vector3.new(Body.ARM.side * sign, -Body.ARM.upper, 0))
	return frame, bone(elbow, hand, frame.RightVector)
end

return Body
