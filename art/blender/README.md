# Blender sources

`build_guns.py` makes the 24 guns. `build_maps.py` makes both maps and `build_skies.py` paints their skies. `build_ui.py` makes every 3D piece of the intro, the lobby and the menu panels.

| File | What |
|---|---|
| `build_guns.py` | Builds the guns and their texture sheet in Blender 5.3 |
| `deadlands_guns.glb` | All 24 guns, with the textures inside |
| `guns.json` | Size, centre, triangles, muzzle and glow colour of each gun |
| `guns_*.jpg` | Renders of each category |
| `build_maps.py` | Builds the map pieces, their textures and collision shapes, and lays out both maps |
| `deadlands_maps.glb` | All map pieces, with the textures inside |
| `maps.json` | Size and collision shapes of each piece, and where everything goes |
| `place_maps.luau` | Puts the maps together in Studio, with their lights and spawn points |
| `map_*.jpg` | Renders of both maps |
| `build_skies.py` | Paints the skies as cube maps |
| `skies_preview.jpg` | All the skies, for a quick look |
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

## The maps

```
blender --background --factory-startup --python build_maps.py -- <output folder> render blend
```

Every piece is one mesh per surface, for example `House__Plaster`, and is placed many times. That way the game loads each mesh once. The surfaces share ten sets of 512 pixel textures that repeat. Only Red's half is laid out. Blue's is the same half turned by 180 degrees, with cooler colours.

## The skies and the lighting

```
blender --background --factory-startup --python build_skies.py -- <output folder> 1024
```

Six cameras at 90 degrees, one per side of the cube, render the same scene. All three take about two minutes. The numbers that go with each sky are in `ReplicatedStorage.MapConfig`.

What the lighting is based on:

- A sky that fits, a little contrast and saturation, and a warm or cool tint suit low-poly maps: [low-poly lighting](https://devforum.roblox.com/t/low-poly-lighting/1015398), [complete guide to lighting](https://devforum.roblox.com/t/the-complete-guide-to-lighting-in-roblox-studio/1876371)
- Six cameras in Blender, and which way each side faces: [skyboxes with Blender](https://devforum.roblox.com/t/creating-custom-skyboxes-using-blender-crafting-stunning-atmospheres/3134324), [rendering skyboxes](https://devforum.roblox.com/t/rendering-skyboxes-in-studio/939151)
- The sky also colours the shade, through `EnvironmentDiffuseScale` and `EnvironmentSpecularScale`: [Roblox lighting docs](https://create.roblox.com/docs/environment/lighting)
- Lamps cast no shadows, because shadows are the expensive part of a light: [light performance](https://devforum.roblox.com/t/is-there-any-performance-difference-between-lights/3056820)

## In Roblox

The models were uploaded to the owner's account as private assets:

| Asset | ID |
|---|---|
| Deadlands UI Kit | 110006328120469 |
| Deadlands Logo Letters | 84704153801398 |
| Deadlands Guns | 79406648222934 |
| Deadlands Maps | 104199361161743 |

The skies are 18 private images, six per sky. The ids of the two in use are in `ReplicatedStorage.MapConfig`. The third is a neon night made for the old arena, and nothing uses it now:

| Side | Neon night |
|---|---|
| Front | 140419006613445 |
| Back | 79422166908053 |
| Left | 75407087252641 |
| Right | 85900548078533 |
| Up | 92313088079494 |
| Down | 136985414349364 |

The meshes the game uses are in `ReplicatedStorage.GunKit`, `ReplicatedStorage.MenuKit` and `ServerStorage.Maps`. The uploaded kit also has the letters B, O, C, K, T and R from the old title. The game and this script no longer use them.

The importer turns models around, so `StarterPlayerScripts.Kit` turns them back. For guns, the turn is part of each mesh's `Offset`.
