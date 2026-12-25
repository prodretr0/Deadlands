--!strict
-- The guns a soldier carries: which one is in the hands, its numbers, and its model with everything fitted.
-- Which gun and when the swap began are attributes on HumanoidRootPart. What is fitted is on the player, so it outlives the body.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Loadout = require(ReplicatedStorage:WaitForChild("Rules"):WaitForChild("Loadout"))

local Gun = {}
Gun.SLOTS = Loadout.SLOTS

function Gun.fit(player: Player?, slot: number): string
	return (player and player:GetAttribute("Fit" .. slot) or "") :: string
end

function Gun.slot(root: Instance): number
	return (root:GetAttribute("Slot") or 1) :: number
end

-- The numbers of the gun in that slot, or of the one in use.
function Gun.stats(root: Instance, slot: number?): any
	local which = slot or Gun.slot(root)
	return Loadout.stats(Loadout.SLOTS[which], Gun.fit(Players:GetPlayerFromCharacter(root.Parent :: Model), which))
end

function Gun.swapTime(root: Instance): number
	return Gun.stats(root, 1).Swap + Gun.stats(root, 2).Swap
end

function Gun.swapping(root: Instance): boolean
	return time() < ((root:GetAttribute("SwapAt") or -99) :: number) + Gun.swapTime(root)
end

-- The slot in the hands now, and how far out that gun is: 0 put away, 1 ready.
-- Slot changes the moment a swap starts, the hands follow.
function Gun.hands(root: Instance): (number, number)
	local slot = Gun.slot(root)
	local new, out = Loadout.swap(time() - ((root:GetAttribute("SwapAt") or -99) :: number), Gun.stats(root, 3 - slot).Swap, Gun.stats(root, slot).Swap)
	return if new then slot else 3 - slot, out
end

function Gun.isPart(part: Instance): boolean
	return part.Parent ~= nil and part.Parent:HasTag("Gun")
end

-- Takes everything off a gun's model and fits what `fit` says.
function Gun.dress(model: Model, name: string, fit: string)
	for _, item in model:GetChildren() do
		if item:GetAttribute("Fitted") then item:Destroy() end
	end
	local root = model.PrimaryPart :: BasePart
	local stats, fitted = Loadout.stats(name, fit), Loadout.fitted(name, fit)
	for place, item in fitted do
		local mount = CFrame.new(stats.Mounts[place])
		for _, part in ReplicatedStorage.Models.Attachments[item.Id]:GetChildren() do
			local copy = part:Clone() :: BasePart
			copy:SetAttribute("Fitted", true)
			copy.CFrame = root.CFrame * mount * part.CFrame
			local weld = Instance.new("Weld")
			weld.Part0, weld.Part1, weld.C0 = root, copy, mount * part.CFrame
			weld.Parent = copy
			copy.Parent = model
		end
	end
	for _, item in model:GetChildren() do -- a sight takes the place of the plain ones
		if item:GetAttribute("Iron") then (item :: BasePart).Transparency = if fitted.Sight then 1 else 0 end
	end
	(root :: any).Muzzle.Position = stats.Muzzle
end

function Gun.build(name: string, fit: string): Model
	local model = ReplicatedStorage:WaitForChild("Models"):WaitForChild(name):Clone()
	Gun.dress(model, name, fit)
	return model
end

return Gun
