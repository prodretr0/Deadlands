# Deadlands

Deadlands is a fast, third-person arena shooter for Roblox, set in a neon arcade. Pick two of 24 original guns and a gadget, press DEPLOY, and fight short rounds of Free-For-All, Team Deathmatch or Gun Game on two low-poly maps. Sprint, slide and dash between cover, earn XP and level up. Playing alone? Bots fill the match.

- **24 guns in six categories**, from the quiet Hushpenny pistol to the slow, heavy Coldparish sniper
- **Five gadgets:** Damage Boost, Grenade, Shield, Light Dash and Cloak
- **Two maps:** Coinfall, a scrap canyon at sunset, and Hollow Row, a whole town for 8 against 8
- **Three modes**, with bots that keep every match full and the teams even
- **A 3D arcade lobby** where your own avatar holds the gun you picked
- **Keyboard, touch and gamepad** controls

![The lobby, with the player's own avatar in a neon arcade](art/game/menu.jpg)

**Status:** early development. Rounds are tested in Studio with one and two players. It has not been tested on a published server or on real phones and controllers. See [production readiness](docs/PRODUCTION_READINESS.md). In Studio the place is still called "Arcade Shooter".

## How a round plays

1. **Arrive.** A short intro plays, then the lobby opens with your own avatar on the platform. Any key, click or tap skips the intro.
2. **Set up.** Open LOADOUT, pick a category, then choose a primary, a secondary and a gadget.
3. **Deploy.** A short countdown starts when someone is ready. You can also join a round that is already running.
4. **Fight.** The game picks a map and a mode. The menu shows the next map and mode. First to 25 kills wins Free-For-All. Team Deathmatch goes to 50 on Coinfall and 75 on Hollow Row. In Gun Game, each kill gives you the next of 12 guns. Rounds last 4 to 6 minutes.
5. **Results.** See who won, earn XP toward your next level, then return to the menu.

| Intro | Inside the hall |
|---|---|
| ![The DEADLANDS logo in the intro](art/game/intro-logo.jpg) | ![The avatar with arms out in the arcade hall](art/game/intro-hall.jpg) |

| Loadout | Team Deathmatch on Hollow Row |
|---|---|
| ![The loadout screen showing the Thornvolt rifle](art/game/loadout.jpg) | ![A team at its base on Hollow Row](art/game/round.jpg) |

| Gun Game on Coinfall | Phone |
|---|---|
| ![The first gun of a Gun Game round](art/game/gun-game.jpg) | ![A Team Deathmatch round with touch buttons](art/game/phone.jpg) |

| Settings |
|---|
| ![The settings screen](art/game/settings.jpg) |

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
| [`docs/Game-Design.md`](docs/Game-Design.md) | Rounds, modes, weapons, gadgets, movement, bots and maps |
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
| [`src/`](src/) | All 92 scripts, in folders that match the game tree |
| [`tree/`](tree/) | Objects and properties for each Roblox service |
| [`art/game/`](art/game/) | In-game screenshots |
| [`art/blender/`](art/blender/) | The scripts and models for the guns, the maps, the skies and the 3D menu |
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
| Map sizes, modes per map, lighting and skies | `ReplicatedStorage.MapConfig` |
| Gun Game order | `ReplicatedStorage.GunLadder` |
| Movement speeds | The top of `ReplicatedStorage.Simulation.Movement` |
| Admin commands | `ServerScriptService.AdminConfig` |
