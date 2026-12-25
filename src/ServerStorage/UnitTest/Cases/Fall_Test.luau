return function(t)
	local expect = t.expect
	local R = require(game.ReplicatedStorage.Rules.FallRules)
	t.test("knows an arm, a leg, the body and the head apart", function()
		expect.equal(R.kind("LeftLowerArm"), "Arm")
		expect.equal(R.kind("RightFoot"), "Leg")
		expect.equal(R.kind("UpperTorso"), "Body")
		expect.equal(R.kind("Neck"), "Head")
		expect.equal(R.kind("LeftEyelid"), "Head")
		expect.equal(R.kind(nil), "None")
		expect.equal(R.side("LeftUpperLeg"), -1)
		expect.equal(R.side("RightHand"), 1)
		expect.equal(R.side("UpperTorso"), 0)
	end)
	t.test("a head hit drops at once, others fight and then give out", function()
		expect.equal(R.support("Head", 0), 0)
		expect.equal(R.strength("Head", 0.2), 0)
		for _, kind in { "Body", "Arm", "Leg", "None" } do
			expect.truthy(R.support(kind, 0) >= 0.8)
			expect.equal(R.support(kind, R.fight(kind)), 0)
			expect.near(R.strength(kind, 0), 1, 1e-6)
			expect.near(R.strength(kind, R.fight(kind)), 1, 0.01)
			expect.equal(R.strength(kind, R.fight(kind) + 2), 0)
		end
	end)
	t.test("strength and support only ever go down", function()
		for _, kind in { "Head", "Body", "Arm", "Leg", "None" } do
			local strong, held = 1, 1
			for i = 0, 200 do
				local a, b = R.strength(kind, i / 50), R.support(kind, i / 50)
				expect.truthy(a <= strong + 1e-9 and b <= held + 1e-9)
				strong, held = a, b
			end
		end
	end)
	t.test("an old wound is forgotten, a burst counts as one", function()
		expect.equal(R.isFirst(10, nil), true)
		expect.equal(R.isFirst(10, 9.9), false)
		expect.equal(R.isFirst(10, 5), true)
	end)
end
