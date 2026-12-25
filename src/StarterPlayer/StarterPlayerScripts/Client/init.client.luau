--!strict
-- Starts everything the player sees. None of it decides what happens in the game.
for _, name in { "Glide", "CameraController", "GunPose", "ShotEffects", "FairCorners", "Sounds", "Ragdoll", "Hurt", "Hud", "Armory" } do
	local module = script:FindFirstChild(name)
	if module then (require(module) :: any).Start() end
end
