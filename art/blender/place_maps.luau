-- Puts the maps together in Studio from the imported kit. Run once in Edit mode, after inserting the
-- "Deadlands Maps" asset as ServerStorage.MapKitImport. KIT and MAPS come from maps.json (see build_maps.py).
--
-- KIT lines:  Piece|Surface:size/centre,...|solids     B is a box, W a wedge: size/position/turn
-- MAPS lines: Piece=x z turn paint glow height,...     P is pink. Only Red's half: Blue's is the same half turned round.
local KIT, MAPS = ... -- text, and { [name] = { size, ground, half, once, home, side } }

local ServerStorage = game:GetService("ServerStorage")
local import = ServerStorage.MapKitImport
local GROUND = 1 -- the height players stand at, the same on every map
local TINTED = { Plaster = true, Paint = true, Leaf = true }
local SWAP = { e2475a = "3f7fe0", f08a3c = "35b8b0", f0bc48 = "6cc4ea", e65aa8 = "8a5ad6", P = "28ebff" }

local function numbers(text, split)
	local list = {}
	for value in string.gmatch(text, `[^{split}]+`) do table.insert(list, tonumber(value) or value) end
	return list
end

local kit = {}
for line in string.gmatch(KIT, "[^\n]+") do
	local name, looks, solids = string.match(line, "^(%w+)|([^|]*)|(.*)$")
	local entry = { looks = {}, solids = {} }
	for surface, data in string.gmatch(looks, "(%w+):([^,]+)") do
		local v = numbers(data, "/")
		local mesh = assert(import:FindFirstChild(`{name}__{surface}`, true), name)
		if not mesh:IsA("MeshPart") then mesh = mesh:FindFirstChildWhichIsA("MeshPart", true) end
		-- the importer turns every mesh half way round
		table.insert(entry.looks, { surface = surface, mesh = mesh, at = CFrame.new(v[4], v[5], v[6]) * CFrame.Angles(0, math.pi, 0) })
	end
	for kind, data in string.gmatch(solids, "([BW])([^,]+)") do
		local v = numbers(data, "/")
		table.insert(entry.solids, { wedge = kind == "W", size = Vector3.new(v[1], v[2], v[3]), at = CFrame.new(v[4], v[5], v[6]) * CFrame.Angles(math.rad(v[7] or 0), math.rad(v[8] or 0), math.rad(v[9] or 0)) })
	end
	kit[name] = entry
end

-- Lights belong to a piece and a surface. None cast shadows: with this many, that is what would cost speed.
local WARM = Color3.fromRGB(255, 206, 140)
local GLOWS = { -- { where, range, colour }, no place means on the part itself; no colour means the neon's own
	Generator__Neon = { { nil, 15 } }, Cabinet__Neon = { { nil, 15 } }, Monument__Neon = { { nil, 15 } }, Husk__Neon = { { nil, 15 } },
	Deck__Neon = { { Vector3.new(0, -1, 0), 20 } },
	House__Plaster = { { Vector3.new(3, -2, 0), 20, WARM }, { Vector3.new(3, 7, 0), 20, WARM } },
	Shop__Neon = { { Vector3.new(0, -2, 2), 16 } }, Shop__Plaster = { { Vector3.new(0, 3, 0), 18, WARM } },
}
local function light(part, piece, surface)
	if piece == "Lamp" and surface == "Neon" then
		local lamp = Instance.new("SpotLight")
		lamp.Face, lamp.Angle, lamp.Range, lamp.Brightness = Enum.NormalId.Bottom, 110, 24, 1.4
		lamp.Color, lamp.Shadows, lamp.Parent = part.Color:Lerp(Color3.new(1, 1, 1), 0.58), false, part
	end
	for _, glow in GLOWS[`{piece}__{surface}`] or {} do
		local parent = part
		if glow[1] then
			parent = Instance.new("Attachment")
			parent.Name, parent.Position, parent.Parent = "Glow", glow[1], part
		end
		local point = Instance.new("PointLight")
		point.Range, point.Brightness, point.Color, point.Shadows, point.Parent = glow[2], 0.55, glow[3] or part.Color, false, parent
	end
end

local function block(parent, size, at, wedge)
	local part = Instance.new(if wedge then "WedgePart" else "Part")
	part.Name = "Solid"
	part.Anchored, part.Transparency, part.CastShadow, part.CanTouch = true, 1, false, false
	part.Size, part.CFrame, part.Parent = size, at, parent
	return part
end

local folder = ServerStorage:FindFirstChild("Maps") or Instance.new("Folder")
folder.Name = "Maps"
folder.Parent = ServerStorage
for name, map in MAPS do
	local old = folder:FindFirstChild(name)
	if old then old:Destroy() end
	local model, looks, solids, spawns = Instance.new("Model"), Instance.new("Folder"), Instance.new("Folder"), Instance.new("Folder")
	model.Name, looks.Name, solids.Name, spawns.Name = name, "Looks", "Solids", "Spawns"
	looks.Parent, solids.Parent, spawns.Parent = model, model, model

	local function place(piece, base, paint, glow)
		for _, look in kit[piece].looks do
			local part = look.mesh:Clone()
			part.Name = piece
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
			part.CFrame = base * look.at
			-- the importer leaves this one sheet face down
			if piece == "HollowGround" and part.Size.X > 400 then part.CFrame *= CFrame.Angles(math.pi, 0, 0) end
			if look.surface == "Neon" then
				part.Material, part.Color, part.CastShadow = Enum.Material.Neon, Color3.fromHex(glow), false
			else
				local color = if TINTED[look.surface] then Color3.fromHex(paint) else Color3.new(1, 1, 1)
				part.Material, part.Color = Enum.Material.SmoothPlastic, color
				part:FindFirstChildOfClass("SurfaceAppearance").Color = color
				part.CastShadow = not string.find(piece, "Ground") and piece ~= "Tuft"
			end
			light(part, piece, look.surface)
			part.Parent = looks
		end
		for _, shape in kit[piece].solids do block(solids, shape.size, base * shape.at, shape.wedge) end
	end
	local function at(x, y, z, turn) return CFrame.new(x, y + GROUND, z) * CFrame.Angles(0, math.rad(turn), 0) end
	local HALF_TURN = CFrame.Angles(0, math.pi, 0)

	place(map.ground, CFrame.new(0, GROUND, 0), "ffffff", "ffe13c")
	block(solids, Vector3.new(map.size[1] + 80, 1, map.size[2] + 80), CFrame.new(0, GROUND - 0.5, 0))
	for line in string.gmatch(map.half, "[^\n]+") do
		local piece, list = string.match(line, "^(%w+)=(.*)$")
		for item in string.gmatch(list, "[^,]+") do
			local x, z, turn, paint, glow, y = string.match(item, "^(%S+) (%S+) (%S+) (%S+) (%S+) ?(%S*)$")
			local base = at(tonumber(x), tonumber(y) or 0, tonumber(z), tonumber(turn))
			place(piece, base, paint, if glow == "P" then "ff2daa" else glow)
			place(piece, HALF_TURN * base, SWAP[paint] or paint, SWAP[glow] or glow)
		end
	end
	for _, item in map.once do place(item[1], at(item[2], item[5] or 0, item[3], item[4]), "f0bc48", "ffe13c") end

	for kind, list in { home = map.home, side = map.side } do
		for _, spot in list do
			for side, base in { Red = at(spot[1], 0.4, spot[2], spot[3]), Blue = HALF_TURN * at(spot[1], 0.4, spot[2], spot[3]) } do
				local part = block(spawns, Vector3.new(4, 0.2, 4), base)
				part.Name, part.CanCollide, part.CanQuery = "Spawn", false, false
				part:SetAttribute("Side", side)
				part:SetAttribute("Kind", kind)
			end
		end
	end
	-- nobody leaves the map
	for s = -1, 1, 2 do
		block(solids, Vector3.new(map.size[1] + 4, 90, 2), CFrame.new(0, 44, s * (map.size[2] / 2 + 1))).Name = "Edge"
		block(solids, Vector3.new(2, 90, map.size[2] + 4), CFrame.new(s * (map.size[1] / 2 + 1), 44, 0)).Name = "Edge"
	end
	model:SetAttribute("SizeX", map.size[1])
	model:SetAttribute("SizeZ", map.size[2])
	model.WorldPivot = CFrame.identity
	model.Parent = folder
	task.wait()
end
return folder
