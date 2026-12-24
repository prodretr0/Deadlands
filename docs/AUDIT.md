# Audit: Deadlands (Studio place "Arcade Shooter")

> This is the first audit, from before the fixes. For where each finding stands now, see the [master audit](MASTER_AUDIT.md).

Date: 2026-12-23. Place 78504500204643, universe 10792953636, place version 26.

All 27 active scripts were read in full. The 32 archived scripts were scanned for secrets and suspicious code, but not reviewed for bugs. One solo playtest was run on desktop and on a simulated iPhone 17 Pro. No game code was changed.

How to read "Status":

- **Measured**: seen happening in the playtest.
- **From code**: the source shows it, but it was not reproduced.
- **Suspected**: plausible, and needs a test.

## Summary

The base is sound. Movement, shooting and gadgets run under Server Authority, the server checks what clients send, and admin commands are checked on the server. No script errors appeared in the playtest. No backdoor, obfuscated code or secret was found.

There are no critical findings. The biggest problems are unfair hits on crouching players, rounds that start with nobody to fight, missing phone controls, and loadouts that can be changed mid-round.

## High

### H1. Crouching and sliding do not lower the hitbox
- **Where:** `StarterPlayerScripts.CharacterAnimator`, lines 36-108. The pose is applied on clients only.
- **Status:** Measured for crouching. The head was 0.79 studs above the root on the client and 1.48 on the server, a gap of 0.69. From code, a slide drops the body further (1.2 studs).
- **Impact:** A player who looks hidden behind low cover can still be shot in the head. Shots aimed at a crouching player's visible head can miss it. Bots also see the standing head.
- **Fix:** Apply the crouch and slide pose on the server too, or use server-side hitbox parts that follow the `Crouching` and `Sliding` attributes.

### H2. One ready player can start a round with no opponents
- **Where:** `ServerScriptService.MatchService`, lines 155-164 and 189.
- **Status:** From code. Needs a two-player test.
- **Impact:** A round starts when at least one player is ready, but bots are added only when exactly one player is in the server. With two players and one ready, that player is alone for up to 4 minutes and the other is locked out.
- **Fix:** Fill with bots based on the number of ready players, for example `MATCH_SIZE - #ready`.

### H3. Phone players are missing controls, and buttons overlap
- **Where:** `StarterPlayerScripts.RifleClient`, lines 60-63; banner in `MainMenu`, lines 379-384.
- **Status:** Measured on a simulated iPhone 17 Pro in landscape.
- **Impact:** There are no touch buttons for aim, sprint, crouch/slide or holster. The score banner covers part of SWAP, and GEAR covers the ammo count. The gadget label still says `[E]`.
- **Fix:** Add the missing buttons, lay them out around the jump button, and change key hints using `PreferredInput`.

### H4. A modified client can change weapon and gadget mid-round
- **Where:** `ServerScriptService.MatchService`, lines 93-106. There is no `InMatch` check.
- **Status:** Measured. Sending the `Menu` remote during a round changed the primary to Sniper and the gadget to Light Dash, and the server equipped the sniper.
- **Impact:** A cheater can carry all six guns, each with its own full magazine, and pick any gadget when needed.
- **Fix:** Ignore `Loadout` and `Equipment` requests while `InMatch` is true.

## Medium

### M1. Swapping weapons skips the fire delay
- **Where:** `ReplicatedStorage.Simulation.Combat`, line 108.
- **Status:** Measured. After a sniper shot the next shot was due at 64.250. Swapping away and back moved that to 64.000, and the gun fired at 64.167.
- **Impact:** Fast swapping beats the sniper's 1.2 s delay and, from code, the shotgun's 0.85 s delay.
- **Fix:** Use `math.max(nextShotAt, now + 0.3)`, or keep a delay for each weapon.

### M2. Resetting denies the kill
- **Where:** `Combat`, lines 215-217; `MatchService`, lines 129-138.
- **Status:** Measured. With a bot recorded as last attacker, a non-damage death gave no kill and no death.
- **Impact:** A losing player can reset to protect the score.
- **Fix:** Count every death in `Humanoid.Died`, and credit `LastAttacker` if the last hit was recent.

### M3. One error can stop all rounds on a server
- **Where:** `MatchService`, lines 148-241; `Bots`, line 35.
- **Status:** Suspected. The failure was not forced.
- **Impact:** The round loop has no error handling. If creating the bot model fails, for example during a Roblox outage, the loop ends and no more rounds start on that server.
- **Fix:** Wrap bot creation in `pcall` with a retry, and keep the loop running if a round fails.

### M4. Players who join mid-round must wait
- **Where:** `MatchService`, lines 178-187.
- **Status:** From code.
- **Impact:** A new player can wait about 4 minutes before playing, and may leave.
- **Fix:** Let ready players join a running round, or let them spectate or practise.

### M5. Memory leak in RifleClient
- **Where:** `RifleClient`, lines 102 and 126 (`armKicks`, `seenShots`).
- **Status:** Measured. After about one round, 11 dead character models and 11 parts were still held.
- **Impact:** Memory grows with every death, which matters most on phones in long sessions.
- **Fix:** Remove entries when a character leaves, or use weak keys. `armKicks` is never read, so delete it.

### M6. Spawns ignore enemies, with no protection
- **Where:** `MatchService`, lines 33-41. The spawns have `Duration = 0`.
- **Status:** No protection was measured. Random choice is from code.
- **Impact:** Players can appear beside an enemy and die at once.
- **Fix:** Choose the spawn farthest from enemies, and add 1-2 seconds of protection that ends on firing.

### M7. The server allows 60 players in a small arena
- **Where:** `Players.MaxPlayers` is 60. The arena is 160 x 160 studs with 10 spawns.
- **Status:** Setting confirmed. Play with many people was not tested.
- **Impact:** Crowding, very short rounds and high load.
- **Fix:** Start with 8-12 players.

### M8. Nothing is saved
- **Where:** Whole game. There is no DataStore code.
- **Status:** From code.
- **Impact:** Loadout, sensitivity and field of view reset on every join. There is no progress to come back for. There is also no player data that can be lost today.
- **Fix:** Save settings and loadout first, keyed by UserId.

### M9. Weapons are built from many parts
- **Where:** `ReplicatedStorage.WeaponModels`; `Combat`, lines 146-160.
- **Status:** Measured. The five bots' weapons had 32 to 64 parts each, and the client had 300 weld constraints with six fighters.
- **Impact:** The server destroys, rebuilds and sends all those parts on every swap. This will hurt weaker phones and larger matches.
- **Fix:** Turn each weapon into one or a few MeshParts, or build the model on clients from the `Weapon` attribute.

### M10. No combat sounds
- **Where:** Whole game.
- **Status:** Measured. Only Roblox's default character sounds were loaded.
- **Impact:** Players get no sound for shots, hits, reloads or explosions.
- **Fix:** Add them with the current Audio API (`AudioPlayer`, `AudioEmitter`).

### M11. Menu text is tiny on phones
- **Where:** `MainMenu`, line 395.
- **Status:** Measured. The menu scale was 0.53, so 14 px text shows at about 7 px.
- **Fix:** Use a separate phone layout or a minimum text size.

## Low

| ID | Finding | Where | Status |
|---|---|---|---|
| L1 | Admins are matched by username. UserId is safer, because names can change. | `AdminService` 11-16, `AdminConfig` 18 | From code |
| L2 | The aim ray can hit an object between the camera and the player, sending the shot the wrong way. | `RifleClient` 161-167 | Suspected |
| L3 | A death by damage schedules two respawns. If loading takes over 1 second, the player may load twice. | `MatchService` 123-137 | Suspected |
| L4 | With three or more ready players in an odd number, teams are uneven and no bot fills in. | `MatchService` 179-195 | From code |
| L5 | The `Menu` remote has no rate limit. Each call is cheap. | `MatchService` 93 | From code |
| L6 | Hits are written by the server to predicted parts, which may cause small corrections. | `Combat` 62-75 | Suspected |
| L7 | Practice-dummy code is unused, because the dummies are archived. | `Combat` 195-221, `Equipment` 99-102 | From code |
| L8 | 32 old scripts sit in `ServerStorage.Archive`. Git history can replace them once this backup is merged. | `ServerStorage.Archive` | Confirmed |
| L9 | Three names were in use: Deadlands, Arcade Shooter and BLOCK BLASTERS. | `MainMenu` 121 | Confirmed |
| L10 | Leftover objects: `Terrain."prodretr0's hats"` (a sun-rays effect) and `Camera.EclipseBlastDisplay` (an empty folder). Both look harmless. | Workspace | Confirmed |

## Area by area

| Area | Result |
|---|---|
| Client/server trust | Good, apart from H4. Input values are range-checked, and bad numbers are rejected. |
| Remotes | One RemoteEvent (`Match.Menu`) and one RemoteFunction (`AdminRemote`, created at runtime). Admin checks run on the server for every call. |
| Data saving | None exists (M8). |
| Monetization | None exists: no passes, products or paid random items. |
| Performance | Solo playtest on this PC: 17.2 ms average frame, 92 ms worst of 120 frames, 44 draw calls, about 19,800 triangles. |
| Networking | Server Authority and streaming are on. Not tested with real delay. |
| Deprecated APIs | No deprecated API that breaks the game was found. `Instance.new("UICorner", button)` in `RifleClient` line 48 should set `Parent` last. |
| Suspicious code | None found: no `loadstring`, `getfenv`, HTTP, remote `require` or obfuscated lines. HTTP requests are off. |
| Repo compared with the live place | The repo held only a one-line README, so there was no older code to compare. |

## Not tested

- Two or more real players, real network delay, and hit accuracy against moving players
- Gamepad, console and tablet, and whether the menu works with a gamepad
- Phone portrait layout, and real phones
- Long sessions and full servers
- Published game settings on the Creator Dashboard
- Gadgets in play. They were reviewed in code only.

## Fix first

1. H4: block loadout changes mid-round (a one-line check).
2. H2: fill rounds with bots based on ready players.
3. M1: stop swaps from skipping the fire delay (a one-line change).
4. H1: make the hitbox match the crouch and slide pose.
5. H3: add the missing phone controls.
