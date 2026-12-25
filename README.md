# Deadlands

A boots-on-the-ground squad shooter for Roblox that mixes first and third person. You move with weight, a few hits decide a fight, and the plan is to win by staying with your squad.

**Status: early.** What exists today is the feel test: a plain grey range with all the movement, both cameras, a rifle and a pistol. There are no matches, squads or maps yet. "Deadlands" is a working title.

![A soldier on the grey practice range, seen over the shoulder](art/third-person.jpg)

## What works now

- **Movement:** walk, sprint with stamina, crouch, lie down, slide, jump, lean, and climb over low walls
- **Tactical sprint and dolphin dive:** a faster run with the rifle held up, and a leap from a sprint straight to the ground
- **Shooting on the move:** fire and aim during a slide
- **Momentum:** jumps keep their speed, landings cost some, and running at a wall carries you over it faster
- **Two cameras:** over the shoulder while moving, down the sights when aiming, or first person all the time
- **Fair corners:** in third person, an enemy your soldier could not see is hidden on your screen
- **Feet that meet the ground:** legs adjust to stairs and slopes, stay planted while turning, and give on landing
- **Real bullets:** they take time to travel, drop, and pass through thin wood and metal, so you lead a moving target
- **Two guns:** an assault rifle and a pistol. The one you are not using rides on your back or hip, and you see the hands swap them.
- **Attachments:** sights, muzzles and grips, each with a good side and a bad side, fitted from a menu
- **Reloads:** each magazine is tracked, and you can reload or swap while sprinting
- **Bodies that react:** a dying soldier falls from the first hit. They stagger, hold the wound and reach for the ground, and a hit to the head drops them at once.
- **Quick to join:** a short loading screen gets every animation ready first
- **Server-run:** the server decides movement, shots and damage, and each player's machine predicts them so controls feel instant

| First person | The attachments menu |
|---|---|
| ![The rifle with iron sights in first person](art/first-person.jpg) | ![A menu with the rifle, its attachments and bars for how it handles](art/attachments.jpg) |

| Swapping to the pistol | Through the 3x scope |
|---|---|
| ![A soldier seen from behind, putting the rifle on their back and drawing the pistol](art/swap.jpg) | ![The view down the scope](art/scope.jpg) |

| Tactical sprint | A dolphin dive, start to finish |
|---|---|
| ![The rifle held up in one arm while the other swings](art/tactical-sprint.jpg) | ![One soldier shown at seven moments of a dive](art/dive.jpg) |

| Two falls: hit in the chest (back) and the belly (front) | The view when you die |
|---|---|
| ![Two soldiers, each shown at six moments of falling](art/bodies.jpg) | ![A body folding to the ground with red screen edges](art/death.jpg) |

## Controls

Keyboard and mouse only for now.

| Key | Action |
|---|---|
| W A S D | Move |
| Shift | Sprint |
| Shift twice, then hold | Tactical sprint |
| C | Crouch, or slide while sprinting |
| Z | Lie down, or dive while sprinting |
| Space | Jump, climb a low wall, or stand up |
| Q / E | Lean |
| Right mouse | Aim |
| Left mouse | Fire |
| R | Reload |
| 1 / 2 | Rifle / pistol |
| B | Attachments menu |
| X | Automatic or single shots (rifle) |
| V | First or third person |
| F1 | Show the keys |

## What comes next

1. **Feel test:** built, being tuned
2. **Full kit:** four more guns, four roles, revives
3. **Grey match:** attack and defend, 8 against 8 in squads of four, in plain blocks
4. **Art:** the ruined port town, soldiers, guns, lighting and sound
5. **Finish:** menus, settings, gamepad, speed checks and a bigger playtest

The full plan is in the [design](docs/DESIGN.md).

## In this repo

| Path | What it is |
|---|---|
| `src/` | Every script, in folders that match the game |
| `tree/` | The parts, joints and settings the scripts need, as JSON |
| `manifest.json` | Each script's place in the game and its hash |
| `docs/` | [Design](docs/DESIGN.md), [how the code works](docs/ARCHITECTURE.md), [testing](docs/TESTING.md), [restoring](docs/RESTORE.md) |
| `tools/verify.py` | Checks the scripts against the manifest |

Roblox Studio is the working copy. This repo is a copy of its scripts, not a place file.

## The old game

Deadlands used to be a neon arcade shooter. It was retired on 2026-12-24 and none of it is used here. Its last version is still in the history, at [`dbcc338`](https://github.com/prodretr0/Deadlands/tree/dbcc338).

## Licence

No licence has been chosen, so all rights are reserved for now.
