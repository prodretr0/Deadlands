-- Your admin panel. Edit this file to change who sees it and what is on it.
-- Each entry in Commands is one button:  { Name = "...", Run = function(admin) ... end }
-- Run happens on the server. Return a short message to show it on the panel.
local ServerStorage = game:GetService("ServerStorage")

local function humanoidOf(player)
	return player.Character and player.Character:FindFirstChildOfClass("Humanoid")
end

local function adjust(name, default, change, low, high)
	local value = math.clamp((ServerStorage:GetAttribute(name) or default) + change, low, high)
	value = math.round(value * 100) / 100
	ServerStorage:SetAttribute(name, value)
	return name .. " = " .. value
end

local Config = {
	-- The owner of the experience is always an admin. Add other people by user ID, because
	-- usernames can change hands. A user ID is the number in a Roblox profile link.
	Admins = {} :: { number },
	ToggleKey = Enum.KeyCode.P,
	Title = "ADMIN PANEL",
	Color = Color3.fromRGB(255, 45, 170),
}

Config.Commands = {
	{ Name = "Heal me", Run = function(admin)
		local humanoid = humanoidOf(admin)
		if not humanoid then return "Join a round first" end
		humanoid.Health = humanoid.MaxHealth
		return "Healed"
	end },
	{ Name = "God mode", Run = function(admin)
		admin:SetAttribute("God", not admin:GetAttribute("God"))
		return if admin:GetAttribute("God") then "God mode ON" else "God mode OFF"
	end },
	{ Name = "Refill ammo", Run = function(admin)
		local root = admin.Character and admin.Character:FindFirstChild("HumanoidRootPart")
		if not root then return "Join a round first" end
		local weapons = require(game:GetService("ReplicatedStorage").WeaponConfig)
		for index, weapon in weapons do
			if root:GetAttribute("Ammo" .. index) then root:SetAttribute("Ammo" .. index, weapon.MagazineSize) end
		end
		return "Ammo refilled"
	end },
	{ Name = "Reset gadget", Run = function(admin)
		local humanoid = humanoidOf(admin)
		if not humanoid then return "Join a round first" end
		humanoid:SetAttribute("EquipReadyAt", 0)
		return "Gadget ready"
	end },
	{ Name = "End round", Run = function()
		ServerStorage:SetAttribute("EndRound", true)
		return "Ending the round"
	end },
	{ Name = "Next: Free-For-All", Run = function()
		ServerStorage:SetAttribute("NextMode", 1)
		return "Next round is Free-For-All"
	end },
	{ Name = "Next: Team Deathmatch", Run = function()
		ServerStorage:SetAttribute("NextMode", 2)
		return "Next round is Team Deathmatch"
	end },
	{ Name = "Next: Gun Game", Run = function()
		ServerStorage:SetAttribute("NextMode", 3)
		return "Next round is Gun Game"
	end },
	{ Name = "Next map", Run = function()
		-- each click moves on to the next map, starting after the one being played
		local maps, order = require(game:GetService("ReplicatedStorage").MapConfig), {}
		for name in maps do table.insert(order, name) end
		table.sort(order)
		local now = ServerStorage:GetAttribute("NextMap") or game:GetService("ReplicatedStorage").Match:GetAttribute("Map")
		local new = order[(table.find(order, now) or 0) % #order + 1]
		ServerStorage:SetAttribute("NextMap", new)
		return "Next map is " .. maps[new].Name
	end },
}

-- Bots are only for testing, so these buttons exist only in Studio. Bots start switched off.
local BOTS = {
	{ Name = "Bots on / off", Run = function()
		local on = not ServerStorage:GetAttribute("Bots")
		ServerStorage:SetAttribute("Bots", on)
		return if on then "Bots ON: you can play alone" else "Bots OFF"
	end },
	-- until one of these is used, each map fills up to its own size (MapConfig)
	{ Name = "More fighters", Run = function() return adjust("MatchSize", 6, 1, 1, 16) .. " (next round)" end },
	{ Name = "Fewer fighters", Run = function() return adjust("MatchSize", 6, -1, 1, 16) .. " (next round)" end },
	{ Name = "Bots: next difficulty", Run = function()
		local order = { "Easy", "Normal", "Hard" }
		local now = ServerStorage:GetAttribute("BotDifficulty") or require(script.Parent.BotSettings).Difficulty
		local new = order[(table.find(order, now) or 2) % #order + 1]
		ServerStorage:SetAttribute("BotDifficulty", new)
		return "Bot difficulty = " .. new
	end },
	{ Name = "Bots turn faster", Run = function() return adjust("BotTurnSpeed", 200, 40, 40, 720) end },
	{ Name = "Bots turn slower", Run = function() return adjust("BotTurnSpeed", 200, -40, 40, 720) end },
	{ Name = "Bots hit harder", Run = function() return adjust("BotDamageScale", 0.6, 0.1, 0, 2) end },
	{ Name = "Bots hit softer", Run = function() return adjust("BotDamageScale", 0.6, -0.1, 0, 2) end },
}
if game:GetService("RunService"):IsStudio() then table.move(BOTS, 1, #BOTS, #Config.Commands + 1, Config.Commands) end

return Config
