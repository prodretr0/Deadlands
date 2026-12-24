--!strict
-- The first thing a joining player sees. Loads every animation before showing the game, so nothing pops in on first use.
-- New clips are picked up by themselves: anything under ReplicatedStorage.Animations counts.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local PATIENCE = 12 -- seconds. After this the player gets in anyway, and loading goes on behind the scenes.
local TRIES = 3
local FADE = 0.35

local player = Players.LocalPlayer
local started = os.clock()

local gui = Instance.new("ScreenGui")
gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "Loading", true, false, 100
local cover = Instance.new("CanvasGroup")
cover.Size, cover.BackgroundColor3, cover.BorderSizePixel = UDim2.fromScale(1, 1), Color3.fromRGB(18, 20, 20), 0
cover.Parent = gui
local words = Instance.new("TextLabel")
words.AnchorPoint, words.Position, words.AutomaticSize = Vector2.new(0, 1), UDim2.new(0, 32, 1, -46), Enum.AutomaticSize.XY
words.BackgroundTransparency, words.TextSize, words.TextColor3 = 1, 20, Color3.fromRGB(236, 238, 235)
words.FontFace, words.Text = Font.fromEnum(Enum.Font.BuilderSansMedium), "Loading"
words.Parent = cover
local track = Instance.new("Frame")
track.AnchorPoint, track.Position, track.Size = Vector2.new(0, 1), UDim2.new(0, 32, 1, -32), UDim2.new(1, -64, 0, 4)
track.BackgroundColor3, track.BackgroundTransparency, track.BorderSizePixel = Color3.fromRGB(236, 238, 235), 0.85, 0
track.Parent = cover
local bar = Instance.new("Frame")
bar.Size, bar.BackgroundColor3, bar.BorderSizePixel = UDim2.fromScale(0, 1), Color3.fromRGB(236, 238, 235), 0
bar.Parent = track
gui.Parent = player:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()

local share, done = 0, false

local function load()
	if not game:IsLoaded() then game.Loaded:Wait() end
	local waiting: { [string]: Animation } = {} -- one entry for each id, however often it is used
	local total, ready = 0, 0
	for _, item in ReplicatedStorage:WaitForChild("Animations"):GetDescendants() do
		if item:IsA("Animation") and item.AnimationId ~= "" and not waiting[item.AnimationId] then
			waiting[item.AnimationId] = item
			total += 1
		end
	end
	for try = 1, TRIES do
		local list = {}
		for _, item in waiting do table.insert(list, item) end
		if #list == 0 then break end
		if try > 1 then task.wait(try - 1) end
		ContentProvider:PreloadAsync(list, function(id, status)
			if status == Enum.AssetFetchStatus.Success and waiting[id] then
				waiting[id] = nil
				ready += 1
				share = ready / total
			end
		end)
	end
	for id, item in waiting do warn("Animation did not load: " .. item:GetFullName() .. " " .. id) end
	player:SetAttribute("AnimationsLoaded", ready)
	done = true
end

task.spawn(load)
while (not done or not player.Character) and os.clock() - started < PATIENCE do
	bar.Size = bar.Size:Lerp(UDim2.fromScale(share, 1), 0.2)
	RunService.PreRender:Wait()
end
bar.Size = UDim2.fromScale(1, 1)
local left = os.clock()
while os.clock() - left < FADE do
	cover.GroupTransparency = (os.clock() - left) / FADE
	RunService.PreRender:Wait()
end
gui:Destroy()
