-- Carries out orders from PairTest, the way a player would. Does nothing in the real game.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
if not game:GetService("RunService"):IsStudio() then return end
local order = ReplicatedStorage:WaitForChild("TestOrder", 20)
if not order then return end
local player = Players.LocalPlayer
local Client = script.Parent:WaitForChild("Client")
local ShotEffects = require(Client:WaitForChild("ShotEffects"))
local heard, whizzed = 0, 0
ShotEffects.Fired:Connect(function(from) if from ~= player then heard += 1 end end)
ShotEffects.NearMiss:Connect(function() whizzed += 1 end)
local acts = {}
function acts.set(name, value)
	local action = player.GameplayContext:FindFirstChild(name) or player.InputContexts.CharacterContext[name]
	action:WaitForChild("Test"):Fire(value)
end
local frames = 0
game:GetService("RunService").PreRender:Connect(function() frames += 1 end)
function acts.frames()
	local n, since = frames, os.clock()
	task.wait(2)
	order:FireServer("report", { fps = math.round((frames - n) / (os.clock() - since)) })
end
function acts.shoot() -- one round: pressed and let go on this side, so the network can't stretch it
	acts.set("FireAction", true)
	task.wait(0.05)
	acts.set("FireAction", false)
end
function acts.look(yaw, pitch) player:SetAttribute("TestLook", Vector2.new(yaw, pitch)) end
function acts.report()
	local other
	for _, p in Players:GetPlayers() do if p ~= player then other = p.Character end end
	local errors = ""
	for _, entry in game:GetService("LogService"):GetLogHistory() do
		if entry.messageType == Enum.MessageType.MessageError then errors ..= entry.message .. " / " end
	end
	if not other or not other:FindFirstChild("Rifle") or not other:FindFirstChild("Head") then
		order:FireServer("report", if other then { errors = errors } else nil)
		return
	end
	local root, head, camera = other.HumanoidRootPart, other.Head, workspace.CurrentCamera
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { other, player.Character }
	order:FireServer("report", {
		errors = string.sub(errors, 1, 600),
		hidden = head.LocalTransparencyModifier, stance = root:GetAttribute("Stance"), lean = root:GetAttribute("Lean"), aim = root:GetAttribute("AimBlend"),
		head = root.CFrame:PointToObjectSpace(head.Position), gun = root.CFrame:PointToObjectSpace(other.Rifle.Root.Position), foot = root.CFrame:PointToObjectSpace(other.LeftFoot.Position),
		heard = heard, whizzed = whizzed, cameraSees = workspace:Raycast(camera.CFrame.Position, head.Position - camera.CFrame.Position, params) == nil,
	})
end
order.OnClientEvent:Connect(function(act, ...) acts[act](...) end)
order:FireServer("here")
