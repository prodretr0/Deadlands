local Rig = require(script.Parent.Parent.Rig)
-- t: seconds, phase: advances with distance moved
return function(t, phase)
	local breathe = math.sin(t * 2)
	return { RightArm = Rig.arm(1, 90 + breathe * 1.2), LeftArm = Rig.support(0.2 + breathe * 0.02),
		RightLeg = Rig.leg(1, -5), LeftLeg = Rig.leg(-1, 8), Bob = breathe * 0.02, Lean = 0 }
end
