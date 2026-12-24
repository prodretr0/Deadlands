--!strict
-- Movement maths with no game state.
local Config = require(script.Parent.Parent:WaitForChild("Config"):WaitForChild("Movement"))

local Rules = {}

function Rules.approachSpeed(current: number, target: number, accel: number, brake: number, dt: number): number
	if current < target then return math.min(current + accel * dt, target) end
	return math.max(current - brake * dt, target)
end

-- Same idea in two directions. Slowing down and turning back use the brake.
function Rules.approachVelocity(current: Vector3, target: Vector3, accel: number, brake: number, dt: number): Vector3
	local change = target - current
	local braking = target.Magnitude < current.Magnitude - 0.01 or current:Dot(target) < 0
	local step = (if braking then brake else accel) * dt
	return if change.Magnitude <= step then target else current + change.Unit * step
end

function Rules.stamina(value: number, sprinting: boolean, restingFor: number, dt: number): number
	if sprinting then return math.max(value - Config.SprintDrain * dt, 0) end
	if restingFor < Config.StaminaRest then return value end
	return math.min(value + Config.StaminaRegain * dt, Config.StaminaMax)
end

function Rules.canSprint(stance: string, forward: number, stamina: number, aiming: boolean, already: boolean): boolean
	return stance == "Stand" and forward > 0.3 and not aiming and stamina > (if already then 0 else Config.SprintMinimum)
end

function Rules.doubleTap(before: number, now: number): boolean
	return now - before <= Config.TacTap
end

-- `sprinting` is whether a normal sprint is allowed right now.
function Rules.canTac(sprinting: boolean, stamina: number, already: boolean): boolean
	return sprinting and stamina > (if already then Config.TacReserve else Config.TacMinimum)
end

-- Input comes from players' machines, so it may be nonsense on purpose.
function Rules.validMove(value: any): boolean
	if typeof(value) ~= "Vector2" then return false end
	return value.Magnitude <= 1.01 -- false for NaN
end

function Rules.validDirection(value: any): boolean
	if typeof(value) ~= "Vector3" then return false end
	return math.abs(value.Magnitude - 1) < 0.05 -- false for NaN
end

function Rules.vaultTarget(height: number, depth: number, landingClear: boolean): string?
	if not landingClear or height < Config.VaultMin or height > Config.VaultMax then return nil end
	return if depth > Config.VaultDeep then "Onto" else "Over"
end

-- Which of the body's cylinders (StarterCharacter.Collider) is solid. The low one also clears walls while climbing.
function Rules.solid(stance: string, drop: number, climbing: boolean): string
	if climbing or drop > 0 or stance == "Prone" or stance == "Dive" then return "Low" end
	return if stance == "Stand" then "Stand" else "Crouch"
end

return Rules
