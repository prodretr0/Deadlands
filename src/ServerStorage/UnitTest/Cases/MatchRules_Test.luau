local ServerScriptService = game:GetService("ServerScriptService")
local Rules = require(ServerScriptService.MatchRules)
local RateLimiter = require(ServerScriptService.RateLimiter)
local Progress = require(game:GetService("ReplicatedStorage").Progress)

return function(t)
	local expect = t.expect
	t.test("loadout requests", function()
		expect.deepEqual({ Rules.loadout("Primary", 3, 6, 1, 2) }, { 3, 2 })
		expect.deepEqual({ Rules.loadout("Primary", 2, 6, 1, 2) }, { 2, 1 })
		expect.deepEqual({ Rules.loadout("Secondary", 1, 6, 1, 2) }, { 2, 1 })
		for _, bad in { 0, 7, -1, 1.5, 0 / 0, math.huge, "1", {}, true } do expect.equal(Rules.loadout("Primary", bad, 6, 1, 2), nil) end
		expect.equal(Rules.loadout("Hat", 1, 6, 1, 2), nil)
		expect.equal(Rules.loadout(nil, nil, 6, 1, 2), nil)
	end)
	t.test("settings requests", function()
		expect.near(Rules.setting("Sensitivity", 1.5), 1.5)
		expect.near(Rules.setting("SoundVolume", 0), 0)
		for _, bad in { 99, -1, 0 / 0, math.huge, "1", {} } do expect.equal(Rules.setting("Sensitivity", bad), nil) end
		expect.equal(Rules.setting("Kills", 1), nil)
		expect.equal(Rules.setting({}, 1), nil)
	end)
	t.test("bots fill places and even out teams", function()
		expect.deepEqual({ Rules.bots(false, 6, 2, 0, 0) }, { 4, 0, 0 })
		expect.deepEqual({ Rules.bots(false, 6, 9, 0, 0) }, { 0, 0, 0 })
		expect.deepEqual({ Rules.bots(true, 6, 3, 2, 1) }, { 0, 1, 2 })
		expect.deepEqual({ Rules.bots(true, 6, 9, 5, 4) }, { 0, 0, 1 })
		expect.deepEqual({ Rules.bots(true, 1, 2, 1, 1) }, { 0, 0, 0 })
	end)
	t.test("without bots, the bigger team gives a player away", function()
		expect.equal(Rules.crowded(1, 1), nil)
		expect.equal(Rules.crowded(3, 2), nil)
		expect.equal(Rules.crowded(2, 0), "Red")
		expect.equal(Rules.crowded(1, 4), "Blue")
	end)
	t.test("spawns avoid enemies", function()
		local spots = {}
		for x = 1, 10 do spots[x] = { position = Vector3.new(x * 10, 0, 0) } end
		local random = Random.new(1)
		for _ = 1, 100 do expect.truthy(Rules.spawn(spots, { Vector3.zero }, {}, false, random) >= 8) end
		expect.truthy(Rules.spawn(spots, {}, {}, false, random))
		expect.equal(Rules.spawn({}, {}, {}, false, random), nil)
	end)
	t.test("teams start together at their own base", function()
		local random, spots = Random.new(2), {}
		for i = 1, 8 do
			table.insert(spots, { position = Vector3.new(-100, 0, i * 10), home = true })
			table.insert(spots, { position = Vector3.new(-50, 0, i * 10) })
			table.insert(spots, { position = Vector3.new(100, 0, i * 10), home = true, theirs = true })
		end
		local taken = {}
		for _ = 1, 8 do
			local i = Rules.spawn(spots, {}, {}, true, random)
			expect.truthy(spots[i].home and not spots[i].theirs and not taken[i])
			taken[i], spots[i].used = true, true
		end
	end)
	t.test("teammates come back near each other, out of sight, on their own side", function()
		local random = Random.new(3)
		local near, far = { position = Vector3.new(-40, 0, 0) }, { position = Vector3.new(-40, 0, 110) }
		local enemy, friend = Vector3.new(80, 0, 0), Vector3.new(-30, 0, 15)
		for _ = 1, 50 do
			expect.equal(Rules.spawn({ near, far }, { enemy }, { friend }, false, random), 1)
			near.seen = true
			expect.equal(Rules.spawn({ near, far }, { enemy }, { friend }, false, random), 2)
			near.seen = nil
			-- somebody is standing on it
			expect.equal(Rules.spawn({ near, far }, { enemy }, { near.position }, false, random), 2)
			-- the other side is a last resort: only when an enemy is on top of every point of their own
			local theirs = { position = Vector3.new(200, 0, 0), theirs = true }
			expect.equal(Rules.spawn({ near, theirs }, { Vector3.new(-10, 0, 0) }, {}, false, random), 1)
			expect.equal(Rules.spawn({ near, theirs }, { near.position }, {}, false, random), 2)
		end
	end)
	t.test("the gun ladder", function()
		expect.deepEqual({ Rules.climb(1, 12, true) }, { 2, false })
		expect.deepEqual({ Rules.climb(5, 12, false) }, { 5, false })
		expect.deepEqual({ Rules.climb(12, 12, false) }, { 12, false })
		expect.deepEqual({ Rules.climb(12, 12, true) }, { 12, true })
		local storage = game:GetService("ReplicatedStorage")
		local ladder, guns, seen = require(storage.GunLadder), require(storage.WeaponConfig), {}
		expect.equal(guns[ladder[1]].Category, "Pistols")
		for _, index in ladder do
			expect.truthy(guns[index] and not seen[index])
			seen[index] = true
		end
	end)
	t.test("every map is ready to play", function()
		local modes, always = {}, false -- one map has to suit an empty server, which is when the first is picked
		for name, config in require(game:GetService("ReplicatedStorage").MapConfig) do
			local model = game:GetService("ServerStorage").Maps[name]
			for mode in config.Modes do modes[mode] = true end
			always = always or config.Min == 0
			expect.truthy(model:GetAttribute("SizeX") and model:GetAttribute("SizeZ") and config.Look and config.Min <= config.Max and config.Size <= config.Max)
			local sides = { Red = 0, Blue = 0 }
			for _, item in model:GetDescendants() do
				local side = item:GetAttribute("Kind") and item:GetAttribute("Side")
				if side then sides[side] += 1 end
			end
			expect.equal(sides.Red, sides.Blue)
			expect.truthy(sides.Red >= 4)
		end
		expect.truthy(always)
		for _, mode in { "Free-For-All", "Team Deathmatch", "Gun Game" } do expect.truthy(modes[mode]) end
	end)
	t.test("winners and draws", function()
		local function f(kills) return { name = "", kills = kills } end
		expect.equal(Rules.leader(true, 3, 2, {}), "Red")
		expect.equal(Rules.leader(true, 2, 2, {}), nil)
		expect.equal(select(2, Rules.leader(false, 0, 0, { f(1), f(4), f(2) })), 2)
		expect.equal(select(2, Rules.leader(false, 0, 0, { f(4), f(4) })), nil)
		expect.equal(select(2, Rules.leader(false, 0, 0, {})), nil)
	end)
	t.test("the rate limiter allows a burst, then a steady rate", function()
		local now = 0
		local limiter = RateLimiter.new(2, 5, function() return now end)
		local function burst() local n = 0 for _ = 1, 50 do if limiter:allow("a") then n += 1 end end return n end
		expect.equal(burst(), 5)
		now = 1
		expect.equal(burst(), 2)
		now = 100
		expect.equal(burst(), 5)
		expect.truthy(limiter:allow("b"))
	end)
	t.test("levels match the XP they need", function()
		expect.equal(Progress.level(0), 1)
		expect.equal(Progress.level(0 / 0), 1)
		for level = 2, 60 do
			expect.equal(Progress.level(Progress.needed(level)), level)
			expect.equal(Progress.level(Progress.needed(level) - 1), level - 1)
		end
	end)
end
