--!strict
-- Reads a soldier's state that is worked out instead of sent.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("Movement"))
local Sync = require(ReplicatedStorage:WaitForChild("Rules"):WaitForChild("SyncRules"))

local State = {}

function State.speed(root: Instance): number
	return ((root:GetAttribute("Velocity") or Vector3.zero) :: Vector3).Magnitude
end

function State.stamina(root: Instance): number
	return Sync.stamina((root:GetAttribute("Stamina") or Config.StaminaMax) :: number, (root:GetAttribute("StaminaAt") or 0) :: number,
		root:GetAttribute("Sprinting") == true, (root:GetAttribute("TiredAt") or -99) :: number, time(), root:GetAttribute("Tactical") == true)
end

-- 0 worn out, 1 rested.
function State.fresh(root: Instance): number
	return math.clamp(State.stamina(root) / Config.StaminaMax, 0, 1)
end

return State
