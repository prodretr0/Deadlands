# Verification

What was actually run and seen, and what is still open. Newest first. Add an entry whenever something is tested, and never mark a feature as tested because its code looks right.

## Status words

| Word | Meaning |
|---|---|
| Built | The code is in the place |
| Tested | It was run and seen working, with the date and setup noted here |
| Not tested | Nobody has checked it |

## Current status

| Area | Status | Notes |
|---|---|---|
| Menu, loadout and settings screens open | Tested | Desktop, mouse |
| Ready up, countdown, round start, results, back to menu | Tested | Solo with bots. The round was ended early by a test setting. |
| Free-For-All and Team Deathmatch start | Tested | Solo with bots |
| Reaching the kill goal or the time limit | Not tested | |
| Firing and swapping weapons | Tested | Fired the Sniper, swapped to the Pistol and back. Has a bug, see audit M1. |
| Firing the other weapons, headshots, reloading | Not tested | |
| Gadgets | Not tested | Loading the menu and choosing one works |
| Crouch | Tested | Has a bug, see audit H1 |
| Sprint and slide | Not tested | |
| Respawn after a reset | Tested | The new character came back after 3.1 seconds |
| Phone layout | Tested | Simulated phone only. Has bugs, see audit H3. |
| Two or more players | Not tested | |
| Gamepad, console, tablet, real phones | Not tested | |
| Network delay and full servers | Not tested | |

## Log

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
