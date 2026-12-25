--!strict
-- Bullet flight, damage, walls and recoil. No game state. `gun` is a gun's numbers, the bare rifle's if left out.
local Rifle = require(script.Parent.Parent:WaitForChild("Config"):WaitForChild("Rifle"))

local Ballistics = {}

function Ballistics.step(pos: Vector3, vel: Vector3, dt: number, gun: any?): (Vector3, Vector3)
	local nextVel = vel - Vector3.new(0, (gun or Rifle).BulletDrop * dt, 0)
	return pos + (vel + nextVel) * 0.5 * dt, nextVel
end

local BODY = { UpperTorso = true, LowerTorso = true }
local HEAD = { Head = true, Neck = true, Ears = true, Mouth = true }

function Ballistics.damage(distance: number, part: string, from: any?): number
	local gun = from or Rifle
	local isHead = HEAD[part] or string.find(part, "Brow") or string.find(part, "Eyelid") or string.find(part, "Pupil") or string.find(part, "Sclera")
	local base = if isHead then gun.Head elseif BODY[part] then gun.Body else gun.Limb
	local far = math.clamp((distance - gun.FullRange) / (gun.LongRange - gun.FullRange), 0, 1)
	return base * (1 + (gun.LongShare - 1) * far)
end

-- The share of damage kept, or nil when the wall stops the bullet.
function Ballistics.penetrate(material: Enum.Material, thickness: number, from: any?): number?
	local gun = from or Rifle
	if gun.Soft[material] and thickness <= gun.SoftThickness then return gun.SoftShare end
	return nil
end

local STANCE = { Stand = 1, Crouch = 0.75, Slide = 1, Prone = 0.5 }

-- Degrees of kick, right and up, for the nth shot of a burst. A set pattern, so it can be learned.
function Ballistics.recoil(shot: number, stance: string, aiming: boolean, moving: boolean, stamina: number, from: any?): Vector2
	local gun = from or Rifle
	local scale = (STANCE[stance] or 1) * (if aiming then 1 else 1.3) * (if moving then 1.3 else 1) * (1.25 - 0.25 * math.clamp(stamina / 100, 0, 1))
	local climb = if shot <= 2 then 1.4 elseif shot <= 8 then 1 else 0.7
	local side = math.sin(shot * 0.7) + (if shot > 8 then 0.6 * math.sin(shot * 0.31) else 0)
	return Vector2.new(side * gun.RecoilSide, climb * gun.RecoilUp) * scale
end

-- Turns a direction by a random amount inside a cone. The same seed gives the same turn.
function Ballistics.spread(direction: Vector3, degrees: number, seed: number): Vector3
	local random = Random.new(seed)
	local roll, off = random:NextNumber() * 2 * math.pi, math.sqrt(random:NextNumber()) * math.rad(degrees)
	return (CFrame.lookAlong(Vector3.zero, direction) * CFrame.Angles(0, 0, roll) * CFrame.Angles(off, 0, 0)).LookVector
end

-- How far along the ray a box is hit, or nil. `ray` is the whole step, not a unit vector. Returns 0 to 1.
function Ballistics.hitBox(cframe: CFrame, size: Vector3, origin: Vector3, ray: Vector3): number?
	local o, d = cframe:PointToObjectSpace(origin), cframe:VectorToObjectSpace(ray)
	local near, far = 0, 1
	for _, axis in { "X", "Y", "Z" } do
		local from, along, half = (o :: any)[axis], (d :: any)[axis], (size :: any)[axis] / 2
		if math.abs(along) < 1e-9 then
			if math.abs(from) > half then return nil end
		else
			local a, b = (-half - from) / along, (half - from) / along
			near, far = math.max(near, math.min(a, b)), math.min(far, math.max(a, b))
			if near > far then return nil end
		end
	end
	return near
end

return Ballistics
