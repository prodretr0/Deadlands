-- Puts a gun in a fighter's hand. The guns are modelled in Blender (see art/blender/build_guns.py) and live in
-- ReplicatedStorage.GunKit: one folder per gun with a textured Body and a glowing Neon mesh.
-- Forward is -Z, up is +Y, the grip is at the origin.
local V = Vector3.new
local kit = game:GetService("ReplicatedStorage"):WaitForChild("GunKit")
local Weapons = require(script.Parent:WaitForChild("WeaponConfig"))

local function attach(model, gun, arm, offset, barrelName, glow)
	-- held slightly out, up and forward so it shows from behind the fighter
	local grip = arm.CFrame * CFrame.new(0, -1, 0) * CFrame.Angles(math.rad(-90), 0, 0) * CFrame.new(offset)
	local function join(part, at)
		part.CFrame = grip * at
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = arm, part
		weld.Parent = part
		part.Parent = model
	end
	for _, name in { "Body", "Neon" } do
		local mesh = gun:WaitForChild(name)
		local part = mesh:Clone()
		if name == "Neon" then part.Color = gun:GetAttribute(glow) end
		join(part, mesh:GetAttribute("Offset"))
	end
	-- an invisible part whose front is the muzzle, for flashes and tracers
	local barrel = Instance.new("Part")
	barrel.Name = barrelName
	barrel.Size = V(0.1, 0.1, 0.2)
	barrel.Transparency = 1
	barrel.CanCollide, barrel.CanQuery, barrel.CanTouch, barrel.CastShadow = false, false, false, false
	barrel.Massless = true
	join(barrel, CFrame.new(gun:GetAttribute("Muzzle") + V(0, 0, 0.1)))
end

return function(index: number, hand: BasePart): Model
	local weapon = Weapons[index]
	local gun = kit:WaitForChild(weapon.Model)
	local model = Instance.new("Model")
	model.Name = "Rifle" -- the pose and effects scripts look for this name
	model:SetAttribute("Index", index)
	attach(model, gun, hand, V(0.3, 0.3, -0.25), "Barrel", "Glow")
	if weapon.Dual then
		local left = hand.Parent and hand.Parent:FindFirstChild("Left Arm")
		if left then
			attach(model, gun, left, V(-0.3, 0.3, -0.25), "BarrelLeft", "GlowLeft")
		else
			-- menu preview: show the second gun behind and below the first
			attach(model, gun, hand, V(-0.5, -0.6, 0.55), "BarrelLeft", "GlowLeft")
		end
	end
	return model
end
