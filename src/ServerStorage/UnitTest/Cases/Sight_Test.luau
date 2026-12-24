return function(t)
	local expect = t.expect
	local Sight = require(game.ReplicatedStorage.Rules.Sight)
	local eyes, points = { Vector3.new(0, 5, 0), Vector3.new(1, 4, 0) }, { Vector3.new(0, 5, -9), Vector3.new(0, 1, -9) }
	t.test("one clear line is enough", function()
		expect.truthy(Sight.visible(eyes, points, function(from, to) return not (from == eyes[2] and to == points[2]) end))
	end)
	t.test("nothing clear means hidden", function()
		expect.falsy(Sight.visible(eyes, points, function() return true end))
	end)
end
