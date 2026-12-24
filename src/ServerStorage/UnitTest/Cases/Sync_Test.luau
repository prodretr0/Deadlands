return function(t)
	local expect = t.expect
	local Rules = require(game.ReplicatedStorage.Rules.SyncRules)
	local Movement = require(game.ReplicatedStorage.Rules.MovementRules)
	local Config = require(game.ReplicatedStorage.Config.Movement)
	local DT = 1 / 60

	t.test("stamina worked out from a start time matches counting it every step", function()
		local counted, tired = 100, 0
		for i = 1, 180 do counted = Movement.stamina(counted, true, 0, DT) end
		expect.near(Rules.stamina(100, 0, true, 0, 3), counted, 0.3)
		local from = counted
		for i = 1, 240 do counted = Movement.stamina(counted, false, i * DT, DT) end
		expect.near(Rules.stamina(from, 0, false, tired, 4), counted, 0.5)
	end)
	t.test("stamina stays between empty and full, and waits before coming back", function()
		expect.equal(Rules.stamina(50, 0, true, 0, 60), 0)
		expect.equal(Rules.stamina(50, 0, false, 0, 60), Config.StaminaMax)
		expect.equal(Rules.stamina(50, 0, false, 0, Config.StaminaRest * 0.9), 50)
	end)
	t.test("a start time in the future means nothing changes yet", function()
		expect.equal(Rules.stamina(50, 5, true, 0, 4), 50)
	end)
	t.test("a value sent 20 times a second goes out 20 times", function()
		local sent = 0
		for i = 1, 600 do if Rules.due(i * DT, DT, 20) then sent += 1 end end
		expect.near(sent, 200, 1)
	end)
	t.test("soldiers far away or out of view are posed less often", function()
		expect.equal(Rules.detail(20, true), 1)
		expect.equal(Rules.detail(20, false), 1)
		expect.truthy(Rules.detail(200, true) > 1)
		expect.truthy(Rules.detail(100, false) > Rules.detail(100, true))
	end)
end
