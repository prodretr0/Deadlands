# How the code works

The game uses Roblox's Server Authority: the same movement and weapon code runs on the server and, as a prediction, on each player's machine. The server's result wins.

## Folders

| Folder | Job |
|---|---|
| `ReplicatedFirst/Loading` | The loading screen. Fetches every clip under `ReplicatedStorage.Animations`. |
| `ReplicatedStorage/Config` | Every tuning number |
| `ReplicatedStorage/Rules` | Small, pure functions with unit tests |
| `ReplicatedStorage/Simulation` | Movement, weapon and poses, run 60 times a second on both sides |
| `ServerScriptService/Shots` | Follows each bullet, judges hits and does damage |
| `ServerScriptService/Armory` | Checks each request to change an attachment |
| `ServerScriptService/Range` | The targets on the practice range |
| `StarterPlayerScripts/Client` | Camera, HUD, sounds, effects, loose bodies. Looks only. |
| `ServerStorage/UnitTest` | The tests |

## One step

1. **Movement** reads the inputs, changes stance and speed, and moves the body. All state is in attributes on `HumanoidRootPart`.
2. **Weapon** handles aiming, firing, reloading and swapping.
3. **Pose** runs after the animations. It bends the legs to the ground, puts the arms on the gun in hand, and the other gun on the back or hip.
4. **Glide** draws the body and camera between steps, so motion is smooth at any frame rate.

## Rules worth keeping

- In the step, no random numbers, waits, remote events, health changes or joint `C0` writes. The step can be replayed.
- Write the body's facing every step. If one step skips it, `Humanoid` turns the body back.
- Use `Rules.Keep` for tables keyed by characters. Weak tables get cleared while the character is still there.
- Bullets start at the eye. What moves the picture (`Weight`, `Glide`) must never move that point.
- Anything that looks for ground or walls uses the `Soldier` collision group, so loose bodies do not get in the way.
- Loose parts made on a player's machine need `SetPredictionMode(part, Off)`, or a server correction moves them back.
- Attributes on one instance may add up to 1024 bytes, and `SetAttribute` throws past that. `HumanoidRootPart` is nearly full, so keep anything that is not simulation state elsewhere.
- Never divide by a frame's length without a minimum. Some frames take no time at all.

## What gets sent

Attributes on `HumanoidRootPart` go to every player each time they change, so change them rarely.

- If a value follows from a start time, send the start time. Stamina is `Stamina` plus `StaminaAt`. Read it with `Simulation.State.stamina`, never from the attribute alone.
- Speed is not sent. `Simulation.State.speed` takes it from `Velocity`.
- `ReadyAt` is -1 while the hands are busy (-2 in a tactical sprint), and a time once they are free.
- `Pitch` goes out 20 times a second and `Pose` smooths it.
- `Rules.SyncRules` holds these rules and how often distant soldiers are posed.

## Guns

- `Config/Rifle`, `Config/Pistol` and `Config/Attachments` hold the numbers. `Rules/Loadout` works out a gun's numbers with its attachments.
- `Simulation/Gun` builds the models. `Simulation/Hold` says where each gun and hand goes, swaps included.
- The client asks for an attachment with the `ChangeFit` remote. The server checks it and writes `Fit1` or `Fit2` on the player. They are not saved between sessions.
- `Slot`, `SwapAt`, `OtherAmmo` and `OtherPouch` on the root hold the swap and the other gun's ammo.

## Dying

The server sets health, and writes the last hit on the character model (`HurtFrom`, `HurtPush`, `HurtPart`, `HurtAt`). The hit that began it is kept beside it (`FirstPart`, `FirstPush`, `FirstSpot`), and hits within 4 seconds of each other count as one fight. It freezes the real body. Each player's machine then hides it and drops a loose copy (`Client/Ragdoll`), so bodies can lie slightly differently on each screen. They are only for looks.

`Client/Reflex` gives the loose copy weak muscles, one motor on each joint, so it fights the fall for a moment. `Rules/FallRules` sets how long, for each part of the body.
