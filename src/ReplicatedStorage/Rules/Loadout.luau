--!strict
-- Which guns a soldier carries, what is fitted to them, and the numbers that come out. No game state.
-- What is fitted is kept as text such as "RedDot,Compensator", so it fits in one attribute.
local Config = script.Parent.Parent:WaitForChild("Config")
local List = require(Config:WaitForChild("Attachments")) :: { any }

local Loadout = {}
Loadout.SLOTS = { "Rifle", "Pistol" } -- main gun, then the second
Loadout.PLACES = { "Sight", "Muzzle", "Grip" }
Loadout.GUNS = { Rifle = require(Config:WaitForChild("Rifle")), Pistol = require(Config:WaitForChild("Pistol")) } :: { [string]: any }

-- What can go in one place on a gun.
function Loadout.choices(gun: string, place: string): { any }
	local found = {}
	for _, item in List do
		if item.Slot == place and item.Fits[gun] then table.insert(found, item) end
	end
	return found
end

-- What is fitted, by place. Anything that does not belong on this gun is left out.
function Loadout.fitted(gun: string, fit: string): { [string]: any }
	local found = {}
	for id in string.gmatch(fit, "%w+") do
		for _, item in List do
			if item.Id == id and item.Fits[gun] then found[item.Slot] = item end
		end
	end
	return found
end

-- The text after fitting `id` in a place, or clearing it with "". Nil when that is not possible.
function Loadout.change(gun: any, fit: string, place: any, id: any): string?
	if type(gun) ~= "string" or type(place) ~= "string" or type(id) ~= "string" then return nil end
	if not Loadout.GUNS[gun] or not table.find(Loadout.PLACES, place) then return nil end
	local fitted = Loadout.fitted(gun, fit)
	fitted[place] = nil
	if id ~= "" then
		for _, item in Loadout.choices(gun, place) do
			if item.Id == id then fitted[place] = item end
		end
		if not fitted[place] then return nil end
	end
	local ids = {}
	for _, name in Loadout.PLACES do
		if fitted[name] then table.insert(ids, fitted[name].Id) end
	end
	return table.concat(ids, ",")
end

local known: { [string]: any } = {}

-- The gun's numbers with everything fitted.
function Loadout.stats(gun: string, fit: string): any
	local key = gun .. "|" .. fit
	if known[key] then return known[key] end
	local stats = table.clone(Loadout.GUNS[gun])
	for place, item in Loadout.fitted(gun, fit) do
		for name, times in item.Times or {} do stats[name] *= times end
		for name, value in item.Set or {} do stats[name] = value end
		if item.Above then stats.SightHeight = stats.Mounts[place].Y + item.Above end
	end
	stats.Muzzle = stats.Mounts.Muzzle - Vector3.new(0, 0, stats.Length)
	known[key] = table.freeze(stats)
	return stats
end

-- `t` seconds into a swap: whether the new gun is the one in the hands, and how far out it is (0 put away, 1 ready).
function Loadout.swap(t: number, old: number, new: number): (boolean, number)
	if t < old then return false, 1 - math.max(t, 0) / old end
	return true, math.min((t - old) / new, 1)
end

return Loadout
