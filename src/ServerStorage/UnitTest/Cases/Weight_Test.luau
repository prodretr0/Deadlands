return function(t)
	local expect = t.expect
	local Weight = require(game.StarterPlayer.StarterPlayerScripts.Client.Weight)

	t.test("a frame that takes no time does not break the camera for good", function()
		local root = Instance.new("Part")
		root:SetAttribute("Velocity", Vector3.zero)
		Weight.update(root, 0, 0, 0)
		root:SetAttribute("Velocity", Vector3.new(18, 0, 0))
		Weight.update(root, 0, 0, 0)
		local shift, roll = Weight.update(root, 0, 0, 1 / 60)
		expect.truthy(shift.Magnitude < 1)
		expect.truthy(math.abs(roll) < 1)
		expect.truthy(Weight.push.Magnitude < 1)
		root:Destroy()
	end)
end
