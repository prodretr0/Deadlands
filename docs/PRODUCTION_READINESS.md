# Production readiness

Date: 2026-12-23.

**Verdict: ready for a private test with friends, not for a public launch.** The game holds up in every Studio test that was run. Real players, real devices and live saving are untested, and those are the usual sources of launch-day surprises.

## Scorecard

| Area | Status | What is missing |
|---|---|---|
| Security | COMPLETE AND VERIFIED | Trying the admin remote from a second account |
| Combat | COMPLETE AND VERIFIED | A test with real network delay |
| Match loop | COMPLETE AND VERIFIED | More than two real players |
| Test bots (Studio only) | COMPLETE AND VERIFIED | Off by default and never in a published game |
| Interface on PC, phone and tablet | COMPLETE AND VERIFIED | Physical devices |
| Controller | IMPLEMENTED BUT NOT RUNTIME VERIFIED | A real controller |
| Saving | IMPLEMENTED BUT NOT RUNTIME VERIFIED | One check on a private published server |
| Sound | IMPLEMENTED BUT NOT RUNTIME VERIFIED | Someone listening to it |
| Performance | PARTIALLY IMPLEMENTED | Numbers from a real, weak phone |
| Publishing settings | BLOCKED | Only the owner can change them |

## Before a private test

- [ ] In Studio, use **File > Save to File** to keep a copy. Keep the `.rbxl` off GitHub while this repo is public.
- [ ] Set Max Players to 16. With more than 12 people in the server, the game stays on Hollow Row.
- [ ] Bring at least one friend. Without bots, a round needs two ready players.
- [ ] Check that the avatar type is R6. The server prints a warning if it is not.
- [ ] Publish to a private experience.
- [ ] Check that the intro, the lobby models, the maps, the skies and the music load there. They were only seen in Studio.
- [ ] Join, change a setting and your loadout, play a round, leave and rejoin. All of it should still be there.

## Before a public launch

- [ ] Finish the "with real people" list in the [test plan](MULTIPLAYER_TEST_PLAN.md)
- [ ] Try it on the weakest phone you want to support
- [ ] Play a round and use every menu with a controller
- [ ] Check that the experience is called Deadlands on the Creator Dashboard too
- [ ] Fill in the experience's age and content questionnaire
- [ ] Decide whether this repo should become private

## If something goes wrong

The code from before this pass is on the branch `backup/2026-12-23`. Roblox also keeps earlier published versions of the place. Player data is stored separately, and older code ignores it.
