-- Gives the current map its own sky, sun, fog and colours, on this player's screen only.
-- The menu has its own night, so ArcadeStage calls clear() before the menu and apply() after it.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Maps = require(ReplicatedStorage:WaitForChild("MapConfig"))
local Match = ReplicatedStorage:WaitForChild("Match")

local EFFECTS = { Atmosphere = "Atmosphere", Color = "ColorCorrectionEffect", Bloom = "BloomEffect", SunRays = "SunRaysEffect" }
local Look = {}
local plain, added -- how things were before, and what was put in

local function change(item, look)
	plain[item] = {}
	for name, value in look do
		plain[item][name] = item[name]
		item[name] = value
	end
end

function Look.clear()
	if not plain then return end
	for _, item in added do item:Destroy() end
	for item, look in plain do
		for name, value in look do item[name] = value end
	end
	plain, added = nil, nil
end

function Look.apply()
	Look.clear()
	local map = Maps[Match:GetAttribute("Map")]
	if not map then return end
	local look = map.Look
	plain, added = {}, {}
	change(Lighting, look.Lighting)
	for key, class in EFFECTS do
		local effect = Lighting:FindFirstChildOfClass(class)
		if not effect then
			effect = Instance.new(class)
			effect.Parent = Lighting
			table.insert(added, effect)
		end
		change(effect, look[key])
	end
	local sky = Lighting:FindFirstChildOfClass("Sky")
	if sky then
		change(sky, look.Sky)
		change(sky, { CelestialBodiesShown = false }) -- the sun and moon are painted in the sky
	end
end

return Look
