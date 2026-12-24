-- Lobby, ready up, random gamemode, scoring and respawns.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Match = ReplicatedStorage:WaitForChild("Match")
local Weapons = require(ReplicatedStorage.WeaponConfig)
local Gear = require(ReplicatedStorage.EquipmentConfig)

local Bots = require(ServerScriptService.Bots)
local MATCH_SIZE = 6 -- bots fill up to this when you play alone

local MODES = {
	{ Name = "Free-For-All", Teams = false, Goal = 25 },
	{ Name = "Team Deathmatch", Teams = true, Goal = 40 },
}
local ROUND_TIME, RESULTS_TIME, COUNTDOWN, RESPAWN = 240, 8, 10, 2
local TEAM_COLORS = { Red = Color3.fromRGB(255, 80, 90), Blue = Color3.fromRGB(70, 150, 255) }

local fighting = {} -- [player] = true while in the current round
local mode, winner

local function set(name, value) Match:SetAttribute(name, value) end

local function setup(player)
	player:SetAttribute("Ready", false)
	player:SetAttribute("InMatch", false)
	player:SetAttribute("Primary", 1)
	player:SetAttribute("Secondary", 2)
	player:SetAttribute("Equipment", 1)
end

local function spawnPoint(team)
	local points = {}
	for _, item in workspace.TestArena:GetChildren() do
		if item:IsA("SpawnLocation") and (not team or (item.Position.X < 0) == (team == "Red")) then
			table.insert(points, item)
		end
	end
	return points[math.random(#points)]
end

local function spawnFighter(player)
	if not fighting[player] or not player.Parent then return end
	player:LoadCharacterAsync()
	local character = player.Character
	if not character or not fighting[player] then return end
	local team = player:GetAttribute("Team")
	local point = spawnPoint(team)
	task.defer(function()
		character:PivotTo(point.CFrame + Vector3.new(0, 4, 0))
	end)
	if team then
		local mark = Instance.new("Highlight")
		mark.FillTransparency = 1
		mark.OutlineColor = TEAM_COLORS[team]
		mark.DepthMode = Enum.HighlightDepthMode.Occluded
		mark.Parent = character
	end
end

local function nameOf(fighter)
	return if fighter:IsA("Player") then fighter.DisplayName else fighter:GetAttribute("DisplayName")
end

local function outline(model, team)
	if not team then return end
	local mark = Instance.new("Highlight")
	mark.FillTransparency = 1
	mark.OutlineColor = TEAM_COLORS[team]
	mark.DepthMode = Enum.HighlightDepthMode.Occluded
	mark.Parent = model
end

local function watchBot(model)
	if not model then return end
	outline(model, model:GetAttribute("Team"))
	-- falling out of the map still respawns
	model.Humanoid.Died:Connect(function()
		task.delay(RESPAWN + 1, function()
			if model.Parent and Match:GetAttribute("Phase") == "Playing" then
				local point = spawnPoint(model:GetAttribute("Team"))
				watchBot(Bots.respawn(model, point.CFrame + Vector3.new(0, 4, 0)))
			end
		end)
	end)
end

Players.PlayerAdded:Connect(setup)
for _, player in Players:GetPlayers() do setup(player) end
Players.PlayerRemoving:Connect(function(player) fighting[player] = nil end)

Match.Menu.OnServerEvent:Connect(function(player, action, a, b)
	-- clients can send anything, so every value is checked
	if action == "Ready" and type(a) == "boolean" then
		player:SetAttribute("Ready", a)
	elseif action == "Equipment" and type(a) == "number" and Gear[a] then
		player:SetAttribute("Equipment", a)
	elseif action == "Loadout" and (a == "Primary" or a == "Secondary") and type(b) == "number" and Weapons[b] then
		local other = if a == "Primary" then "Secondary" else "Primary"
		if player:GetAttribute(other) == b then
			player:SetAttribute(other, player:GetAttribute(a)) -- swap rather than carry two of one
		end
		player:SetAttribute(a, b)
	end
end)

ServerStorage.Eliminated.Event:Connect(function(victim, attackerId)
	if Match:GetAttribute("Phase") ~= "Playing" or not victim then return end
	victim:SetAttribute("Deaths", (victim:GetAttribute("Deaths") or 0) + 1)
	local killer = attackerId and (Bots.get(attackerId) or Players:GetPlayerByUserId(attackerId))
	if killer and killer ~= victim then
		local kills = (killer:GetAttribute("Kills") or 0) + 1
		killer:SetAttribute("Kills", kills)
		if mode.Teams then
			local key = killer:GetAttribute("Team") .. "Score"
			set(key, Match:GetAttribute(key) + 1)
			if Match:GetAttribute(key) >= mode.Goal then winner = killer:GetAttribute("Team") .. " team wins!" end
		elseif kills >= mode.Goal then
			winner = nameOf(killer) .. " wins!"
		end
	end
	if victim:IsA("Player") then
		task.delay(RESPAWN, spawnFighter, victim)
	end
end)

-- falling out of the map or resetting still respawns
Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid")
		humanoid.Died:Connect(function()
			task.delay(RESPAWN + 1, function()
				if player.Character == character then spawnFighter(player) end
			end)
		end)
	end)
end)

local function readyPlayers()
	local ready = {}
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("Ready") then table.insert(ready, player) end
	end
	return ready
end

while true do
	-- LOBBY
	set("Phase", "Lobby")
	set("Mode", "")
	local left = COUNTDOWN
	while true do
		local ready = readyPlayers()
		if #ready == 0 then
			left = COUNTDOWN
			set("Message", "Ready up to start")
			set("TimeLeft", 0)
		else
			if #ready == #Players:GetPlayers() then left = math.min(left, 3) end
			set("Message", `{#ready}/{#Players:GetPlayers()} ready`)
			set("TimeLeft", left)
			if left <= 0 then break end
			left -= 1
		end
		task.wait(1)
	end

	-- PLAYING
	mode = MODES[ServerStorage:GetAttribute("NextMode") or math.random(#MODES)]
	ServerStorage:SetAttribute("NextMode", nil)
	ServerStorage:SetAttribute("EndRound", nil)
	winner = nil
	set("Mode", mode.Name)
	set("RedScore", 0)
	set("BlueScore", 0)
	set("Message", `First to {mode.Goal}`)
	local ready = readyPlayers()
	for i, player in ready do
		fighting[player] = true
		player:SetAttribute("Kills", 0)
		player:SetAttribute("Deaths", 0)
		player:SetAttribute("Team", if mode.Teams then (if i % 2 == 1 then "Red" else "Blue") else nil)
		player:SetAttribute("InMatch", true)
	end
	set("Phase", "Playing")
	for _, player in ready do task.spawn(spawnFighter, player) end
	Bots.clear()
	if #Players:GetPlayers() == 1 then
		for i = 1, (ServerStorage:GetAttribute("MatchSize") or MATCH_SIZE) - 1 do
			-- the player is on Red, so bots alternate Blue, Red, Blue...
			local team = if mode.Teams then (if i % 2 == 1 then "Blue" else "Red") else nil
			watchBot(Bots.spawn(i, team, spawnPoint(team).CFrame + Vector3.new(math.random(-4, 4), 4, math.random(-4, 4))))
		end
	end

	local time = ROUND_TIME
	while time > 0 and not winner and next(fighting) and not ServerStorage:GetAttribute("EndRound") do
		set("TimeLeft", time)
		task.wait(1)
		time -= 1
	end

	-- RESULTS
	if not winner then
		if mode.Teams then
			local red, blue = Match:GetAttribute("RedScore"), Match:GetAttribute("BlueScore")
			winner = if red == blue then "Draw!" else (if red > blue then "Red" else "Blue") .. " team wins!"
		else
			local best, top, tied = nil, -1, false
			local everyone = Bots.list()
			for player in fighting do table.insert(everyone, player) end
			for _, fighter in everyone do
				local kills = fighter:GetAttribute("Kills")
				if kills > top then best, top, tied = fighter, kills, false elseif kills == top then tied = true end
			end
			winner = if not best or tied then "Draw!" else nameOf(best) .. " wins!"
		end
	end
	set("Phase", "Results")
	set("Message", winner)
	local players = fighting
	fighting = {}
	task.wait(3)
	for player in players do
		if player.Parent then
			player:SetAttribute("InMatch", false)
			player:SetAttribute("Ready", false)
			player:SetAttribute("Team", nil)
			if player.Character then
				player.Character:Destroy()
				player.Character = nil
			end
		end
	end
	Bots.clear()
	for left = RESULTS_TIME - 3, 1, -1 do
		set("TimeLeft", left)
		task.wait(1)
	end
end
