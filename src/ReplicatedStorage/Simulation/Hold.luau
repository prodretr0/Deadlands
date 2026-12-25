--!strict
-- Where the guns and both hands go. Used by the soldier's body and by the first person view.
local Keep = require(game:GetService("ReplicatedStorage"):WaitForChild("Rules"):WaitForChild("Keep"))
local Body = require(script.Parent:WaitForChild("Body"))
local Gun = require(script.Parent:WaitForChild("Gun"))

local Hold = {}

local function turned(x: number, y: number, z: number): CFrame return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z)) end

-- Aim, Ready and Reload are from the eye. Sprint and Tactical are from the eye too, but stay level.
-- Stowed is from the chest, or from the hips. Via is a place beside the chest that the gun passes on its way there.
-- Grab is the share of taking it out that the hand spends reaching for it.
type Set = { Aim: number, Ready: CFrame, Sprint: CFrame, Tactical: CFrame, Reload: CFrame, Stowed: CFrame, OnHip: boolean, Via: CFrame, Grab: number }
local SETS: { [string]: Set } = {
	Rifle = {
		Aim = -0.6,
		Ready = CFrame.new(0.36, -0.62, -0.72) * turned(-2, 4, 0),
		Sprint = CFrame.new(0.15, -1.0, -0.75) * turned(-28, 48, 8),
		-- tactical sprint: the main arm holds the rifle up, muzzle to the sky
		Tactical = CFrame.new(0.84, -0.98, -1.0) * turned(0, 0, 7) * turned(0, 38, 0) * turned(80, 0, 0),
		Reload = CFrame.new(0.3, -0.6, -0.66) * turned(14, 12, -24),
		-- flat across the back: stock over the right shoulder, barrel down to the left hip
		Stowed = CFrame.lookAlong(Vector3.new(0.34, 0.42, 0.5), Vector3.new(-0.45, -0.89, 0), Vector3.new(-0.89, 0.45, 0)),
		OnHip = false,
		Via = CFrame.lookAlong(Vector3.new(0.95, 0.75, 0.05), Vector3.new(0.12, -0.98, 0.15), -Vector3.zAxis),
		Grab = 0,
	},
	Pistol = {
		Aim = -1.1,
		Ready = CFrame.new(0.2, -0.5, -1.05) * turned(-2, 4, 0),
		Sprint = CFrame.new(0.3, -0.85, -0.8) * turned(24, 30, 0),
		Tactical = CFrame.new(0.72, -0.8, -0.85) * turned(68, 12, 0),
		Reload = CFrame.new(0.18, -0.42, -0.85) * turned(20, 14, -22),
		Stowed = CFrame.lookAlong(Vector3.new(0.66, 0.02, 0.02), Vector3.new(0.03, -1, 0.06), -Vector3.zAxis),
		OnHip = true,
		Via = CFrame.lookAlong(Vector3.new(0.72, -0.62, -0.4), Vector3.new(0, -0.75, -0.65), Vector3.yAxis),
		Grab = 0.4,
	},
}
local HIPS = CFrame.new(0, -1, 0) -- from the chest, when nobody says where they are

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local busy: { [Instance]: number } = Keep.new()
local raised: { [Instance]: number } = Keep.new()

-- Where a gun hangs when it is put away.
function Hold.stowed(slot: number, chest: CFrame, hips: CFrame?): CFrame
	local set = SETS[Gun.SLOTS[slot]]
	return (if set.OnHip then hips or chest * HIPS else chest) * set.Stowed
end

-- `view` is the eye looking along the aim, `chest` the upper torso, both in the same space. So are the hips, if known.
-- `swing` is the free arm in a tactical sprint: 1 forward, -1 back.
-- Returns the frame of the gun in the hands, where the right and left hands go, how free the left arm is,
-- and how far the right elbow is up for reaching over the shoulder (both 0 to 1).
function Hold.pose(root: Instance, view: CFrame, chest: CFrame, dt: number, swing: number, hips: CFrame?): (CFrame, Vector3, Vector3, number, number)
	local now = time()
	local slot, out = Gun.hands(root)
	local stats = Gun.stats(root, slot)
	local set = SETS[stats.Name]
	local aim = smooth((root:GetAttribute("AimBlend") or 0) :: number)
	local ends = (root:GetAttribute("ReloadEndsAt") or 0) :: number
	-- reloading on the run brings the gun up from the running hold
	local moving = (root:GetAttribute("Sprinting") == true and ends == 0) or now < ((root:GetAttribute("VaultEndsAt") or -99) :: number)
	local away = busy[root] or 0
	away += ((if moving then 1 else 0) - away) * (1 - math.exp(-14 * dt))
	busy[root] = away
	local up = raised[root] or 0
	up += ((if root:GetAttribute("Tactical") == true and ends == 0 then 1 else 0) - up) * (1 - math.exp(-10 * dt))
	raised[root] = up
	up = smooth(up)

	local offset = set.Ready:Lerp(CFrame.new(0, -stats.SightHeight, set.Aim), aim)
	local hand = stats.Support
	if ends > 0 then
		local total = (root:GetAttribute("ReloadTime") or stats.Reload) :: number
		local t = math.clamp(1 - (ends - now) / total, 0, 1)
		offset = offset:Lerp(set.Reload, smooth(t / 0.15) * (1 - smooth((t - 0.85) / 0.15)))
		-- hand to the magazine, down to the belt, back up, and forward again
		if t < 0.2 then hand = stats.Support:Lerp(stats.MagazineHand, smooth(t / 0.2))
		elseif t < 0.45 then hand = stats.MagazineHand:Lerp(stats.Belt, smooth((t - 0.2) / 0.25))
		elseif t < 0.7 then hand = stats.Belt:Lerp(stats.MagazineHand, smooth((t - 0.45) / 0.25))
		else hand = stats.MagazineHand:Lerp(stats.Support, smooth((t - 0.75) / 0.25)) end
	end
	local gun = view * offset
	-- running keeps the gun with the chest, not the eyes
	local _, yaw = view:ToOrientation()
	local level = CFrame.new(view.Position) * CFrame.Angles(0, yaw, 0)
	local pump = CFrame.new(0, -0.05 * math.abs(swing), 0.07 * swing) * CFrame.Angles(math.rad(5) * swing, 0, 0) -- the main arm works too
	gun = gun:Lerp(level * set.Sprint:Lerp(pump * set.Tactical, up), smooth(away))
	-- the gun never ends up behind the chest
	local inside = chest:PointToObjectSpace(gun.Position)
	if inside.Z > -0.45 then gun += chest.LookVector * (inside.Z + 0.45) end
	local support = gun:PointToWorldSpace(hand)
	-- climbing: the left hand goes down onto the wall
	support = support:Lerp(level:PointToWorldSpace(Vector3.new(-0.5, -1.45, -1.2)), smooth(Body.climb(root)))
	if out >= 1 then return gun, gun:PointToWorldSpace(stats.Hand), support, up * smooth(away), 0 end

	-- swapping: a curve from where it hangs, round the side of the body, to the hands
	local home, via = Hold.stowed(slot, chest, hips), chest * set.Via
	local t = smooth((out - set.Grab) / (1 - set.Grab))
	local held = gun
	gun = home:Lerp(via, t):Lerp(via:Lerp(held, t), t)
	local right = gun:PointToWorldSpace(stats.Hand)
	local over = if set.OnHip then 0 else 1 - t
	if out < set.Grab then -- an empty hand, on its way from the other gun
		local reach = smooth(out / set.Grab)
		local other = Hold.stowed(3 - slot, chest, hips):PointToWorldSpace(Gun.stats(root, 3 - slot).Hand)
		right = other:Lerp(right, reach) + chest.RightVector * (0.5 * math.sin(math.pi * reach))
		over = 1 - reach
	end
	-- the left hand lets go and waits by the belt
	support = chest:PointToWorldSpace(Vector3.new(-0.5, -0.75, -0.6)):Lerp(support, smooth((out - 0.45) / 0.55))
	return gun, right, support, up * smooth(away), over
end

-- How far the magazine is from its place in the gun.
function Hold.magazineOffset(root: Instance): Vector3
	local ends = (root:GetAttribute("ReloadEndsAt") or 0) :: number
	if ends == 0 then return Vector3.zero end
	local stats = Gun.stats(root)
	local t = 1 - (ends - time()) / ((root:GetAttribute("ReloadTime") or stats.Reload) :: number)
	if t < 0.2 or t >= 0.7 then return Vector3.zero end
	local away = if t < 0.45 then smooth((t - 0.2) / 0.25) else 1 - smooth((t - 0.45) / 0.25)
	return (stats.Belt - stats.MagazineHand) * away
end

return Hold
