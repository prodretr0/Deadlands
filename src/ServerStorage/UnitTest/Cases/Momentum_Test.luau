return function(t)
	local expect = t.expect
	local Rules = require(game.ReplicatedStorage.Rules.MomentumRules)
	local Config = require(game.ReplicatedStorage.Config.Movement)
	local DT = 1 / 60

	t.test("a sprint jump keeps its speed in the air", function()
		local v = Vector3.new(0, 0, -Config.Sprint)
		for _ = 1, 30 do v = Rules.air(v, Vector3.zero, DT) end
		expect.near(v.Magnitude, Config.Sprint, 1e-3)
		for _ = 1, 30 do v = Rules.air(v, Vector3.new(0, 0, -1), DT) end
		expect.near(v.Magnitude, Config.Sprint, 1e-3)
	end)
	t.test("steering in the air is weak and never adds speed past walking", function()
		local v = Rules.air(Vector3.new(0, 0, -Config.Sprint), Vector3.new(1, 0, 0), 0.3)
		expect.truthy(v.X > 1 and v.X < 6)
		expect.truthy(v.Magnitude <= Config.Sprint + 1e-3)
		local still = Vector3.zero
		for _ = 1, 600 do still = Rules.air(still, Vector3.new(1, 0, 0), DT) end
		expect.near(still.Magnitude, Config.Walk, 1e-3)
	end)
	t.test("steps down cost nothing, a jump a little, a long fall a lot", function()
		expect.equal(Rules.landing(15), 1)
		expect.truthy(Rules.landing(25) > 0.85 and Rules.landing(25) < 0.95)
		expect.truthy(Rules.landing(70) < 0.5)
		expect.equal(Rules.landing(500), Config.LandKeepLeast)
	end)
	t.test("running at a wall climbs it faster and carries speed over", function()
		local slowTime, slowOut = Rules.vault(0)
		local fastTime, fastOut = Rules.vault(Config.Sprint)
		expect.truthy(fastTime < slowTime)
		expect.near(slowOut, Config.Aim, 1e-3)
		expect.near(fastOut, Config.Sprint * Config.VaultKeep, 1e-3)
	end)
end
