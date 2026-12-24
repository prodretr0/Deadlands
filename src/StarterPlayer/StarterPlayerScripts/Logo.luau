-- The DEADLANDS logo, one Blender letter at a time, so the letters can move on their own.
local Kit = require(script.Parent:WaitForChild("Kit"))
local Neon = require(script.Parent:WaitForChild("Neon"))

local Logo = {}
local ROWS = { "DEAD", "LANDS" }
local PITCH = 6.2 -- from one letter to the next, in letter pixels
local FACE = Color3.fromRGB(226, 232, 255)
Logo.WIDTH = #ROWS[2] * PITCH - 0.5
Logo.HEIGHT = 12.6

local folder = Instance.new("Folder")
folder.Name = "Logo"
local letters = {}
for row, word in ROWS do
	for column = 1, #word do
		local model = "Letter" .. string.sub(word, column, column)
		local metal = Kit.part(model, "Metal", FACE, folder)
		local glow = Kit.part(model, "Neon", if row == 1 then Neon.PINK else Neon.CYAN, folder)
		table.insert(letters, {
			metal = metal, glow = glow, metalSize = metal.Size, glowSize = glow.Size, row = row, column = column, word = #word,
			metalZ = -0.7, glowZ = -1.25,
		})
	end
end
Logo.count = #letters

local unit = 0
local parts, frames = {}, {}

-- center: middle of the logo. size: studs per letter pixel. centered: 1 lines the rows up in the middle, 0 on the left.
-- offset(i): where letter i is, relative to its place, in letter pixels; return nil to hide it.
function Logo.place(center, size, centered, transparency, offset)
	folder.Parent = workspace
	if math.abs(size - unit) > 1e-5 then
		unit = size
		for _, letter in letters do letter.metal.Size, letter.glow.Size = letter.metalSize * size, letter.glowSize * size end
	end
	table.clear(parts)
	table.clear(frames)
	for i, letter in letters do
		local move = offset(i, letter)
		local seen = if move then transparency else 1
		if letter.seen ~= seen then
			letter.seen = seen
			letter.metal.Transparency, letter.glow.Transparency = seen, seen
		end
		if move then
			local wide = Logo.WIDTH + (letter.word * PITCH - 0.5 - Logo.WIDTH) * centered
			local x = -wide / 2 + 2.6 + (letter.column - 1) * PITCH + move.X
			local y = (if letter.row == 1 then 3.3 else -3.3) + move.Y
			local base = center * CFrame.new(x * size, y * size, move.Z * size) * move.Rotation
			table.insert(parts, letter.metal)
			table.insert(frames, base * CFrame.new(0, 0, letter.metalZ * size) * Kit.FLIP)
			table.insert(parts, letter.glow)
			table.insert(frames, base * CFrame.new(0, 0, letter.glowZ * size) * Kit.FLIP)
		end
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

function Logo.hide() folder.Parent = nil end

return Logo
