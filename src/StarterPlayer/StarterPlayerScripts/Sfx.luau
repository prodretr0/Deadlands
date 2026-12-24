--!strict
-- Every sound in the game. Most files ship with Roblox. The music and the two impacts are from the Creator Store,
-- by APM Music and Pro Sound Effects, which Roblox licenses for use in any experience.
-- To use your own sound, replace a File with "rbxassetid://<your audio ID>".
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer

local BUNDLED = "rbxasset://sounds/"
local SOUNDS: { [string]: { File: string, Speed: number, Volume: number, Voices: number? } } = {
	-- one shot sound per gun category; each gun has its own Pitch and Loudness in WeaponConfig
	Rifles = { File = BUNDLED .. "paintball.wav", Speed = 1.15, Volume = 0.5 },
	Pistols = { File = BUNDLED .. "snap.mp3", Speed = 0.8, Volume = 0.7 },
	Shotguns = { File = BUNDLED .. "Shoulder fired rocket.wav", Speed = 1.5, Volume = 0.6 },
	Snipers = { File = BUNDLED .. "Launching rocket.wav", Speed = 1.7, Volume = 0.7 },
	SMGs = { File = BUNDLED .. "paintball.wav", Speed = 1.6, Volume = 0.35 },
	Duals = { File = BUNDLED .. "snap.mp3", Speed = 1.15, Volume = 0.5 },
	Reload = { File = BUNDLED .. "switch3.wav", Speed = 0.9, Volume = 0.6 },
	Swap = { File = BUNDLED .. "switch.wav", Speed = 1.2, Volume = 0.5 },
	Explosion = { File = BUNDLED .. "impact_explosion_03.mp3", Speed = 1, Volume = 1 },
	Gadget = { File = BUNDLED .. "short spring sound.wav", Speed = 1.2, Volume = 0.5 },
	Hit = { File = BUNDLED .. "clickfast.wav", Speed = 1.6, Volume = 0.6 },
	Headshot = { File = BUNDLED .. "electronicpingshort.wav", Speed = 1.8, Volume = 0.5 },
	Kill = { File = BUNDLED .. "electronicpingshort.wav", Speed = 1.1, Volume = 0.7 },
	Hurt = { File = BUNDLED .. "collide.wav", Speed = 1.3, Volume = 0.5 },
	Click = { File = BUNDLED .. "clickfast.wav", Speed = 1, Volume = 0.4 },
	Countdown = { File = BUNDLED .. "button.wav", Speed = 1, Volume = 0.4 },
	Win = { File = BUNDLED .. "victory.wav", Speed = 1, Volume = 0.6 },
	Lose = { File = BUNDLED .. "bass.wav", Speed = 0.8, Volume = 0.6 },
	Block = { File = BUNDLED .. "collide.wav", Speed = 0.7, Volume = 0.35 },
	Impact = { File = "rbxassetid://9113435763", Speed = 1, Volume = 0.7 },
	Finale = { File = "rbxassetid://9113436052", Speed = 1, Volume = 0.7 },
}
local MUSIC: { [string]: { File: string, Volume: number } } = {
	Intro = { File = "rbxassetid://1843732582", Volume = 0.5 }, -- Heavy Drone 44
	Lobby = { File = "rbxassetid://1842960025", Volume = 0.35 }, -- Infinite Void
}
local HEARING = 160 -- studs

local Sfx = {}
type Voice = { player: AudioPlayer, place: Attachment? }
local voices: { [string]: { list: { Voice }, next: number } } = {}

local output = SoundService:FindFirstChildOfClass("AudioDeviceOutput")
if not output then
	output = Instance.new("AudioDeviceOutput")
	output.Parent = SoundService
end

local function wire(from: Instance, to: Instance)
	local link = Instance.new("Wire")
	link.SourceInstance, link.TargetInstance = from, to
	link.Parent = from
end

-- the listener follows the camera, which Roblox can replace
local function listen()
	local camera = workspace.CurrentCamera
	if not camera or camera:FindFirstChildOfClass("AudioListener") then return end
	local listener = Instance.new("AudioListener")
	listener.Parent = camera
	wire(listener, output :: Instance)
end
listen()
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(listen)

local function voice(name: string, inWorld: boolean): Voice
	local key = name .. (if inWorld then "3D" else "2D")
	local set = voices[key]
	if not set then
		set = { list = {}, next = 0 }
		voices[key] = set
	end
	-- a few of each, reused in turn, so fast guns cannot pile up instances
	set.next = set.next % 6 + 1
	local found = set.list[set.next]
	if found then return found end
	local source = Instance.new("AudioPlayer")
	source.Asset = SOUNDS[name].File
	local place: Attachment? = nil
	if inWorld then
		local attachment = Instance.new("Attachment")
		local emitter = Instance.new("AudioEmitter")
		emitter:SetDistanceAttenuation({ [0] = 1, [25] = 0.8, [80] = 0.25, [HEARING] = 0 })
		emitter.Parent = attachment
		source.Parent = attachment
		wire(source, emitter)
		attachment.Parent = workspace.Terrain
		place = attachment
	else
		source.Parent = SoundService
		wire(source, output :: Instance)
	end
	local new: Voice = { player = source, place = place }
	set.list[set.next] = new
	return new
end

-- Give a position for a sound in the world, or leave it out for a sound only this player hears.
function Sfx.play(name: string, position: Vector3?, pitch: number?, loudness: number?)
	local sound = SOUNDS[name]
	local volume = (player:GetAttribute("SoundVolume") or 1) :: number
	if not sound or volume <= 0 then return end
	local camera = workspace.CurrentCamera
	if position and camera and (camera.CFrame.Position - position).Magnitude > HEARING then return end
	local using = voice(name, position ~= nil)
	if position and using.place then using.place.WorldPosition = position end
	using.player.Volume = sound.Volume * volume * (loudness or 1)
	using.player.PlaybackSpeed = sound.Speed * (pitch or 1) * (0.97 + math.random() * 0.06)
	using.player.TimePosition = 0
	using.player:Play()
end

local tracks: { [string]: AudioPlayer } = {}
local playing: string? = nil
local function musicVolume(name: string): number
	return if name == playing then MUSIC[name].Volume * ((player:GetAttribute("SoundVolume") or 1) :: number) else 0
end

-- Fades to a track, or to silence when name is nil.
function Sfx.music(name: string?, seconds: number)
	if name == playing then return end
	playing = name
	if name and not tracks[name] then
		local new = Instance.new("AudioPlayer")
		new.Name, new.Asset, new.Looping, new.Volume = name .. "Music", MUSIC[name].File, true, 0
		new.Parent = SoundService
		wire(new, output :: Instance)
		tracks[name] = new
	end
	if name then tracks[name]:Play() end
	for key, track in tracks do
		local fade = TweenService:Create(track, TweenInfo.new(seconds), { Volume = musicVolume(key) })
		fade.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed and key ~= playing then track:Stop() end
		end)
		fade:Play()
	end
end
player:GetAttributeChangedSignal("SoundVolume"):Connect(function()
	for key, track in tracks do track.Volume = musicVolume(key) end
end)

return Sfx
