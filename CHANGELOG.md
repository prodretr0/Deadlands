# Changelog

All notable changes to the game and this repo. Newest first. "Place version" is the Studio version the entry matches.

## [Unreleased]: engineering pass (built on place version 26, not saved or published yet)

Full list with reasons: [fix log](docs/FIX_LOG.md).

### Added
- A 3D arcade menu with real metal panels and moving light, and a matching animated HUD.
- Kill feed, death screen, scoreboard, damage direction and a crosshair that shows spread and hits.
- Combat sounds and a volume setting.
- Saved settings, loadout, stats, XP and levels.
- Touch buttons for aim, sprint and crouch.
- Joining a running round, spawn protection and bot difficulty.
- 28 unit tests and 36 match checks.
- Docs: master audit, security, performance, multiplayer test plan, fix log and production readiness.

### Changed
- Hitboxes follow crouching and sliding.
- Bots fill empty places and keep teams even.
- Weapon models are built on each client.
- Admins are matched by user ID.
- New screenshots.

### Fixed
- Loadout changes mid-round, faster firing by swapping guns, and dodging kills by resetting or leaving.
- Rounds that stopped after an error, and rounds with nobody to fight.
- Overlapping buttons and tiny text on phones.

Weapon and movement numbers did not change.

## [0.1.1] - 2026-12-23: documentation (place version 26)

### Added
- A full README with screenshots, controls and a guide to the docs.
- Docs: game design, roadmap, verification log and development workflow.
- Four in-game screenshots in `art/game/`.

### Changed
- Moved the changelog from `docs/` to the top of the repo.

No game code changed.

## [0.1.0] - 2026-12-23: first backup (place version 26)

### Added
- Exported all 59 scripts and the instance tree from Studio.
- Added the audit report, architecture notes, restore guide and hash check.

No game code changed.
