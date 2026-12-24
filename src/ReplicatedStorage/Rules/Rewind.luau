--!strict
-- Remembers where something was for a short while, so shots can be judged against what the shooter saw.
local KEEP = 0.4
local Rewind = {}

export type History = { { t: number, cframe: CFrame } }

function Rewind.record(history: History, t: number, cframe: CFrame)
	table.insert(history, { t = t, cframe = cframe })
	while #history > 1 and history[1].t < t - KEEP do table.remove(history, 1) end
end

function Rewind.at(history: History, t: number): CFrame?
	local count = #history
	if count == 0 then return nil end
	if t >= history[count].t then return history[count].cframe end
	for i = count - 1, 1, -1 do
		local a, b = history[i], history[i + 1]
		if t >= a.t then return a.cframe:Lerp(b.cframe, (t - a.t) / math.max(b.t - a.t, 1e-6)) end
	end
	return history[1].cframe
end

return Rewind
