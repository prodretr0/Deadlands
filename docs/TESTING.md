# Testing

## Unit tests

Press Play in Studio, then run this on the server from the command bar:

```lua
print(game:GetService("HttpService"):JSONEncode(require(game.ServerStorage.UnitTest.RunUnitTest)()))
```

Last run, 2026-12-24: 57 passed, 0 failed.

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
| Tactical sprint | 23.0 studs a second against 18.5. Lasts 5.2 s from full, then 5.0 s of normal sprint. Full again in 7.2 s. Two slow taps do not start it. |
| Free arm in a tactical sprint | The elbow moves 0.22 studs a frame at most at full speed. Before the fix it jumped about 1.5 on every stride. |
| Dolphin dive | In the air for 0.50 s, about 20 studs in all. Tried into a wall, off a ledge and under a low roof. |
| Shooting in a slide | First shot after 0.12 s, 7 shots in one slide |
| Sprint, dive, 120 ms of simulated lag, 6 runs | No flicker between states. Largest jump 0.72 studs. |
| Camera after a frame of zero length | Keeps following. Before the fix it stuck for good. |
| Loose bodies during server corrections | At most one jump, of 1.3 studs. Before the fix: up to 6.2 studs, 9 to 16 times. |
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

- Anything with two players since the cylinder body was added: how other soldiers' movement (tactical sprints and dives too), deaths and hits look over a real connection
- How often distant soldiers are posed, and drawing two shots that arrive together. Both need a second player.
- Real slow connections. Only simulated lag was tried.
- Phones and gamepads. The feel test does not support them.

`ServerScriptService/PairTest` holds the two-player test for Studio.
