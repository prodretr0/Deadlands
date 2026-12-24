# How the code works

The game uses Roblox's Server Authority: the same movement and weapon code runs on the server and, as a prediction, on each player's machine. The server's result wins.

## Folders

| Folder | Job |
|---|---|
| `ReplicatedStorage/Config` | Every tuning number |
| `ReplicatedStorage/Rules` | Small, pure functions with unit tests |
| `ReplicatedStorage/Simulation` | Movement, weapon and poses, run 60 times a second on both sides |
| `ServerScriptService/Shots` | Follows each bullet, judges hits and does damage |
| `ServerScriptService/Range` | The targets on the practice range |
| `StarterPlayerScripts/Client` | Camera, HUD, sounds, effects, loose bodies. Looks only. |
| `ServerStorage/UnitTest` | The tests |

## One step

1. **Movement** reads the inputs, changes stance and speed, and moves the body. All state is in attributes on `HumanoidRootPart`.
2. **Weapon** handles aiming, firing and reloading.
3. **Pose** runs after the animations. It bends the legs to the ground and puts the arms on the rifle.
4. **Glide** draws the body and camera between steps, so motion is smooth at any frame rate.

## Rules worth keeping

- In the step, no random numbers, waits, remote events, health changes or joint `C0` writes. The step can be replayed.
- Write the body's facing every step. If one step skips it, `Humanoid` turns the body back.
- Use `Rules.Keep` for tables keyed by characters. Weak tables get cleared while the character is still there.
- Bullets start at the eye. What moves the picture (`Weight`, `Glide`) must never move that point.
- Anything that looks for ground or walls uses the `Soldier` collision group, so loose bodies do not get in the way.

## Dying

The server sets health, and writes where the shot came from on `HumanoidRootPart` (`HurtFrom`, `HurtPush`, `HurtPart`, `HurtAt`). It freezes the real body. Each player's machine then hides it and drops a loose copy (`Client/Ragdoll`), so bodies can lie slightly differently on each screen. They are only for looks.
