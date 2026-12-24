-- Multi-client test of the match loop. Does nothing unless started by StudioTestService (see docs/MULTIPLAYER_TEST_PLAN.md).
local StudioTestService = game:GetService("StudioTestService")
local ok, args = pcall(StudioTestService.GetTestArgs, StudioTestService)
if not ok or type(args) ~= "table" or args.suite ~= "deadlands" then return end

local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Match = ReplicatedStorage:WaitForChild("Match")
local Damage = require(ReplicatedStorage.Simulation.Damage)
local results, order = {}, Instance.new("RemoteEvent")
order.Name = "TestOrder"
order.Parent = ReplicatedStorage
local here = {}
order.OnServerEvent:Connect(function(player) here[player] = true end)

local function check(name, good, detail) table.insert(results, `{if good then "PASS" else "FAIL"}  {name}{if detail ~= nil then "  (" .. tostring(detail) .. ")" else ""}`) end
local function wait(seconds, test)
	local start = os.clock()
	while os.clock() - start < seconds do
		if test() then return true, os.clock() - start end
		task.wait(0.05)
	end
	return test() and true or false, os.clock() - start
end
local function phase(name) return function() return Match:GetAttribute("Phase") == name end end
local function bots(team)
	local n = 0
	for _, bot in workspace.Bots:GetChildren() do if not team or bot:GetAttribute("Team") == team then n += 1 end end
	return n
end
local function alive(player)
	local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	return h ~= nil and h.Health > 0 and player.Character:FindFirstChild("HumanoidRootPart") ~= nil
end
local function root(player) return player.Character.HumanoidRootPart end
local function hurt(target, player, amount)
	target:SetAttribute("ProtectedUntil", 0)
	Damage.deal(target, player.UserId, amount, "Ashwrit", false)
end

local function enemyBot(team)
	for _, bot in workspace.Bots:GetChildren() do
		if (team == nil or bot:GetAttribute("Team") ~= team) and bot.Humanoid.Health > 0 then return bot end
	end
	return nil
end
local function start(mode, players, map)
	ServerStorage:SetAttribute("NextMode", mode)
	ServerStorage:SetAttribute("NextMap", map or "Coinfall")
	for _, player in players do order:FireClient(player, "Ready") end
	-- slow computers take a while to run a second window, so that delay is not held against the game
	for _, player in players do wait(60, function() return player:GetAttribute("Ready") end) end
	return wait(20, phase("Playing"))
end

local parts = {}

-- One window: everything that does not need a second person.
function parts.solo(p)
	ServerStorage:SetAttribute("RoundTime", 35)
	check("round starts", start(1, { p[1] }))
	check("one player: gets a character and 5 bots", wait(8, function() return alive(p[1]) and bots() == 5 end), bots())
	order:FireClient(p[1], "Cheat")
	task.wait(1)
	check("invalid, late and spammed requests are refused", p[1]:GetAttribute("Primary") == 1 and p[1]:GetAttribute("InMatch") and p[1]:GetAttribute("Kills") == 0)

	local deaths = p[1]:GetAttribute("Deaths")
	p[1].Character.Humanoid.Health = 0
	for _, bot in workspace.Bots:GetChildren() do bot.Humanoid.Health = 0 end
	local back, took = wait(12, function()
		local n = 0
		for _, bot in workspace.Bots:GetChildren() do if bot.Humanoid.Health > 0 then n += 1 end end
		return alive(p[1]) and n == 5
	end)
	check("everyone dies at once: everyone comes back", back, `{math.round(took * 10) / 10} s`)
	check("one death counted, no free kills", p[1]:GetAttribute("Deaths") == deaths + 1 and p[1]:GetAttribute("Kills") == 0)

	-- healing used to undo a death when the server froze right after it
	local body = p[1].Character
	deaths = p[1]:GetAttribute("Deaths")
	body.Humanoid.Health = 60
	task.wait(0.5)
	body.Humanoid.Health = 0
	local froze = os.clock()
	while os.clock() - froze < 2 do end
	task.wait(0.5)
	check("a death counts even if the server freezes", p[1]:GetAttribute("Deaths") == deaths + 1 and body.Humanoid.Health <= 0, `health {body.Humanoid.Health}`)
	wait(8, function() return alive(p[1]) end)

	workspace.Bots:GetChildren()[1]:Destroy()
	workspace.Bots:GetChildren()[1].HumanoidRootPart:Destroy()
	check("broken bots are replaced", wait(5, function()
		if bots() ~= 5 then return false end
		for _, bot in workspace.Bots:GetChildren() do if not bot:FindFirstChild("HumanoidRootPart") then return false end end
		return true
	end), bots())
	hurt(enemyBot(nil).HumanoidRootPart, p[1], 1000)
	check("time runs out: results", wait(30, phase("Results")), Match:GetAttribute("Message"))
	check("stats counted once", p[1]:GetAttribute("TotalMatches") == 1 and p[1]:GetAttribute("TotalKills") == p[1]:GetAttribute("Kills") and p[1]:GetAttribute("TotalXP") > 0, `{p[1]:GetAttribute("TotalXP")} XP`)
	check("back to the lobby, cleaned up", wait(12, phase("Lobby")) and bots() == 0 and p[1].Character == nil and not p[1]:GetAttribute("InMatch"))

	ServerStorage:SetAttribute("Goal", 3)
	ServerStorage:SetAttribute("RoundTime", 240)
	check("second round in a row: Team Deathmatch", start(2, { p[1] }) and Match:GetAttribute("Mode") == "Team Deathmatch")
	check("teams are even: 3 against 3", wait(8, function() return alive(p[1]) and bots() == 5 and math.abs(bots("Red") - bots("Blue")) == 1 end), `{bots("Red")} / {bots("Blue")} bots`)
	check("scores reset between rounds", p[1]:GetAttribute("Kills") == 0 and Match:GetAttribute("RedScore") == 0)
	local mine = p[1]:GetAttribute("Team")
	for _ = 1, 5 do
		local bot = enemyBot(mine)
		if bot then hurt(bot.HumanoidRootPart, p[1], 1000) end
		task.wait(0.3)
	end
	check("kill goal ends the round, extra kills do not count", wait(5, phase("Results")) and Match:GetAttribute(mine .. "Score") == 3, Match:GetAttribute("Message"))
	check("the right team wins", p[1]:GetAttribute("Result") == "Won" and p[1]:GetAttribute("TotalWins") >= 1)

	ServerStorage:SetAttribute("Goal", nil)
	wait(12, phase("Lobby"))
	check("third round in a row starts", start(2, { p[1] }) and wait(8, function() return alive(p[1]) and bots() == 5 end))
	ServerStorage:SetAttribute("NextMap", "Coinfall")
	workspace.Map.Name = "Broken"
	workspace.Bots:GetChildren()[1]:Destroy()
	check("server error: round is reset, player kept ready", wait(6, phase("Lobby")) and not p[1]:GetAttribute("InMatch") and p[1]:GetAttribute("Ready"))
	check("the next round starts by itself", wait(20, phase("Playing")) and wait(8, function() return alive(p[1]) end) and workspace:FindFirstChild("Map") ~= nil and not workspace:FindFirstChild("Broken"))
end

-- One window: the big maps, team spawns and Gun Game.
function parts.modes(p)
	local function living()
		local list = { p[1].Character }
		for _, bot in workspace.Bots:GetChildren() do table.insert(list, bot) end
		return list
	end
	local function teamsApart(width)
		for _, model in living() do
			local team = if model == p[1].Character then p[1]:GetAttribute("Team") else model:GetAttribute("Team")
			local x = model.HumanoidRootPart.Position.X
			if (team == "Red") ~= (x < 0) or math.abs(x) < width then return false end
		end
		return true
	end
	check("Hollow Row: starts", start(2, p, "HollowRow") and Match:GetAttribute("MapName") == "Hollow Row")
	check("Hollow Row: 8 against 8, each team at its own base", wait(10, function() return alive(p[1]) and bots() == 15 and teamsApart(120) end), `{bots("Red")} / {bots("Blue")} bots`)
	local clashes = 0
	for i, a in living() do
		for j, b in living() do
			if j > i and (a.HumanoidRootPart.Position - b.HumanoidRootPart.Position).Magnitude < 3 then clashes += 1 end
		end
	end
	check("nobody spawned inside anyone", clashes == 0, clashes)
	task.wait(12)
	local low, far = 0, 0
	for _, model in living() do
		local at = model:FindFirstChild("HumanoidRootPart") and model.HumanoidRootPart.Position
		if at and at.Y < 1 then low += 1 end
		if at and model ~= p[1].Character and math.abs(at.X) < 130 then far += 1 end
	end
	check("nobody fell through the map, and bots leave their base", low == 0 and far >= 5, `{low} fell, {far} of 15 moved out`)
	-- come back a few times and look at where
	local mine, wrong, close = p[1]:GetAttribute("Team"), 0, 0
	for _ = 1, 3 do
		p[1].Character.Humanoid.Health = 0
		if not wait(8, function() return alive(p[1]) and (root(p[1]):GetAttribute("ProtectedUntil") or 0) > time() end) then wrong += 1 continue end
		task.wait(0.2)
		local at = root(p[1]).Position
		if (mine == "Red") ~= (at.X < 0) then wrong += 1 end
		for _, bot in workspace.Bots:GetChildren() do
			if bot:GetAttribute("Team") ~= mine and bot.Humanoid.Health > 0 and (bot.HumanoidRootPart.Position - at).Magnitude < 30 then close += 1 end
		end
	end
	check("respawns stay on your side and away from enemies", wrong == 0 and close == 0, `{wrong} wrong, {close} close`)
	ServerStorage:SetAttribute("EndRound", true)
	check("back to the lobby", wait(15, phase("Lobby")) and bots() == 0)

	ServerStorage:SetAttribute("Goal", 3)
	check("Gun Game: starts on Coinfall with 8 fighters", start(3, p, "Coinfall") and wait(10, function() return alive(p[1]) and bots() == 7 end) and Match:GetAttribute("Map") == "Coinfall", bots())
	local ladder, guns = require(ReplicatedStorage.GunLadder), require(ReplicatedStorage.WeaponConfig)
	local saved = p[1]:GetAttribute("Primary")
	local same = p[1]:GetAttribute("OnlyGun") == ladder[1]
	for _, bot in workspace.Bots:GetChildren() do same = same and bot.HumanoidRootPart:GetAttribute("Weapon") == ladder[1] end
	check("everyone starts with the same pistol", same and wait(3, function() return root(p[1]):GetAttribute("Weapon") == ladder[1] end))
	local function kill(source)
		local target = enemyBot(nil).HumanoidRootPart
		target:SetAttribute("ProtectedUntil", 0)
		Damage.deal(target, p[1].UserId, 1000, source, false)
		task.wait(0.4)
	end
	kill("Grenade")
	check("a grenade kill does not give a gun", p[1]:GetAttribute("Rung") == 1 and p[1]:GetAttribute("Kills") == 1)
	kill(guns[ladder[1]].Name)
	check("a gun kill gives the next gun, with a full magazine", p[1]:GetAttribute("Rung") == 2 and wait(2, function() return root(p[1]):GetAttribute("Weapon") == ladder[2] end)
		and root(p[1]):GetAttribute("Ammo" .. ladder[2]) == guns[ladder[2]].MagazineSize)
	kill(guns[ladder[1]].Name)
	check("a late hit from the old gun does not skip one", p[1]:GetAttribute("Rung") == 2)
	p[1].Character.Humanoid.Health = 0
	check("dying keeps your gun", wait(8, function() return alive(p[1]) and root(p[1]):GetAttribute("Weapon") == ladder[2] end))
	kill(guns[ladder[2]].Name)
	kill(guns[ladder[3]].Name)
	check("a kill with the last gun wins", wait(3, phase("Results")) and p[1]:GetAttribute("Result") == "Won", Match:GetAttribute("Message"))
	check("your own loadout is back afterwards", wait(12, phase("Lobby")) and p[1]:GetAttribute("OnlyGun") == nil and p[1]:GetAttribute("Primary") == saved)
end

-- Two clients: joining, credit between people, teams and leaving in combat.
function parts.pair(p)
	order:FireClient(p[1], "Ready")
	ServerStorage:SetAttribute("NextMode", 1)
	ServerStorage:SetAttribute("NextMap", "Coinfall")
	local heard1, delay1 = wait(60, function() return p[1]:GetAttribute("Ready") end)
	check("the first client's request arrives", heard1, `{math.round(delay1 * 10) / 10} s`)
	local began, delay2 = wait(20, phase("Playing"))
	check("round starts with one of two ready", began, `{math.round(delay2 * 10) / 10} s`)
	local spawned, delay3 = wait(30, function() return alive(p[1]) and bots() == 5 end)
	check("the ready player and 5 bots are in", spawned, `{math.round(delay3 * 10) / 10} s, {bots()} bots`)
	check("a player who is not ready stays in the menu", not p[2]:GetAttribute("InMatch") and p[2].Character == nil)
	order:FireClient(p[2], "Ready")
	local heard, delay = wait(60, function() return p[2]:GetAttribute("Ready") end)
	check("the second client's request arrives", heard, `{math.round(delay * 10) / 10} s`)
	check("join mid-match: in, and a bot makes room", wait(10, function() return alive(p[2]) and bots() == 4 end), bots())
	local kills, deaths = p[1]:GetAttribute("Kills"), p[2]:GetAttribute("Deaths")
	local body, begun = p[2].Character, os.clock()
	hurt(root(p[2]), p[1], 10)
	task.wait(0.2)
	local health, hitAt = body.Humanoid.Health, os.clock() - begun
	body.Humanoid.Health = 0
	task.wait(0.3)
	check("reset in combat: attacker gets the kill, one death", p[1]:GetAttribute("Kills") == kills + 1 and p[2]:GetAttribute("Deaths") == deaths + 1,
		`kills {kills} to {p[1]:GetAttribute("Kills")}, deaths {deaths} to {p[2]:GetAttribute("Deaths")}, health {health} after the hit and {body:FindFirstChild("Humanoid") and body.Humanoid.Health} after the reset, same body {p[2].Character == body}, {math.round(hitAt * 100) / 100} s and {math.round((os.clock() - begun) * 100) / 100} s`)
	check("and comes back", wait(8, function() return alive(p[2]) end))
	ServerStorage:SetAttribute("EndRound", true)
	check("round ends early on request", wait(3, phase("Results")), Match:GetAttribute("Message"))
	check("winner and loser recorded", p[1]:GetAttribute("Result") == "Won" and p[2]:GetAttribute("Result") == "Lost")
	wait(12, phase("Lobby"))
	check("two players: opposite teams, 3 against 3", start(2, p) and wait(8, function() return alive(p[1]) and alive(p[2]) and bots("Red") == 2 and bots("Blue") == 2 end) and p[1]:GetAttribute("Team") ~= p[2]:GetAttribute("Team"))
	kills = p[1]:GetAttribute("Kills")
	hurt(root(p[2]), p[1], 10)
	task.wait(0.2)
	p[2]:Kick("test")
	check("disconnect in combat: attacker gets the kill", wait(5, function() return p[1]:GetAttribute("Kills") == kills + 1 end))
	check("a team loses its only player: bots even it out", wait(6, function() return #Players:GetPlayers() == 1 and bots() == 5 and math.abs(bots("Red") - bots("Blue")) == 1 end), `{bots("Red")} / {bots("Blue")}`)
	p[1]:Kick("test")
	check("everyone leaves: round ends and bots are removed", wait(20, phase("Lobby")) and bots() == 0)
end

-- Two clients, short: someone readies up and leaves before the round.
function parts.countdown(p)
	ServerStorage:SetAttribute("NextMode", 1)
	ServerStorage:SetAttribute("NextMap", "Coinfall")
	order:FireClient(p[1], "Ready")
	order:FireClient(p[2], "Ready")
	check("both ready", wait(60, function() return p[1]:GetAttribute("Ready") and p[2]:GetAttribute("Ready") end))
	p[2]:Kick("test")
	check("disconnect in countdown: round still starts", wait(20, phase("Playing")) and wait(8, function() return alive(p[1]) and bots() == 5 end), bots())
end

-- Two clients and no bots: what players really get.
function parts.people(p)
	check("a small group gets the medium map", Match:GetAttribute("Map") == "Coinfall", Match:GetAttribute("Map"))
	ServerStorage:SetAttribute("NextMode", 2)
	order:FireClient(p[1], "Ready")
	wait(60, function() return p[1]:GetAttribute("Ready") end)
	task.wait(5)
	check("one ready player waits for another", Match:GetAttribute("Phase") == "Lobby" and Match:GetAttribute("Message") == "Waiting for 1 more player", Match:GetAttribute("Message"))
	order:FireClient(p[2], "Ready")
	wait(60, function() return p[2]:GetAttribute("Ready") end)
	check("two ready players start", wait(20, phase("Playing")) and wait(15, function() return alive(p[1]) and alive(p[2]) end))
	check("no bots, one on each team", bots() == 0 and p[1]:GetAttribute("Team") ~= p[2]:GetAttribute("Team"), bots())
	-- as if two others had just left
	local old = { p[1].Character, p[2].Character }
	p[2]:SetAttribute("Team", p[1]:GetAttribute("Team"))
	check("an empty team gets a player", wait(10, function() return p[1]:GetAttribute("Team") ~= p[2]:GetAttribute("Team") end)
		and wait(10, function() return alive(p[1]) and alive(p[2]) and (p[1].Character ~= old[1]) ~= (p[2].Character ~= old[2]) end))
	task.wait(4)
	local side = 0
	for _, player in p do if alive(player) and (player:GetAttribute("Team") == "Red") == (root(player).Position.X < 0) then side += 1 end end
	check("changing sides is not a death, and starts on the new side", side == 2 and p[1]:GetAttribute("Deaths") + p[2]:GetAttribute("Deaths") == 0, side)
	hurt(root(p[2]), p[1], 1000)
	check("a kill still counts", wait(4, function() return p[1]:GetAttribute("Kills") == 1 and p[2]:GetAttribute("Deaths") == 1 end))
	p[2]:Kick("test")
	check("the last one left goes back to the menu", wait(20, phase("Results")) and wait(12, phase("Lobby")) and not p[1]:GetAttribute("InMatch") and bots() == 0)
end

local logs = {}
game:GetService("LogService").MessageOut:Connect(function(message, kind)
	if (kind == Enum.MessageType.MessageError or kind == Enum.MessageType.MessageWarning) and #logs < 12 then table.insert(logs, "LOG   " .. string.sub(message, 1, 300)) end
end)

local function run()
	if args.part ~= "people" then ServerStorage:SetAttribute("Bots", true) end
	ServerStorage:SetAttribute("BotDamageScale", 0) -- bots move and shoot but do not disturb the counts
	if args.part ~= "modes" then ServerStorage:SetAttribute("MatchSize", 6) end
	local want = if args.part == "solo" or args.part == "modes" then 1 else 2
	local joined, seconds = wait(240, function() return #Players:GetPlayers() == want end)
	check("clients connect", joined, `{#Players:GetPlayers()} in {math.round(seconds)} s`)
	if not joined then return end
	local p = Players:GetPlayers()
	table.sort(p, function(x, y) return x.Name < y.Name end)
	for _, player in p do
		if not wait(120, function() return here[player] and player:GetAttribute("DataLoaded") end) then check("client loaded", false) end
	end
	task.wait(1)
	parts[args.part](p)
end

local good, problem = xpcall(run, debug.traceback)
if not good then check("test ran to the end", false, problem) end
for _, line in logs do table.insert(results, line) end
StudioTestService:EndTest(results)
