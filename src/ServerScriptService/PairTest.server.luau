-- Two-player test. Does nothing unless started from Studio's command bar:
-- print(game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, { suite = "feel" }))
if not game:GetService("RunService"):IsStudio() then return end
local StudioTestService = game:GetService("StudioTestService")
local ok, args = pcall(StudioTestService.GetTestArgs, StudioTestService)
if not ok or type(args) ~= "table" or args.suite ~= "feel" then return end
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local results, here, reports = {}, {}, {}
local order = Instance.new("RemoteEvent")
order.Name = "TestOrder"
order.OnServerEvent:Connect(function(player, kind, value)
	if kind == "here" then here[player] = true else reports[player] = value end
end)
order.Parent = ReplicatedStorage
local function check(name, good, detail) table.insert(results, `{if good then "PASS" else "FAIL"}  {name}  ({detail})`) end
local function ask(player)
	reports[player] = nil
	order:FireClient(player, "report")
	local start = os.clock()
	while not reports[player] and os.clock() - start < 15 do task.wait() end
	return reports[player] or {}
end
local function near(a, b, by) return a and b and (a - b).Magnitude < by end

local good, problem = pcall(function()
	local start = os.clock()
	while (#Players:GetPlayers() < 2 or not here[Players:GetPlayers()[1]] or not here[Players:GetPlayers()[2]]) and os.clock() - start < 60 do task.wait(0.2) end
	local a, b = Players:GetPlayers()[1], Players:GetPlayers()[2]
	for _, player in { a, b } do
		if not player.Character then player.CharacterAdded:Wait() end
		require(ServerStorage.UnitTest.Drive)(player)
	end
	-- Windows can slow the window at the back to one frame a second. The faster one acts and the slower one watches.
	local function frames(player)
		reports[player] = nil
		order:FireClient(player, "frames")
		local since = os.clock()
		while not reports[player] and os.clock() - since < 10 do task.wait() end
		return if reports[player] then reports[player].fps else 0
	end
	task.wait(20)
	local rateA, rateB = frames(a), frames(b)
	if rateB > rateA then a, b = b, a end -- for the corner the faster one watches; they swap after it
	check("both players are ready", rateA + rateB > 20, `{rateA} and {rateB} frames a second`)
	local slow = if math.min(rateA, rateB) < 15 then 5 else 1
	local function put(player, x, z, yaw)
		player.Character.HumanoidRootPart.CFrame = CFrame.new(x, 3.8, z) * CFrame.Angles(0, math.rad(yaw), 0)
		order:FireClient(player, "look", yaw, 0)
	end
	local function act(player, name, value) order:FireClient(player, "set", name, value) end
	local function tap(player, name) act(player, name, true) task.wait(0.12) act(player, name, false) end

	-- fair corners: the camera sees round the corner, the soldier does not
	put(a, -36.5, 21.5, 180)
	put(b, -39.2, 34, 0)
	task.wait(1.5 * slow)
	local seen = ask(a)
	check("the camera could see round the corner", seen.cameraSees == true, tostring(seen.cameraSees))
	check("the hidden soldier is not shown", (seen.hidden or 0) >= 0.99, tostring(seen.hidden))
	put(b, -44, 34, 0)
	task.wait(slow)
	seen = ask(a)
	check("they show when they step out", seen.hidden == 0, tostring(seen.hidden))
	put(b, -39.2, 34, 0)
	act(a, "ViewAction", true)
	task.wait(slow)
	act(a, "ViewAction", false)
	task.wait(1.2 * slow)
	seen = ask(a)
	check("nothing is hidden in first person", seen.hidden == 0, tostring(seen.hidden))
	act(a, "ViewAction", true)
	task.wait(slow)
	act(a, "ViewAction", false)

	a, b = b, a

	-- each player sees the other's body the way the server does
	put(a, 0, 30, 180)
	put(b, 0, 50, 0)
	task.wait(slow)
	local function same(name)
		local view = ask(a)
		local root = b.Character.HumanoidRootPart
		local function at(part) return root.CFrame:PointToObjectSpace(part.Position) end
		check(name .. ": stance", view.stance == root:GetAttribute("Stance"), tostring(view.stance))
		check(name .. ": head", near(view.head, at(b.Character.Head), 0.15), `{view.head} / {at(b.Character.Head)}`)
		check(name .. ": rifle", near(view.gun, at(b.Character.Rifle.Root), 0.15), `{view.gun} / {at(b.Character.Rifle.Root)}`)
		check(name .. ": foot", near(view.foot, at(b.Character.LeftFoot), 0.25), `{view.foot} / {at(b.Character.LeftFoot)}`)
		return view
	end
	same("standing")
	act(b, "LeanRightAction", true)
	act(b, "AimAction", true)
	task.wait(slow)
	local view = same("leaning and aiming")
	check("lean and aim arrive", view.lean == 1 and view.aim == 1, `{view.lean} {view.aim}`)
	act(b, "LeanRightAction", false)
	act(b, "AimAction", false)
	tap(b, "CrouchAction")
	task.wait(slow)
	same("crouched")
	tap(b, "ProneAction")
	task.wait(1.5 * slow)
	same("lying down")
	tap(b, "JumpAction")
	task.wait(1.5 * slow)

	-- shooting each other
	act(b, "AimAction", true)
	task.wait(slow)
	-- on a stuttering frame one tap can let off two rounds, so count what was really fired
	local gun = b.Character.HumanoidRootPart
	local function shoot(): number
		local count = gun:GetAttribute("ShotCount") or 0
		order:FireClient(b, "shoot")
		task.wait(1)
		return gun:GetAttribute("ShotCount") - count
	end
	local before = ask(a)
	order:FireClient(b, "look", 3, 0) -- just past them
	task.wait(1)
	local fired = shoot()
	local after = ask(a)
	for _ = 1, 5 do
		if after.heard - before.heard >= fired then break end
		task.wait(1)
		after = ask(a)
	end
	check("the other player hears every shot", fired > 0 and after.heard - before.heard == fired, `{after.heard - before.heard} of {fired}`)
	check("near misses whizz past", fired > 0 and after.whizzed - before.whizzed == fired, `{after.whizzed - before.whizzed} of {fired}`)
	local old = a.Character
	check("a miss does no harm", old.Humanoid.Health == 100, old.Humanoid.Health)
	order:FireClient(b, "look", 0, -3)
	task.wait(1)
	fired = shoot()
	local health = old.Humanoid.Health
	check("each chest hit takes 27", fired > 0 and health == 100 - 27 * fired, `{health} after {fired}`)
	task.wait(3)
	check("nobody heals by themselves", old.Humanoid.Health == health, old.Humanoid.Health)
	while old.Humanoid.Health > 0 and fired < 8 do fired += math.max(shoot(), 1) end
	check("four or five chest hits kill", old.Humanoid.Health <= 0 and fired >= 4 and fired <= 5, `{fired} fired`)
	task.wait(6)
	check("they come back", a.Character ~= old and a.Character.Humanoid.Health == 100, a.Character.Humanoid.Health)
end)
if not good then check("the test finished", false, problem) end
for _, player in Players:GetPlayers() do
	local report = ask(player)
	check("no errors on a player's side", report.errors == "", report.errors)
end
for _, entry in game:GetService("LogService"):GetLogHistory() do
	if entry.messageType == Enum.MessageType.MessageError then check("no server errors", false, entry.message) end
end
StudioTestService:EndTest(results)
