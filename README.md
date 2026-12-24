# Deadlands

A fast, third-person arena shooter for Roblox with a neon arcade look. Pick two of 24 guns and a gadget, press DEPLOY, and fight short rounds of Free-For-All or Team Deathmatch. Playing alone? Bots fill the match.

![The lobby, with the player's own avatar in a neon arcade](art/game/menu.jpg)

**Status:** early development. Rounds are tested in Studio with one and two players. One rare bug is open: on a badly stalled server, a death can be undone (see [Verification](docs/Verification.md)). It has not been tested on a published server or on real phones and controllers. See [production readiness](docs/PRODUCTION_READINESS.md). In Studio the place is still called "Arcade Shooter".

## How a round plays

1. **Arrive.** A short intro plays, then the lobby opens with your own avatar on the platform. Any key, click or tap skips the intro.
2. **Set up.** Choose a primary, a secondary and a gadget on the loadout screen.
3. **Deploy.** A short countdown starts when someone is ready. You can also join a round that is already running.
4. **Fight.** The game picks a mode. First to 25 kills wins Free-For-All, and first team to 40 wins Team Deathmatch. Rounds last up to 4 minutes.
5. **Results.** See who won, earn XP toward your next level, then return to the menu.

| Intro | Inside the hall |
|---|---|
| ![The DEADLANDS logo in the intro](art/game/intro-logo.jpg) | ![The avatar with arms out in the arcade hall](art/game/intro-hall.jpg) |

| Loadout | A round |
|---|---|
| ![The loadout screen showing the Thornvolt rifle](art/game/loadout.jpg) | ![A Team Deathmatch round in the arena](art/game/round.jpg) |

| Phone | Settings |
|---|---|
| ![A Team Deathmatch round with touch buttons](art/game/phone.jpg) | ![The settings screen](art/game/settings.jpg) |

The phone picture is from before the new guns.

## The guns

All 24 were modelled in Blender for this game and share one PBR texture sheet. Stats are in the [game design](docs/Game-Design.md#3-weapons).

| Category | Guns |
|---|---|
| Rifles | Ashwrit, Duskrattle, Thornvolt, Marrowhymn |
| SMGs | Buzzgrave, Hexwasp, Cindertick, Mudvesper |
| Shotguns | Gutterbloom, Tombspray, Rustchoir, Slagknuckle |
| Snipers | Mournline, Needlemoon, Coldparish, Farlantern |
| Pistols | Lastcoin, Bonedial, Pixelfang, Hushpenny |
| Duals | Salt & Cinder, Moth & Ember, Twin Tokens, Crook & Candle |

| Rifles | Snipers |
|---|---|
| ![The four rifles](art/blender/guns_rifles.jpg) | ![The four snipers](art/blender/guns_snipers.jpg) |

## Controls

| Action | Keyboard and mouse | Gamepad | Touch |
|---|---|---|---|
| Fire | Left mouse | R2 | FIRE |
| Aim | Right mouse | L2 | AIM |
| Reload | R | X | RELOAD |
| Swap weapon | 1, 2 | Y | SWAP |
| Gadget | E | L1 | GEAR |
| Sprint | Left Shift | L3 | SPRINT |
| Crouch, or slide while sprinting | C | B | CROUCH |
| Put weapon away | H | D-pad down | Not yet |
| Switch shoulder | Q | R3 | Not yet |
| Scoreboard | Hold Tab | Hold D-pad up | Tap the score banner |
| Free the mouse | L | | |

AIM, SPRINT and CROUCH stay on until you tap them again. Gamepad controls are in the code but have not been tested with a real controller.

## What is in this repo

| Path | What |
|---|---|
| [`docs/Game-Design.md`](docs/Game-Design.md) | Rounds, modes, weapons, gadgets, movement, bots and the arena |
| [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) | What each script does and how they talk to each other |
| [`docs/Roadmap.md`](docs/Roadmap.md) | What to fix and build next, in order |
| [`docs/MASTER_AUDIT.md`](docs/MASTER_AUDIT.md) | Where every system and finding stands now |
| [`docs/SECURITY_AUDIT.md`](docs/SECURITY_AUDIT.md) | What clients can send, and what the server checks |
| [`docs/PERFORMANCE_AUDIT.md`](docs/PERFORMANCE_AUDIT.md) | Measured frame times and costs |
| [`docs/MULTIPLAYER_TEST_PLAN.md`](docs/MULTIPLAYER_TEST_PLAN.md) | How to run the match tests, and what is left to test |
| [`docs/FIX_LOG.md`](docs/FIX_LOG.md) | Every fix and why |
| [`docs/PRODUCTION_READINESS.md`](docs/PRODUCTION_READINESS.md) | What to do before letting people in |
| [`docs/AUDIT.md`](docs/AUDIT.md) | The first audit, before the fixes |
| [`docs/Verification.md`](docs/Verification.md) | What has been tested, and what has not |
| [`docs/Dev-Workflow.md`](docs/Dev-Workflow.md) | How to make, test and record a change |
| [`docs/RESTORE.md`](docs/RESTORE.md) | What the backup covers and how to restore it |
| [`src/`](src/) | All 88 scripts, in folders that match the game tree |
| [`tree/`](tree/) | Objects and properties for each Roblox service |
| [`art/game/`](art/game/) | In-game screenshots |
| [`art/blender/`](art/blender/) | The scripts and models for the guns and the 3D menu |
| [`tools/verify.py`](tools/verify.py) | Checks every script against the hash taken in Studio |
| [`CHANGELOG.md`](CHANGELOG.md) | What changed, newest first |

The game is edited in Roblox Studio, so changing a file in `src/` does not change the game. See the [workflow](docs/Dev-Workflow.md).

## Tuning the game

| To change | Edit in Studio |
|---|---|
| Weapon names, damage, ammo, range | `ReplicatedStorage.WeaponConfig` |
| Weapon categories | `ReplicatedStorage.WeaponCategories` |
| Gadgets | `ReplicatedStorage.EquipmentConfig` |
| Bot skill and difficulty | `ServerScriptService.BotSettings` |
| XP and levels | `ReplicatedStorage.Progress` |
| Sounds and music | `StarterPlayerScripts.Sfx` |
| Title | `ROWS` in `StarterPlayerScripts.Logo`. Every letter needs a model in `ReplicatedStorage.MenuKit`. |
| Intro timing and camera shots | The top of `StarterPlayerScripts.Intro` |
| Menu and HUD colours | The top of `StarterPlayerScripts.Neon` |
| Round length and kill goals | The top of `ServerScriptService.MatchService` |
| Movement speeds | The top of `ReplicatedStorage.Simulation.Movement` |
| Admin commands | `ServerScriptService.AdminConfig` |
