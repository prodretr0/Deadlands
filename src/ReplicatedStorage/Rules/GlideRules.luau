--!strict
-- The game moves in steps of 1/60 second, but frames are drawn whenever the screen is ready, so a frame can hold
-- one step or two. Showing things a moment late, between two steps, makes them glide.
local Rules = {}

Rules.STEP = 1 / 60
Rules.LATE = 1.5 * Rules.STEP -- how late to draw, on average
Rules.KEEP = 6 -- steps to remember

-- How late the next frame is, after `steps` more steps and `dt` seconds.
function Rules.late(late: number, steps: number, dt: number): number
	late += steps * Rules.STEP - dt
	late += (Rules.LATE - late) * (1 - math.exp(-2 * dt))
	return math.clamp(late, 0, (Rules.KEEP - 2) * Rules.STEP)
end

-- Which two remembered steps to draw between (1 is the oldest), and how far along.
function Rules.between(count: number, late: number): (number, number, number)
	local at = math.clamp(count - late / Rules.STEP, 1, count)
	local first = math.min(math.floor(at), math.max(count - 1, 1))
	return first, math.min(first + 1, count), at - first
end

return Rules
