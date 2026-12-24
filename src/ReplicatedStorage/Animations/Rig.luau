-- Helpers for R6 poses. Each limb CFrame is relative to the torso.
local Rig = {}
local function rad(d) return math.rad(d) end
-- forward: swing toward the front; side: swing out from the body
function Rig.arm(x, forward, side)
	return CFrame.new(1.5 * x, 0.5, 0) * CFrame.Angles(rad(forward), 0, rad((side or 0) * x)) * CFrame.new(0, -0.5, 0)
end
function Rig.leg(x, forward)
	return CFrame.new(0.5 * x, -1, 0) * CFrame.Angles(rad(forward), 0, 0) * CFrame.new(0, -1, 0)
end
-- left arm reaching across to the front of a two-handed gun
function Rig.support(height)
	local start = Vector3.new(-1.1, 0.4, -0.3)
	local direction = (Vector3.new(1.1, height, -1.7) - start).Unit
	local center = start + direction
	return CFrame.lookAt(center, center + direction) * CFrame.Angles(rad(90), 0, 0)
end
return Rig
