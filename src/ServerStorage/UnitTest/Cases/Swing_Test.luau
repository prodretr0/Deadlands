return function(t)
	local expect = t.expect
	local Body = require(game.ReplicatedStorage.Simulation.Body)

	t.test("the free arm's elbow never flips as it swings", function()
		-- an arm held a little away from the body, from behind the hip to straight ahead, a degree at a time
		local last, most = nil :: Vector3?, 0
		for degrees = -40, 90 do
			local angle = math.rad(degrees)
			local hand = Vector3.new(-0.5, -math.cos(angle), -math.sin(angle)) * 1.4
			local _, lower = Body.arm(Vector3.zero, hand, -1, Body.behind(Vector3.zero, hand, Vector3.xAxis))
			if last then most = math.max(most, (lower.Position - last).Magnitude) end
			last = lower.Position
		end
		expect.truthy(most < 0.05)
	end)
	t.test("the free hand keeps its distance from the shoulder", function()
		for i = -10, 10 do expect.near(Body.freeHand(Vector3.zero, CFrame.identity, 20, i / 10).Magnitude, 1.56, 0.03) end
	end)
	t.test("the elbow points back when the arm hangs down", function()
		expect.truthy(Body.behind(Vector3.zero, -Vector3.yAxis, Vector3.xAxis).Z > 0.9)
	end)
end
