local Rig = require(script.Parent.Parent.Rig)
-- t: seconds, phase: advances with distance moved
return function(t, phase)
	local s = math.sin(phase)
	return { RightArm = Rig.arm(1, -70 * s + 10, 8), LeftArm = Rig.arm(-1, 70 * s + 10, 8),
		RightLeg = Rig.leg(1, 60 * s), LeftLeg = Rig.leg(-1, -60 * s), Bob = math.abs(math.cos(phase)) * 0.18, Lean = -14 }
end
