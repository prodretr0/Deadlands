# Game design

This page describes the game as it is built today, built on place version 26. Numbers come from the scripts named in each section, so change them there first. Ideas and fixes that are not built yet are in the [roadmap](Roadmap.md).

## 1. The game in one paragraph

An arcade-style, third-person arena shooter with a 3D neon arcade lobby and blocky weapons. Players pick two guns and a gadget, press DEPLOY, and fight short rounds of Free-For-All or Team Deathmatch. Bots fill empty places.

## 2. A round

| Step | What happens |
|---|---|
| 1. Lobby | Players join without a character. A 20-second intro plays, which they can skip. Then they see their avatar, set up a loadout and press DEPLOY. |
| 2. Countdown | 10 seconds, cut to 3 when everyone is ready. |
| 3. Mode | Free-For-All or Team Deathmatch, picked at random. |
| 4. Fight | Up to 4 minutes, or until the kill goal is reached. Fighters return about 2 seconds after being killed, far from enemies, with 2 seconds of protection that ends when they attack. Ready players can join until 15 seconds are left. |
| 5. Results | Shown for 8 seconds, then back to the lobby. |

| Mode | Teams | Goal |
|---|---|---|
| Free-For-All | None | 25 kills |
| Team Deathmatch | Red and Blue, no friendly fire | 40 team kills |

A kill counts for whoever hit the victim last in the past 10 seconds, even if the victim resets or leaves. Helping with 25 damage or more is an assist.

Source: `ServerScriptService.MatchService`.

## 3. Weapons

Each player carries a primary and a secondary, chosen from the same six guns. All six keep firing while the trigger is held.

| Weapon | Damage | Headshot | Magazine | Seconds between shots | Reload | Range (studs) |
|---|---|---|---|---|---|---|
| Cannon | 14 | x1.5 | 30 | 0.12 | 1.4 s | 500 |
| Pistol | 24 | x1.75 | 12 | 0.18 | 1.0 s | 400 |
| Shotgun | 11 x 8 pellets | x1.25 | 6 | 0.85 | 1.9 s | 120 |
| Sniper | 75 | x2 | 5 | 1.2 | 2.4 s | 900 |
| SMG | 9 | x1.4 | 36 | 0.07 | 1.6 s | 220 |
| Dual Pistols | 18 | x1.5 | 24 | 0.1 | 1.8 s | 300 |

Source: `ReplicatedStorage.WeaponConfig`.

## 4. Gadgets

Each player brings one.

| Gadget | Effect | Cooldown |
|---|---|---|
| Damage Boost | 40% more gun damage for 6 seconds | 18 s |
| Grenade | Bounces, then explodes after 1.7 seconds: up to 90 damage within 14 studs. It can hurt the thrower. | 10 s |
| Shield | Absorbs up to 60 damage for 6 seconds | 16 s |
| Light Dash | A quick burst in the direction of movement | 5 s |
| Cloak | Nearly invisible for 6 seconds. Shooting ends it. | 20 s |

Source: `ReplicatedStorage.EquipmentConfig`.

## 5. Movement

| Move | Speed (studs per second) |
|---|---|
| Run | 17 |
| Sprint | 27 |
| Crouch | 9 |
| Aim | 11 |
| Slide | Starts at 46 and slows to 18 over 0.65 seconds |

A slide starts by pressing crouch while sprinting on the ground.

Source: `ReplicatedStorage.Simulation.Movement`.

## 6. Bots

Bots fill the match to six fighters and keep teams even. They leave as players join. They have a vision cone, hear gunfire, remember where they last saw someone, and need a moment to line up a shot. Their damage is 60% of a player's. Difficulty can be Easy, Normal or Hard, and Normal is the default.

Source: `ServerScriptService.Bots` and `BotSettings`.

## 7. The arena

One map, `Workspace.TestArena`: a walled square of 160 x 160 studs. It has a raised platform with two ramps in the middle, low and tall cover, crates, and 10 spawn points.

## 8. Progress

| Earned for | XP |
|---|---|
| Player kill | 100 (only the first 10 of the same player each round) |
| Bot kill | 40 |
| Assist | 40 |
| Finishing a round | 50 |
| Winning | 150 more |

Level 2 needs 250 XP, level 3 needs 750 and level 4 needs 1,500. Levels do not unlock anything yet. Settings, loadout and stats are saved.

Source: `ReplicatedStorage.Progress`.

## 9. Music

| Where | Track | Asset ID |
|---|---|---|
| Intro | Heavy Drone 44 | 1843732582 |
| Lobby | Infinite Void | 1842960025 |

Both come from the Roblox audio library. They follow the Sound Volume setting and stop during a round.

Source: `StarterPlayerScripts.Sfx`.

## 10. Not in the game yet

There are no unlocks, currency, shop, spectating or second map.
