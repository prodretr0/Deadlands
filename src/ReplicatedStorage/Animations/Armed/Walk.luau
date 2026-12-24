local Rig = require(script.Parent.Parent.Rig)
-- t: seconds, phase: advances with distance moved
return function(t, phase)
	local s = math.sin(phase)
	return { RightArm = Rig.arm(1, 90 + math.cos(phase * 2) * 3), LeftArm = Rig.support(0.2),
		RightLeg = Rig.leg(1, 36 * s), LeftLeg = Rig.leg(-1, -36 * s), Bob = math.abs(math.cos(phase)) * 0.07, Lean = -4 }
end
