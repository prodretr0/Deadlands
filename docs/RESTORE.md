# What is in this backup, and how to restore it

Source: Studio place "Deadlands" (called "Arcade Shooter" before), place 78504500204643, built on version 62, exported 2026-12-24.

**The newest change, bots only for testing, was made in Studio but not saved when this export was taken.** The rest matches version 62. The code of version 26 itself is on the branch `backup/2026-12-23`.

## What is here

- `src/`: all 92 scripts with full source (60 active, 32 archived), in folders that match the game tree
- `manifest.json`: each script's place in the game, class, enabled state, size and SHA-256 hash
- `tree/`: one file per service, listing instances, attributes, tags, asset ids and property values that differ from the default. Services list all readable values. The pieces of the two maps are not listed one by one: `art/blender/place_maps.luau` puts them together.
- `art/blender/`: the scripts and models for the guns, the maps, the skies and the 3D menu
- `docs/`: the audit, architecture, game design, workflow and this guide
- `tools/verify.py`: checks every script against its hash

File endings show the script type:

| Ending | Type |
|---|---|
| `.luau` | ModuleScript |
| `.client.luau` | LocalScript |
| `.server.luau` | Script |
| `.run-client.luau` | Script with RunContext = Client |
| `.run-server.luau` | Script with RunContext = Server |

`init` files hold the source of a script that has other scripts inside it.

## What is not here

- **A place file.** Text cannot rebuild the place in one step. In Studio, use **File > Save to File** and keep the `.rbxl` somewhere safe. That is the full backup of the map, models and settings.
- **Asset contents.** Only the ids of images, sounds and meshes are listed. The gun, map and menu meshes and the skies are private uploads on the owner's account. Their source is in `art/blender/`.
- **Creator Dashboard settings**, such as name, icon, access, server size and avatar type (R6).
- **Some hidden properties** that scripts cannot read.
- **Live data.** Saved player data lives in the DataStore `DeadlandsPlayers` and is not copied here.

The tree leaves out the player who was signed in to Studio during the export.

## Restore the whole game

1. Open your saved `.rbxl` in Studio.
2. If you publish it as a new experience, set the avatar type to R6 in the game settings.
3. Playtest before publishing.

## Restore one script

1. Find the script in `manifest.json`. `instancePath` says where it belongs.
2. Open that script in Studio and replace its source with the file from `src/`.
3. For a missing script, create one of the listed class, with the same name, enabled state and RunContext.

Do not sync this folder into Studio with Rojo as it is. There is no Rojo project file, and syncing has not been tested.

## Check the backup

Run with Python 3 from the repo folder:

```
python tools/verify.py
```
