local PlayerData = require(game:GetService("ServerScriptService").PlayerData)
local function quick() end

-- a store that can fail before or after writing
local function flaky()
	local memory = PlayerData.memoryStore()
	local store = { values = memory.values, failReads = 0, failWrites = 0, failAfterWrite = 0 }
	function store:GetAsync(key)
		if self.failReads > 0 then self.failReads -= 1 error("read failed") end
		return memory:GetAsync(key)
	end
	function store:UpdateAsync(key, change)
		if self.failWrites > 0 then self.failWrites -= 1 error("write failed") end
		local result = memory:UpdateAsync(key, change)
		if self.failAfterWrite > 0 then self.failAfterWrite -= 1 error("timed out") end
		return result
	end
	return store
end

return function(t)
	local expect = t.expect
	t.test("stats, settings and loadout come back", function()
		local store = flaky()
		local data = PlayerData.new(store, quick)
		data:load(1)
		data:add(1, "XP", 150)
		data:set(1, "settings", "Sensitivity", 0.5)
		data:set(1, "loadout", "Primary", 3)
		expect.truthy(data:release(1))
		local saved, ok = PlayerData.new(store, quick):load(1)
		expect.truthy(ok)
		expect.equal(saved.stats.XP, 150)
		expect.equal(saved.settings.Sensitivity, 0.5)
		expect.equal(saved.loadout.Primary, 3)
	end)
	t.test("a failed load never wipes progress", function()
		local store = flaky()
		store.values.Player_1 = { version = 1, stats = { XP = 5000 } }
		store.failReads = 99
		local data = PlayerData.new(store, quick)
		local _, ok = data:load(1)
		expect.falsy(ok)
		data:add(1, "XP", 10)
		data:save(1)
		expect.equal(store.values.Player_1.stats.XP, 5010)
	end)
	t.test("a save that times out after writing is not counted twice", function()
		local store = flaky()
		local data = PlayerData.new(store, quick)
		data:load(1)
		data:add(1, "Kills", 7)
		store.failAfterWrite = 2
		expect.truthy(data:save(1))
		expect.equal(store.values.Player_1.stats.Kills, 7)
	end)
	t.test("a failed save is kept and sent later, once", function()
		local store = flaky()
		local data = PlayerData.new(store, quick)
		data:load(1)
		data:add(1, "Kills", 7)
		store.failWrites = 4
		expect.falsy(data:save(1))
		data:add(1, "Kills", 2)
		expect.truthy(data:save(1))
		expect.truthy(data:save(1))
		expect.equal(store.values.Player_1.stats.Kills, 9)
	end)
	t.test("data from a newer version is left alone", function()
		local store = flaky()
		store.values.Player_1 = { version = 99, stats = { XP = 1 } }
		local data = PlayerData.new(store, quick)
		data:load(1)
		data:add(1, "XP", 10)
		data:save(1)
		expect.equal(store.values.Player_1.version, 99)
		expect.equal(store.values.Player_1.stats.XP, 1)
	end)
	t.test("broken saved data is repaired", function()
		local clean = PlayerData.clean({ stats = { XP = "lots", Kills = -5, Wins = 0 / 0, Deaths = 3.7 }, settings = "none", loadout = { Primary = {} } })
		expect.equal(clean.stats.XP, 0)
		expect.equal(clean.stats.Kills, 0)
		expect.equal(clean.stats.Wins, 0)
		expect.equal(clean.stats.Deaths, 3)
		expect.deepEqual(clean.settings, {})
		expect.deepEqual(clean.loadout, {})
	end)
	t.test("bad amounts and unknown stats are ignored", function()
		local store = flaky()
		local data = PlayerData.new(store, quick)
		data:load(1)
		data:add(1, "XP", 0 / 0)
		data:add(1, "XP", -100)
		data:add(1, "Coins", 100)
		data:save(1)
		expect.equal(store.values.Player_1, nil)
	end)
end
