# Changelog

Newest first. For the retired arcade game, see [its own changelog](https://github.com/prodretr0/Deadlands/blob/dbcc338/CHANGELOG.md).

## 2026-12-24: bullets, attachments, a pistol and falling bodies

**Added**
- A pistol in a second slot, with its own ammo, holds and sound. Keys 1 and 2 swap guns.
- The gun you are not using rides on the back (rifle) or hip (pistol). Swapping reaches for it.
- An attachments menu on B: red dot, 3x scope, compensator, suppressor, vertical and angled grip, and a pistol magwell. Choices last until you leave the game.
- Dying soldiers fall from the first hit. They stagger, hold the wound, reach for the ground and give out. A hit to the head drops them at once.
- Reloading and swapping while sprinting

**Changed**
- Bullets fly slower, so you see them and lead your target: 900 studs a second for the rifle, down from 2200, and 600 for the pistol
- The rifle starts with iron sights. Its built-in sight and muzzle brake are gone.
- Hit details are kept on the character model instead of its root, which was close to Roblox's limit for attributes

## 2026-12-24: tactical sprint and dolphin dive

**Added**
- Tactical sprint: tap Shift twice and hold. The rifle goes up in one arm, the other swings, and the camera gets a wider view and heavier steps.
- Dolphin dive: press Z while sprinting to leap forward and slide into lying down
- You can shoot and aim while sliding

**Changed**
- Stamina is 150, up from 100. Sprinting costs 5 a second instead of 14, and jumps and slides cost 8 instead of 12. Tactical sprint is now the main drain, at 24 a second.
- The rifle bounces more with each step
- Holding Shift no longer gets you up from lying down. Press it again, or jump.

**Fixed**
- One frame of zero length could leave the camera stuck for good, even after coming back to life
- Loose bodies jumped when the server corrected the player
- The free arm jittered during a tactical sprint, because its elbow flipped on every stride

## 2026-12-24: loading screen and lighter networking

**Added**
- A loading screen that fetches every animation before the game shows. It retries clips that fail and lets players in after 12 seconds at most.
- If two of another player's shots arrive together, both are drawn

**Changed**
- Stamina, speed and weapon readiness are worked out on each machine instead of sent 60 times a second. A sprinting soldier sends 80 updates a second, down from 333.
- Soldiers far away or out of view are posed less often on players' machines. The server still poses everyone fully.

## 2026-12-24: momentum and loose bodies

**Added**
- Jumps keep the speed you took off with, and landings cost speed depending on the fall
- Running at a low wall climbs it faster and keeps most of your speed
- Sprinting takes longer to build up and to stop
- The camera moves with steps, landings, climbs and turns, without moving the aim
- Loose bodies on death, a view of your own body, and a short fade before you come back
- Red edges when hit or badly hurt, and a mark toward the shooter

**Fixed**
- Knees swung out sideways when crouched on stairs
- Feet jumped for one frame when one animation took over from another

## 2026-12-24: the feel test

**Added**
- The practice range, all movement, both cameras, one rifle and its sounds
- Bullets judged on the server against what the shooter saw
- An upright cylinder for bumping into walls, and leg IK on top of the animations

**Changed**
- Faster sprint, cheaper slide, quicker moves in and out of lying down, longer lean

**Fixed**
- Jitter while strafing
