local Rig = require(script.Parent.Parent.Rig)
-- t: seconds, phase: advances with distance moved
return function(t, phase)
	local s = math.sin(phase)
	return { RightArm = Rig.arm(1, -35 * s, 4), LeftArm = Rig.arm(-1, 35 * s, 4),
		RightLeg = Rig.leg(1, 38 * s), LeftLeg = Rig.leg(-1, -38 * s), Bob = math.abs(math.cos(phase)) * 0.08, Lean = -3 }
end
