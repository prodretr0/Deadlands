# Game design

This page describes the game as it is built today, built on place version 26. Numbers come from the scripts named in each section, so change them there first. Ideas and fixes that are not built yet are in the [roadmap](Roadmap.md).

## 1. The game in one paragraph

A fast, third-person arena shooter set in a neon arcade. Players pick two of 24 original guns and a gadget in a 3D lobby, press DEPLOY, and fight short rounds of Free-For-All, Team Deathmatch or Gun Game on two maps. Every fighter is a real player. Kills, assists and finished rounds earn XP toward the next level.

## 2. A round

| Step | What happens |
|---|---|
| 1. Lobby | Players join without a character. A 20-second intro plays, which they can skip. Then they see their avatar, set up a loadout and press DEPLOY. |
| 2. Countdown | Starts when two players are ready. 10 seconds, cut to 3 when everyone is ready. |
| 3. Map and mode | Picked when the lobby opens and shown on the NEXT ROUND card. With fewer than 8 people in the server it is always Coinfall. With 8 or more, the maps take turns. The same mode rarely comes twice in a row. |
| 4. Fight | Up to 4 minutes (5 in Gun Game, 6 on Hollow Row), or until the goal is reached. Fighters return about 2 seconds after being killed, with 2 seconds of protection that ends when they attack. Ready players can join until 15 seconds are left. If only one player is left for 8 seconds, the round ends. |
| 5. Results | Shown for 8 seconds, then back to the lobby. |

| Mode | Teams | Goal |
|---|---|---|
| Free-For-All | None | 25 kills |
| Team Deathmatch | Red and Blue, no friendly fire | 50 team kills on Coinfall, 75 on Hollow Row |
| Gun Game | None | A kill with the twelfth gun |

Teams stay within one player of each other. When people leave, the newest player on the bigger team changes sides as they come back, or right away if the other team is empty. That does not count as a death.

### Gun Game

Everyone starts with Lastcoin, a pistol. A kill with the gun you are holding gives you the next one, fully loaded. Dying does not cost you a gun. Grenade kills do not count, and neither does a late hit from the gun before. Your own loadout is back after the round.

The order is Lastcoin, Pixelfang, Bonedial, Moth & Ember, Twin Tokens, Buzzgrave, Cindertick, Gutterbloom, Rustchoir, Ashwrit, Thornvolt and Coldparish. If time runs out, the most advanced fighter wins.

Source: `ReplicatedStorage.GunLadder`.

### Where fighters spawn

At the start of a round each team lines up at its own base, looking into the map. After that, every free spawn point gets a score and the best one wins:

- It is on your side, and behind living teammates when there are any
- No enemy is close or can see it
- Nobody is standing there or used it a moment ago

A team only spawns on the other side when its own is overrun. Without teams, only the distance to enemies and their view count.

Source: `ServerScriptService.MatchRules`.

Fighters have 100 health. They heal 1 a second.

A kill counts for whoever hit the victim last in the past 10 seconds, even if the victim resets or leaves. Helping with 25 damage or more is an assist.

Source: `ServerScriptService.MatchService`.

## 3. Weapons

Each player carries a primary and a secondary, chosen from the same 24 guns. There are six categories with four guns each. All of them keep firing while the trigger is held. No gun kills a fighter with full health in one body shot.

### Rifles

| Weapon | Damage | Headshot | Magazine | Seconds between shots | Reload | Range (studs) | Feel |
|---|---|---|---|---|---|---|---|
| Ashwrit | 14 | x1.5 | 30 | 0.12 | 1.4 s | 500 | The all-rounder |
| Duskrattle | 11 | x1.4 | 34 | 0.09 | 1.5 s | 400 | Fast and light, less accurate |
| Thornvolt | 22 | x1.6 | 20 | 0.2 | 1.6 s | 600 | Slow, hard hits at long range |
| Marrowhymn | 12 | x1.4 | 55 | 0.11 | 2.6 s | 420 | Huge magazine, slow reload |

### SMGs

| Weapon | Damage | Headshot | Magazine | Seconds between shots | Reload | Range (studs) | Feel |
|---|---|---|---|---|---|---|---|
| Buzzgrave | 9 | x1.4 | 36 | 0.07 | 1.6 s | 220 | Close-range hose |
| Hexwasp | 7 | x1.3 | 45 | 0.05 | 1.9 s | 150 | Fastest gun in the game, short reach |
| Cindertick | 14 | x1.5 | 25 | 0.11 | 1.4 s | 280 | Accurate, small magazine |
| Mudvesper | 10 | x1.35 | 60 | 0.085 | 2.4 s | 200 | Biggest magazine |

### Shotguns

| Weapon | Damage | Headshot | Magazine | Seconds between shots | Reload | Range (studs) | Feel |
|---|---|---|---|---|---|---|---|
| Gutterbloom | 11 x 8 pellets | x1.25 | 6 | 0.85 | 1.9 s | 120 | Classic pump |
| Tombspray | 7 x 7 pellets | x1.2 | 12 | 0.42 | 2.4 s | 95 | Drum-fed and quick, weak per shot |
| Rustchoir | 14 x 6 pellets | x1.3 | 5 | 1 | 2.1 s | 190 | Tight spread, longest reach |
| Slagknuckle | 9 x 10 pellets | x1.2 | 2 | 0.6 | 1.7 s | 70 | Two shells, point-blank only |

### Snipers

| Weapon | Damage | Headshot | Magazine | Seconds between shots | Reload | Range (studs) | Feel |
|---|---|---|---|---|---|---|---|
| Mournline | 75 | x2 | 5 | 1.2 | 2.4 s | 900 | Bolt-action |
| Needlemoon | 45 | x1.8 | 8 | 0.55 | 2.1 s | 750 | Quicker, lighter hits |
| Coldparish | 95 | x2 | 3 | 1.7 | 3.0 s | 1000 | Hardest hit, slowest gun |
| Farlantern | 34 | x1.7 | 12 | 0.36 | 1.9 s | 620 | Rapid shots, lower zoom |

### Pistols

| Weapon | Damage | Headshot | Magazine | Seconds between shots | Reload | Range (studs) | Feel |
|---|---|---|---|---|---|---|---|
| Lastcoin | 24 | x1.75 | 12 | 0.18 | 1.0 s | 400 | Quick, reliable sidearm |
| Bonedial | 45 | x1.8 | 6 | 0.42 | 1.6 s | 450 | Heavy revolver |
| Pixelfang | 13 | x1.5 | 20 | 0.1 | 1.1 s | 260 | Machine pistol |
| Hushpenny | 30 | x2 | 9 | 0.26 | 0.9 s | 480 | Quiet and precise, big headshots |

### Duals

| Weapon | Damage | Headshot | Magazine | Seconds between shots | Reload | Range (studs) | Feel |
|---|---|---|---|---|---|---|---|
| Salt & Cinder | 18 | x1.5 | 24 | 0.1 | 1.8 s | 300 | Balanced pair |
| Moth & Ember | 11 | x1.35 | 40 | 0.07 | 2.2 s | 200 | Two machine pistols |
| Twin Tokens | 36 | x1.5 | 12 | 0.28 | 2.0 s | 350 | Two hand cannons |
| Crook & Candle | 8 x 5 pellets | x1.2 | 8 | 0.34 | 2.3 s | 100 | Two sawn-off scatterguns |

The original six are Ashwrit (was Cannon), Lastcoin (Pistol), Gutterbloom (Shotgun), Mournline (Sniper), Buzzgrave (SMG) and Salt & Cinder (Dual Pistols). Their numbers did not change.

All names are made up. A web search found no weapon or game using them, but that is not a legal trademark check.

A gun's place in the list is saved in player data. Add new guns at the end, and never reorder or remove one.

Source: `ReplicatedStorage.WeaponConfig` for the numbers, `WeaponCategories` for the categories and `GunKit` for the models.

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

## 6. Test bots

Bots are for testing in Studio only. They are off until you press **Bots on / off** in the admin panel (P), or set the attribute `Bots` on `ServerStorage` to true. A published game never uses them, whatever that attribute says.

When on, one player can start a round. Bots fill Coinfall to 8 fighters and Hollow Row to 16, and keep teams even. On bigger maps they go looking for a fight more often. They leave as players join. They have a vision cone, hear gunfire, remember where they last saw someone, and need a moment to line up a shot. Their damage is 60% of a player's. Difficulty can be Easy, Normal or Hard, and Normal is the default.

Source: `ServerScriptService.Bots` and `BotSettings`.

## 7. Maps

| Map | Size (studs) | Fighters | Modes | Look |
|---|---|---|---|---|
| Coinfall | 220 x 160 | 2 to 12 | All three | A scrap canyon at sunset, with containers, pipes and arcade machines |
| Hollow Row | 340 x 260 | Up to 16, picked from 8 people | Team Deathmatch | A town on a clear morning, with houses and shops to walk into |

Both were modelled in Blender in a low-poly style with PBR textures. Each half is the other half turned by 180 degrees, so no side has an advantage.

| Coinfall | Hollow Row |
|---|---|
| ![Coinfall from above](../art/blender/map_coinfall_top.jpg) | ![Hollow Row from above](../art/blender/map_hollowrow_top.jpg) |

Each map has its own painted sky, sun, haze and colours. They apply on each player's screen during a round, and the menu keeps its own night. The sun stands over the side of the map, so neither team fights into the glare. Lamps, machines and rooms have small lights without shadows.

Source: `ReplicatedStorage.MapConfig` for numbers and lighting, `ServerStorage.Maps` for the models.

## 8. Progress

| Earned for | XP |
|---|---|
| Player kill | 100 (only the first 10 of the same player each round) |
| Test bot kill, in Studio only | 40 |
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

There are no unlocks, currency, shop, spectating or map voting.
