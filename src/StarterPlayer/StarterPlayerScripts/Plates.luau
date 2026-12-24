-- Puts a real metal plate behind each menu panel. A plate is placed in front of the camera so that it
-- covers its panel exactly, whatever the screen size, and the stage lights reflect off it.
local Plates = {}

local DEPTH = 24 -- studs from the camera; layers sit a little closer
local RIM = 3 -- glowing border, in menu pixels
local DARK = Color3.fromRGB(46, 40, 92)

local folder = Instance.new("Folder")
folder.Name = "MenuPlates"
local all = {}
local parts, frames = {}, {}

local function part(color, material)
	local new = Instance.new("Part")
	new.Anchored = true
	new.CanCollide, new.CanQuery, new.CanTouch, new.CastShadow = false, false, false, false
	new.Color, new.Material = color, material
	new.Size = Vector3.one * 0.05
	new.Parent = folder
	return new
end

-- options: material, layer
function Plates.add(face, color, options)
	options = options or {}
	local plate = {
		face = face, color = color, layer = options.layer or 0, hover = false, lit = false, kick = 0, grow = 0, glow = 0,
		metal = part(DARK, options.material or Enum.Material.DiamondPlate), rim = part(color, Enum.Material.Neon),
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

-- safe is a ScreenGui with device safe insets: the camera's viewport starts at its corner, not at the notch
function Plates.update(gui, safe, camera, scale, dt, still)
	folder.Parent = workspace
	table.clear(parts)
	table.clear(frames)
	local view = camera.ViewportSize
	local tall = 2 * math.tan(math.rad(camera.FieldOfView / 2)) / view.Y -- studs per pixel, per stud of depth
	local origin = safe.AbsolutePosition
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
		local tint = DARK:Lerp(plate.color, plate.glow * 0.85 + plate.grow * (1 - plate.glow) * 0.22)
		if plate.metal.Color ~= tint then plate.metal.Color = tint end

		local center = position + size / 2 - view / 2
		-- hovering brings the plate forward and widens its border; pressing pushes it back
		local depth = DEPTH - plate.layer * 0.3 - plate.grow * 0.25 + plate.kick * 0.7
		local k = tall * depth
		local plateSize = Vector3.new(math.max(size.X * tall * DEPTH, 0.05), math.max(size.Y * tall * DEPTH, 0.05), 0.12)
		if (plate.metal.Size - plateSize).Magnitude > 0.004 then plate.metal.Size = plateSize end
		table.insert(parts, plate.metal)
		table.insert(frames, base * CFrame.new(center.X * k, -center.Y * k, -depth - 0.06))

		local rimDepth = depth + 0.14
		local k2 = tall * rimDepth
		local border = (RIM + plate.grow * 3) * scale * 2 * k2
		local rimSize = Vector3.new(size.X * k2 + border, size.Y * k2 + border, 0.05)
		if (plate.rim.Size - rimSize).Magnitude > 0.004 then plate.rim.Size = rimSize end
		table.insert(parts, plate.rim)
		table.insert(frames, base * CFrame.new(center.X * k2, -center.Y * k2, -rimDepth - 0.05))
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

return Plates
