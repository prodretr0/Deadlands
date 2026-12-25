return function(t)
	local expect = t.expect
	local L = require(game.ReplicatedStorage.Rules.Loadout)
	t.test("a bare gun has its own numbers", function()
		local bare = L.stats("Rifle", "")
		expect.equal(bare.AimFov, 55)
		expect.equal(bare.Quiet, nil)
		expect.equal(bare.Muzzle, L.GUNS.Rifle.Mounts.Muzzle)
	end)
	t.test("attachments add up, and leave the gun itself alone", function()
		local both = L.stats("Rifle", "Compensator,VerticalGrip")
		expect.near(both.RecoilUp, 0.55 * 0.8 * 0.78, 1e-6)
		expect.near(both.AimTime, 0.25 * 1.15, 1e-6)
		expect.equal(L.GUNS.Rifle.RecoilUp, 0.55)
	end)
	t.test("fitting replaces what was there, and an empty name clears it", function()
		local fit = L.change("Rifle", "", "Sight", "RedDot")
		expect.equal(fit, "RedDot")
		fit = L.change("Rifle", fit, "Muzzle", "Suppressor")
		expect.equal(fit, "RedDot,Suppressor")
		expect.equal(L.change("Rifle", fit, "Sight", "Scope"), "Scope,Suppressor")
		expect.equal(L.change("Rifle", fit, "Sight", ""), "Suppressor")
	end)
	t.test("refuses anything that does not fit", function()
		expect.equal(L.change("Pistol", "", "Sight", "Scope"), nil)
		expect.equal(L.change("Rifle", "", "Muzzle", "RedDot"), nil)
		expect.equal(L.change("Rifle", "", "Sight", "Nothing"), nil)
		expect.equal(L.change("Tank", "", "Sight", "RedDot"), nil)
		expect.equal(L.change("Rifle", "", "Wheel", ""), nil)
		expect.equal(L.change("Rifle", "", nil, { }), nil)
		expect.equal(L.stats("Pistol", "Scope").AimFov, 60)
	end)
	t.test("every attachment helps something, costs something, and has parts", function()
		local lower = { AimTime = true, HipSpread = true, RecoilUp = true, RecoilSide = true, Reload = true, ReloadEmpty = true, Swap = true, AimFov = true }
		for _, gun in L.SLOTS do
			for _, place in L.PLACES do
				expect.truthy(#L.choices(gun, place) > 0)
				for _, item in L.choices(gun, place) do
					local helps, costs = item.Set ~= nil and (item.Set.Quiet or item.Set.AimFov) and 1 or 0, 0
					for name, times in item.Times do
						if (times < 1) == (lower[name] == true) then helps += 1 else costs += 1 end
					end
					expect.truthy(helps > 0 and costs > 0)
					expect.truthy(game.ReplicatedStorage.Models.Attachments:FindFirstChild(item.Id))
				end
			end
		end
	end)
	t.test("a full set still fits in a synced attribute", function()
		for _, gun in L.SLOTS do
			local length = 2
			for _, place in L.PLACES do
				local most = 0
				for _, item in L.choices(gun, place) do most = math.max(most, #item.Id) end
				length += most
			end
			expect.truthy(length <= 50)
		end
	end)
	t.test("a swap puts one gun away, then takes the other out", function()
		local new, out = L.swap(0, 0.4, 0.5)
		expect.equal(new, false) expect.equal(out, 1)
		new, out = L.swap(0.3, 0.4, 0.5)
		expect.equal(new, false) expect.near(out, 0.25, 1e-6)
		new, out = L.swap(0.65, 0.4, 0.5)
		expect.equal(new, true) expect.near(out, 0.5, 1e-6)
		new, out = L.swap(99, 0.4, 0.5)
		expect.equal(new, true) expect.equal(out, 1)
	end)
end
