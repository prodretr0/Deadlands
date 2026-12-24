local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Hitboxes = require(ReplicatedStorage.Simulation.Hitboxes)
local AT = Vector3.new(0, 900, 0)

local function dummy(attributes)
	local model = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name, root.Size, root.Anchored, root.CFrame = "HumanoidRootPart", Vector3.new(2, 2, 1), true, CFrame.new(AT)
	root.Parent = model
	for key, value in attributes do root:SetAttribute(key, value) end
	Instance.new("Humanoid", model)
	model.Parent = workspace
	return model
end
-- fires level at a height above or below the root, from 40 studs in front
local function shot(attributes, height)
	local model = dummy(attributes)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { model }
	local _, hit, part = Hitboxes.cast({ models = { model }, params = params }, AT + Vector3.new(0, height, -40), Vector3.new(0, 0, 80))
	model:Destroy()
	return hit ~= nil, part
end

return function(t)
	local expect = t.expect
	t.test("ray against a box", function()
		local box, size = CFrame.new(0, 0, -10), Vector3.new(2, 2, 2)
		expect.near(Hitboxes.rayBox(Vector3.zero, Vector3.new(0, 0, -20), box, size), 0.45)
		expect.equal(Hitboxes.rayBox(Vector3.zero, Vector3.new(0, 0, -5), box, size), nil)
		expect.equal(Hitboxes.rayBox(Vector3.zero, Vector3.new(0, 0, 20), box, size), nil)
		expect.equal(Hitboxes.rayBox(Vector3.new(3, 0, 0), Vector3.new(0, 0, -20), box, size), nil)
	end)
	t.test("standing: head and body are where they look", function()
		local hit, part = shot({}, 1.5)
		expect.truthy(hit)
		expect.equal(part, "Head")
		-- the arm holding the gun is in front of the chest; both do body damage
		expect.truthy(select(2, shot({}, 0)) == "Left Arm" or select(2, shot({}, 0)) == "Torso")
		expect.falsy(shot({}, 2.6))
	end)
	t.test("crouching lowers the head, so a standing headshot misses", function()
		expect.falsy(shot({ Crouching = true }, 1.6))
		expect.equal(select(2, shot({ Crouching = true }, 0.8)), "Head")
	end)
	t.test("sliding is lower still", function()
		expect.falsy(shot({ Sliding = true }, 1))
		expect.truthy(shot({ Sliding = true }, -0.8))
	end)
	t.test("a missing team is never friendly", function()
		expect.falsy(Hitboxes.friends(nil, nil))
		expect.falsy(Hitboxes.friends("Red", "Blue"))
		expect.truthy(Hitboxes.friends("Red", "Red"))
	end)
end
