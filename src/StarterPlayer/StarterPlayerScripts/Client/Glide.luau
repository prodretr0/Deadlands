--!strict
-- Draws soldiers between simulation steps, so nobody stutters when frames and steps do not line up.
-- Looks only: joints are put back before the next step, and HumanoidRootPart is never touched.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Rules = require(ReplicatedStorage:WaitForChild("Rules"):WaitForChild("GlideRules"))
local Keep = require(ReplicatedStorage.Rules:WaitForChild("Keep"))
local Body = require(ReplicatedStorage:WaitForChild("Simulation"):WaitForChild("Body"))

local player = Players.LocalPlayer
local Glide = {}
local JUMP = 4 -- studs in one step that must be a teleport

type Step = { frame: CFrame, eye: Vector3 }
local past: { [BasePart]: { Step } } = Keep.new()
local homes: { [Motor6D]: CFrame } = Keep.new()
local moved: { Motor6D } = {}
local late, steps = Rules.LATE, 0

local function shown(root: BasePart): (CFrame, Vector3)
	local list = past[root]
	if not list or #list == 0 then return root.CFrame, Body.eyeLocal(root) end
	local a, b, along = Rules.between(#list, late)
	return list[a].frame:Lerp(list[b].frame, along), list[a].eye:Lerp(list[b].eye, along)
end

-- Where the player's eye is drawn. The real one, which bullets come from, is Body.eye.
function Glide.eye(root: BasePart, look: Vector3): Vector3
	local frame, eye = shown(root)
	return frame.Position + CFrame.Angles(0, math.atan2(-look.X, -look.Z), 0) * eye
end

local function remember()
	if RunService:IsResimulating() then return end
	steps += 1
	for _, other in Players:GetPlayers() do
		local root = other.Character and other.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then continue end
		local list = past[root]
		if not list or (#list > 0 and (list[#list].frame.Position - root.Position).Magnitude > JUMP) then
			list = {}
			past[root] = list
		end
		table.insert(list, { frame = root.CFrame, eye = Body.eyeLocal(root) })
		if #list > Rules.KEEP then table.remove(list, 1) end
	end
end

local function restore()
	for _, joint in moved do joint.C0 = homes[joint] or joint.C0 end
	table.clear(moved)
end

local function draw(dt: number)
	late = Rules.late(late, steps, dt)
	steps = 0
	restore()
	for _, other in Players:GetPlayers() do
		local root = other.Character and other.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local joint = root and root:FindFirstChild("LowerTorso")
		if not root or not joint or not joint:IsA("Motor6D") then continue end
		local frame = shown(root)
		if other ~= player then
			-- others are drawn where they are now, not late, so aiming at them stays fair
			local list = past[root]
			if list and #list > 2 then
				frame += (list[#list].frame.Position - list[#list - 2].frame.Position) / (2 * Rules.STEP) * Rules.LATE
			end
		end
		local shift = root.CFrame:ToObjectSpace(frame)
		homes[joint] = homes[joint] or joint.C0
		joint.C0 = shift * homes[joint]
		table.insert(moved, joint)
	end
end

function Glide.Start()
	RunService:BindToSimulation(remember, Enum.StepFrequency.Hz60, 4500)
	RunService:BindToRenderStep("SoldierGlide", Enum.RenderPriority.Camera.Value, draw)
	RunService.PreAnimation:Connect(restore)
end

return Glide
