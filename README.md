# Deadlands

A fast, third-person arena shooter for Roblox with a neon arcade look. Pick two guns and a gadget, press DEPLOY, and fight short rounds of Free-For-All or Team Deathmatch. Playing alone? Bots fill the match.

![A Free-For-All round in the arena](art/game/match-ffa.jpg)

**Status:** early development. The game is playable solo with bots, and has not been tested with real multiplayer. In Studio the place is called "Arcade Shooter", and the menu says "BLOCK BLASTERS".

## How a round plays

1. **Set up.** Choose a primary, a secondary and a gadget on the loadout screen.
2. **Deploy.** A short countdown starts when someone is ready.
3. **Fight.** The game picks a mode. First to 25 kills wins Free-For-All, and first team to 40 wins Team Deathmatch. Rounds last up to 4 minutes.
4. **Results.** See who won, then return to the menu for the next round.

| Loadout | Menu |
|---|---|
| ![The loadout screen showing the Cannon](art/game/loadout.jpg) | ![The main menu](art/game/menu.jpg) |

## Controls

| Action | Keyboard and mouse | Gamepad | Touch |
|---|---|---|---|
| Fire | Left mouse | R2 | FIRE |
| Aim | Right mouse | L2 | Not yet |
| Reload | R | X | RELOAD |
| Swap weapon | 1, 2 | Y | SWAP |
| Gadget | E | L1 | GEAR |
| Sprint | Left Shift | L3 | Not yet |
| Crouch, or slide while sprinting | C | B | Not yet |
| Put weapon away | H | D-pad down | Not yet |
| Switch shoulder | Q | R3 | Not yet |
| Free the mouse | L | | |

Gamepad controls are in the code but have not been tested.

## What is in this repo

| Path | What |
|---|---|
| [`docs/Game-Design.md`](docs/Game-Design.md) | Rounds, modes, weapons, gadgets, movement, bots and the arena |
| [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) | What each script does and how they talk to each other |
| [`docs/Roadmap.md`](docs/Roadmap.md) | What to fix and build next, in order |
| [`docs/AUDIT.md`](docs/AUDIT.md) | The full audit, with evidence and suggested fixes |
| [`docs/Verification.md`](docs/Verification.md) | What has been tested, and what has not |
| [`docs/Dev-Workflow.md`](docs/Dev-Workflow.md) | How to make, test and record a change |
| [`docs/RESTORE.md`](docs/RESTORE.md) | What the backup covers and how to restore it |
| [`src/`](src/) | All 59 scripts, in folders that match the game tree |
| [`tree/`](tree/) | Objects and properties for each Roblox service |
| [`art/game/`](art/game/) | In-game screenshots |
| [`tools/verify.py`](tools/verify.py) | Checks every script against the hash taken in Studio |
| [`CHANGELOG.md`](CHANGELOG.md) | What changed, newest first |

The game is edited in Roblox Studio, so changing a file in `src/` does not change the game. See the [workflow](docs/Dev-Workflow.md).

## Tuning the game

| To change | Edit in Studio |
|---|---|
| Weapon damage, ammo, range | `ReplicatedStorage.WeaponConfig` |
| Gadgets | `ReplicatedStorage.EquipmentConfig` |
| Bot skill | `ServerScriptService.BotSettings` |
| Round length and kill goals | The top of `ServerScriptService.MatchService` |
| Movement speeds | The top of `ReplicatedStorage.Simulation.Movement` |
| Admin commands | `ServerScriptService.AdminConfig` |
