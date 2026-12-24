--!strict
-- Spare magazines, kept as text such as "30,30,12" so they fit in one attribute.
local Rules = {}

function Rules.new(count: number, size: number): string
	return table.concat(table.create(count, size), ",")
end

local function read(pouch: string): { number }
	local list = {}
	for n in string.gmatch(pouch, "%d+") do table.insert(list, tonumber(n) :: number) end
	return list
end

function Rules.countLeft(pouch: string): number
	return #read(pouch)
end

-- Swaps in the fullest magazine. The old one goes back unless it is empty.
function Rules.reload(pouch: string, loaded: number): (string, number)
	local list = read(pouch)
	local best = 0
	for i, n in list do
		if best == 0 or n > list[best] then best = i end
	end
	if best == 0 or list[best] <= loaded then return pouch, loaded end
	local fresh = table.remove(list, best) :: number
	if loaded > 0 then table.insert(list, loaded) end
	return table.concat(list, ","), fresh
end

return Rules
