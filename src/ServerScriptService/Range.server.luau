--!strict
-- The practice range: targets that fall when beaten, stand up again, and one that slides on a rail.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local STAY_DOWN = 2
local RAIL_SPEED = 0.8 -- how fast it swings, in radians a second

local home: { [Instance]: CFrame } = {}
local downUntil: { [Instance]: number } = {}

RunService.PreSimulation:Connect(function()
	for _, target in CollectionService:GetTagged("Target") do
		local root = target:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then continue end
		home[target] = home[target] or root.CFrame
		if (target:GetAttribute("Health") :: number) <= 0 then
			if not downUntil[target] then
				downUntil[target] = time() + STAY_DOWN
				root.CFrame = home[target] * CFrame.new(0, -3.2, 0) * CFrame.Angles(math.pi / 2, 0, 0)
			elseif time() > downUntil[target] then
				downUntil[target] = nil
				target:SetAttribute("Health", 100)
				root.CFrame = home[target]
			end
		elseif target:GetAttribute("Rail") then
			root.CFrame = home[target] + Vector3.new(math.sin(time() * RAIL_SPEED) * (target:GetAttribute("Rail") :: number), 0, 0)
		end
	end
end)
