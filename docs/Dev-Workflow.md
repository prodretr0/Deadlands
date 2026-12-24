# Development workflow

The game is edited in Roblox Studio. This repo holds a checked copy of the code, plus the docs. **Studio is the source of truth:** editing a file in `src/` does not change the game.

## Making a change

1. Pick an item from the [roadmap](Roadmap.md).
2. In Studio, use **File > Save to File** to keep a copy you can go back to.
3. Make the change and playtest it. Then run the unit tests and the match tests in the [test plan](MULTIPLAYER_TEST_PLAN.md).
4. Log what you saw in [Verification](Verification.md), including what you did not test.
5. Export the changed scripts to `src/`, and update `manifest.json` and `tree/` in the same commit.
6. Add an entry to the [changelog](../CHANGELOG.md).
7. Commit to a new branch and open a pull request into `main`.

There is no one-click export yet. The first export was made by Claude through Studio, and can be repeated the same way.

## Playtest checklist

- [ ] No red errors in the Output window
- [ ] A round starts, ends and returns to the menu
- [ ] You respawn after being killed and after resetting
- [ ] The changed feature works, including when it is used at the wrong moment
- [ ] The screen looks right on a simulated phone
- [ ] For anything about fighting or teams: tested with two or more players

## Before every commit

- [ ] `python tools/verify.py` reports 0 problems
- [ ] No passwords, keys, webhooks or private player details
- [ ] No `.rbxl` place file while this repo is public, because anyone could open the whole game with it

## Version numbers

- `0.x.0` for new features or a group of fixes
- `0.x.y` for small fixes

Note the Studio place version beside each entry in the changelog.
