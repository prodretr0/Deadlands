--!strict
-- Small, pure combat decisions. No game state in here, so every rule can be unit tested.
local Rules = {}

local MAX_AIM = 5000
Rules.SWAP_DELAY = 0.3

-- Clients choose where they aim, so the value is checked. NaN and infinity fail these comparisons.
function Rules.validAim(point: any, origin: Vector3): boolean
	if typeof(point) ~= "Vector3" or point == Vector3.zero then return false end
	if not (point.Magnitude < MAX_AIM) then return false end
	local distance = (point - origin).Magnitude
	return distance > 0.1 and distance < MAX_AIM
end

-- Each gun keeps its own fire delay, and swapping adds a short one. Neither can shorten the other.
function Rules.canFire(now: number, gunReadyAt: number, swapReadyAt: number, ammo: number, reloading: boolean): boolean
	return not reloading and ammo > 0 and now >= gunReadyAt and now >= swapReadyAt
end

function Rules.damage(weapon: any, part: string, multiplier: number): number
	return weapon.Damage * (if part == "Head" then weapon.HeadshotMultiplier else 1) * multiplier
end

-- Returns the damage that gets through a shield, and what is left of the shield.
function Rules.absorb(shield: number, damage: number): (number, number)
	local absorbed = math.clamp(damage, 0, math.max(shield, 0))
	return damage - absorbed, shield - absorbed
end

function Rules.blast(damage: number, radius: number, distance: number): number
	if distance > radius then return 0 end
	return damage * (1 - 0.6 * distance / radius)
end

return Rules
