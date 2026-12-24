# Security audit

Date: 2026-12-23. Covers every way a player's device can send something to the server. "Tested" means the attack was tried in a Studio playtest.

## What a client can send

| Channel | Sends | Server checks |
|---|---|---|
| Input actions | Button states and an aim point | Aim must be a real, finite Vector3 between 0.1 and 5,000 studs away. The simulation decides everything else. |
| `Match.Menu` RemoteEvent | Ready, loadout, gadget, settings | Rate limit (8 a second, burst 20), then type, range and timing |
| `AdminRemote` RemoteFunction | A command number | Rate limit (5 a second, burst 10), then an admin check on every call |

`Match.Feed` only goes from server to client.

## Threats

| Threat | Result | Evidence |
|---|---|---|
| Changing guns or gadget mid-round | Blocked | Tested |
| Choosing a gun that does not exist, or the wrong data type | Blocked | Tested, plus unit tests |
| Firing faster by swapping guns | Blocked. The shortest gap seen was 0.767 s, for guns with delays of 0.12 and 0.18 s. | Tested |
| Firing early, while empty or while reloading | Blocked | Unit test |
| Invalid aim (NaN, infinity, huge numbers) | Blocked | Unit test |
| Claiming hits, damage or kills | Not possible. Clients never report them. | From code |
| Flooding the menu remote | Harmless with 2,000 messages | Tested |
| Flooding the admin remote | 20 of 30 rapid calls were allowed | Tested |
| Using admin commands without being an admin | Refused | From code. It was not tried from a second account. |
| Resetting or leaving to avoid a kill | The kill still counts | Tested with two clients |
| Farming a friend for XP | XP stops after 10 kills of the same player in a round | From code |
| Speed and teleport hacks | Server Authority runs movement on the server | From code. No exploit tool was used. |

## Saved data

- Saves are additions to what is stored, so a failed load cannot wipe progress.
- Each save has an ID, so a retry is never counted twice.
- Data written by a newer version of the game is left alone.
- Keys contain the user ID, which lets Roblox handle deletion requests.
- Studio always uses a temporary in-memory store, so tests cannot touch live data.

## Secrets and the public repo

Every file was scanned for passwords, API keys, tokens, webhooks, cookies, email addresses and local paths before upload. None were found. While this repo is public, anyone can read the game's code, including how the server checks requests. The checks do not rely on being secret.

## Remaining risks

| Risk | Level | What to do |
|---|---|---|
| No aimbot or wallhack detection. The client must know where enemies are in order to draw them. | Medium | Watch for reports before building anything |
| A player who leaves during a DataStore outage can lose that session's stats after four tries | Low | Accept, or add a retry queue |
| Admin commands affect the whole server | Low | Keep the admin list short. Each use is printed to the server log. |
