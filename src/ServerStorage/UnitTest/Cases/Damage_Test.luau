local Damage = require(game:GetService("ReplicatedStorage").Simulation.Damage)
local ME, A, B = -1, -2, -3

local function fighter(health)
	local model = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name, root.Anchored, root.Position = "HumanoidRootPart", true, Vector3.new(0, 900, 50)
	root.Parent = model
	local humanoid = Instance.new("Humanoid")
	humanoid.RequiresNeck = false
	humanoid.MaxHealth, humanoid.Health = health, health
	humanoid.Parent = model
	model.Parent = workspace
	return model, root, humanoid
end

return function(t)
	local expect = t.expect
	t.test("the last attacker gets the kill and a big helper gets an assist", function()
		local root = Instance.new("Part")
		Damage.record(root, A, 40, "Ashwrit", false, 100)
		Damage.record(root, B, 60, "Lastcoin", true, 101)
		local killer, hit, assists = Damage.credit(root, ME, 102)
		expect.equal(killer, B)
		expect.truthy(hit.head)
		expect.deepEqual(assists, { A })
		root:Destroy()
	end)
	t.test("small, old and self damage earn nothing", function()
		local root = Instance.new("Part")
		Damage.record(root, A, 10, "Ashwrit", false, 100)
		Damage.record(root, ME, 90, "Grenade", false, 101)
		local killer, _, assists = Damage.credit(root, ME, 102)
		expect.equal(killer, A)
		expect.equal(#assists, 0)
		expect.equal(Damage.credit(root, ME, 100 + Damage.CREDIT_TIME + 1), nil)
		root:Destroy()
	end)
	t.test("shields, spawn protection and bad amounts", function()
		local model, root, humanoid = fighter(100)
		humanoid:SetAttribute("Shielded", true)
		humanoid:SetAttribute("ShieldHP", 30)
		Damage.deal(root, A, 40, "Ashwrit")
		Damage.deal(root, A, 0 / 0, "Ashwrit")
		Damage.deal(root, A, -50, "Ashwrit")
		Damage.deal(root, A, math.huge, "Ashwrit")
		Damage.flush(10)
		expect.near(humanoid.Health, 90)
		root:SetAttribute("ProtectedUntil", 20)
		Damage.deal(root, A, 40, "Ashwrit")
		Damage.flush(15)
		expect.near(humanoid.Health, 90)
		Damage.deal(root, A, 40, "Ashwrit")
		Damage.flush(21)
		expect.near(humanoid.Health, 50)
		model:Destroy()
	end)
	t.test("kill credit survives garbage collection", function()
		-- a weak table lost this while the character was still alive
		local model = fighter(100)
		Damage.record(model.HumanoidRootPart, A, 40, "Ashwrit", false, 100)
		local start = os.clock()
		while os.clock() - start < 6 do
			for i = 1, 2000 do table.create(50, i) end
			task.wait()
		end
		expect.equal(Damage.credit(model.HumanoidRootPart, ME, 101), A)
		model:Destroy()
	end)
end
