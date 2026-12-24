local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Weapons = require(ReplicatedStorage.WeaponConfig)
local Categories = require(ReplicatedStorage.WeaponCategories)
local build = require(ReplicatedStorage.WeaponModels)

return function(t)
	local expect = t.expect
	t.test("every gun has its own name and model, and every category has four guns", function()
		local names, models, counts = {}, {}, {}
		for _, kind in Categories do counts[kind.Name] = 0 end
		for _, weapon in Weapons do
			expect.falsy(names[weapon.Name])
			expect.falsy(models[weapon.Model])
			names[weapon.Name], models[weapon.Model] = true, true
			expect.truthy(counts[weapon.Category])
			counts[weapon.Category] += 1
		end
		for _, count in counts do expect.equal(count, 4) end
	end)
	t.test("saved loadouts still point at the original six guns", function()
		-- damage, magazine, seconds between shots, reload, range: numbers 1 to 6 are stored in player data
		local original = { { 14, 30, 0.12, 1.4, 500 }, { 24, 12, 0.18, 1, 400 }, { 11, 6, 0.85, 1.9, 120 }, { 75, 5, 1.2, 2.4, 900 }, { 9, 36, 0.07, 1.6, 220 }, { 18, 24, 0.1, 1.8, 300 } }
		for index, stats in original do
			local w = Weapons[index]
			expect.deepEqual({ w.Damage, w.MagazineSize, w.FireInterval, w.ReloadTime, w.Range }, stats)
		end
	end)
	t.test("no two guns share the same stats, and none kills in one body shot", function()
		local seen = {}
		for _, w in Weapons do
			local key = table.concat({ w.Damage, w.Pellets, w.MagazineSize, w.FireInterval, w.ReloadTime, w.Range, w.Spread }, "/")
			expect.falsy(seen[key])
			seen[key] = true
			local shot = w.Damage * w.Pellets
			expect.truthy(shot < 100)
			local seconds = (math.ceil(100 / shot) - 1) * w.FireInterval
			expect.truthy(seconds >= 0.5 and seconds <= 1.7)
			expect.truthy(math.ceil(100 / shot) <= w.MagazineSize)
		end
	end)
	t.test("every gun can be held, with its muzzle in front of the hand", function()
		for index, weapon in Weapons do
			local body = Instance.new("Model")
			local arms = {}
			for _, name in { "Right Arm", "Left Arm" } do
				local arm = Instance.new("Part")
				arm.Name, arm.Size, arm.Parent = name, Vector3.new(1, 2, 1), body
				arms[name] = arm
			end
			local gun = build(index, arms["Right Arm"])
			expect.equal(gun:GetAttribute("Index"), index)
			-- the arm points down, so forward for the gun is down for the arm
			expect.truthy(arms["Right Arm"].CFrame:PointToObjectSpace(gun.Barrel.Position).Y < -1.5)
			expect.equal(gun:FindFirstChild("BarrelLeft") ~= nil, weapon.Dual == true)
			expect.truthy(gun.Body:FindFirstChildOfClass("SurfaceAppearance"))
			gun:Destroy()
			body:Destroy()
		end
	end)
end
