# Architecture

A third-person arena shooter with Free-For-All and Team Deathmatch. Bots fill the match when one player is in the server.

## Game loop

1. The player joins without a character and sees the main menu.
2. DEPLOY marks them ready. A 10-second countdown runs, cut to 3 seconds when everyone is ready.
3. A random mode starts. It lasts up to 240 seconds, or until 25 kills (Free-For-All) or 40 team kills (Team Deathmatch).
4. Dead fighters return after about 2 seconds.
5. Results show for 8 seconds, then everyone returns to the menu.

## Active scripts

| Script | Job |
|---|---|
| `ReplicatedStorage.Simulation` | Starts the Server Authority simulation at 60 Hz and creates each player's input actions |
| `Simulation.Client`, `Simulation.Server` | Start the simulation on each side |
| `Simulation.Movement` | Run, sprint, crouch, slide, aim |
| `Simulation.Combat` | Firing, ammo, reload, weapon swap, damage |
| `Simulation.Equipment` | Five gadgets, grenade flight and explosions |
| `WeaponConfig`, `EquipmentConfig` | Tuning for six weapons and five gadgets |
| `WeaponModels` | Builds weapon models from parts |
| `Animations.*` | R6 poses written as code |
| `ServerScriptService.MatchService` | Lobby, rounds, teams, scores, respawns |
| `ServerScriptService.Bots`, `BotSettings` | Bot sight, hearing, pathfinding and shooting |
| `ServerScriptService.AdminService`, `AdminConfig` | Server-checked admin commands |
| `StarterPlayerScripts.RifleClient` | Aim point, ammo display, touch buttons, recoil, tracers |
| `StarterPlayerScripts.CameraController` | Shoulder camera, zoom, sensitivity |
| `StarterPlayerScripts.CharacterAnimator` | Plays the poses on every fighter |
| `StarterPlayerScripts.EquipmentEffects` | Shield, boost and cloak visuals, gadget display |
| `StarterPlayerScripts.MainMenu` | Menu, loadout, settings, score banner |
| `StarterPlayerScripts.AdminPanel` | Admin buttons, drawn only if the server allows it |

## How the parts talk

- **Input:** input actions under each Player, read by the simulation on both sides.
- **Fighter state:** attributes on `HumanoidRootPart` (weapon, ammo, shots, damage) and on `Humanoid` (gadgets).
- **Round state:** attributes on `ReplicatedStorage.Match`.
- **Player choices:** the `Match.Menu` RemoteEvent. The server checks them and stores them as Player attributes.
- **Kills:** `Combat` fires `ServerStorage.Eliminated`, and `MatchService` scores it.
- **Admin settings:** attributes on `ServerStorage`, which last until the server closes.

## Settings the game depends on

- `Workspace.AuthorityMode = Server`
- `Players.CharacterAutoLoads = false`
- Avatar type **R6**. This looks like an experience setting rather than something in the place file. With R15 characters, weapons and poses will not work.
