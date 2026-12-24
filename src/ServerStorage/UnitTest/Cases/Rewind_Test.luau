return function(t)
	local expect = t.expect
	local Rewind = require(game.ReplicatedStorage.Rules.Rewind)
	t.test("blends between two moments", function()
		local h = {}
		Rewind.record(h, 1, CFrame.new(0, 0, 0)) Rewind.record(h, 1.1, CFrame.new(10, 0, 0))
		expect.near((Rewind.at(h, 1.05) :: CFrame).X, 5, 1e-3)
	end)
	t.test("too far back gives the oldest, the future gives the newest", function()
		local h = {}
		Rewind.record(h, 1, CFrame.new(1, 0, 0)) Rewind.record(h, 1.1, CFrame.new(2, 0, 0))
		expect.equal((Rewind.at(h, 0) :: CFrame).X, 1)
		expect.equal((Rewind.at(h, 9) :: CFrame).X, 2)
	end)
	t.test("no history gives nothing", function() expect.equal(Rewind.at({}, 1), nil) end)
	t.test("old moments are forgotten", function()
		local h = {}
		for i = 0, 120 do Rewind.record(h, i / 60, CFrame.new(i, 0, 0)) end
		expect.truthy(#h <= 27)
	end)
end
