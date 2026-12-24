--!strict
-- What to send, and how often. Every change to an attribute goes to every player, so:
-- anything that follows from a start time is worked out from it, not sent again each step.
local Config = require(script.Parent.Parent:WaitForChild("Config"):WaitForChild("Movement"))

local Rules = {}

Rules.PITCH_RATE = 20 -- times a second. Poses smooth it out.

-- Stamina now, from what it was at `at`. Sent only when sprinting starts or stops, or something costs stamina.
function Rules.stamina(value: number, at: number, sprinting: boolean, tiredAt: number, now: number, tactical: boolean?): number
	if sprinting then return math.max(value - (if tactical then Config.TacDrain else Config.SprintDrain) * math.max(now - at, 0), 0) end
	local rested = now - math.max(at, tiredAt + Config.StaminaRest)
	return math.min(value + Config.StaminaRegain * math.max(rested, 0), Config.StaminaMax)
end

-- True on `rate` steps a second, the same ones on every machine.
function Rules.due(now: number, dt: number, rate: number): boolean
	-- half a step off, so rounding cannot count a step twice
	return math.floor((now + dt / 2) * rate) ~= math.floor((now - dt / 2) * rate)
end

-- Pose a soldier every how many steps? Only for looks: the server always poses everyone fully.
function Rules.detail(distance: number, inView: boolean): number
	if distance < 40 then return 1 end
	if not inView then return 4 end
	return if distance < 150 then 1 elseif distance < 300 then 2 else 3
end

return Rules
