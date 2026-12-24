# Testing

## Unit tests

Press Play in Studio, then run this on the server from the command bar:

```lua
print(game:GetService("HttpService"):JSONEncode(require(game.ServerStorage.UnitTest.RunUnitTest)()))
```

Last run, 2026-12-24: 43 passed, 0 failed.

## Checked by playing alone in Studio, 2026-12-24

| Check | Result |
|---|---|
| Crouched on stairs, a ramp and flat ground, in all directions | Knees never more than 0.31 studs out sideways. Before the fix: 1.06. |
| Sprint jump | Keeps 18.5 studs a second in the air |
| Climbing a low wall | 0.62 s from standing, 0.42 s running. Too high or blocked walls are refused. |
| Aiming while strafing | The view stays on the aim point |
| Dying while standing, sprinting, crouched, lying, in the air, on stairs and mid-climb | Joints hold, bodies come to rest, and the player returns with a full kit |
| Frame rate while strafing and firing | 59 a second on the test PC |

## Not tested yet

- Anything with two players since the cylinder body was added: how other soldiers' movement, deaths and hits look over a real connection
- Slow connections since momentum was added
- Phones and gamepads. The feel test does not support them.

`ServerScriptService/PairTest` holds the two-player test for Studio.
