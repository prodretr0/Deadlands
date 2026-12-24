# Master audit

State of the whole game after the engineering pass of 2026-12-23. The first audit, with the original evidence, is in [AUDIT.md](AUDIT.md). What was changed is in the [fix log](FIX_LOG.md).

## Status words

| Status | Meaning |
|---|---|
| COMPLETE AND VERIFIED | Built, and seen working in a Studio test described in [Verification](Verification.md) |
| IMPLEMENTED BUT NOT RUNTIME VERIFIED | Built and read through, but the behaviour itself was not exercised |
| PARTIALLY IMPLEMENTED | Some of it is built. The gap is named. |
| NOT IMPLEMENTED | Not built |
| BLOCKED | Needs something outside this pass, such as a real device or the owner |

"Verified" always means Roblox Studio on one PC. Nothing here was tested on a published server or a physical phone, tablet or console.

## Findings from the first audit

| ID | Finding | Status | Note |
|---|---|---|---|
| H1 | Crouching did not lower the hitbox | COMPLETE AND VERIFIED | A shot at standing head height misses a crouched fighter, and a shot at the crouched head is a headshot. Sliding is covered by a unit test only. |
| H2 | A lone ready player could get an empty round | COMPLETE AND VERIFIED | One ready player of two gets five bots |
| H3 | Phone controls missing or overlapping | COMPLETE AND VERIFIED | All seven buttons tapped, on simulated devices. There is still no touch button for holster or shoulder swap. |
| H4 | Loadout could change mid-round | COMPLETE AND VERIFIED | Requests during a round are refused |
| M1 | Swapping guns skipped the fire delay | COMPLETE AND VERIFIED | Rapid swapping never beat a gun's own delay |
| M2 | Resetting denied the kill | COMPLETE AND VERIFIED | Also covers leaving the game in combat |
| M3 | One error could stop all rounds | COMPLETE AND VERIFIED | The arena was removed mid-round. The round reset and the next one started. |
| M4 | Late players had to wait | COMPLETE AND VERIFIED | They join a running round if 15 seconds or more are left |
| M5 | Memory leak in `RifleClient` | IMPLEMENTED BUT NOT RUNTIME VERIFIED | The tables are now cleaned, but held memory was not measured again |
| M6 | Unsafe spawns | COMPLETE AND VERIFIED | Unit tests cover spawn choice and protection. The feel in a real match was not judged. |
| M7 | 60 players allowed in a small arena | PARTIALLY IMPLEMENTED | Rounds are capped at 12 people on Coinfall and 16 on Hollow Row. The owner still has to lower Max Players. |
| M8 | Nothing was saved | IMPLEMENTED BUT NOT RUNTIME VERIFIED | Logic passes seven tests against a stand-in store. The live DataStore was never touched. |
| M9 | Weapons built from many parts | COMPLETE AND VERIFIED | Each gun is two meshes and one invisible muzzle part, twice that for pairs. They are built on each client. |
| M10 | No combat sounds | IMPLEMENTED BUT NOT RUNTIME VERIFIED | Sounds play without errors. Nobody has listened to the mix. |
| M11 | Tiny menu text on phones | COMPLETE AND VERIFIED | Small labels grow to at least 11 pixels. No clipped text on three simulated phones. |
| L1 | Admins matched by username | COMPLETE AND VERIFIED | The experience owner, plus a list of user IDs |
| L2 | Aim could catch a wall behind the player | IMPLEMENTED BUT NOT RUNTIME VERIFIED | The aim ray starts level with the fighter |
| L3 | Double respawn | COMPLETE AND VERIFIED | One path loads characters. One death gives one respawn. |
| L4 | Uneven teams | COMPLETE AND VERIFIED | Bots even out the teams, including after someone leaves |
| L5 | No rate limit on the menu remote | COMPLETE AND VERIFIED | 2,000 messages in a burst did no harm |
| L6 | Server wrote hit counts to predicted parts | COMPLETE AND VERIFIED | Feedback moved to the Player, which is not predicted |
| L7 | Unused practice-dummy code | COMPLETE AND VERIFIED | Removed |
| L8 | 32 old scripts in `ServerStorage.Archive` | NOT IMPLEMENTED | Kept on purpose. Deleting them is the owner's call. |
| L9 | Three names in use | PARTIALLY IMPLEMENTED | The owner chose Deadlands, and the title now says it. The place itself is still called Arcade Shooter. |
| L10 | Two harmless leftover objects | NOT IMPLEMENTED | Left alone |

## System by system

| System | Status | Gap |
|---|---|---|
| Client and server trust | COMPLETE AND VERIFIED | See [SECURITY_AUDIT.md](SECURITY_AUDIT.md) |
| Shooting, reloading and swapping | COMPLETE AND VERIFIED | No lag compensation: a fast target can be missed on a slow connection |
| Gadgets | PARTIALLY IMPLEMENTED | Damage Boost was used in play. Grenade, Shield, Light Dash and Cloak were changed or reviewed in code, with unit tests for blast and shield maths. |
| Movement | COMPLETE AND VERIFIED | Sprint, crouch and aim. Slide speed was not measured. |
| Bots | COMPLETE AND VERIFIED | Easy and Hard were not played |
| Match loop | COMPLETE AND VERIFIED | All 14 required scenarios, with one or two clients. See the [test plan](MULTIPLAYER_TEST_PLAN.md). |
| Spectating | NOT IMPLEMENTED | Late players can join instead |
| Menus and HUD | COMPLETE AND VERIFIED | Desktop, three simulated phones, two simulated tablets |
| Keyboard and mouse | COMPLETE AND VERIFIED | |
| Gamepad | IMPLEMENTED BUT NOT RUNTIME VERIFIED | Buttons are bound and the menu puts focus on DEPLOY. Studio did not deliver simulated button presses, so a real controller is needed. |
| Intro and lobby | COMPLETE AND VERIFIED | Desktop, simulated phones and an iPad. Music and sounds were not judged by ear. |
| Reduced Motion | PARTIALLY IMPLEMENTED | Seen working in the intro and lobby by forcing it in code. The real device setting was not tried. |
| Saving, XP and levels | IMPLEMENTED BUT NOT RUNTIME VERIFIED | Needs one check on a private published server |
| Unlocks and shop | NOT IMPLEMENTED | A design decision for the owner |

## The new interface

- Joining plays an intro: a studio card, the title building itself from blocks, then three camera shots of the hall.
- The lobby is a 3D arcade hall over a neon city, with cabinets, a striped sun and moving lights. The player's own avatar stands in the middle.
- The hall, the title and the panels are models made in Blender. See the [Blender sources](../art/blender/README.md).
- Every menu panel is a real metal plate in that room, so the lights travel across it.
- PBR surfaces only exist on 3D parts in Roblox. HUD panels therefore show a small 3D view of the same metal, with a moving light.
- The metals are Roblox's built-in PBR materials. The models are two private uploads on the owner's account. Generating custom materials was tried three times and failed inside Studio.
- The colours and the arcade font were kept. The title is now DEADLANDS.
