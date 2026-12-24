# Verification

What was actually run and seen, and what is still open. Newest first. Add an entry whenever something is tested, and never mark a feature as tested because its code looks right.

## Status words

| Word | Meaning |
|---|---|
| Built | The code is in the place |
| Tested | It was run and seen working, with the date and setup noted here |
| Not tested | Nobody has checked it |

## Current status

Everything marked Tested was run in Studio on one PC, with simulated devices.

| Area | Status | Notes |
|---|---|---|
| Intro: playing, skipping by key and click, replaying from Settings | Tested | Desktop. The title was also checked on a simulated phone. |
| Lobby avatar: showing the chosen gun, turning by drag | Tested | |
| Menu, loadout and settings | Tested | Desktop, three phones, two tablets |
| Sliders | Tested | Three of the four changed on the server. Field of view was clicked at its default, so no change could show. |
| Rounds: start, goal, time limit, results, back to menu | Tested | All three modes, three rounds in a row |
| Maps: Coinfall and Hollow Row | Tested | Every spawn point can reach the other base. Seen on desktop and a simulated phone. |
| Gun Game | Tested | One player with seven bots |
| Team spawns | Tested | One player with 15 bots |
| Joining, leaving and resetting at bad moments | Tested | Two clients. Also with the server frozen for 2 seconds. |
| Firing, headshots, reloading, swapping | Tested | Ashwrit and Lastcoin measured, under their old names. Thornvolt and the Twin Tokens pair were fired by hand. The others share the same code. |
| All 24 guns: models, names, stats, choosing them in the menu | Tested | Balance was calculated, not judged by players |
| Damage Boost | Tested | Used in play |
| Grenade, Shield, Light Dash, Cloak | Not tested | Maths has unit tests. The gadgets were not used in play. |
| Sprint, crouch and aim | Tested | |
| Slide | Not tested | Hitbox has a unit test |
| Seven touch buttons and the touch scoreboard | Tested | Simulated phone |
| Keyboard: Tab, R, E and P | Tested | |
| Gamepad | Not tested | Studio did not deliver simulated presses. Only menu focus was seen. |
| Saving | Not tested | Seven unit tests with a stand-in store. No live DataStore. |
| Sounds | Not tested | They play without errors. Nobody listened. |
| Reduced Motion | Partly tested | Forced on in code: short still title, no camera movement. The device setting itself was not tried. |
| Real phones, consoles, more than two players, network delay | Not tested | |

## Log

### 2026-12-24: bots only for testing (built on place version 62)

- **Unit tests:** 37 passed, 0 failed.
- **Match tests with bots on:** solo 19 of 19, modes 15 of 15, pair 15 of 15, countdown 3 of 3.
- **Match test without bots, two clients (people):** 9 of 9. The first run failed one check: a small server got the big map. Coinfall had a minimum of one person, and the first map is picked before anyone has joined. Its minimum is now 0, and a unit test covers it.
- **By hand in Studio:** one ready player waits with "WAITING FOR 1 MORE PLAYER". The admin button turned bots on, a round started with seven, and turning it off removed them and ended the round 7 seconds later.
- **Not checked:** a published server. That bots stay away there was read from the code, not seen. More than two real players was not tried either.

### 2026-12-23: two maps, team spawns, Gun Game and lighting (built on place version 26)

- **Unit tests:** 36 passed, 0 failed. New ones cover spawn choice, the gun ladder and the map list.
- **Match tests:** solo 19 of 19, modes 15 of 15, pair 15 of 15 and countdown 3 of 3. The solo, pair and countdown tests now run on Coinfall. The modes test ran twice, the second time after giving bots 16 different names.
- **Walking:** a path exists from every spawn point to the other base on both maps. In the 8 against 8 round, all 15 bots left their base and nobody fell through the ground.
- **Speed:** 56 and 44 frames a second on Hollow Row with 16 fighters, worst frames 46 and 90 ms. 43 and 46 on Coinfall with 8, worst 63 ms. That is on a busy PC with 8 GB of memory, with Studio running the server too.
- **Camera:** with a house behind the player it came in from 10.2 to 7.6 studs and stayed out of the wall.
- **By eye:** lighting on both maps, the NEXT ROUND card, the Gun Game banner and "NEXT GUN" notice, and the 16-row scoreboard on desktop and on a simulated iPhone 7.
- **Not checked:** real devices, more than two real players, the balance of the Gun Game order and of the maps, and the maps and skies on a published server.

### 2026-12-23: deaths undone by healing (built on place version 26)

- **Reproduced:** the test set a player's health to 0 and froze the server for 2 seconds. With Roblox's default healing script, 3 of 4 deaths were undone and not counted.
- **Fixed:** with `StarterCharacterScripts.Health` in its place, all 8 of 8 deaths counted. Healing measured 5.0 health in 6 seconds from half health, the 1 a second it was before.
- **Unit tests:** 32 passed, 0 failed.
- **Match tests:** solo 19 of 19, including a new freeze check. Countdown 3 of 3. Pair 15 of 15, twice in a row.
- **New screenshots:** Free-For-All on desktop and on a simulated iPhone 7. The Twin Tokens pair fired five shots by hand, with no script errors.
- **Not checked:** a published server.

### 2026-12-23: 24 guns in six categories (built on place version 26)

- **Unit tests:** 32 passed, 0 failed. Four are new. They check names, categories, that saved loadouts still point at the original six, that no two guns share stats, and that every model can be held.
- **Match tests, solo and countdown:** 18 of 18 and 3 of 3.
- **Match tests, two clients (pair):** three runs. The first failed 2 of 15 checks, the second passed all 15, and the third failed four checks and stopped early.
- **What failed:** "reset in combat" in both bad runs. Most of the others followed from it. "Round starts with one of two ready" also failed in the third run, after 53.7 seconds, because the PC was overloaded.
- **Cause, from numbers added to the test:** the hit landed and health was set to 0. The server then stalled, and 2.4 seconds later the same body had 2.4 health and no death was counted. That matches Roblox's built-in regeneration, which restores 1% a second and does not check whether the fighter is dead. No gun code is involved. Fixed in the entry above.
- **Loadout screen:** all 24 guns were chosen in turn. The server accepted each one, the avatar held it, four guns were listed each time and no text overflowed. Checked by eye on desktop, iPhone 7 and iPad (9th generation), simulated.
- **In a round:** Thornvolt was fired from 20 rounds down to 1, and bots used new guns. 55 frames a second over 8 seconds with six fighters, with a worst frame of 40 ms. The PC was busy with other programs.
- **Not checked:** how the pitched shot sounds sound, balance with real players, and real devices.

### 2026-12-23: intro, lobby and the DEADLANDS title (built on place version 26)

- **Unit tests:** 28 passed, 0 failed, after the title change.
- **Match tests, two clients (pair):** the first run failed 2 of 15 checks: "round starts with one of two ready" and "the ready player and 5 bots are in". The clients had taken 74 seconds to connect, and the first request 52.6 seconds. A second run, with only the title changed in between, passed all 15. The clients connected in 52 seconds and the request took 0.3. A slow PC is the likely cause, but it was not proven.
- **Match tests, solo and countdown:** 18 of 18 and 3 of 3, with the new intro and lobby, before the title change.
- **Seen working:** the whole intro, skipping, replaying, lobby, loadout, settings, a round, death screen, results and the return to the lobby.
- **Devices, simulated:** text was checked on iPhone 7, iPhone 16 Pro Max, Galaxy A06, iPad (9th generation), Galaxy Tab A8 and a 720p screen. The new title was checked on iPhone 7, the iPad and desktop.
- **Not checked:** real phones, a real controller, and how the music and sounds sound.

### 2026-12-23: engineering pass (built on place version 26)

- **Unit tests:** 28 passed, 0 failed.
- **Match tests:** 18 solo, 15 pair and 3 countdown checks. All passed, after the new UI was in. The only error in the output was the one the solo test causes on purpose.
- **Layout check, menu:** iPhone 7, iPhone 16 Pro Max and Galaxy A06. No overlaps and no clipped text. The first run found the notch bug, which was fixed. The fixed home screen was then checked by eye on the 16 Pro Max. Tablets were checked by eye on the iPad home screen only.
- **Layout check, round:** the same phones, an iPad (9th generation), a Galaxy Tab A8 and a 720p screen. No overlaps, nothing off screen and no clipped text.
- **Controls:** every touch button, the touch scoreboard, Tab, R, E, P and the sliders.
- **Security:** see the [security audit](SECURITY_AUDIT.md).
- **Performance:** see the [performance audit](PERFORMANCE_AUDIT.md).
- The player card and admin button were hidden for the desktop screenshots.
- Testing was kept to two clients at a time to suit the PC.

### 2026-12-23: screenshots (place version 26)

- Two short solo playtests in Studio on desktop. The menu, loadout and settings screens and a Free-For-All round opened.
- The player card and admin button were hidden on screen for the screenshots.
- The output showed no script errors when it was checked during the first run. It was not checked in the second.

### 2026-12-23: audit playtest (place version 26)

- One solo playtest in Studio, on desktop and on a simulated iPhone 17 Pro in landscape.
- No script errors appeared.
- Average frame time was 17.2 ms with six fighters on one PC, with a worst frame of 92 ms.
- Results and bugs are in the [audit](AUDIT.md).

### 2026-12-23: backup check

- All 59 scripts matched the hashes taken in Studio, both locally and in a fresh download from GitHub.
