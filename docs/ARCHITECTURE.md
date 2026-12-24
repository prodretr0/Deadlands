# Architecture

A third-person arena shooter with 24 guns, five gadgets, two maps, and Free-For-All, Team Deathmatch and Gun Game. Bots exist only for testing in Studio.

## Game loop

1. The player joins without a character, sees the intro and then the lobby. Their saved settings, loadout and stats load.
2. DEPLOY marks them ready. Once two players are ready, a 10-second countdown runs, cut to 3 seconds when everyone is ready.
3. The map and mode are picked when the lobby opens, so the menu can show them and the map can load early. The map is copied from `ServerStorage.Maps` to `Workspace.Map`. The mode's own goal and time apply unless `MapConfig` replaces them.
4. Ready players can join while 15 seconds or more are left. Players change sides if a team gets two short. The round ends when one player is left alone for 8 seconds.
5. Dead fighters return after about 2 seconds, with 2 seconds of protection.
6. Results show for 8 seconds, then everyone returns to the menu. If a round fails, everyone goes back to the menu and the loop starts again.

## Active scripts

| Script | Job |
|---|---|
| `ReplicatedStorage.Simulation` | Starts the Server Authority simulation at 60 Hz and creates each player's input actions |
| `Simulation.Client`, `Simulation.Server` | Start the simulation on each side |
| `Simulation.Movement` | Run, sprint, crouch, slide, aim |
| `Simulation.Combat` | Firing, ammo, reload and weapon swap |
| `Simulation.CombatRules` | Fire timing, aim checks, shield and blast maths, with no game state |
| `Simulation.Hitboxes` | Where a shot lands, using boxes that follow the pose |
| `Simulation.Damage` | The only code that takes health away. Also keeps kill and assist credit. |
| `Simulation.Equipment` | Five gadgets, grenade flight and explosions |
| `MapConfig` | Every map: fighters, modes, goals, and its sky and lighting |
| `GunLadder` | The order of guns in Gun Game |
| `WeaponConfig`, `EquipmentConfig` | Tuning for 24 weapons and five gadgets |
| `WeaponCategories` | The six weapon categories, and the distance bots like to fight at with each |
| `Progress` | XP values and level curve |
| `WeaponModels` | Puts a gun from `ReplicatedStorage.GunKit` in a fighter's hand |
| `Animations.*` | R6 poses written as code. `Pose` is shared by the animator and the hitboxes. |
| `ServerScriptService.MatchService` | Lobby, rounds, teams, scores, respawns |
| `ServerScriptService.MatchRules` | Checks requests, scores spawn points, picks teams and winners, and moves Gun Game fighters up |
| `ServerScriptService.PlayerData` | Saving and loading. Uses memory only in Studio. |
| `ServerScriptService.RateLimiter` | Limits how often a client can call a remote |
| `ServerScriptService.Bots`, `BotSettings` | Test bots: sight, hearing, pathfinding and shooting. `MatchService` only uses them in Studio, with the `Bots` attribute on. |
| `ServerScriptService.AdminService`, `AdminConfig` | Server-checked admin commands |
| `StarterCharacterScripts.Health` | Slow healing. Replaces Roblox's default script of the same name, which could revive the dead. |
| `StarterPlayerScripts.RifleClient` | Aim point, crosshair, touch buttons, recoil, tracers |
| `StarterPlayerScripts.CameraController` | Shoulder camera, zoom, sensitivity |
| `StarterPlayerScripts.CharacterAnimator` | Plays the poses and builds weapons on every fighter |
| `StarterPlayerScripts.EquipmentEffects` | Shield, boost and cloak visuals |
| `StarterPlayerScripts.BattleHud` | Score, health, ammo, gadget, kill feed, death screen, scoreboard |
| `ReplicatedFirst.Loading` | Covers the screen in black until the intro starts |
| `StarterPlayerScripts.MainMenu` | Lobby, loadout, settings. Starts the intro. |
| `StarterPlayerScripts.Intro` | The opening: card, logo, camera shots, skipping |
| `StarterPlayerScripts.Logo` | The 3D title, one mesh per letter |
| `StarterPlayerScripts.LobbyAvatar` | The player's avatar in the lobby and intro |
| `StarterPlayerScripts.Kit` | Builds things from the Blender models in `ReplicatedStorage.MenuKit` |
| `StarterPlayerScripts.Neon` | Shared colours, buttons, panels and animation |
| `StarterPlayerScripts.Plates` | Puts a metal plate behind each menu panel |
| `StarterPlayerScripts.ArcadeStage` | The 3D hall behind the menu, its lights and its camera views |
| `StarterPlayerScripts.MapLook` | Puts a map's sky and lighting on this player's screen. `ArcadeStage` removes it for the menu. |
| `StarterPlayerScripts.Device` | Keyboard, touch or gamepad, and screen size |
| `StarterPlayerScripts.Sfx` | All sounds and music |
| `StarterPlayerScripts.AdminPanel` | Admin buttons, drawn only if the server allows it |
| `MatchTest`, `MatchTestClient`, `ServerStorage.UnitTest` | Tests. They do nothing in a normal game. |

## How the parts talk

- **Input:** input actions under each Player, read by the simulation on both sides.
- **Fighter state:** attributes on `HumanoidRootPart` (weapon, ammo, shots) and on `Humanoid` (gadgets).
- **Feedback:** hit and hurt counts are attributes on the Player, because those are never predicted.
- **Round state:** attributes on `ReplicatedStorage.Match`.
- **Player choices:** the `Match.Menu` RemoteEvent. The server checks them and stores them as Player attributes.
- **Kills:** `MatchService` asks `Damage` who earned each death, then sends `Match.Feed` to every client.
- **Admin settings:** attributes on `ServerStorage`, which last until the server closes.

## How a gun is put together

`GunKit` has one folder per gun, named by `Model` in `WeaponConfig`. Each holds two meshes:

- `Body` has the shared texture sheet, through a SurfaceAppearance.
- `Neon` glows in the colour of the folder's `Glow` attribute. The left gun of a pair uses `GlowLeft`.

`Offset` on each mesh places it relative to the grip, and `Muzzle` on the folder says where flashes and tracers start.

To add a gun, model it, add its folder and add a line at the end of `WeaponConfig`. The unit tests expect four guns in every category, so update that number too.

## How a map is put together

`ServerStorage.Maps` has one model per map, with three folders:

- `Looks` holds the meshes. They cannot be touched or hit.
- `Solids` holds invisible blocks and wedges. Players, bots, bullets and the camera use these.
- `Spawns` holds the spawn points. `Side` is Red or Blue, and `Kind` is `home` for a base or `side` for the rest.

To add a map, add its model there and an entry with the same name in `MapConfig`. `SizeX` and `SizeZ` on the model tell bots how far they can wander.

In Gun Game the server puts each fighter's gun in the `OnlyGun` attribute, which overrides the loadout. `Rung` is how far up the ladder they are.

## How the menu metal lines up

`Plates` reads each panel's position on screen and places a real part in front of the camera to match. The 3D picture fills the whole display, but `Camera.ViewportSize` only gives the safe area. So positions are measured from a ScreenGui with `ScreenInsets.None`. Using the safe area puts the plates out of line on phones where it is shorter than the display, such as the Galaxy A06.

## Testing the intro

In Studio only, setting the attribute `IntroTime` on the player holds the intro at that second. 30 ends it, and removing the attribute lets it run. Published games ignore it.

## Settings the game depends on

- `Workspace.AuthorityMode = Server`
- `Players.CharacterAutoLoads = false`
- Avatar type **R6**. This looks like an experience setting rather than something in the place file. With R15 characters, weapons and poses will not work.
