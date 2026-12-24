--!strict
-- Firing, aiming readiness and reloading. Bullets themselves are in ServerScriptService.Shots.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Rifle = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("Rifle"))
local Rules = ReplicatedStorage:WaitForChild("Rules")
local MagazineRules = require(Rules:WaitForChild("MagazineRules"))
local MovementRules = require(Rules:WaitForChild("MovementRules"))
local Body = require(script.Parent:WaitForChild("Body"))
local State = require(script.Parent:WaitForChild("State"))

local group = {}
local BOOL = Enum.InputActionType.Bool
local BUSY, BUSY_TAC = -1, -2 -- in ReadyAt while the hands are busy, instead of a new time every step

group.Actions = {
	{ Name = "FireAction", Type = BOOL, Keys = { Enum.KeyCode.MouseLeftButton, Enum.KeyCode.ButtonR2 } },
	{ Name = "ReloadAction", Type = BOOL, Keys = { Enum.KeyCode.R, Enum.KeyCode.ButtonX } },
	{ Name = "ModeAction", Type = BOOL, Keys = { Enum.KeyCode.X, Enum.KeyCode.DPadUp } },
	{ Name = "AimDirection", Type = Enum.InputActionType.Direction3D, Scriptable = true }, -- where the bullet should go
	-- read only by the player's own camera
	{ Name = "ViewAction", Type = BOOL, Keys = { Enum.KeyCode.V, Enum.KeyCode.ButtonR3 } },
	{ Name = "LookStick", Type = Enum.InputActionType.Direction2D, Keys = { Enum.KeyCode.Thumbstick2 } },
	{ Name = "HelpAction", Type = BOOL, Keys = { Enum.KeyCode.F1 } },
}

export type Shot = { player: Player, root: BasePart, eye: Vector3, aim: Vector3, spread: number, count: number }
-- Shots waiting for the server to turn into bullets. Nothing else may be done from inside the simulation.
group.Fired = {} :: { Shot }

-- Degrees of spread right now. The crosshair uses it as well.
function group.spread(root: BasePart): number
	local aim = (root:GetAttribute("AimBlend") or 0) :: number
	local stance = root:GetAttribute("Stance")
	local hip = Rifle.HipSpread * (if stance == "Prone" then 0.6 elseif stance == "Crouch" then 0.8 else 1)
	hip += math.min(State.speed(root), 10) * 0.12
	return hip + (Rifle.AimSpread - hip) * aim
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
	local ammo = (root:GetAttribute("Ammo") or Rifle.Magazine) :: number
	local pouch = (root:GetAttribute("Pouch") or MagazineRules.new(Rifle.Spares, Rifle.Magazine)) :: string
	local reloadEndsAt = (root:GetAttribute("ReloadEndsAt") or 0) :: number
	local readyAt = (root:GetAttribute("ReadyAt") or 0) :: number
	local nextShotAt = (root:GetAttribute("NextShotAt") or 0) :: number
	local auto = root:GetAttribute("Auto") ~= false
	local fire = held(context, "FireAction")
	local tapped = pressed(root, "Fire", fire)
	local reload = pressed(root, "Reload", held(context, "ReloadAction"))
	if pressed(root, "Mode", held(context, "ModeAction")) then auto = not auto end

	-- the hands are busy while running, diving, climbing, or getting up and down
	local drop = (root:GetAttribute("Drop") or 0) :: number
	local busy = root:GetAttribute("Sprinting") == true
		or root:GetAttribute("Stance") == "Dive"
		or now < ((root:GetAttribute("VaultEndsAt") or -99) :: number)
		or (drop > 0 and drop < 1)
	if busy then
		readyAt = if root:GetAttribute("Tactical") == true then BUSY_TAC else BUSY
		reloadEndsAt = 0 -- given up. No rounds have moved yet.
	elseif readyAt == BUSY or readyAt == BUSY_TAC then
		-- counted from the last busy step. Dropping into a slide brings the rifle up at once.
		readyAt = now - dt + (if root:GetAttribute("Stance") == "Slide" then Rifle.SlideReadyTime elseif readyAt == BUSY_TAC then Rifle.TacReadyTime else Rifle.ReadyTime)
	end

	if reloadEndsAt > 0 and now >= reloadEndsAt then
		pouch, ammo = MagazineRules.reload(pouch, ammo)
		reloadEndsAt = 0
	elseif reload and not busy and reloadEndsAt == 0 then
		local _, after = MagazineRules.reload(pouch, ammo)
		if after > ammo then
			local takes = if ammo == 0 then Rifle.ReloadEmpty else Rifle.Reload
			reloadEndsAt = now + takes
			root:SetAttribute("ReloadTime", takes)
		end
	end

	local ready = not busy and reloadEndsAt == 0 and now >= readyAt
	if ready and ammo > 0 and now >= nextShotAt and (if auto then fire else tapped) then
		local aim = (context:FindFirstChild("AimDirection") :: InputAction):GetState()
		if MovementRules.validDirection(aim) then
			ammo -= 1
			-- counting from the planned moment keeps the rate right when it does not fit whole steps
			nextShotAt = (if now - nextShotAt < dt * 1.5 then nextShotAt else now) + 60 / Rifle.RoundsPerMinute
			local last = (root:GetAttribute("LastShotAt") or -99) :: number
			local count = ((root:GetAttribute("ShotCount") or 0) :: number) + 1
			root:SetAttribute("ShotIndex", if now - last < 0.25 then ((root:GetAttribute("ShotIndex") or 0) :: number) + 1 else 1)
			root:SetAttribute("LastShotAt", now)
			root:SetAttribute("ShotAim", aim)
			root:SetAttribute("ShotCount", count)
			if RunService:IsServer() then
				table.insert(group.Fired, { player = player, root = root, eye = Body.eye(root, aim), aim = (aim :: Vector3).Unit, spread = group.spread(root), count = count })
			end
		end
	end

	root:SetAttribute("Ammo", ammo)
	root:SetAttribute("Pouch", pouch)
	root:SetAttribute("ReloadEndsAt", reloadEndsAt)
	root:SetAttribute("ReadyAt", readyAt)
	root:SetAttribute("NextShotAt", nextShotAt)
	root:SetAttribute("Auto", auto)
end

return group
