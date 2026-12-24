# Blender sources

`build_ui.py` makes every 3D piece of the intro, the lobby and the menu panels.

| File | What |
|---|---|
| `build_ui.py` | Builds the models in Blender 5.3 |
| `deadlands_ui.glb` | All the models |
| `deadlands_letters_DN.glb` | Only the letters D and N |
| `ui_assets.json` | Size and triangle count of each mesh |
| `preview_lobby.png`, `preview_kit.png` | Renders, for a quick look |

To rebuild them, run this. It also saves a `.blend` file. Leave out `render` to skip the pictures.

```
blender --background --factory-startup --python build_ui.py -- <output folder> render
```

One Blender unit is one stud. A mesh is named after its model and its role, for example `Cabinet__Neon`. The game picks the material and colour from the role.

## In Roblox

The models were uploaded to the owner's account as two private assets:

| Asset | ID |
|---|---|
| Deadlands UI Kit | 110006328120469 |
| Deadlands Logo Letters | 84704153801398 |

The meshes the game uses are in `ReplicatedStorage.MenuKit`. The uploaded kit also has the letters B, O, C, K, T and R from the old title. The game and this script no longer use them.

The importer turns models around, so `StarterPlayerScripts.Kit` turns them back.
