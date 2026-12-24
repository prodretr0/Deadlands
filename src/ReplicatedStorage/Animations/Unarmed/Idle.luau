local Rig = require(script.Parent.Parent.Rig)
-- t: seconds, phase: advances with distance moved
return function(t, phase)
	local breathe = math.sin(t * 2)
	return { RightArm = Rig.arm(1, 0, 4 + breathe * 2), LeftArm = Rig.arm(-1, 0, 4 + breathe * 2),
		RightLeg = Rig.leg(1, 0), LeftLeg = Rig.leg(-1, 0), Bob = breathe * 0.03, Lean = 0 }
end
