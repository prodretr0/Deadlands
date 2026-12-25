# Squad shooter: design

Status: **approved 2026-12-24**. Step 1, the feel test, is built and being tuned. Working title: Deadlands, until you pick a name.

What you asked for: a really detailed, boots-on-the-ground shooter that mixes first and third person, inspired by Call of Duty and Delta Force, with squad objectives. Everything else here is my proposal, so change anything you like.

## The idea

Two squads a side fight street by street through a ruined port. You move with weight, a few hits decide a fight, and you win by staying with your squad.

**It works if** players talk about moving, covering and reviving each other, not only about their aim.

**It fails if** it feels like the old arcade game with a grey coat of paint, or if it looks great and runs badly.

## The match

Attack and defend, 8 against 8, in squads of four.

| Rule | Starting value |
|---|---|
| Zones | Three, opened one after another, from the docks to the town square |
| Taking a zone | Attackers hold it for 30 seconds in total. Defenders inside it stop the clock. |
| Attackers | 80 shared respawns, plus 20 for each zone taken |
| Time | 6 minutes a zone. Taking one resets the clock. |
| Halves | Two. Teams swap sides, and whoever got further wins. If level, the faster team wins. |
| Respawn | 8 seconds, at your base or on a squadmate who has not been shot at for 5 seconds |
| Down and revive | A body hit that would kill leaves you down for 20 seconds. Any squadmate can revive you in 5 seconds. A headshot kills outright. |
| Players needed | 4. Until then, people use the practice range. |

Real players only. Test bots exist only in Studio, as you asked for Deadlands.

## Moving

- Walk, sprint with stamina, crouch, jump, prone, lean left and right, and vault over low cover.
- A short slide out of a sprint, since you made one. It costs stamina. You can shoot and aim during it.
- Speeding up, stopping and turning take a moment. No double jumps, slide chains or bunny hopping.
- Sprinting lowers the gun, so you need a moment before you can shoot.

## Your character and animations

The game uses your `StarterCharacter` and the clips in `ReplicatedStorage.Animations.Movement`.

| Have | Still to make |
|---|---|
| Idle, walk, run, crouch still, crouch walk | Prone, lean, vault, landing |
| Slide and jump, each a single held pose | Moving into and out of those poses |
| | Holding, aiming and reloading each kind of gun |
| | Being hit, downed, crawling, reviving, dying |

- Your clips move the legs. While someone holds a gun, separate gun poses take over the arms and chest.
- Walking sideways and backwards starts by turning the hips on your walk clip. Proper clips can come later.
- I make the missing ones as rough poses first. You can replace any of them with your own.

## Camera

- Third person over the shoulder while moving. Aiming always goes to first person, down the sights.
- One key switches to first person full time.
- **Fair corners:** in third person, an enemy your soldier could not see is hidden on your screen. This makes corner peeking fair for normal players. It cannot stop a cheater, because their game still knows where people are.

## Guns

Six at launch, with made-up names: assault rifle, compact SMG, light machine gun, pump shotgun, marksman rifle and pistol.

- 100 health. The rifle kills with about 4 chest hits or 2 head hits up close, and more far away.
- Bullets take time to travel, drop over distance, and go through thin wood and sheet metal.
- Recoil has a pattern you can learn. Moving, stance and stamina change how steady you are.
- Reloads track magazines: reload early and that half-full magazine goes back in your pouch. The HUD shows magazines left, not an exact bullet count.
- Three attachment slots: sight, muzzle and grip. Each one gives something and costs something. All are unlocked in the first version.

## Roles

Any role can use any two guns: a main one and the pistol. Up to two of the same role in a squad.

| Role | Tool |
|---|---|
| Assault | Two smoke grenades and one frag |
| Medic | Revives in 2 seconds instead of 5, and carries medkits |
| Engineer | A low cover wall and an ammo bag |
| Recon | A sensor that shows nearby movement to the squad |

## Look and sound

- One map, about 220 by 160 metres: a ruined port town at overcast dawn. Docks and containers, then narrow streets, then an open square. Every zone has at least three ways in, and some building interiors.
- Soldiers keep your character's simple, blocky body and face, dressed in detailed gear: uniform, vest, helmet, boots and gloves. The guns and the town are realistic.
- Two uniforms, easy to tell apart by shape as well as colour. Everyone wears one, so players' own avatars do not appear.
- Small HUD: zone, squad, stance, magazines. It fades when nothing is happening.
- Sound tells you things: footsteps change with the ground, shots echo differently indoors, and near misses crack.
- Light blood effects only, to keep the age rating reasonable.

## Not in the first version

Vehicles, extraction mode, more maps, a shop, XP and unlocks, killstreaks, and phones. PC and console come first, because realistic detail is heavy on phones.

No maps, names, logos, sounds or models copied from other games.

## Ways to build it

| Way | Good | Bad |
|---|---|---|
| **1. Our own movement, on your character (my pick)** | Uses your body and clips as they are. Full control over prone, lean, vault and slide. No beta needed. | More to write and tune |
| 2. Roblox's new movement system | Crouch and sprint already exist | In beta. Its ready-made animations are for standard Roblox avatars, and your character has its own skeleton. |
| 3. A ready-made gun kit | Quickest start | Most use Roblox `Tool` objects, which are not fully supported with server-run movement. It would also feel like other games. |

I had picked way 2 before seeing your character.
## How it is made

- The server decides movement, shots, damage and scores. Your own screen predicts them, so controls feel instant.
- All tuning numbers live in a few settings files, so balance changes don't touch the code.
- From Deadlands I would reuse only what players never see, once it passes tests here: request limits, saving code and the test runner. Guns, movement, maps, menus and art are new.
- Saved data gets a new name, so old Deadlands progress never mixes in.
- Goals: 60 frames a second with 16 players on a mid-range PC, and fair shooting at 100 ms delay.

## Order of work

Each step ends with something you can play, and your OK before the next.

1. **Feel test.** Plain grey range, all movement, both cameras, one rifle. Uses your character and clips.
2. **Full kit.** Six guns, attachments, four roles, revive.
3. **Grey match.** The whole port in plain blocks, with zones, squads and halves. Needs a playtest with real people.
4. **Art.** Real map, soldiers, guns, lighting and sound. I ask before each upload to Roblox.
5. **Finish.** Menus, settings, gamepad, speed checks and a bigger playtest.

## Risks

- **It needs players.** 8 against 8 is hard to fill for a new game. Four people can start a match, but it will feel empty.
- **Many animations to make.** Gun poses are the biggest part. Step 1 shows how far rough ones get us.
- **Detail against speed.** Measured in steps 3 to 5, not left to the end.
- **Fair shooting on slow connections.** Tested with fake delay from step 1.

## Settled while building the feel test

- Shots are judged against what the shooter saw: 160 ms back plus 90% of their ping, never more than a quarter of a second. Measured, not guessed.
- An arm does not shield the chest or head behind it, because the rifle is held across the chest.
- Nobody heals by themselves. Medics and medkits do that in step 2.
- The first-person arms and rifle are a separate copy fixed to the camera, so the sight never lags.
- The body that bumps into walls is an upright cylinder 1.2 studs wide, one each for standing, crouched and low. Bullets ignore it and hit the real head, chest and limbs.
- Our own leg IK sits on top of the clips: feet on their own ground, planted while turning, body weight in starts and stops, knees giving on landing. It never moves the view or the aim. Hips sink at most 0.35 studs for footing, so the head others see stays near the eye.
- Knees are hinges across the body, so they bend forward or up and never swing out sideways, however high the foot is.
- When one clip takes over from another in a single step, the feet blend across the jump.
- Jumps keep the speed you took off with. Steering in the air is weak. A landing takes speed away in proportion to the fall: about a tenth for a jump, more than half from a roof.
- Climbing a low wall takes 0.62 seconds from standing and 0.42 at a sprint, and you leave with 85% of the speed you came in with.
- Above walking speed, speeding up and stopping are slower than below it, so a sprint has weight.
- The camera moves with the body: steps, landings, climbs and turns. It shifts and rolls the picture but never turns the aim, and is almost still while aiming. `Config.Camera.Weight` sets how much.
- Dead soldiers become loose bodies made on each player's own machine. They carry on the way they were moving, plus the bullet's push, and drop the gun in their hands. They block nothing: not players, not bullets. Six at most, gone after 20 seconds.
- Bodies fall under less than half of the game's gravity, which is tuned for quick jumps and dropped them too fast to see.
- Hits show red edges and a mark toward the shooter. The edges stay while health is low.
- The camera moves by drawing frames between steps, on every machine, so strafing is smooth.
- Roblox's ladder climbing is off, because it grabbed the edge of thin roofs. Real ladders would need our own climbing.
- A short loading screen fetches every clip under `ReplicatedStorage.Animations` before showing the game, new clips included. A clip that fails is tried three times, and nobody waits longer than 12 seconds.
- State that follows from a start time is worked out, not sent: stamina is a value and a time (`Simulation.State`), speed comes from velocity, and being busy is a mark instead of a new time every step. Pitch goes out 20 times a second and poses smooth it.
- Soldiers far away or out of view are posed less often on players' machines. Zooming in counts as being closer. The server always poses everyone fully, because bullets meet that pose.
- Tactical sprint: tap Shift twice and hold. 23 studs a second against 18.5, rifle up in the main arm, free arm swinging. It drains 24 stamina a second and drops to a normal sprint at 25 left. Letting go of Shift ends it.
- Stamina: 150 in total. A normal sprint costs 5 a second, a jump 8, a slide 8, a dive 15.
- Dolphin dive: the prone key while sprinting. It leaves at 26 studs a second and is over in half a second, with lighter gravity of its own, then slides down to crawling speed. Holding Shift does not get you up from prone, a new press does.
- Loose bodies are left out of Roblox's prediction, because a correction from the server would throw them back to where they fell from.
- Bullets are slow enough to see: 900 studs a second for the rifle, 600 for the pistol. Moving targets have to be led.
- Two slots, rifle and pistol. The one not in hand rides on the back or hip, and swapping reaches for it. Reloading and swapping work while sprinting.
- Attachments are fitted from a menu and last until the player leaves. The rifle starts with iron sights.
- Bodies fall from the first hit of the fight. They stagger, hold the wound, reach for the ground, then give out. A hit to the head drops them at once.
- Test results: `docs/TESTING.md`. Two-player test: `ServerScriptService.PairTest`.

## Yours to decide later

- The game's name, before step 4
- Whether it replaces Deadlands' place on Roblox or gets a new one, before anything is published
