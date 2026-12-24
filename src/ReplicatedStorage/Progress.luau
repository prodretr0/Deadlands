--!strict
-- XP values and level maths, shared by the server and the menu. Only the server awards XP.
local Progress = {
	PlayerKill = 100,
	BotKill = 40,
	Assist = 40,
	Match = 50,
	Win = 150,
	KillsPerVictim = 10, -- kills on the same player after this many in one round earn no XP
}

-- Total XP needed to reach a level: 0, 250, 750, 1500, 2500...
function Progress.needed(level: number): number
	return 125 * level * (level - 1)
end

function Progress.level(xp: number): number
	if xp ~= xp or xp <= 0 then return 1 end
	return math.floor((1 + math.sqrt(1 + 4 * xp / 125)) / 2)
end

return Progress
