-- Runs before anything else has loaded: covers the screen in black, so the intro starts from a clean cut.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local player = game:GetService("Players").LocalPlayer

local cover = Instance.new("ScreenGui")
cover.Name, cover.ResetOnSpawn, cover.DisplayOrder, cover.ScreenInsets = "LoadingCover", false, 100, Enum.ScreenInsets.None
local black = Instance.new("Frame")
black.Size, black.BackgroundColor3, black.BorderSizePixel = UDim2.fromScale(1, 1), Color3.new(), 0
black.Parent = cover
cover.Parent = player:WaitForChild("PlayerGui")
for i = 1, 5 do
	local block = Instance.new("Frame")
	block.AnchorPoint, block.Position, block.Size = Vector2.new(0.5, 0.5), UDim2.new(0.5, (i - 3) * 22, 0.5, 0), UDim2.fromOffset(14, 14)
	block.BackgroundColor3, block.BorderSizePixel = Color3.fromRGB(40, 235, 255), 0
	block.Parent = black
	task.spawn(function()
		while cover.Parent do
			block.BackgroundTransparency = 0.5 - 0.5 * math.sin(os.clock() * 6 - i * 0.8)
			task.wait()
		end
	end)
end
ReplicatedFirst:RemoveDefaultLoadingScreen()

-- the intro removes this; if it never starts, the player still gets to see the game
task.delay(25, cover.Destroy, cover)
