-- The player's own avatar for the lobby and the intro, holding the gun picked in the loadout.
-- It uses the same poses as fighters in a round, so what you see here is what other players see.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Animations = ReplicatedStorage:WaitForChild("Animations")
local Rig = require(Animations:WaitForChild("Rig"))
local Pose = require(Animations:WaitForChild("Pose"))
local Weapons = require(ReplicatedStorage:WaitForChild("WeaponConfig"))
local buildWeapon = require(ReplicatedStorage:WaitForChild("WeaponModels"))
local player = Players.LocalPlayer

local Avatar = { ready = false }
local model, root, torso
local limbs, look, lean = {}, Vector2.zero, 0
local held, raisedUntil = nil, 0

local function create()
	for attempt = 1, 3 do
		local ok, result = pcall(function()
			return Players:CreateHumanoidModelFromDescriptionAsync(Players:GetHumanoidDescriptionFromUserIdAsync(player.UserId), Enum.HumanoidRigType.R6)
		end)
		if ok and result then return result end
		task.wait(attempt)
	end
	-- the avatar service is down: a plain character is better than an empty platform
	local ok, result = pcall(Players.CreateHumanoidModelFromDescriptionAsync, Players, Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R6)
	return if ok then result else nil
end

-- Loads in the background. Avatar.ready turns true when it is on screen, or when loading has failed for good.
function Avatar.load(parent)
	task.spawn(function()
		local new = create()
		if new then
			new.Name = "LobbyAvatar"
			local humanoid = new:FindFirstChildOfClass("Humanoid")
			humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
			humanoid.EvaluateStateMachine = false
			for _, item in new:GetDescendants() do
				if item:IsA("BasePart") then item.CanCollide, item.CanQuery, item.CanTouch = false, false, false end
				if item:IsA("LuaSourceContainer") then item:Destroy() end
			end
			root, torso = new:FindFirstChild("HumanoidRootPart"), new:FindFirstChild("Torso")
			root.Anchored = true
			model = new
			new.Parent = parent
		end
		Avatar.ready = true
	end)
end

local function joint(parent, name, relative)
	local motor = parent:FindFirstChild(name)
	if motor then motor.C0 = relative * motor.C1 end
end

local function hold(index)
	if held == index then return end
	held = index
	local old = model:FindFirstChild("Rifle")
	if old then old:Destroy() end
	if not index then return end
	local gun = buildWeapon(index, model:FindFirstChild("Right Arm"))
	for _, item in gun:GetDescendants() do
		if item:IsA("BasePart") and item.Material ~= Enum.Material.Neon then item.Material = Enum.Material.Metal end
	end
	gun.Parent = model
end

-- Raises the gun for a moment, for example when the player gets ready.
function Avatar.raise(seconds) raisedUntil = os.clock() + seconds end

-- at: where the feet are, facing -Z. pose: "hold", "aim" or "arms". toward: -1 to 1 across and up, where to look.
function Avatar.update(at, pose, weapon, toward, dt, still)
	if not model or not torso then return end
	local now = if still then 0 else os.clock()
	if os.clock() < raisedUntil and pose == "hold" then pose = "aim" end
	hold(if pose == "arms" then nil else weapon)

	local gun = Weapons[weapon]
	local breathe = math.sin(now * 1.8)
	local goal = { RightLeg = Rig.leg(1, -4), LeftLeg = Rig.leg(-1, 7) }
	if pose == "arms" then
		goal.RightArm, goal.LeftArm = Rig.arm(1, 12, 78 + breathe * 3), Rig.arm(-1, 12, 78 + breathe * 3)
	elseif pose == "aim" then
		goal.RightArm, goal.LeftArm = Rig.arm(1, 90 + breathe), Rig.support(0.2)
	else
		goal.RightArm, goal.LeftArm = Rig.arm(1, 50 + breathe * 2), Rig.support(-0.62 + breathe * 0.03)
	end
	if pose ~= "arms" then
		if gun.Dual then goal.LeftArm = Pose.mirror(goal.RightArm) elseif gun.OneHanded then goal.LeftArm = Rig.arm(-1, -6 + breathe * 2, 4) end
	end

	local blend = if still then 1 else 1 - math.exp(-9 * dt)
	for name, target in goal do limbs[name] = if limbs[name] then limbs[name]:Lerp(target, blend) else target end
	look = look:Lerp(toward + Vector2.new(math.sin(now * 0.37) * 0.25, math.sin(now * 0.53) * 0.08), if still then 1 else 1 - math.exp(-5 * dt))
	lean += ((if pose == "arms" then 0.1 else 0) - lean) * blend

	root.CFrame = at * CFrame.new(0, 3, 0)
	local twist = CFrame.Angles(0, look.X * 0.22 + math.sin(now * 0.6) * 0.05, 0)
	joint(root, "RootJoint", Pose.torso(0.03 - breathe * 0.03, lean) * twist)
	local level = twist:Inverse() * Pose.level(lean)
	joint(torso, "Right Hip", level * limbs.RightLeg)
	joint(torso, "Left Hip", level * limbs.LeftLeg)
	joint(torso, "Right Shoulder", limbs.RightArm)
	joint(torso, "Left Shoulder", limbs.LeftArm)
	joint(torso, "Neck", CFrame.new(0, 1.5, 0) * CFrame.Angles(look.Y * 0.35 + lean, look.X * 0.6, 0))
end

return Avatar
