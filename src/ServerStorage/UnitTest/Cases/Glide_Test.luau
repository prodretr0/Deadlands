return function(t)
	local expect = t.expect
	local Rules = require(game.ReplicatedStorage.Rules.GlideRules)
	local Keep = require(game.ReplicatedStorage.Rules.Keep)

	t.test("steady movement looks steady when frames hold one step or two", function()
		local late, position, bank, time = Rules.LATE, 0, 0, 0
		local list, last = { 0 }, nil
		for i = 1, 400 do
			local dt = 0.0245 + 0.006 * math.sin(i * 1.7) -- about 41 frames a second, uneven
			bank += dt
			local steps = math.floor(bank / Rules.STEP)
			bank -= steps * Rules.STEP
			for _ = 1, steps do
				position += 10 * Rules.STEP
				table.insert(list, position)
				if #list > Rules.KEEP then table.remove(list, 1) end
			end
			late = Rules.late(late, steps, dt)
			local a, b, along = Rules.between(#list, late)
			local drawn = list[a] + (list[b] - list[a]) * along
			if last and i > 60 then expect.near((drawn - last) / dt, 10, 0.6) end
			last = drawn
		end
	end)
	t.test("drawing works with a single remembered step", function()
		local a, b, along = Rules.between(1, Rules.LATE)
		expect.equal(a, 1)
		expect.equal(b, 1)
		expect.equal(along, 0)
	end)
	t.test("what is known about a character stays until it leaves the game", function()
		local kept = Keep.new()
		local here, gone = Instance.new("Folder"), Instance.new("Folder")
		here.Parent = game.ServerStorage
		kept[here], kept[gone] = 1, 1
		Keep.clean()
		expect.equal(kept[here], 1)
		expect.equal(kept[gone], nil)
		here:Destroy()
	end)
end
