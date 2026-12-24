# Testing

## Unit tests

Press Play in Studio, then run this on the server from the command bar:

```lua
print(game:GetService("HttpService"):JSONEncode(require(game.ServerStorage.UnitTest.RunUnitTest)()))
```

Last run, 2026-12-24: 48 passed, 0 failed.

## Checked by playing alone in Studio, 2026-12-24

| Check | Result |
|---|---|
| Crouched on stairs, a ramp and flat ground, in all directions | Knees never more than 0.31 studs out sideways. Before the fix: 1.06. |
| Sprint jump | Keeps 18.5 studs a second in the air |
| Climbing a low wall | 0.62 s from standing, 0.42 s running. Too high or blocked walls are refused. |
| Aiming while strafing | The view stays on the aim point |
| Dying while standing, sprinting, crouched, lying, in the air, on stairs and mid-climb | Joints hold, bodies come to rest, and the player returns with a full kit |
| Frame rate while strafing and firing | 59 a second on the test PC, before the networking change |
| Frame rate while strafing, after it | 55 to 60 a second |
| Loading screen | All 7 clips ready on first use. With one broken clip, in after 4.3 s. With none arriving, in after 12.4 s. |
| Stamina | Sprint until empty in 7.15 s, full again in 6.18 s |
| 120 ms of simulated lag, 12 runs each | The server corrected the player 15 times with the old code and 23 with the new, too noisy to tell apart. One earlier run jumped 5 studs once and it did not come back. |

## Network use, 2026-12-24

| One soldier, attribute changes a second | Before | Now |
|---|---|---|
| Looking around | 58 | 20 |
| Walking | 151 | 80 |
| Sprinting | 333 | 80 |
| Walking and firing | 237 | 138 |

Fifteen test parts carrying the same data as sprinting soldiers went from 11.3 to 3.9 KB/s running straight, and from 21.1 to 12.5 KB/s turning.

## Not tested yet

- Anything with two players since the cylinder body was added: how other soldiers' movement, deaths and hits look over a real connection
- How often distant soldiers are posed, and drawing two shots that arrive together. Both need a second player.
- Real slow connections. Only simulated lag was tried.
- Phones and gamepads. The feel test does not support them.

`ServerScriptService/PairTest` holds the two-player test for Studio.
