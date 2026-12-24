--!strict
-- Hit detection. Walls use the physics engine; fighters use boxes placed by the shared Pose maths,
-- so a crouched or sliding fighter is hit exactly where they appear on screen.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Weapons = require(ReplicatedStorage:WaitForChild("WeaponConfig")) :: { any }
local Pose = require(ReplicatedStorage:WaitForChild("Animations"):WaitForChild("Pose"))

local Hitboxes = {}

-- R6 part sizes, unchanged from the character's own parts
local SIZES: { [string]: Vector3 } = {
	Head = Vector3.new(2, 1, 1),
	Torso = Vector3.new(2, 2, 1),
	["Right Arm"] = Vector3.new(1, 2, 1),
	["Left Arm"] = Vector3.new(1, 2, 1),
	["Right Leg"] = Vector3.new(1, 2, 1),
	["Left Leg"] = Vector3.new(1, 2, 1),
}
local REACH = 5 -- no body part is further than this from the root

export type Scene = { models: { Model }, params: RaycastParams }

function Hitboxes.fighters(): { Model }
	local list: { Model } = {}
	for _, player in Players:GetPlayers() do
		if player.Character then table.insert(list, player.Character) end
	end
	local bots = workspace:FindFirstChild("Bots")
	if bots then
		for _, bot in bots:GetChildren() do table.insert(list, bot :: Model) end
	end
	return list
end

function Hitboxes.rootOf(model: Instance): BasePart?
	return model:FindFirstChild("HumanoidRootPart") :: BasePart?
end

function Hitboxes.alive(model: Instance): boolean
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0 and Hitboxes.rootOf(model) ~= nil
end

function Hitboxes.teamOf(model: Instance): string?
	local player = Players:GetPlayerFromCharacter(model :: Model)
	return (if player then player:GetAttribute("Team") else model:GetAttribute("Team")) :: string?
end

function Hitboxes.friends(a: string?, b: string?): boolean
	return a ~= nil and a == b
end

-- Everything one shot needs. Build it once and reuse it for every pellet.
function Hitboxes.scene(): Scene
	local models = Hitboxes.fighters()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = models :: { Instance }
	return { models = models, params = params }
end

local function drop(root: BasePart): number
	return Pose.drop(if root:GetAttribute("Crouching") == true then 1 else 0, if root:GetAttribute("Sliding") == true then 1 else 0)
end

-- Eye level, which is also where shots start.
function Hitboxes.eye(root: BasePart): Vector3
	return root.Position + Vector3.new(0, 1.5 - drop(root), 0)
end

function Hitboxes.center(root: BasePart): Vector3
	return root.Position - Vector3.new(0, drop(root), 0)
end

-- Where a ray enters a box, as a fraction of its length, or nil. Slab test in the box's own space.
function Hitboxes.rayBox(origin: Vector3, ray: Vector3, box: CFrame, size: Vector3): number?
	local o, d, half = box:PointToObjectSpace(origin), box:VectorToObjectSpace(ray), size / 2
	local near, far = 0, 1
	for _, axis in { "X", "Y", "Z" } do
		local at, along, h = (o :: any)[axis], (d :: any)[axis], (half :: any)[axis]
		if math.abs(along) < 1e-9 then
			if math.abs(at) > h then return nil end
		else
			local a, b = (-h - at) / along, (h - at) / along
			if a > b then a, b = b, a end
			near, far = math.max(near, a), math.min(far, b)
			if near > far then return nil end
		end
	end
	return near
end

-- Fires a ray. Returns where it stops, the fighter it hit and the body part.
function Hitboxes.cast(scene: Scene, origin: Vector3, ray: Vector3, ignore: Instance?): (Vector3, Model?, string?)
	local wall = workspace:Raycast(origin, ray, scene.params)
	local length = ray.Magnitude
	local best = if wall and length > 0 then wall.Distance / length else 1
	local hitModel: Model?, hitPart: string? = nil, nil
	for _, model in scene.models do
		if model == ignore or not Hitboxes.alive(model) then continue end
		local root = Hitboxes.rootOf(model) :: BasePart
		-- skip anyone the ray does not pass near
		local along = math.clamp((root.Position - origin):Dot(ray) / math.max(ray:Dot(ray), 1e-9), 0, best)
		if (origin + ray * along - root.Position).Magnitude > REACH then continue end
		local weapon = Weapons[(root:GetAttribute("Weapon") or 1) :: number]
		for name, offset in Pose.parts(Pose.read(root, weapon)) do
			local t = Hitboxes.rayBox(origin, ray, root.CFrame * offset, SIZES[name])
			if t and t < best then
				best, hitModel, hitPart = t, model, name
			end
		end
	end
	return origin + ray * best, hitModel, hitPart
end

return Hitboxes
