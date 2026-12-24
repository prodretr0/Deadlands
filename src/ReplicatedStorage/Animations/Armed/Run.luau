local Rig = require(script.Parent.Parent.Rig)
-- t: seconds, phase: advances with distance moved
return function(t, phase)
	local s = math.sin(phase)
	-- gun lowered and pumping while sprinting
	return { RightArm = Rig.arm(1, 58 + s * 10), LeftArm = Rig.support(-0.55 + s * 0.15),
		RightLeg = Rig.leg(1, 58 * s), LeftLeg = Rig.leg(-1, -58 * s), Bob = math.abs(math.cos(phase)) * 0.16, Lean = -14 }
end
