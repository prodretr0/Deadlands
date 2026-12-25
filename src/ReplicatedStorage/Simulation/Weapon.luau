--!strict
-- Firing, aiming readiness, reloading and swapping guns. Bullets themselves are in ServerScriptService.Shots.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Rules = ReplicatedStorage:WaitForChild("Rules")
local MagazineRules = require(Rules:WaitForChild("MagazineRules"))
local MovementRules = require(Rules:WaitForChild("MovementRules"))
local Body = require(script.Parent:WaitForChild("Body"))
local State = require(script.Parent:WaitForChild("State"))
local Gun = require(script.Parent:WaitForChild("Gun"))

local group = {}
local BOOL = Enum.InputActionType.Bool
local BUSY, BUSY_TAC = -1, -2 -- in ReadyAt while the hands are busy, instead of a new time every step

group.Actions = {
	{ Name = "FireAction", Type = BOOL, Keys = { Enum.KeyCode.MouseLeftButton, Enum.KeyCode.ButtonR2 } },
	{ Name = "ReloadAction", Type = BOOL, Keys = { Enum.KeyCode.R, Enum.KeyCode.ButtonX } },
	{ Name = "ModeAction", Type = BOOL, Keys = { Enum.KeyCode.X, Enum.KeyCode.DPadUp } },
	{ Name = "FirstGunAction", Type = BOOL, Keys = { Enum.KeyCode.One } },
	{ Name = "SecondGunAction", Type = BOOL, Keys = { Enum.KeyCode.Two } },
	{ Name = "SwapAction", Type = BOOL, Keys = { Enum.KeyCode.ButtonY } },
	{ Name = "AimDirection", Type = Enum.InputActionType.Direction3D, Scriptable = true }, -- where the bullet should go
	-- read only by the player's own camera
	{ Name = "ViewAction", Type = BOOL, Keys = { Enum.KeyCode.V, Enum.KeyCode.ButtonR3 } },
	{ Name = "LookStick", Type = Enum.InputActionType.Direction2D, Keys = { Enum.KeyCode.Thumbstick2 } },
	{ Name = "HelpAction", Type = BOOL, Keys = { Enum.KeyCode.F1 } },
	{ Name = "FittingAction", Type = BOOL, Keys = { Enum.KeyCode.B } },
}

export type Shot = { player: Player, root: BasePart, eye: Vector3, aim: Vector3, spread: number, count: number, gun: any }
-- Shots waiting for the server to turn into bullets. Nothing else may be done from inside the simulation.
group.Fired = {} :: { Shot }

-- Degrees of spread right now. The crosshair uses it as well.
function group.spread(root: BasePart): number
	local aim, gun = (root:GetAttribute("AimBlend") or 0) :: number, Gun.stats(root)
	local stance = root:GetAttribute("Stance")
	local hip = gun.HipSpread * (if stance == "Prone" then 0.6 elseif stance == "Crouch" then 0.8 else 1)
	hip += math.min(State.speed(root), 10) * 0.12
	return hip + (gun.AimSpread - hip) * aim
end

local function held(context: Instance, name: string): boolean
	local action = context:FindFirstChild(name) :: InputAction?
	return action ~= nil and action:GetState() == true
end

local function pressed(root: BasePart, name: string, now: boolean): boolean
	local before = root:GetAttribute("Was" .. name) == true
	root:SetAttribute("Was" .. name, now)
	return now and not before
end

function group.SimulatePlayer(player: Player, humanoid: Humanoid, root: BasePart, context: Instance, dt: number)
	if humanoid.Health <= 0 then return end
	local now = time()
	local slot = Gun.slot(root)
	local gun, other = Gun.stats(root, slot), Gun.stats(root, 3 - slot)
	local ammo = (root:GetAttribute("Ammo") or gun.Magazine) :: number
	local pouch = (root:GetAttribute("Pouch") or MagazineRules.new(gun.Spares, gun.Magazine)) :: string
	-- the same for the gun that is put away
	local otherAmmo = (root:GetAttribute("OtherAmmo") or other.Magazine) :: number
	local otherPouch = (root:GetAttribute("OtherPouch") or MagazineRules.new(other.Spares, other.Magazine)) :: string
	local swapAt = (root:GetAttribute("SwapAt") or -99) :: number
	local reloadEndsAt = (root:GetAttribute("ReloadEndsAt") or 0) :: number
	local readyAt = (root:GetAttribute("ReadyAt") or 0) :: number
	local nextShotAt = (root:GetAttribute("NextShotAt") or 0) :: number
	local auto = root:GetAttribute("Auto") ~= false
	local fire = held(context, "FireAction")
	local tapped = pressed(root, "Fire", fire)
	local reload = pressed(root, "Reload", held(context, "ReloadAction"))
	if pressed(root, "Mode", held(context, "ModeAction")) then auto = not auto end

	-- both hands are taken while diving, climbing, or getting up and down
	local drop = (root:GetAttribute("Drop") or 0) :: number
	local taken = root:GetAttribute("Stance") == "Dive"
		or now < ((root:GetAttribute("VaultEndsAt") or -99) :: number)
		or (drop > 0 and drop < 1)
	if taken then reloadEndsAt = 0 end -- given up. No rounds have moved yet.

	-- swapping
	local swapPressed = pressed(root, "Swap", held(context, "SwapAction"))
	local want = if held(context, "FirstGunAction") then 1 elseif held(context, "SecondGunAction") then 2 elseif swapPressed then 3 - slot else slot
	if want ~= slot and not taken then
		-- changing your mind halfway takes as long to undo as it took so far
		local total = gun.Swap + other.Swap
		swapAt = now - math.max(total - (now - swapAt), 0)
		slot, gun, other = want, other, gun
		ammo, otherAmmo = otherAmmo, ammo
		pouch, otherPouch = otherPouch, pouch
		reloadEndsAt = 0
		nextShotAt = now
	end
	local swapping = now < swapAt + gun.Swap + other.Swap

	-- nobody shoots while running, but they can reload and swap
	local busy = taken or root:GetAttribute("Sprinting") == true
	if busy then
		readyAt = if root:GetAttribute("Tactical") == true then BUSY_TAC else BUSY
	elseif readyAt == BUSY or readyAt == BUSY_TAC then
		-- counted from the last busy step. Dropping into a slide brings the rifle up at once.
		readyAt = now - dt + (if root:GetAttribute("Stance") == "Slide" then gun.SlideReadyTime elseif readyAt == BUSY_TAC then gun.TacReadyTime else gun.ReadyTime)
	end

	if reloadEndsAt > 0 and now >= reloadEndsAt then
		pouch, ammo = MagazineRules.reload(pouch, ammo)
		reloadEndsAt = 0
	elseif reload and not taken and not swapping and reloadEndsAt == 0 then
		local _, after = MagazineRules.reload(pouch, ammo)
		if after > ammo then
			local takes = if ammo == 0 then gun.ReloadEmpty else gun.Reload
			reloadEndsAt = now + takes
			root:SetAttribute("ReloadTime", takes)
		end
	end

	local ready = not busy and not swapping and reloadEndsAt == 0 and now >= readyAt
	if ready and ammo > 0 and now >= nextShotAt and (if auto and gun.Auto then fire else tapped) then
		local aim = (context:FindFirstChild("AimDirection") :: InputAction):GetState()
		if MovementRules.validDirection(aim) then
			ammo -= 1
			-- counting from the planned moment keeps the rate right when it does not fit whole steps
			nextShotAt = (if now - nextShotAt < dt * 1.5 then nextShotAt else now) + 60 / gun.RoundsPerMinute
			local last = (root:GetAttribute("LastShotAt") or -99) :: number
			local count = ((root:GetAttribute("ShotCount") or 0) :: number) + 1
			root:SetAttribute("ShotIndex", if now - last < 0.25 then ((root:GetAttribute("ShotIndex") or 0) :: number) + 1 else 1)
			root:SetAttribute("LastShotAt", now)
			root:SetAttribute("ShotAim", aim)
			root:SetAttribute("ShotCount", count)
			if RunService:IsServer() then
				table.insert(group.Fired, { player = player, root = root, eye = Body.eye(root, aim), aim = (aim :: Vector3).Unit, spread = group.spread(root), count = count, gun = gun })
			end
		end
	end

	root:SetAttribute("Ammo", ammo)
	root:SetAttribute("Pouch", pouch)
	root:SetAttribute("OtherAmmo", otherAmmo)
	root:SetAttribute("OtherPouch", otherPouch)
	root:SetAttribute("Slot", slot)
	root:SetAttribute("SwapAt", swapAt)
	root:SetAttribute("ReloadEndsAt", reloadEndsAt)
	root:SetAttribute("ReadyAt", readyAt)
	root:SetAttribute("NextShotAt", nextShotAt)
	root:SetAttribute("Auto", auto)
end

return group
