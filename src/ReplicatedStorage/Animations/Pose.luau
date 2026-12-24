--!strict
-- The body pose maths shared by the animator (what you see) and the hitboxes (what you can hit).
-- Change a number here and both follow, so they cannot drift apart.
local Rig = require(script.Parent:WaitForChild("Rig"))

local Pose = {}

local SLIDE_LEAN = math.rad(22)
local RUN_LEAN = math.rad(-14)
local PITCH_LIMIT = 1.1

export type State = {
	crouch: number, -- 0 to 1
	slide: number, -- 0 to 1
	pitch: number, -- radians, up is positive
	sprinting: boolean,
	armed: boolean,
	oneHanded: boolean,
	dual: boolean,
}

-- How far the body sinks below its standing height.
function Pose.drop(crouch: number, slide: number): number
	return 0.7 * crouch + 1.2 * slide
end

function Pose.lean(baseLean: number, slide: number, pitch: number): number
	return baseLean + SLIDE_LEAN * slide + pitch * 0.6
end

function Pose.pitch(value: number, canAim: boolean): number
	if not canAim or value ~= value then return 0 end
	return math.clamp(value, -PITCH_LIMIT, PITCH_LIMIT)
end

-- Torso relative to the root part.
function Pose.torso(drop: number, lean: number): CFrame
	return CFrame.new(0, -drop - 1, 0) * CFrame.Angles(lean, 0, 0) * CFrame.new(0, 1, 0)
end

-- Keeps the legs under the body when the torso tilts.
function Pose.level(lean: number): CFrame
	return CFrame.new(0, -1, 0) * CFrame.Angles(-lean, 0, 0) * CFrame.new(0, 1, 0)
end

-- Head relative to the torso.
function Pose.neck(pitch: number): CFrame
	return CFrame.new(0, 1.5, 0) * CFrame.Angles(pitch * 0.4, 0, 0)
end

function Pose.legs(crouch: number, slide: number, step: number): (CFrame, CFrame)
	return Rig.leg(1, 50 * crouch + 70 * slide + step), Rig.leg(-1, -50 * crouch + 55 * slide - step)
end

function Pose.mirror(cf: CFrame): CFrame
	local x, y, z, a, b, c, d, e, f, g, h, i = cf:GetComponents()
	return CFrame.new(-x, y, z, a, -b, -c, -d, e, f, -g, h, i)
end

-- Reads a fighter's replicated state. The same attributes drive the animator.
function Pose.read(root: BasePart, weapon: any): State
	local sliding = root:GetAttribute("Sliding") == true
	local sprinting = root:GetAttribute("Sprinting") == true
	local armed = root:GetAttribute("Holstered") ~= true
	return {
		crouch = if root:GetAttribute("Crouching") == true then 1 else 0,
		slide = if sliding then 1 else 0,
		pitch = Pose.pitch(tonumber(root:GetAttribute("AimPitch")) or 0, armed and not sprinting and not sliding),
		sprinting = sprinting,
		armed = armed,
		oneHanded = weapon ~= nil and weapon.OneHanded == true,
		dual = weapon ~= nil and weapon.Dual == true,
	}
end

-- Where every body part is, relative to the root part. Walk cycles are left out on purpose.
function Pose.parts(state: State): { [string]: CFrame }
	local lean = Pose.lean(if state.sprinting then RUN_LEAN else 0, state.slide, state.pitch)
	local torso = Pose.torso(Pose.drop(state.crouch, state.slide), lean)
	local level = Pose.level(lean)
	local rightLeg, leftLeg = Pose.legs(state.crouch, state.slide, 0)
	local rightArm, leftArm = Rig.arm(1, 0), Rig.arm(-1, 0)
	if state.armed then
		rightArm = Rig.arm(1, if state.sprinting then 58 else 90)
		if state.dual then
			leftArm = Pose.mirror(rightArm)
		elseif not state.oneHanded then
			leftArm = Rig.support(if state.sprinting then -0.55 else 0.2)
		end
	end
	return {
		Head = torso * Pose.neck(state.pitch),
		Torso = torso,
		["Right Arm"] = torso * rightArm,
		["Left Arm"] = torso * leftArm,
		["Right Leg"] = torso * level * rightLeg,
		["Left Leg"] = torso * level * leftLeg,
	}
end

return Pose
