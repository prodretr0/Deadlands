# Blender sources

`build_guns.py` makes the 24 guns. `build_ui.py` makes every 3D piece of the intro, the lobby and the menu panels.

| File | What |
|---|---|
| `build_guns.py` | Builds the guns and their texture sheet in Blender 5.3 |
| `deadlands_guns.glb` | All 24 guns, with the textures inside |
| `guns.json` | Size, centre, triangles, muzzle and glow colour of each gun |
| `guns_*.jpg` | Renders of each category |
| `build_ui.py` | Builds the lobby and menu models |
| `deadlands_ui.glb` | All the models |
| `deadlands_letters_DN.glb` | Only the letters D and N |
| `ui_assets.json` | Size and triangle count of each mesh |
| `preview_lobby.png`, `preview_kit.png` | Renders, for a quick look |

To rebuild them, run this. It also saves a `.blend` file. Leave out `render` to skip the pictures.

```
blender --background --factory-startup --python build_ui.py -- <output folder> render
```

One Blender unit is one stud. A mesh is named after its model and its role, for example `Cabinet__Neon`. The game picks the material and colour from the role.

The guns work the same way:

```
blender --background --factory-startup --python build_guns.py -- <output folder> render blend
```

## The guns

Each gun is two meshes, `<Gun>__Body` and `<Gun>__Neon`, with 1,108 to 3,564 triangles together. All bodies share one sheet of colour, normal, roughness and metalness maps, 2048 pixels wide. The grip is at the origin, forward is -Z and up is +Y.

## In Roblox

The models were uploaded to the owner's account as three private assets:

| Asset | ID |
|---|---|
| Deadlands UI Kit | 110006328120469 |
| Deadlands Logo Letters | 84704153801398 |
| Deadlands Guns | 79406648222934 |

The meshes the game uses are in `ReplicatedStorage.GunKit` and `ReplicatedStorage.MenuKit`. The uploaded kit also has the letters B, O, C, K, T and R from the old title. The game and this script no longer use them.

The importer turns models around, so `StarterPlayerScripts.Kit` turns them back. For guns, the turn is part of each mesh's `Offset`.
