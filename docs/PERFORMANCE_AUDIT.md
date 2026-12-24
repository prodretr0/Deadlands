# Performance audit

Date: 2026-12-23. All numbers come from Roblox Studio on one PC with 8 GB of memory, running the server and the client together. The PC was busy (CPU close to 96% at times), so frame times moved between runs. They are useful for spotting problems, not for predicting how a phone will run.

## Frame time

| Scene | Average | Median | 95th percentile | Worst | Length |
|---|---|---|---|---|---|
| Match, before this pass | 17.2 ms | | | 92 ms | 120 frames |
| Menu, new UI | 16.8 ms | 16.6 ms | 18.0 ms | 85.0 ms | 717 frames |
| Match with six fighters, new UI | 18.9 ms | 17.9 ms | 25.6 ms | 90.4 ms | 636 frames |
| Lobby with the Blender models | | 22 to 27 ms | | | Several short runs |
| Match, same day | | 26.4 ms | | | One short run |

The last two rows were measured while the PC was much busier. Turning off lamps, shadows, effects or models one at a time did not change the lobby's time, so none of them stood out as the cause. Measure it again on an idle PC and on a phone.

16.7 ms is 60 frames a second. The before and after runs were made under different load, and the new match has more in it, so this does not prove a gain or a loss. An earlier run of the new menu, straight after switching simulated devices, averaged 23.9 ms.

## What was measured

| Item | Result |
|---|---|
| Weld constraints on the client, six fighters | 300 before, 2 after |
| Server step | 1.78 ms average, 2.54 ms at the 95th percentile |
| Bots, five of them | About 1.1 ms a frame on the server |
| One hit check | 18 µs to list the fighters, 94 µs for the ray |
| Menu scripts | About 1.2 ms a frame, most of it the 3D stage |
| `CharacterAnimator` in a match | About 1.5 ms a frame before fighters behind the camera were skipped, about 0.4 ms after |
| HUD metal panels | 17.7 ms a frame with them, 19.3 ms without. The difference is noise, so no cost could be measured. |

Script times are the highest single-function totals from the script profiler, divided by the number of frames.

## What was changed

- Weapon models are built on each client instead of being built, welded and sent by the server.
- Tracers and muzzle flashes come from a small pool instead of new parts for every shot.
- Hits use plain maths on boxes. Fighters far from the shot are skipped.
- The menu models total about 30,000 triangles and leave the world during a round.
- Bots think about ten times a second, on different frames, and reuse paths.
- Fighters behind the camera are not animated.
- The 3D menu leaves the world during a round.
- HUD panels move their light 15 times a second, not every frame.
- Tables that hold characters are emptied when a character goes away.

## Not measured

- Any physical phone, tablet or console
- More than two clients, or a full round of 12 players
- Memory over a long session, including whether the old leak (M5) is gone
- Network traffic with real delay

## Next steps

1. Play on the weakest phone you want to support, and note the frame rate in the menu and in a round.
2. If rounds are slow there, make simpler meshes for distant guns. Each gun is already two meshes (M9).
3. If the lobby is slow there, remove cabinets and city buildings first.
