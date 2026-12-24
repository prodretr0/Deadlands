-- Only admins are told what is on the panel, and every press is checked here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(script.Parent.AdminConfig)

local remote = Instance.new("RemoteFunction")
remote.Name = "AdminRemote"
remote.Parent = ReplicatedStorage

local function isAdmin(player)
	for _, name in Config.Admins do
		if string.lower(player.Name) == string.lower(name) then return true end
	end
	return false
end

remote.OnServerInvoke = function(player, index)
	if not isAdmin(player) then return nil end
	if index == nil then
		local names = {}
		for i, command in Config.Commands do names[i] = command.Name end
		return { Title = Config.Title, Color = Config.Color, Key = Config.ToggleKey, Commands = names }
	end
	local command = type(index) == "number" and Config.Commands[index]
	if not command then return nil end
	local ok, message = pcall(command.Run, player)
	if not ok then
		warn("Admin command failed: " .. tostring(message))
		return "That command failed, see the server output"
	end
	return message or "Done"
end

-- a ForceField blocks damage for as long as god mode is on
RunService.Heartbeat:Connect(function()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if not character then continue end
		local field = character:FindFirstChild("AdminGod")
		if player:GetAttribute("God") and not field then
			field = Instance.new("ForceField")
			field.Name = "AdminGod"
			field.Visible = false
			field.Parent = character
		elseif not player:GetAttribute("God") and field then
			field:Destroy()
		end
	end
end)
