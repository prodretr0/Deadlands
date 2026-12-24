-- Lobby, ready up, random gamemode, teams, scoring and respawns.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local Match = ReplicatedStorage:WaitForChild("Match")
local Weapons = require(ReplicatedStorage.WeaponConfig)
local Gear = require(ReplicatedStorage.EquipmentConfig)
local Progress = require(ReplicatedStorage.Progress)
local Hitboxes = require(ReplicatedStorage.Simulation.Hitboxes)
local Damage = require(ReplicatedStorage.Simulation.Damage)
local Rules = require(ServerScriptService.MatchRules)
local RateLimiter = require(ServerScriptService.RateLimiter)
local PlayerData = require(ServerScriptService.PlayerData)
local Bots = require(ServerScriptService.Bots)
local Maps = require(ReplicatedStorage.MapConfig) -- also how many fighters each map holds; everyone else waits in the menu
local Ladder = require(ReplicatedStorage.GunLadder)

local MODES = {
	{ Name = "Free-For-All", Teams = false, Goal = 25 },
	{ Name = "Team Deathmatch", Teams = true, Goal = 40 },
	{ Name = "Gun Game", Teams = false, Goal = #Ladder, Ladder = true, RoundTime = 300 },
}
local ROUND_TIME, RESULTS_TIME, COUNTDOWN, RESPAWN = 240, 8, 10, 2
local LATE_JOIN = 15 -- seconds that must be left to join a running round
local PROTECTION = 2 -- seconds of spawn protection, ended by attacking
local ALONE = 8 -- seconds someone can be the only one left before the round ends
local AUTOSAVE = 120
local TEAM_COLORS = { Red = Color3.fromRGB(255, 80, 90), Blue = Color3.fromRGB(70, 150, 255) }

-- Studio always uses the in-memory store, so tests cannot touch live player data.
local data = PlayerData.new(if RunService:IsStudio() then PlayerData.memoryStore() else DataStoreService:GetDataStore("DeadlandsPlayers"))
local requests = RateLimiter.new(8, 20)
local random = Random.new()

local fighting = {} -- [player] = { joined, farmed } while in the current round
local loading = {} -- [player] = when their character started loading
local missing = {} -- [player] = when they were first seen without a living character
local round -- the running round, or nil
local arena -- the current map: { model, name, config, spots }
local upcoming -- the mode the lobby is counting down to

local function set(name, value) Match:SetAttribute(name, value) end
local function option(name, default) return tonumber(ServerStorage:GetAttribute(name)) or default end
-- Bots are a testing tool: off unless they are switched on, and never in a published game.
local function botsOn() return RunService:IsStudio() and ServerStorage:GetAttribute("Bots") == true end
local function needed() return if botsOn() then 1 else 2 end -- players to start a round
local function bump(item, name, amount) item:SetAttribute(name, (item:GetAttribute(name) or 0) + (amount or 1)) end

---------------------------------------------------------------- saved data

local function award(player, stat, amount)
	data:add(player.UserId, stat, amount)
	bump(player, "Total" .. stat, amount)
	if stat == "XP" then player:SetAttribute("Level", Progress.level(player:GetAttribute("TotalXP"))) end
end

local function loadData(player)
	local saved = data:load(player.UserId)
	if not player.Parent then
		data:release(player.UserId)
		return
	end
	for stat, value in saved.stats do bump(player, "Total" .. stat, value) end
	player:SetAttribute("Level", Progress.level(player:GetAttribute("TotalXP")))
	-- anything the player already changed while this was loading wins
	for name in Rules.Settings do
		local value = Rules.setting(name, saved.settings[name])
		if value and player:GetAttribute(name) == nil then player:SetAttribute(name, value) end
	end
	if not player:GetAttribute("LoadoutTouched") and not player:GetAttribute("InMatch") then
		local primary, secondary, gadget = saved.loadout.Primary, saved.loadout.Secondary, saved.loadout.Equipment
		if Rules.index(primary, #Weapons) and Rules.index(secondary, #Weapons) and primary ~= secondary then
			player:SetAttribute("Primary", primary)
			player:SetAttribute("Secondary", secondary)
		end
		if Rules.index(gadget, #Gear) then player:SetAttribute("Equipment", gadget) end
	end
	player:SetAttribute("DataLoaded", true)
end

---------------------------------------------------------------- spawning

local function idOf(fighter) return if fighter:IsA("Player") then fighter.UserId else fighter:GetAttribute("BotId") end
local function nameOf(fighter) return if fighter:IsA("Player") then fighter.DisplayName else fighter:GetAttribute("DisplayName") end
local function byId(id) return Bots.get(id) or Players:GetPlayerByUserId(id) end

-- Rules.spawn makes the choice; this tells it what is going on around every spawn point.
local function spawnPoint(team)
	assert(workspace:FindFirstChild("Map") == arena.model, "the map is missing")
	local now, enemies, friends = os.clock(), {}, {}
	local opening = team ~= nil and now - round.startedAt < 6
	local scene = Hitboxes.scene()
	for _, model in scene.models do
		if not Hitboxes.alive(model) then continue end
		table.insert(if Hitboxes.friends(team, Hitboxes.teamOf(model)) then friends else enemies, Hitboxes.rootOf(model).Position)
	end
	local spots = {}
	for i, spot in arena.spots do
		local seen = false
		if not opening then
			for _, enemy in enemies do
				local eye, body = enemy + Vector3.new(0, 1.5, 0), spot.at.Position
				if (eye - body).Magnitude < 160 and not workspace:Raycast(eye, body - eye, scene.params) then
					seen = true
					break
				end
			end
		end
		spots[i] = { position = spot.at.Position, home = spot.home, theirs = team ~= nil and spot.side ~= team, seen = seen, used = now - spot.usedAt < 3 }
	end
	local spot = arena.spots[Rules.spawn(spots, enemies, friends, opening, random)]
	spot.usedAt = now
	return spot.at
end

local function outline(model, team)
	if not team then return end
	local mark = Instance.new("Highlight")
	mark.FillTransparency = 1
	mark.OutlineColor = TEAM_COLORS[team]
	mark.DepthMode = Enum.HighlightDepthMode.Occluded
	mark.Parent = model
end

local function removeCharacter(player)
	if player.Character then
		player.Character:Destroy()
		player.Character = nil
	end
end

local function spawnFighter(player, forRound)
	if round ~= forRound or not fighting[player] or loading[player] then return end
	loading[player] = os.clock()
	local ok, problem = pcall(player.LoadCharacterAsync, player)
	loading[player] = nil
	if not ok then
		if player.Parent then warn(`[Match] a character did not load, will retry: {problem}`) end
		return
	end
	if round ~= forRound or not fighting[player] then
		removeCharacter(player) -- the round ended while it was loading
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	if not character:FindFirstChild("Torso") then warn("[Match] avatars must be R6: check the experience's avatar settings") end
	missing[player] = nil
	player:SetAttribute("RespawnAt", 0)
	local at = spawnPoint(player:GetAttribute("Team"))
	root:SetAttribute("ProtectedUntil", time() + PROTECTION)
	root:SetAttribute("Facing", at.LookVector) -- the camera starts out looking this way
	task.defer(function()
		if character.Parent then character:PivotTo(at) end
	end)
	outline(character, player:GetAttribute("Team"))
end

---------------------------------------------------------------- kills

-- Gun Game: puts a fighter on a rung of the ladder and in charge of its gun
local function setRung(fighter, rung)
	fighter:SetAttribute("Rung", rung)
	fighter:SetAttribute("OnlyGun", Ladder[rung])
	if not fighter:IsA("Player") then Bots.arm(fighter, Ladder[rung]) end
end

local function reward(killer, victim, source, head)
	bump(killer, "Kills")
	if round.mode.Ladder then
		local rung = killer:GetAttribute("Rung") or 1
		local new, won = Rules.climb(rung, round.goal, source == Weapons[Ladder[rung]].Name)
		if won then round.winner = { fighter = killer } elseif new ~= rung then setRung(killer, new) end
	elseif round.mode.Teams then
		local team = killer:GetAttribute("Team")
		local score = Match:GetAttribute(team .. "Score") + 1
		set(team .. "Score", score)
		if score >= round.goal then round.winner = { team = team } end
	elseif killer:GetAttribute("Kills") >= round.goal then
		round.winner = { fighter = killer }
	end
	if not killer:IsA("Player") or not fighting[killer] then return end
	award(killer, "Kills", 1)
	if not victim:IsA("Player") then
		award(killer, "XP", Progress.BotKill)
	else
		-- killing the same friend over and over stops paying
		local farmed = fighting[killer].farmed
		farmed[victim.UserId] = (farmed[victim.UserId] or 0) + 1
		if farmed[victim.UserId] <= Progress.KillsPerVictim then award(killer, "XP", Progress.PlayerKill) end
	end
end

-- Every death comes through here once, whatever caused it: guns, grenades, resetting, falling or leaving.
-- root is the one saved at spawn: the body itself may already be gone.
local function scoreDeath(victim, model, root)
	if not round or round.winner or round.scored[model] then return end
	round.scored[model] = true
	bump(victim, "Deaths")
	if victim:IsA("Player") then award(victim, "Deaths", 1) end
	local killerId, hit, assists
	killerId, hit, assists = Damage.credit(root, idOf(victim), time())
	local killer = killerId and byId(killerId)
	-- a leaver cannot be credited, and neither can someone who has since joined the victim's team
	if killer and not (killer:IsA("Player") and not fighting[killer]) and not Hitboxes.friends(killer:GetAttribute("Team"), victim:GetAttribute("Team")) then
		reward(killer, victim, hit.source, hit.head)
	else
		killer = nil
	end
	for _, id in assists or {} do
		local helper = byId(id)
		if helper and helper ~= killer and not Hitboxes.friends(helper:GetAttribute("Team"), victim:GetAttribute("Team")) then
			bump(helper, "Assists")
			if helper:IsA("Player") and fighting[helper] then
				award(helper, "Assists", 1)
				award(helper, "XP", Progress.Assist)
			end
		end
	end
	if victim:IsA("Player") then
		victim:SetAttribute("KilledBy", if killer then nameOf(killer) else "")
		victim:SetAttribute("RespawnAt", workspace:GetServerTimeNow() + RESPAWN)
	end
	Match.Feed:FireAllClients(killer and nameOf(killer), nameOf(victim), hit and killer and hit.source, hit ~= nil and killer ~= nil and hit.head,
		killer and killer:GetAttribute("Team"), victim:GetAttribute("Team"), killer and idOf(killer), idOf(victim))
end

local function onCharacter(player, character)
	local humanoid, root = character:WaitForChild("Humanoid", 10), character:WaitForChild("HumanoidRootPart", 10)
	if not humanoid or not root then return end
	if fighting[player] then fighting[player].body = { character = character, root = root } end
	humanoid.Died:Once(function()
		if not fighting[player] or not round then return end
		scoreDeath(player, character, root)
		task.delay(RESPAWN, spawnFighter, player, round)
	end)
end

local function watchBot(model)
	if not model then return end
	outline(model, model:GetAttribute("Team"))
	local thisRound, root = round, model.HumanoidRootPart
	model.Humanoid.Died:Once(function()
		scoreDeath(model, model, root)
		task.delay(RESPAWN + 1, function()
			if model.Parent and round == thisRound and round ~= nil then
				watchBot(Bots.respawn(model, spawnPoint(model:GetAttribute("Team"))))
			end
		end)
	end)
end

---------------------------------------------------------------- who is in the round

local function census()
	local players, red, blue = 0, 0, 0
	for player in fighting do
		players += 1
		if player:GetAttribute("Team") == "Red" then red += 1 elseif player:GetAttribute("Team") == "Blue" then blue += 1 end
	end
	return players, red, blue
end

local function join(player)
	local players, red, blue = census()
	if fighting[player] or players >= arena.config.Max then return end
	fighting[player] = { joined = os.clock(), farmed = {} }
	for _, name in { "Kills", "Deaths", "Assists" } do player:SetAttribute(name, 0) end
	player:SetAttribute("Team", if round.mode.Teams then Rules.team(red, blue) else nil)
	if round.mode.Ladder then setRung(player, 1) end
	player:SetAttribute("InMatch", true)
	task.spawn(spawnFighter, player, round)
end

-- When people leave, the newest player on the bigger team changes sides: while waiting to come back, or right away
-- if there is nobody left to fight.
local function evenOut(red, blue)
	local from = Rules.crowded(red, blue)
	if not from then return end
	local mover, newest, living = nil, -math.huge, false
	for player, entry in fighting do
		if player:GetAttribute("Team") ~= from or entry.joined <= newest then continue end
		local alive = player.Character ~= nil and Hitboxes.alive(player.Character)
		if alive and math.min(red, blue) > 0 then continue end
		mover, newest, living = player, entry.joined, alive
	end
	if not mover then return end
	mover:SetAttribute("Team", if from == "Red" then "Blue" else "Red")
	if living then
		round.scored[mover.Character] = true -- changing sides is not a death
		removeCharacter(mover)
		task.spawn(spawnFighter, mover, round)
	end
end

-- Keeps teams even as people come and go. With bots on, they fill the empty places.
local function balance()
	local players, red, blue = census()
	if round.mode.Teams and not botsOn() then evenOut(red, blue) end
	local size = if botsOn() then math.clamp(option("MatchSize", arena.config.Size), 1, arena.config.Max) else 1
	local free, wantRed, wantBlue = Rules.bots(round.mode.Teams, size, players, red, blue)
	for _, group in if round.mode.Teams then { { "Red", wantRed }, { "Blue", wantBlue } } else { { nil, free } } do
		local team, want = group[1], group[2]
		local have = {}
		for _, bot in Bots.list() do
			if bot:GetAttribute("Team") == team then table.insert(have, bot) end
		end
		if #have < want then
			if Bots.prepare() then
				local extra = if round.mode.Ladder then { Rung = 1, OnlyGun = Ladder[1] } else nil
				for _ = 1, want - #have do watchBot(Bots.spawn(team, spawnPoint(team), extra)) end
			end
		elseif #have > want then
			-- the lowest scoring bots leave first
			table.sort(have, function(a, b) return a:GetAttribute("Kills") < b:GetAttribute("Kills") end)
			for i = 1, #have - want do Bots.remove(have[i]) end
		end
	end
end

-- Catches anyone left without a body, whatever went wrong.
local function rescue(now)
	for player in fighting do
		local character = player.Character
		if loading[player] and now - loading[player] > 20 then loading[player] = nil end -- it hung: try again
		if loading[player] or (character and character.Parent and Hitboxes.alive(character)) then
			missing[player] = nil
		else
			missing[player] = missing[player] or now
			if now - missing[player] > RESPAWN + 2 then
				missing[player] = nil
				task.spawn(spawnFighter, player, round)
			end
		end
	end
	for _, bot in Bots.list() do
		if not bot:FindFirstChild("HumanoidRootPart") then Bots.remove(bot) end
	end
end

---------------------------------------------------------------- players

local function onPlayer(player)
	player:SetAttribute("Ready", false)
	player:SetAttribute("InMatch", false)
	player:SetAttribute("Primary", 1)
	player:SetAttribute("Secondary", 2)
	player:SetAttribute("Equipment", 1)
	player.CharacterAdded:Connect(function(character) onCharacter(player, character) end)
	loadData(player)
end
Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do task.spawn(onPlayer, player) end

Players.PlayerRemoving:Connect(function(player)
	local entry = fighting[player]
	if entry and round and not round.winner then
		-- leaving to dodge a kill still gives it away
		local body = entry.body
		if body and Damage.credit(body.root, player.UserId, time()) then scoreDeath(player, body.character, body.root) end
		award(player, "Matches", 1)
		award(player, "Losses", 1)
	end
	fighting[player], loading[player], missing[player] = nil, nil, nil
	requests:forget(player)
	data:release(player.UserId)
end)

-- Clients can send anything, so every request is rate limited, checked, and refused at the wrong time.
Match.Menu.OnServerEvent:Connect(function(player, action, a, b)
	if not requests:allow(player) then return end
	if action == "Ready" then
		if type(a) ~= "boolean" or player:GetAttribute("InMatch") then return end
		player:SetAttribute("Ready", a)
		player:SetAttribute("ReadySince", if a then os.clock() else nil)
		if a and round and not round.winner and round.endsAt - os.clock() > LATE_JOIN then join(player) end
	elseif action == "Setting" then
		local value = Rules.setting(a, b)
		if not value then return end
		player:SetAttribute(a, value)
		data:set(player.UserId, "settings", a, value)
	elseif player:GetAttribute("InMatch") then
		return -- guns and gadgets are locked during a round
	elseif action == "Equipment" and Rules.index(a, #Gear) then
		player:SetAttribute("LoadoutTouched", true)
		player:SetAttribute("Equipment", a)
		data:set(player.UserId, "loadout", "Equipment", a)
	elseif action == "Loadout" then
		local primary, secondary = Rules.loadout(a, b, #Weapons, player:GetAttribute("Primary") or 1, player:GetAttribute("Secondary") or 2)
		if not primary then return end
		player:SetAttribute("LoadoutTouched", true)
		player:SetAttribute("Primary", primary)
		player:SetAttribute("Secondary", secondary)
		data:set(player.UserId, "loadout", "Primary", primary)
		data:set(player.UserId, "loadout", "Secondary", secondary)
	end
end)

local function readyPlayers()
	local ready = {}
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("Ready") then table.insert(ready, player) end
	end
	-- whoever has waited longest gets in first
	table.sort(ready, function(x, y) return (x:GetAttribute("ReadySince") or 0) < (y:GetAttribute("ReadySince") or 0) end)
	return ready
end

---------------------------------------------------------------- maps

-- Swaps in a map from ServerStorage.Maps. This happens in the lobby, so it has reached everyone before the round starts.
local function loadMap(name)
	if arena and arena.name == name and arena.model.Parent == workspace and arena.model.Name == "Map" then return end
	if arena then arena.model:Destroy() end
	local model, spots = ServerStorage.Maps[name]:Clone(), {}
	model.Name = "Map"
	for _, item in model:GetDescendants() do
		local kind = item:GetAttribute("Kind")
		if kind then table.insert(spots, { at = item.CFrame + Vector3.new(0, 4, 0), side = item:GetAttribute("Side"), home = kind == "home", usedAt = 0 }) end
	end
	arena = { model = model, name = name, config = Maps[name], spots = spots }
	model.Parent = workspace
	Bots.setArea(model:GetAttribute("SizeX"), model:GetAttribute("SizeZ"), arena.config.Hunt)
	set("Map", name)
	set("MapName", arena.config.Name)
end

-- Picks the next mode and a map made for it: not the last one again, and big enough for everyone here.
local function choose()
	local forced = ServerStorage:GetAttribute("NextMap")
	local picks = {}
	for index, mode in MODES do
		if ServerStorage:GetAttribute("NextMode") and MODES[ServerStorage:GetAttribute("NextMode")] ~= mode then continue end
		for name, config in Maps do
			if Maps[forced] and name ~= forced then continue end
			if not config.Modes[mode.Name] and not (Maps[forced] and ServerStorage:GetAttribute("NextMode")) then continue end
			local weight = random:NextNumber()
			if arena and arena.name == name then weight -= 1 end
			if upcoming == mode then weight -= 0.5 end
			if #Players:GetPlayers() > config.Max then weight -= 3 end
			if #Players:GetPlayers() < config.Min and not botsOn() then weight -= 3 end
			table.insert(picks, { mode = mode, map = name, weight = weight })
		end
	end
	ServerStorage:SetAttribute("NextMode", nil)
	ServerStorage:SetAttribute("NextMap", nil)
	table.sort(picks, function(a, b) return a.weight > b.weight end)
	local pick = picks[1] or { mode = MODES[1], map = "Coinfall" }
	upcoming = pick.mode
	set("NextMode", upcoming.Name)
	loadMap(pick.map)
end

local function asked() return ServerStorage:GetAttribute("NextMode") ~= nil or ServerStorage:GetAttribute("NextMap") ~= nil end

---------------------------------------------------------------- the round itself

local function lobby()
	set("Phase", "Lobby")
	set("Mode", "")
	choose()
	local left = COUNTDOWN
	while true do
		if asked() then choose() end
		local ready, everyone, more = #readyPlayers(), #Players:GetPlayers(), needed() - #readyPlayers()
		set("Needed", needed())
		if ready == 0 or more > 0 then
			left = COUNTDOWN
			set("Message", if ready == 0 then "Ready up to start" else `Waiting for {more} more player{if more == 1 then "" else "s"}`)
			set("TimeLeft", 0)
		else
			if ready == everyone then left = math.min(left, 3) end
			set("Message", `{ready}/{everyone} ready`)
			set("TimeLeft", left)
			if left <= 0 then return end
			left -= 1
		end
		task.wait(1)
	end
end

local function play()
	if asked() then choose() end
	ServerStorage:SetAttribute("EndRound", nil)
	local mode, map = upcoming, arena.config
	local goal = option("Goal", map.Goals and map.Goals[mode.Name] or mode.Goal)
	round = { scored = {}, mode = mode, goal = if mode.Ladder then math.clamp(goal, 1, #Ladder) else goal, startedAt = os.clock(),
		endsAt = os.clock() + option("RoundTime", map.RoundTime or mode.RoundTime or ROUND_TIME) }
	set("Mode", mode.Name)
	set("Goal", round.goal)
	set("RedScore", 0)
	set("BlueScore", 0)
	set("Message", if mode.Ladder then "One kill, next gun" else `First to {round.goal}`)
	Bots.clear()
	for _, player in readyPlayers() do join(player) end
	set("Phase", "Playing")
	local alone -- since when
	while true do
		local now = os.clock()
		alone = if census() < needed() then alone or now else nil
		if alone and now - alone > ALONE then break end
		if now >= round.endsAt or round.winner or next(fighting) == nil or ServerStorage:GetAttribute("EndRound") then break end
		set("TimeLeft", math.ceil(round.endsAt - now))
		balance()
		rescue(now)
		task.wait(0.5)
	end
end

local function finish()
	local mode, winner = round.mode, round.winner
	if not winner then
		local everyone, list = Bots.list(), {}
		for player in fighting do table.insert(everyone, player) end
		for _, fighter in everyone do
			table.insert(list, { name = nameOf(fighter), team = fighter:GetAttribute("Team"),
				-- in Gun Game the highest gun leads, and kills break a tie
				kills = (fighter:GetAttribute("Kills") or 0) + (if mode.Ladder then (fighter:GetAttribute("Rung") or 1) * 1000 else 0) })
		end
		local team, best = Rules.leader(mode.Teams, Match:GetAttribute("RedScore"), Match:GetAttribute("BlueScore"), list)
		winner = { team = team, fighter = best and everyone[best] }
	end
	round.winner = winner -- no more scoring
	local draw = not winner.team and not winner.fighter
	set("Message", if draw then "Draw!" elseif winner.team then `{winner.team} team wins!` else `{nameOf(winner.fighter)} wins!`)
	set("Phase", "Results")
	for player, entry in fighting do
		local won = winner.fighter == player or (winner.team ~= nil and winner.team == player:GetAttribute("Team"))
		award(player, "Matches", 1)
		award(player, "XP", Progress.Match + (if won then Progress.Win else 0))
		player:SetAttribute("Result", if draw then "Draw" elseif won then "Won" else "Lost")
		if won then
			award(player, "Wins", 1)
		elseif not draw and os.clock() - entry.joined > 30 then
			award(player, "Losses", 1) -- not for someone who only just joined
		end
	end
end

local function goHome(keepReady)
	local players = fighting
	fighting, round = {}, nil
	table.clear(missing)
	for player in players do
		if not player.Parent then continue end
		player:SetAttribute("InMatch", false)
		if not keepReady then player:SetAttribute("Ready", false) end
		player:SetAttribute("Team", nil)
		player:SetAttribute("Rung", nil)
		player:SetAttribute("OnlyGun", nil)
		player:SetAttribute("RespawnAt", 0)
		removeCharacter(player)
	end
	Bots.clear()
end

if RunService:IsStudio() then task.spawn(Bots.prepare) end

task.spawn(function()
	while true do
		task.wait(AUTOSAVE)
		for _, player in Players:GetPlayers() do task.spawn(data.save, data, player.UserId) end
	end
end)

game:BindToClose(function() data:flush() end)

-- One loop runs every round. If a round breaks, everyone goes back to the menu and it starts again.
while true do
	local ok, problem = xpcall(function()
		lobby()
		play()
		finish()
		for left = RESULTS_TIME, 1, -1 do
			set("TimeLeft", left)
			task.wait(1)
		end
		goHome(false)
	end, debug.traceback)
	if not ok then
		warn(`[Match] a round failed and was reset: {problem}`)
		local cleaned, trouble = pcall(goHome, true)
		if not cleaned then warn(`[Match] cleanup failed: {trouble}`) end
		task.wait(2)
	end
end
