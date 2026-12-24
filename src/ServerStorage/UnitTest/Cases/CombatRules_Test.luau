local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rules = require(ReplicatedStorage.Simulation.CombatRules)
local Weapons = require(ReplicatedStorage.WeaponConfig)

return function(t)
	local expect = t.expect
	t.test("a gun cannot fire early, empty, reloading or mid-swap", function()
		expect.truthy(Rules.canFire(10, 10, 10, 1, false))
		expect.falsy(Rules.canFire(10, 10.1, 0, 1, false))
		expect.falsy(Rules.canFire(10, 0, 10.1, 1, false))
		expect.falsy(Rules.canFire(10, 0, 0, 0, false))
		expect.falsy(Rules.canFire(10, 0, 0, 5, true))
	end)
	t.test("bad aim points are refused", function()
		local origin = Vector3.new(0, 5, 0)
		expect.truthy(Rules.validAim(Vector3.new(0, 5, -50), origin))
		for _, bad in { "x", 5, Vector3.zero, origin, Vector3.new(0 / 0, 0, 0), Vector3.new(math.huge, 0, 0), Vector3.new(1e6, 0, 0) } do
			expect.falsy(Rules.validAim(bad, origin))
		end
		expect.falsy(Rules.validAim(nil, origin))
	end)
	t.test("headshots use each gun's own multiplier", function()
		for _, weapon in Weapons do
			expect.near(Rules.damage(weapon, "Torso", 1), weapon.Damage)
			expect.near(Rules.damage(weapon, "Head", 2), weapon.Damage * weapon.HeadshotMultiplier * 2)
		end
	end)
	t.test("a shield absorbs only what it has left", function()
		expect.deepEqual({ Rules.absorb(50, 20) }, { 0, 30 })
		expect.deepEqual({ Rules.absorb(10, 25) }, { 15, 0 })
		expect.deepEqual({ Rules.absorb(0, 25) }, { 25, 0 })
	end)
	t.test("explosions fade with distance and stop at the edge", function()
		expect.near(Rules.blast(100, 10, 0), 100)
		expect.near(Rules.blast(100, 10, 10), 40)
		expect.equal(Rules.blast(100, 10, 10.1), 0)
	end)
end
