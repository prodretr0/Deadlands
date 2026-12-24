--!strict
-- Where the rifle and both hands go. Used by the soldier's body and by the first person view.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Keep = require(game:GetService("ReplicatedStorage"):WaitForChild("Rules"):WaitForChild("Keep"))
local Body = require(script.Parent:WaitForChild("Body"))
local Rifle = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("Rifle"))

local Hold = {}

-- points on the rifle, from its grip. The barrel points along -Z.
Hold.GRIP = Vector3.new(0, -0.08, 0.02)
Hold.SUPPORT = Vector3.new(0, 0, -1.02)
Hold.MAGAZINE = Vector3.new(0, -0.35, -0.42)
Hold.SIGHT = Vector3.new(0, 0.42, -0.25)
Hold.MUZZLE = Vector3.new(0, 0.14, -2.05)

local AIM = CFrame.new(0, -0.42, -0.6)
local READY = CFrame.new(0.36, -0.62, -0.72) * CFrame.Angles(math.rad(-2), math.rad(4), 0)
local SPRINT = CFrame.new(0.15, -1.0, -0.75) * CFrame.Angles(math.rad(-28), math.rad(48), math.rad(8))
-- tactical sprint: the main arm holds the rifle up, muzzle to the sky
local TACTICAL = CFrame.new(0.84, -0.98, -1.0) * CFrame.Angles(0, 0, math.rad(7)) * CFrame.Angles(0, math.rad(38), 0) * CFrame.Angles(math.rad(80), 0, 0)
local RELOAD = CFrame.new(0.3, -0.6, -0.66) * CFrame.Angles(math.rad(14), math.rad(12), math.rad(-24))

local BELT = Vector3.new(-0.35, -1.0, 0.1)

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local busy: { [Instance]: number } = Keep.new()
local raised: { [Instance]: number } = Keep.new()

-- `view` is the eye looking along the aim, `chest` the upper torso, both in the same space.
-- `swing` is the free arm in a tactical sprint: 1 forward, -1 back.
-- Returns the rifle's frame and where the right and left hands go.
function Hold.pose(root: Instance, view: CFrame, chest: CFrame, dt: number, swing: number): (CFrame, Vector3, Vector3)
	local now = time()
	local aim = smooth((root:GetAttribute("AimBlend") or 0) :: number)
	local moving = root:GetAttribute("Sprinting") == true or now < ((root:GetAttribute("VaultEndsAt") or -99) :: number)
	local away = busy[root] or 0
	away += ((if moving then 1 else 0) - away) * (1 - math.exp(-14 * dt))
	busy[root] = away
	local up = raised[root] or 0
	up += ((if root:GetAttribute("Tactical") == true then 1 else 0) - up) * (1 - math.exp(-10 * dt))
	raised[root] = up
	up = smooth(up)

	local offset = READY:Lerp(AIM, aim)
	local hand = Hold.SUPPORT
	local ends = (root:GetAttribute("ReloadEndsAt") or 0) :: number
	if ends > 0 then
		local total = (root:GetAttribute("ReloadTime") or Rifle.Reload) :: number
		local t = math.clamp(1 - (ends - now) / total, 0, 1)
		offset = offset:Lerp(RELOAD, smooth(t / 0.15) * (1 - smooth((t - 0.85) / 0.15)))
		-- hand to the magazine, down to the belt, back up, and forward again
		if t < 0.2 then hand = Hold.SUPPORT:Lerp(Hold.MAGAZINE, smooth(t / 0.2))
		elseif t < 0.45 then hand = Hold.MAGAZINE:Lerp(BELT, smooth((t - 0.2) / 0.25))
		elseif t < 0.7 then hand = BELT:Lerp(Hold.MAGAZINE, smooth((t - 0.45) / 0.25))
		else hand = Hold.MAGAZINE:Lerp(Hold.SUPPORT, smooth((t - 0.75) / 0.25)) end
	end
	local gun = view * offset
	-- running keeps the rifle with the chest, not the eyes
	local _, yaw = view:ToOrientation()
	local level = CFrame.new(view.Position) * CFrame.Angles(0, yaw, 0)
	local pump = CFrame.new(0, -0.05 * math.abs(swing), 0.07 * swing) * CFrame.Angles(math.rad(5) * swing, 0, 0) -- the main arm works too
	gun = gun:Lerp(level * SPRINT:Lerp(pump * TACTICAL, up), smooth(away))
	-- the rifle never ends up behind the chest
	local inside = chest:PointToObjectSpace(gun.Position)
	if inside.Z > -0.45 then gun += chest.LookVector * (inside.Z + 0.45) end
	local support = gun:PointToWorldSpace(hand)
	-- the free arm swings against the main one
	support = support:Lerp(level:PointToWorldSpace(Vector3.new(-0.66, -1.2, -0.5) + Vector3.new(0.12, 0.34, -0.75) * swing), up * smooth(away))
	-- climbing: the left hand goes down onto the wall
	support = support:Lerp(level:PointToWorldSpace(Vector3.new(-0.5, -1.45, -1.2)), smooth(Body.climb(root)))
	return gun, gun:PointToWorldSpace(Hold.GRIP), support
end

-- How far the magazine is from its place in the rifle.
function Hold.magazineOffset(root: Instance): Vector3
	local ends = (root:GetAttribute("ReloadEndsAt") or 0) :: number
	if ends == 0 then return Vector3.zero end
	local t = 1 - (ends - time()) / ((root:GetAttribute("ReloadTime") or Rifle.Reload) :: number)
	if t < 0.2 or t >= 0.7 then return Vector3.zero end
	local away = if t < 0.45 then smooth((t - 0.2) / 0.25) else 1 - smooth((t - 0.45) / 0.25)
	return (BELT - Hold.MAGAZINE) * away
end

return Hold
