# Restoring the game from this repo

The best backup is a place file. In Studio, use **File > Save to File** and keep the `.rbxl` somewhere safe. This repo has the scripts and a description of the parts, not a place file.

## One script

1. Find it in `manifest.json`. `instancePath` says where it belongs.
2. Replace its source in Studio with the file from `src/`.
3. If it is missing, create one of the listed class with the same name. Set `RunContext` if the manifest lists one.

| File ending | Type |
|---|---|
| `.luau` | ModuleScript |
| `.client.luau` | LocalScript |
| `.server.luau` | Script |

`init` files hold the source of a script that has other scripts inside it.

## Parts

`tree/` describes what the scripts expect: the character, the guns and attachments (`ReplicatedStorage.Models`), the animation ids, the practice range and a few settings. Shapes made with Studio's union tool, such as the head and chest, are listed by size only.

`StarterCharacter` needs a folder named `Collider` with three invisible, massless cylinders 1.2 studs wide, each welded to `HumanoidRootPart`:

| Name | Studs above the ground | Used when |
|---|---|---|
| Stand | 1.3 to 5.5 | standing |
| Crouch | 1.2 to 4.2 | crouched, sliding |
| Low | 0.55 to 1.35 | lying down, climbing |

## Check the scripts

```
python tools/verify.py
```
