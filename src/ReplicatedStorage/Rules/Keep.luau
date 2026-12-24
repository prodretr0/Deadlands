--!strict
-- Tables that remember something about each character. Tables with weak keys looked simpler, but Roblox clears
-- them while the character is still in the game, which made hips snap straight in the middle of a strafe.
local Keep = {}
local all: { { [Instance]: any } } = {}

function Keep.new(): any
	local made = {}
	table.insert(all, made)
	return made
end

function Keep.clean()
	for _, kept in all do
		for item in kept do
			if not item:IsDescendantOf(game) then kept[item] = nil end
		end
	end
end

task.spawn(function()
	while true do
		task.wait(10)
		Keep.clean()
	end
end)

return Keep
