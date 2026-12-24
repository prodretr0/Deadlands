--!strict
-- Gives the camera a body: steps, landings, climbs, and leaning into turns.
-- It only shifts and rolls the picture. The middle of the screen stays where the player aims.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("Camera"))
local Movement = require(ReplicatedStorage.Config:WaitForChild("Movement"))
local Body = require(ReplicatedStorage:WaitForChild("Simulation"):WaitForChild("Body"))

local Weight = {}
Weight.push = Vector3.zero -- how far the body is thrown about, for the gun to lag behind. Studs, camera's axes.

local STIFF, DAMP = 180, 19 -- the spring in the knees
local stride, pace, running, tactical, dip, dipSpeed, roll = 0, 0, 0, 0, 0, 0, 0
local lastVelocity, lastLanded = Vector3.zero, 0

local function ease(from: number, to: number, speed: number, dt: number): number
	return from + (to - from) * (1 - math.exp(-speed * dt))
end

-- `first` is 1 in first person. Returns a shift in studs (right, up, back) and a roll in radians.
function Weight.update(root: BasePart, yaw: number, first: number, dt: number): (Vector3, number)
	local function number(name: string): number return (root:GetAttribute(name) or 0) :: number end
	dt = math.clamp(dt, 1 / 1000, 1 / 20) -- some frames take no time at all, and dividing by zero would stick for good
	local velocity = (root:GetAttribute("Velocity") or Vector3.zero) :: Vector3
	local ours = CFrame.Angles(0, yaw, 0):VectorToObjectSpace(velocity)
	local speed, climb = velocity.Magnitude, Body.climb(root)
	local walking = number("Fall") == 0 and climb == 0 and root:GetAttribute("Stance") ~= "Slide" and root:GetAttribute("Stance") ~= "Dive"

	pace = ease(pace, if walking then math.min(speed / Movement.Sprint, 1) else 0, 8, dt)
	running = ease(running, if root:GetAttribute("Sprinting") == true then 1 else 0, 8, dt)
	tactical = ease(tactical, if root:GetAttribute("Tactical") == true or root:GetAttribute("Stance") == "Dive" then 1 else 0, 6, dt)
	stride += speed * dt * (if speed > 11 then 0.9 else 1.3) -- in time with the footsteps
	local step = Vector3.new(math.sin(stride) * 0.06, math.cos(stride * 2) * 0.05, 0) * pace
	step *= 1 + 1.1 * tactical -- heavier steps
	step += Vector3.new(0, -0.12, -0.1) * tactical * pace -- low and pushing forward

	local landed = number("LandedAt")
	if landed ~= lastLanded then
		lastLanded = landed
		if landed > 0 and time() - landed < 0.5 then dipSpeed -= math.clamp((number("LandSpeed") - 12) / 60, 0, 1) * 9 end
	end
	dipSpeed += (-STIFF * dip - DAMP * dipSpeed) * dt
	dip += dipSpeed * dt

	local change = (velocity - lastVelocity) / dt
	lastVelocity = velocity
	if change.Magnitude > 60 then change = change.Unit * 60 end
	local thrown = CFrame.Angles(0, yaw, 0):VectorToObjectSpace(change) * -0.002
	Weight.push = Weight.push:Lerp(Vector3.new(thrown.X, dip * 0.4, thrown.Z), 1 - math.exp(-9 * dt))

	local lean = -ours.X / Movement.Sprint * 1.6 + math.sin(stride) * (0.6 * running + 1.1 * tactical * pace) + climb * 5
	roll = ease(roll, lean, 9, dt)

	local calm = (1 - 0.9 * number("AimBlend")) * Config.Weight * (0.4 + 0.6 * first)
	return (step + Vector3.new(0, dip - 0.25 * climb, 0) + Weight.push * Vector3.new(1, 0, 1)) * calm, math.rad(roll) * calm
end

function Weight.running(): number return running end
function Weight.tactical(): number return tactical end
function Weight.stride(): number return stride end -- a step is half a turn

function Weight.reset()
	Weight.push, lastVelocity = Vector3.zero, Vector3.zero
	stride, pace, running, tactical, dip, dipSpeed, roll = 0, 0, 0, 0, 0, 0, 0
end

return Weight
