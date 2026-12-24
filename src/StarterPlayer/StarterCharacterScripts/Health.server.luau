-- Slowly heals the fighter. The name matters: a script called Health replaces Roblox's default one.
-- The default heals without checking for death, so when the server froze at the wrong moment it brought
-- the dead back and the kill was lost.
local RATE = 1 / 100 -- share of full health per second, the same as the default
local humanoid = script.Parent:WaitForChild("Humanoid")

while true do
	while humanoid.Health < humanoid.MaxHealth do
		local waited = task.wait(1)
		if humanoid.Health <= 0 then return end
		humanoid.Health = math.min(humanoid.Health + waited * RATE * humanoid.MaxHealth, humanoid.MaxHealth)
	end
	humanoid.HealthChanged:Wait()
end
