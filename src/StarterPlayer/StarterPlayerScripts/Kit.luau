-- Builds things from the Blender models in ReplicatedStorage.MenuKit.
-- Each model is a folder of meshes named by role (Metal, Dark, Neon, Screen); the role decides the look.
local models = game:GetService("ReplicatedStorage"):WaitForChild("MenuKit")
local Material = Enum.Material

local Kit = {}
Kit.FLIP = CFrame.Angles(0, math.pi, 0) -- the importer turns models to face -Z; the menu wants them facing the camera

local LOOK = {
	Metal = { Color3.fromRGB(74, 66, 138), Material.Metal },
	Dark = { Color3.fromRGB(24, 20, 48), Material.Metal },
	Neon = { Color3.fromRGB(40, 235, 255), Material.Neon },
	Screen = { Color3.fromRGB(255, 45, 170), Material.Neon },
	NeonA = { Color3.fromRGB(24, 130, 160), Material.Neon },
	NeonB = { Color3.fromRGB(165, 28, 112), Material.Neon },
}

-- One mesh on its own.
function Kit.part(model, role, color, parent)
	local new = models:WaitForChild(model):WaitForChild(role):Clone()
	local look = LOOK[role]
	new.Color, new.Material = color or look[1], look[2]
	new.Parent = parent
	return new
end

-- A whole model. scale is a Vector3; colors can replace the colour of a role.
-- Returns { parts = { [role] = MeshPart }, move = function(CFrame) }; the CFrame is the model's base, facing +Z.
function Kit.build(model, parent, at, scale, colors)
	local built = { parts = {} }
	local offsets = {}
	for _, mesh in models:WaitForChild(model):GetChildren() do
		local new = Kit.part(model, mesh.Name, colors and colors[mesh.Name], parent)
		new.Size *= scale or Vector3.one
		offsets[new] = Kit.FLIP * CFrame.new(mesh:GetAttribute("Offset") * (scale or Vector3.one))
		built.parts[mesh.Name] = new
	end
	function built.move(cf)
		for part, offset in offsets do part.CFrame = cf * offset end
	end
	if at then built.move(at) end
	return built
end

-- The plate whose shape is closest to this width and height, so its corners are not stretched.
local PLATES = { PlateA06 = 0.6, PlateA10 = 1, PlateA20 = 2, PlateA32 = 3.2, PlateA45 = 4.5, PlateA75 = 7.5 }
function Kit.plate(width, height)
	local best, difference = nil, math.huge
	for name, aspect in PLATES do
		local gap = math.abs(math.log(width / height / aspect))
		if gap < difference then best, difference = name, gap end
	end
	return best
end

return Kit
