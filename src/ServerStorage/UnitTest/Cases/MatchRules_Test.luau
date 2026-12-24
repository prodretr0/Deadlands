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
	t.test("spawns avoid enemies", function()
		local points = {}
		for x = 1, 10 do points[x] = Vector3.new(x * 10, 0, 0) end
		local random = Random.new(1)
		for _ = 1, 100 do expect.truthy(Rules.spawn(points, { Vector3.zero }, random) >= 8) end
		expect.truthy(Rules.spawn(points, {}, random))
		expect.equal(Rules.spawn({}, {}, random), nil)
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
