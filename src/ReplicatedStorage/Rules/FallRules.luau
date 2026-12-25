--!strict
-- How a body gives way, from where it was hit. Times are seconds since death. No game state.
local Rules = {}

Rules.APART = 4 -- hits further apart than this are separate fights

-- how long the body fights before it gives out
local FIGHT = { Head = 0, Body = 1.3, Arm = 1.5, Leg = 1.1, None = 0.6 }

local function fade(t: number, from: number, to: number): number
	local x = math.clamp((t - from) / math.max(to - from, 1e-3), 0, 1)
	return 1 - x * x * (3 - 2 * x)
end

function Rules.kind(part: string?): string
	if not part or part == "" then return "None" end
	if string.find(part, "Arm") or string.find(part, "Hand") then return "Arm" end
	if string.find(part, "Leg") or string.find(part, "Foot") then return "Leg" end
	if string.find(part, "Torso") then return "Body" end
	return "Head"
end

function Rules.side(part: string?): number -- -1 left, 1 right, 0 middle
	if not part then return 0 end
	return if string.find(part, "Left") then -1 elseif string.find(part, "Right") then 1 else 0
end

-- Whether a hit begins a new fight, so the next fall is about this one and not an old wound.
function Rules.isFirst(now: number, last: number?): boolean
	return last == nil or now - last > Rules.APART
end

function Rules.fight(kind: string): number
	return FIGHT[kind] or FIGHT.None
end

-- How strong the muscles are, 0 to 1. A hit to the head switches them off at once.
function Rules.strength(kind: string, age: number): number
	if kind == "Head" then return 0.5 * fade(age, 0, 0.12) end
	local fight = Rules.fight(kind)
	return if age < fight then 1 else 0.3 * fade(age, fight + 0.8, fight + 2) + 0.7 * fade(age, fight, fight + 0.6)
end

-- How much of the body's weight the legs still carry, 0 to 1.
function Rules.support(kind: string, age: number): number
	if kind == "Head" then return 0 end
	local fight = Rules.fight(kind)
	return (if kind == "Leg" then 0.8 else 1) * fade(age, fight * 0.4, fight)
end

return Rules
