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
| Menu, loadout and settings | Tested | Desktop, three phones, two tablets |
| Sliders | Tested | Three of the four changed on the server. Field of view was clicked at its default, so no change could show. |
| Rounds: start, goal, time limit, results, back to menu | Tested | Both modes, three rounds in a row |
| Joining, leaving and resetting at bad moments | Tested | Two clients |
| Firing, headshots, reloading, swapping | Tested | Cannon and Pistol measured. The others share the same code. |
| Damage Boost | Tested | Used in play |
| Grenade, Shield, Light Dash, Cloak | Not tested | Maths has unit tests. The gadgets were not used in play. |
| Sprint, crouch and aim | Tested | |
| Slide | Not tested | Hitbox has a unit test |
| Seven touch buttons and the touch scoreboard | Tested | Simulated phone |
| Keyboard: Tab, R, E and P | Tested | |
| Gamepad | Not tested | Studio did not deliver simulated presses. Only menu focus was seen. |
| Saving | Not tested | Seven unit tests with a stand-in store. No live DataStore. |
| Sounds | Not tested | They play without errors. Nobody listened. |
| Reduced Motion | Not tested | |
| Real phones, consoles, more than two players, network delay | Not tested | |

## Log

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
