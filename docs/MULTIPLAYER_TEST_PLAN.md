# Multiplayer test plan

The match tests run by themselves in Studio. They use at most two clients, one run at a time, so a PC with 8 GB of memory can manage.

## Run the tests

Paste one line at a time into the Studio command bar while the game is stopped.

```lua
print(game:GetService("StudioTestService"):ExecutePlayModeAsync({ suite = "deadlands", part = "solo" }))
print(game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, { suite = "deadlands", part = "pair" }))
print(game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, { suite = "deadlands", part = "countdown" }))
```

After stopping a playtest, wait about 12 seconds before starting a match test. Started sooner, it can open a normal playtest and return nothing.

Unit tests run on the server during a normal playtest:

```lua
print(require(game.ServerStorage.UnitTest.RunUnitTest)())
```

`ServerScriptService.MatchTest` and `StarterPlayerScripts.MatchTestClient` do nothing unless a test starts them.

## Scenarios

Last run: 2026-12-23, with the new guns. All 18 solo and 3 countdown checks passed. The pair test ran three times: all 15 checks passed once, and scenario 6 failed twice while the PC was overloaded. See [Verification](Verification.md).

| # | Scenario | Test | Result |
|---|---|---|---|
| 1 | One player gets a full round of bots | solo | Pass |
| 2 | Two players, one ready | pair | Pass |
| 3 | Someone joins in the middle of a round | pair | Pass |
| 4 | Someone leaves during the countdown | countdown | Pass |
| 5 | Someone leaves in combat | pair | Pass. The attacker gets the kill. |
| 6 | Someone resets in combat | pair | **Unreliable.** Passes normally. If the server stalls, the death can be undone. |
| 7 | Everyone dies at once | solo | Pass |
| 8 | A team loses its only player | pair | Pass. Bots fill in. |
| 9 | Everyone leaves | pair | Pass. The round ends and the bots go. |
| 10 | Time runs out | solo | Pass |
| 11 | The kill goal is reached, with extra kills at the end | solo | Pass. Extra kills do not count. |
| 12 | Several rounds in a row | solo | Pass. Three rounds. |
| 13 | A bot breaks | solo | Pass. It is replaced. |
| 14 | The server hits an error in a round | solo | Pass. The round resets and the next one starts. |

The solo test removes the arena on purpose for scenario 14, so one red error in the Output window is expected.

## Still to do with real people

- [ ] 4 to 12 players in one published private server
- [ ] A player on a slow connection: do their shots land where they aim?
- [ ] Someone on a phone against someone on a PC
- [ ] A controller: every button in the README table, and every menu screen
- [ ] Leave and come back: are settings, loadout and level still there?
- [ ] One hour in the same server without it slowing down
