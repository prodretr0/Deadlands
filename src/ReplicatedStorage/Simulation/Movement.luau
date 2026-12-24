--!strict
-- Sprint, crouch, slide and aim-down-sights. Runs in the Server Authority simulation.
local group = {}

local RUN, SPRINT, CROUCH, AIM = 17, 27, 9, 11
local SLIDE_START, SLIDE_END, SLIDE_TIME, SLIDE_COOLDOWN = 46, 18, 0.65, 0.9

group.Actions = {
	{ Name = "SprintAction", Type = Enum.InputActionType.Bool, Keys = { Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3 }, Scriptable = true },
	{ Name = "CrouchAction", Type = Enum.InputActionType.Bool, Keys = { Enum.KeyCode.C, Enum.KeyCode.ButtonB }, Scriptable = true },
	{ Name = "AimDownAction", Type = Enum.InputActionType.Bool, Keys = { Enum.KeyCode.MouseRightButton, Enum.KeyCode.ButtonL2 }, Scriptable = true },
}

local function held(context: Instance, name: string): boolean
	local action = context:FindFirstChild(name) :: InputAction?
	return action ~= nil and action:GetState() == true
end

function group.SimulatePlayer(_player: Player, humanoid: Humanoid, root: BasePart, context: Instance, _dt: number)
	if humanoid.Health <= 0 then return end
	local now = time()
	local velocity = root.AssemblyLinearVelocity
	local flat = Vector3.new(velocity.X, 0, velocity.Z)
	local grounded = humanoid.FloorMaterial ~= Enum.Material.Air

	local crouch = held(context, "CrouchAction")
	local aiming = held(context, "AimDownAction")
	local sprinting = held(context, "SprintAction") and not aiming and not crouch and not held(context, "FireAction")

	local slideEndsAt = root:GetAttribute("SlideEndsAt") or 0
	local pressedCrouch = crouch and not root:GetAttribute("CrouchWasHeld")
	-- A slide starts from a fresh crouch press while moving fast on the ground.
	if pressedCrouch and grounded and flat.Magnitude > RUN + 3 and now >= slideEndsAt + SLIDE_COOLDOWN then
		slideEndsAt = now + SLIDE_TIME
		root:SetAttribute("SlideDirection", flat.Unit)
	end

	local sliding = now < slideEndsAt and grounded
	if sliding then
		local direction = root:GetAttribute("SlideDirection") :: Vector3
		local remaining = (slideEndsAt - now) / SLIDE_TIME
		local speed = SLIDE_END + (SLIDE_START - SLIDE_END) * remaining
		root.AssemblyLinearVelocity = direction * speed + Vector3.new(0, velocity.Y, 0)
		humanoid.WalkSpeed = speed
	else
		humanoid.WalkSpeed = if crouch then CROUCH elseif aiming then AIM elseif sprinting then SPRINT else RUN
	end

	local aimAction = context:FindFirstChild("AimAction") :: InputAction?
	if aimAction then
		local look = (aimAction:GetState() :: Vector3) - (root.Position + Vector3.new(0, 1.5, 0))
		if look.Magnitude > 0.1 and look.Magnitude < 5000 then
			root:SetAttribute("AimPitch", math.asin(math.clamp(look.Unit.Y, -0.94, 0.94)))
		end
	end

	root:SetAttribute("CrouchWasHeld", crouch)
	root:SetAttribute("SlideEndsAt", slideEndsAt)
	root:SetAttribute("Sliding", sliding)
	root:SetAttribute("Crouching", crouch and not sliding)
	root:SetAttribute("Aiming", aiming)
	root:SetAttribute("Sprinting", sprinting and flat.Magnitude > RUN + 1)
end

return group
