--!strict
-- Pure match decisions: what clients may ask for, teams, bots, spawns and winners.
local Rules = {}

export type Fighter = { name: string, team: string?, kills: number }

local SETTINGS: { [string]: { number } } = {
	Sensitivity = { 0.2, 3 },
	ZoomSensitivity = { 0.2, 2 },
	FovScale = { 0.7, 1.3 },
	SoundVolume = { 0, 1 },
}
Rules.Settings = SETTINGS

function Rules.index(value: any, count: number): boolean
	return type(value) == "number" and value % 1 == 0 and value >= 1 and value <= count
end

-- Returns a clean, in-range setting, or nil if the request is not valid.
function Rules.setting(name: any, value: any): number?
	local range = type(name) == "string" and SETTINGS[name]
	if not range or type(value) ~= "number" or value ~= value then return nil end
	if value < range[1] - 0.001 or value > range[2] + 0.001 then return nil end
	return math.clamp(value, range[1], range[2])
end

-- Picks a gun for a slot. Two slots never hold the same gun: they trade instead.
function Rules.loadout(slot: any, gun: any, count: number, primary: number, secondary: number): (number?, number?)
	if (slot ~= "Primary" and slot ~= "Secondary") or not Rules.index(gun, count) then return nil, nil end
	if slot == "Primary" then
		return gun, if secondary == gun then primary else secondary
	end
	return if primary == gun then secondary else primary, gun
end

-- How many bots to run. Teams are always filled to equal sizes. A size of 1 means no bots.
function Rules.bots(teams: boolean, size: number, players: number, red: number, blue: number): (number, number, number)
	if size <= 1 or players == 0 then return 0, 0, 0 end
	if not teams then return math.max(size - players, 0), 0, 0 end
	local target = math.max(math.ceil(size / 2), red, blue)
	return 0, target - red, target - blue
end

function Rules.team(red: number, blue: number): string
	return if red <= blue then "Red" else "Blue"
end

-- The team that should give a player to the other one, or nil if they are close enough.
function Rules.crowded(red: number, blue: number): string?
	if math.abs(red - blue) < 2 then return nil end
	return if red > blue then "Red" else "Blue"
end

-- One place to spawn, from the point of view of whoever is about to use it.
-- theirs: it belongs to the other team. seen: an enemy can see it. used: someone spawned there a moment ago.
export type Spot = { position: Vector3, home: boolean?, theirs: boolean?, seen: boolean?, used: boolean? }

local function nearest(from: Vector3, others: { Vector3 }): number
	local best = math.huge
	for _, other in others do best = math.min(best, (other - from).Magnitude) end
	return best
end

-- Picks where to spawn. A team starts the round lined up at its own base (opening). After that people come back
-- behind their living teammates, far from enemies and out of their sight, and on the other team's side only when
-- their own is overrun. Without teams, friends is empty and only the enemies matter.
function Rules.spawn(spots: { Spot }, enemies: { Vector3 }, friends: { Vector3 }, opening: boolean, random: Random): number?
	local choice, best = nil :: number?, -math.huge
	for i, spot in spots do
		local enemy, friend = nearest(spot.position, enemies), nearest(spot.position, friends)
		local score = random:NextNumber(0, 25) + math.min(enemy, 120)
		if enemy < 35 then score -= (35 - enemy) * 6 end
		if math.min(enemy, friend) < 5 then score -= 500 end -- someone is standing there
		if spot.used then score -= 150 end
		if spot.seen then score -= 90 end
		if spot.theirs then score -= 300 end
		if opening then
			if spot.home then score += 400 end
		else
			score += math.max(60 - math.max(friend - 25, 0), 0)
			if spot.home then score += 15 end
		end
		if score > best then choice, best = i, score end
	end
	return choice
end

-- Gun Game: which rung a fighter is on after a kill, and whether that kill won the round.
-- Only kills with the gun they are holding count, so one lucky blast cannot skip a gun.
function Rules.climb(rung: number, goal: number, withOwnGun: boolean): (number, boolean)
	if not withOwnGun then return rung, false end
	if rung >= goal then return rung, true end
	return rung + 1, false
end

-- The winning team or fighter when time runs out, or nil for a draw.
function Rules.leader(teams: boolean, red: number, blue: number, fighters: { Fighter }): (string?, number?)
	if teams then
		if red == blue then return nil, nil end
		return if red > blue then "Red" else "Blue", nil
	end
	local best, top, tied = nil :: number?, -1, false
	for i, fighter in fighters do
		if fighter.kills > top then
			best, top, tied = i, fighter.kills, false
		elseif fighter.kills == top then
			tied = true
		end
	end
	return nil, if tied then nil else best
end

return Rules
