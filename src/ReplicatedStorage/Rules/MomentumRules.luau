--!strict
-- How speed carries through jumps, landings and climbs.
local Config = require(script.Parent.Parent:WaitForChild("Config"):WaitForChild("Movement"))

local Rules = {}

-- There is nothing to push against in the air, so speed stays and steering is weak. `wish` is at most 1 long.
function Rules.air(velocity: Vector3, wish: Vector3, dt: number): Vector3
	if wish.Magnitude < 0.01 then return velocity end
	local limit = math.max(velocity.Magnitude, Config.Walk)
	local steered = velocity + wish * Config.AirSteer * dt
	return if steered.Magnitude > limit then steered.Unit * limit else steered
end

-- The share of speed kept when landing, from how fast the fall was.
function Rules.landing(fall: number): number
	return math.clamp(1 - (fall - Config.LandFree) / 70, Config.LandKeepLeast, 1)
end

-- How long a climb takes, and the speed on the other side.
function Rules.vault(speed: number): (number, number)
	local pace = math.clamp(speed / Config.Sprint, 0, 1)
	return Config.VaultSlow + (Config.VaultFast - Config.VaultSlow) * pace, math.max(speed * Config.VaultKeep, Config.Aim)
end

return Rules
