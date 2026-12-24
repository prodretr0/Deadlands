# Fix log

Every fix from the engineering pass of 2026-12-23, newest group first. IDs such as H1 come from the [first audit](AUDIT.md). How each one was checked is in the [master audit](MASTER_AUDIT.md) and [Verification](Verification.md).

Weapon damage, magazines, fire rates, ranges and movement speeds were not changed.

## Interface rebuild

| Problem | Fix | Where |
|---|---|---|
| Flat menu | 3D arcade, metal plates and moving light, with the same layout | `MainMenu`, `ArcadeStage`, `Plates`, `Neon` |
| Health, ammo, gadget and score were drawn by three scripts | One HUD script owns them | `BattleHud` |
| The crosshair was a "+" character | It opens with spread, recoil and movement, and marks hits and headshots | `RifleClient` |
| No kill feed, death screen, scoreboard or damage direction | Added | `BattleHud` |
| Phone players could not open the scoreboard | Tap the score banner to open it, and tap the board to close it | `BattleHud` |

Bugs found while testing the new interface, all fixed:

| Bug | Cause |
|---|---|
| On phones with a notch, metal plates sat 62 pixels away from their text | The camera's viewport starts inside the notch, but the menu starts at the edge of the screen |
| The admin button covered loadout stats and a slider on phones | It now shows only on the home screen and during a round |
| Touch buttons showed through the results board | They are hidden while results are shown |
| The menu floor cut through the lower buttons | The floor was lowered |
| Stage lights washed out the metal and the text | The lights and plate colour were retuned |
| The banner and kill feed collided with the scoreboard | They are hidden while it is open |

## Rounds

| ID | Fix |
|---|---|
| H2, L4 | Bots fill empty places and keep teams even, checked twice a second |
| M2 | Every death is scored once, whatever caused it. A hit in the last 10 seconds earns the kill, even if the victim resets or leaves. |
| M3 | A failed round is logged, cleaned up and restarted. Bot creation is retried. |
| M4 | Players can join a round with at least 15 seconds left |
| M6 | Spawns are chosen from the three farthest from enemies, with 2 seconds of protection that ends on attacking |
| M7 | At most 12 fighters in a round |
| L3 | One path loads characters. A load that hangs is retried after 20 seconds. |

## Combat

| ID | Fix |
|---|---|
| H1 | Hitboxes follow the crouch and slide pose |
| M1 | Each gun keeps its own fire delay |
| L2 | The aim ray starts level with the fighter |
| L6 | Hit feedback no longer writes to predicted parts |
| New | A grenade thrown at the end of one round cannot land in the next |
| New | Light Dash no longer breaks when there is no direction to dash in |

## Security

| ID | Fix |
|---|---|
| H4 | Loadout and gadget are locked during a round |
| L1 | Admins are the experience owner plus a list of user IDs |
| L5 | Both remotes have rate limits, and admin commands are logged |

## Memory

| ID | Fix |
|---|---|
| M5 | Tables that held dead characters are cleaned up |
| New | Weak tables keyed by characters were losing entries for characters that still existed. In a test, 20 entries became 0 in 8 seconds. This could lose kill credit or throw a grenade again. Normal tables with cleanup are used instead, and a unit test covers it. |

## Added

- Saved settings, loadout, stats, XP and levels (M8)
- Combat sounds from files that ship with Roblox (M10)
- Touch buttons for aim, sprint and crouch (H3)
- Bot difficulty: Easy, Normal and Hard. Normal keeps the original balance.
- A sound volume setting
- 28 unit tests and 36 match checks

## Removed

- `ServerStorage.Eliminated`, an empty BindableEvent that nothing uses now
- Unused practice-dummy code and a third weapon key that did nothing (L7)
