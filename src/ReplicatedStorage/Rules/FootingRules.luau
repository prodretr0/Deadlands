--!strict
-- Choices about feet and balance, with no game state. Used by Simulation.Footing.
local Rules = {}

Rules.MAX_DROP = 0.35 -- studs the hips may sink. The eye stays put, so more would hide the head from others unfairly.
Rules.MAX_TILT = 35 -- degrees
Rules.MAX_LANDING = 0.5

-- How far the hips sink so the lower foot reaches.
function Rules.hips(left: number, right: number): number
	return math.clamp(math.min(left, right), -Rules.MAX_DROP, 0)
end

-- Turns something flat so it lies on a surface.
function Rules.tilt(normal: Vector3): CFrame
	local angle = math.min(math.acos(math.clamp(normal.Unit.Y, -1, 1)), math.rad(Rules.MAX_TILT))
	local axis = Vector3.yAxis:Cross(normal)
	if axis.Magnitude < 1e-4 then return CFrame.identity end
	return CFrame.fromAxisAngle(axis.Unit, angle)
end

function Rules.needsStep(distance: number, twist: number): boolean
	return distance > 0.4 or math.abs(twist) > math.rad(32)
end

-- How far the knees give after a fall, from the falling speed.
function Rules.landing(speed: number): number
	return math.clamp((speed - 10) / 100, 0, Rules.MAX_LANDING)
end

return Rules
