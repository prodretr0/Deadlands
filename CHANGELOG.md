# Changelog

All notable changes to the game and this repo. Newest first. "Place version" is the Studio version the entry matches.

## [Unreleased]: engineering pass (place version 62, plus the change to bots, which is not saved yet)

Full list with reasons: [fix log](docs/FIX_LOG.md).

### Added
- Two maps made in Blender with PBR textures: Coinfall (medium) and Hollow Row (big, 8 against 8).
- A painted sky and its own lighting for each map.
- Gun Game: one kill, next gun, from a pistol to the Coldparish sniper.
- Team bases, and spawns that keep a team together and away from enemies.
- The menu shows the next map and mode. Admins can pick them.
- 18 new guns. There are now 24, in six categories of four: rifles, SMGs, shotguns, snipers, pistols and duals.
- Blender models with PBR textures for every gun, and a category bar on the loadout screen.
- An intro when a player joins: a studio card, the logo building itself from blocks, and three camera shots of the hall. It can be skipped, and replayed from Settings.
- A lobby in a 3D arcade hall, with the player's own avatar holding the chosen gun. Drag to turn it.
- Models made in Blender for the panels, logo, hall and city. Sources are in `art/blender/`.
- Music for the intro and the lobby.
- Metal panels with moving light in the menu, and a matching animated HUD.
- Kill feed, death screen, scoreboard, damage direction and a crosshair that shows spread and hits.
- Combat sounds and a volume setting.
- Saved settings, loadout, stats, XP and levels.
- Touch buttons for aim, sprint and crouch.
- Joining a running round, spawn protection and bot difficulty.
- 37 unit tests and 61 match checks.
- Docs: master audit, security, performance, multiplayer test plan, fix log and production readiness.

### Changed
- The six original guns have their own names: Ashwrit, Lastcoin, Gutterbloom, Mournline, Buzzgrave and Salt & Cinder.
- The title is now DEADLANDS instead of BLOCK BLASTERS.
- Hitboxes follow crouching and sliding.
- Bots no longer fill matches. They are a testing tool, only in Studio, and off until switched on in the admin panel.
- A round needs two ready players and ends when only one is left. Teams stay even by moving the newest player.
- Hollow Row is only picked with 8 or more people in the server.
- The camera stays in front of walls, and each life starts looking into the map.
- Team Deathmatch goes to 50 on Coinfall and 75 on Hollow Row.
- Weapon models are built on each client.
- Admins are matched by user ID.
- New screenshots of the menu, loadout, both modes and the phone layout, and a new game description.

### Fixed
- Deaths that were undone, and kills that were lost, when the server froze just as someone died.
- Loadout changes mid-round, faster firing by swapping guns, and dodging kills by resetting or leaving.
- Rounds that stopped after an error, and rounds with nobody to fight.
- Overlapping buttons and tiny text on phones.

### Removed
- The grey box arena.

The numbers of the six original guns and of movement did not change.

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
