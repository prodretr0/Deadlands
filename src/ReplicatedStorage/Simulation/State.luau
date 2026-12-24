--!strict
-- Reads a soldier's state that is worked out instead of sent.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Sync = require(ReplicatedStorage:WaitForChild("Rules"):WaitForChild("SyncRules"))

local State = {}

function State.speed(root: Instance): number
	return ((root:GetAttribute("Velocity") or Vector3.zero) :: Vector3).Magnitude
end

function State.stamina(root: Instance): number
	return Sync.stamina((root:GetAttribute("Stamina") or 100) :: number, (root:GetAttribute("StaminaAt") or 0) :: number,
		root:GetAttribute("Sprinting") == true, (root:GetAttribute("TiredAt") or -99) :: number, time())
end

return State
