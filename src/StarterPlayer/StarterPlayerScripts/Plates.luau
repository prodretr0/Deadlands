-- Puts a real metal plate, modelled in Blender, behind each menu panel. A plate is placed in front of the
-- camera so that it covers its panel exactly, whatever the screen size, and the stage lights reflect off it.
local Kit = require(script.Parent:WaitForChild("Kit"))
local Plates = {}

local DEPTH = 6 -- studs from the camera, in front of the avatar; layers sit a little closer
local THICK = 0.09
local RIM = 3 -- glowing border, in menu pixels
local DARK = Color3.fromRGB(46, 40, 92)

local folder = Instance.new("Folder")
folder.Name = "MenuPlates"
local all = {}
local parts, frames = {}, {}

-- options: layer. face needs a size in pixels.
function Plates.add(face, color, options)
	options = options or {}
	local shape = Kit.plate(face.Size.X.Offset, face.Size.Y.Offset)
	local plate = {
		face = face, color = color, layer = options.layer or 0, hover = false, lit = false, kick = 0, grow = 0, glow = 0,
		metal = Kit.part(shape, "Metal", DARK, folder), rim = Kit.part(shape, "Neon", color, folder),
	}
	table.insert(all, plate)
	return plate
end

local function onScreen(face, gui)
	while face ~= gui do
		if not face or not face.Visible then return false end
		face = face.Parent
	end
	return true
end

function Plates.hide()
	folder.Parent = nil
end

-- Where the middle of a panel is, this far in front of the camera, and how many studs one pixel is there.
-- full is a ScreenGui with no insets: the 3D picture fills the whole display, also behind notches and home bars.
-- (camera.ViewportSize is only the safe area, so it must not be used here.)
function Plates.project(face, full, camera, depth)
	local view = full.AbsoluteSize
	local pixel = 2 * math.tan(math.rad(camera.FieldOfView / 2)) / view.Y * depth
	local center = face.AbsolutePosition - full.AbsolutePosition + face.AbsoluteSize / 2 - view / 2
	return camera.CFrame * CFrame.new(center.X * pixel, -center.Y * pixel, -depth), pixel
end

-- gui has no insets, see Plates.project
function Plates.update(gui, camera, scale, dt, still)
	folder.Parent = workspace
	table.clear(parts)
	table.clear(frames)
	local view = gui.AbsoluteSize
	local tall = 2 * math.tan(math.rad(camera.FieldOfView / 2)) / view.Y -- studs per pixel, per stud of depth
	local origin = gui.AbsolutePosition
	local base = camera.CFrame
	local ease = if still then 1 else 1 - math.exp(-14 * dt)
	for _, plate in all do
		local position, size = plate.face.AbsolutePosition - origin, plate.face.AbsoluteSize
		local seen = position.X < view.X + 100 and position.X + size.X > -100 and onScreen(plate.face, gui)
		if not seen then
			if plate.seen ~= false then
				plate.seen = false
				plate.metal.Transparency, plate.rim.Transparency = 1, 1
			end
			continue
		end
		if not plate.seen then
			plate.seen = true
			plate.metal.Transparency, plate.rim.Transparency = 0, 0
		end
		plate.grow += ((if plate.hover then 1 else 0) - plate.grow) * ease
		plate.glow += ((if plate.lit then 1 else 0) - plate.glow) * ease
		plate.kick += (0 - plate.kick) * ease
		if plate.rim.Color ~= plate.color then plate.rim.Color = plate.color end
		local tint = DARK:Lerp(plate.color, plate.glow * 0.85 + plate.grow * (1 - plate.glow) * 0.22)
		if plate.metal.Color ~= tint then plate.metal.Color = tint end

		local center = position + size / 2 - view / 2
		-- hovering brings the plate forward and widens its border; pressing pushes it back
		local depth = DEPTH - plate.layer * 0.12 - plate.grow * 0.07 + plate.kick * 0.2
		local k = tall * depth
		local plateSize = Vector3.new(math.max(size.X * tall * DEPTH, 0.05), math.max(size.Y * tall * DEPTH, 0.05), THICK)
		if (plate.metal.Size - plateSize).Magnitude > 0.001 then plate.metal.Size = plateSize end
		table.insert(parts, plate.metal)
		table.insert(frames, base * CFrame.new(center.X * k, -center.Y * k, -depth - THICK / 2) * Kit.FLIP)

		local rimDepth = depth + THICK * 0.7
		local k2 = tall * rimDepth
		local border = (RIM + plate.grow * 3) * scale * 2 * k2
		local rimSize = Vector3.new(size.X * k2 + border, size.Y * k2 + border, 0.02)
		if (plate.rim.Size - rimSize).Magnitude > 0.001 then plate.rim.Size = rimSize end
		table.insert(parts, plate.rim)
		table.insert(frames, base * CFrame.new(center.X * k2, -center.Y * k2, -rimDepth - 0.01) * Kit.FLIP)
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

return Plates
