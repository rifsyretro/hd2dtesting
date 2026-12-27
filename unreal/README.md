# HD2D Tactical — Unreal Engine 5.7

C++ Unreal Engine **5.7** port of the Disgaea 5-inspired HD-2D tactical RPG. The Godot 4 project at the repository root is unchanged. Target files use `BuildSettingsVersion.V6` and `EngineIncludeOrderVersion.Latest`.

This project is written so it can run **without cooked `.uasset` / `.umap` maps**. Open `HD2DTactical.uproject`, press Play, and `ATacticalGameMode` builds the 16×16 arena, lighting, Geo Panels, camera, sprite billboards, and Slate HUD at runtime.

## Requirements

- Unreal Engine **5.7** (`EngineAssociation` 5.7; targets set `DefaultBuildSettings = BuildSettingsVersion.V6`)
- Visual Studio 2022 **17.14+** with the **Game development with C++** workload
- Windows 10/11

## Open and play

1. Keep this `unreal/` folder inside the `hd2dtesting` repository so runtime sprite loading can find `../assets/sprites/classes/` and `../assets/portraits/unique/sol_badguy.png`.
2. Right-click `unreal/HD2DTactical.uproject` → **Generate Visual Studio project files**.
3. Open the generated `.sln`, set configuration to **Development Editor**, and build `HD2DTacticalEditor`.
4. Open `HD2DTactical.uproject` in Unreal Engine 5.7.
5. If the editor asks to rebuild modules, accept.
6. Press **Play**. The default Engine Entry map is enough: GameMode spawns the tactical arena automatically.

If Play uses a different GameMode, set **World Settings → GameMode Override** to `TacticalGameMode`.

Packaged builds look for fallback copies under `unreal/Content/Sprites/` and `unreal/Content/Portraits/` if the repository `assets/` tree is not present. JSON data ships in `unreal/Content/Data/D5/` and is staged as Non-UFS.

## Controls

| Input | Action |
| --- | --- |
| Left click | Spawn, select, confirm move / attack / skill / lift / throw |
| Right click / Esc | Cancel move, drop a lifted unit, leave spawn mode |
| WASD / arrows | Pan the isometric camera |
| Q / E | Orbit the camera 90° |
| Mouse wheel | Zoom |
| Slate HUD | Roster, inspector, weapons, skills, combat log |

## What is included

- All **47** Disgaea 5 generic classes plus Unique **Sol Badguy** (48 total)
- All **378** weapons across 9 categories
- All **234** skills (42 weapon, 48 magic/support, 144 class unique)
- Aptitude stats: `base + floor(weapon * aptitude / 100)`
- Weapon-type normal attacks (Fist ATK/SPD, Bow ATK/HIT, Gun HIT/SPD, Staff/monster magic INT for skills)
- BFS movement with MV / JM / flying, ally pass-through, enemy blocking
- Move-cancel, lift & throw, Prinny radius-2 explosion
- Runtime PNG loading through `FImageUtils` / `FImage` into nearest-neighbor, no-mipmap `UTexture2D`s

Sprite sheets stay in the Godot asset folders:

```
assets/sprites/classes/<class_id>/front_dl.png
assets/sprites/classes/<class_id>/back_ul.png
assets/portraits/unique/sol_badguy.png
```

Each sheet is 480×1728, 4×9 cells of 120×192. Facings use `front_dl` / `back_ul` plus a UV flip.

## Optional Content Browser import

The game does **not** need imported assets. If you want Paper2D textures in the Content Browser:

1. Enable the Python Editor Script Plugin.
2. Run `unreal/Tools/import_sprites_ue5.py` from the editor Python console, or:

```bat
UnrealEditor-Cmd.exe HD2DTactical.uproject -ExecutePythonScript="Tools/import_sprites_ue5.py"
```

## C++ tests (Linux or Windows, no Unreal install)

From the repository root:

```bash
g++ -std=c++20 -O0 -g -Wall -I unreal/Source/HD2DTactical/Core \
  unreal/Source/HD2DTactical/Core/D5Json.cpp \
  unreal/Source/HD2DTactical/Core/D5Database.cpp \
  unreal/Source/HD2DTactical/Core/TacticalGridLogic.cpp \
  unreal/Source/HD2DTactical/Core/TacticalCombatLogic.cpp \
  unreal/Source/HD2DTactical/Core/TacticalBattle.cpp \
  unreal/Tests/test_hd2d_tactical.cpp \
  -o /tmp/test_hd2d_tactical

/tmp/test_hd2d_tactical unreal/Content/Data/D5
```

The suite checks JSON parsing, all 48 classes, 378 weapons, 234 skills, BFS pathfinding, aptitude math, weapon scaling, skill damage/resists/crits, AoE rotation, healing/buffs/ailments/push, and Lift/Throw/Prinny explosion.

## UE5 Automation tests

After building the editor target:

```bat
UnrealEditor-Cmd.exe HD2DTactical.uproject -ExecCmds="Automation RunTests HD2DTactical; Quit" -unattended -nopause -nosplash -log
```

Or in the editor: **Tools → Session Frontend → Automation**, filter `HD2DTactical`.

## Layout

| Path | Role |
| --- | --- |
| `Source/HD2DTactical/Core/` | UE-independent rules, JSON, battle state |
| `Source/HD2DTactical/Game/` | GameMode, grid, units, camera, data subsystem |
| `Source/HD2DTactical/UI/` | Pure C++ Slate HUD |
| `Content/Data/D5/` | Verified Disgaea 5 JSON + `sources.md` |
| `Tests/test_hd2d_tactical.cpp` | Standalone `g++` suite |
| `Tools/import_sprites_ue5.py` | Optional editor importer |
