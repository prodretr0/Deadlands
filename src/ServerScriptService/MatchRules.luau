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

-- Prefers spawns far from enemies, with a little variety so they cannot be camped.
function Rules.spawn(points: { Vector3 }, enemies: { Vector3 }, random: Random): number?
	if #points == 0 then return nil end
	local ranked = {}
	for i, point in points do
		local nearest = math.huge
		for _, enemy in enemies do nearest = math.min(nearest, (enemy - point).Magnitude) end
		table.insert(ranked, { index = i, distance = nearest, tie = random:NextNumber() })
	end
	table.sort(ranked, function(a, b)
		if a.distance == b.distance then return a.tie < b.tie end
		return a.distance > b.distance
	end)
	return ranked[random:NextInteger(1, math.min(3, #ranked))].index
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
