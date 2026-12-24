-- What the player is holding, and how the HUD makes room for thumbs.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer

local Device = {}

-- "Keyboard", "Touch" or "Gamepad". Studio tests can set the TestInput attribute, since Studio cannot fake a gamepad.
function Device.mode()
	local test = RunService:IsStudio() and player:GetAttribute("TestInput")
	if test then return test end
	local input = UserInputService.PreferredInput
	return if input == Enum.PreferredInput.Touch then "Touch" elseif input == Enum.PreferredInput.Gamepad then "Gamepad" else "Keyboard"
end

-- calls back now and whenever it changes
function Device.watch(callback)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(callback)
	if RunService:IsStudio() then player:GetAttributeChangedSignal("TestInput"):Connect(callback) end
	callback()
end

function Device.touch() return Device.mode() == "Touch" end

-- the same size limit Roblox uses to choose its small or large jump button
function Device.small(screen) return math.min(screen.X, screen.Y) <= 500 end

-- how far to move the bottom panel left of centre, away from the buttons
function Device.shift(screen)
	return if not Device.touch() then 0 elseif Device.small(screen) then -65 else -110
end

return Device
