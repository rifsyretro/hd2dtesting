# HD-2D Disgaea Tactical Prototype

Godot 4 HD-2D tactical grid combat prototype inspired by **Disgaea 5 Complete**. The project is GDScript-only (no C# / .NET) and opens on Windows with a standard Godot 4.3+ editor.

## Requirements

- Godot **4.3 or newer** (developed and verified on 4.4.1)
- Standard build, not the .NET editor
- GL Compatibility renderer, so the project opens on typical Windows machines without a Vulkan requirement

## Open and run

1. Open Godot 4.
2. Import `project.godot`.
3. Press Play. The main scene is `res://scenes/TacticalTestArena.tscn`.

Headless validation:

```bash
godot --headless --path . --import
godot --headless --path . --script res://tests/run_tests.gd
```

## Controls

| Input | Action |
| --- | --- |
| Left click | Spawn on a tile, select a unit, confirm move / attack / lift / throw |
| Right click / Esc | Cancel move (Disgaea move-cancel) or drop a lifted unit |
| Q / E | Rotate the tactical camera 90° |
| WASD / Arrow keys | Pan the camera |
| Mouse wheel | Zoom |
| Side panel | Filter/search Humanoid, Monster, and Unique classes, pick Tier 1–6 and Team, spawn |

Quick buttons: **Spawn Sample Squad** and **Clear Units**. After selecting a unit, use **Move**, **Attack**, **Skill**, **Lift**, **Wait**, or **End Phase**. The inspector shows D5 stats, resistances, evilities, buffs/ailments, and a filterable Weapon Picker.

## Playable loop

- 16×16 elevated arena with steps, a plaza, high ledges, a jump-check peak, a Base Panel, and two Geo Panel clusters with Geo Symbols.
- Click a unit to open its Disgaea-style stat card and see BFS move range. Pathing respects **MV**, **JM**, ally pass-through, and enemy blocking.
- Hover a reachable tile for a path preview. Movement uses walk cycles and elevation hop arcs.
- Moving does not lock the turn. Cancel snaps the unit back to its pre-move tile until it attacks, throws, or waits.
- Attack uses equipped weapon range and Disgaea 5 weapon-type offense: Fist `(ATK+SPD)/2`, Bow `(ATK+HIT)/2`, Gun `(HIT+SPD)/2`, Staff `ATK`, Monster Magical `INT`, and `ATK` for Sword/Spear/Axe/Monster Physical.
- Units auto-equip a Rank-1 starter. The inspector Weapon Picker can swap any compatible weapon from the 378-item D5 database; stats use `base + floor(weapon_stat * aptitude / 100)`.
- **Skill** opens a picker of weapon skills, class unique skills, and learned spells. Cast tiles respect range, Staff `+1` spell range, and height limits; hovering previews rotated AoE footprints.
- Skills spend SP and resolve damage, healing, buffs/debuffs, ailments, and listed positional effects, with results written to the combat log.
- Humanoids and Unique characters can lift an adjacent unit and throw them up to **TH** tiles in cardinal directions. Thrown Prinnies explode. Flying units can path through occupied tiles.

## Architecture

| Path | Role |
| --- | --- |
| `data/d5/` | Disgaea 5 Complete JSON for 47 classes, 378 weapons, 234 skills, and source notes |
| `scripts/data/unit_class_data.gd` | `UnitClassData` resource with D5 aptitudes, resists, masteries, and skill IDs |
| `scripts/data/class_catalog.gd` | Loads `classes_d5.json` and keeps Unique `sol_badguy` plus visual palettes |
| `scripts/data/class_registry.gd` | Autoload registry and roster filters (All / Humanoid / Monster / Unique) |
| `scripts/data/weapon_database.gd` | `WeaponData` / `WeaponDatabase` for 9 categories and 378 weapons |
| `scripts/data/skill_database.gd` | `SkillData` / `SkillDatabase` for 234 weapon, magic, and unique skills |
| `scripts/combat/equipment.gd` | Aptitude scaling, weapon bonuses, and weapon-type offense stats |
| `scripts/combat/skill_targeting.gd` | Skill range, height checks, and rotated AoE footprints |
| `scripts/grid/pathfinder.gd` | 4-direction BFS with MV / JM / occupancy |
| `scripts/grid/tactical_grid.gd` | 3D tile blocks, picking, highlights, Geo markers |
| `scripts/combat/battle_state.gd` | Headless battle state used by the arena and tests |
| `scripts/combat/combat_rules.gd` | Attack, damage, lift/throw, Prinny explosion |
| `scripts/units/tactical_unit.gd` | Billboard sprite, palette or full-color shader, facing, animation, shadow, weapon marker |
| `scripts/data/sprite_sheet.gd` | Sheet paths, `sheet.json` color mode, optional normal maps |
| `scripts/camera/tactical_camera.gd` | 90° rotatable isometric camera |
| `scripts/arena/tactical_test_arena.gd` | Playable test arena loop |
| `shaders/palette_swap.gdshader` | Indexed tier palette swap for placeholder sheets |
| `shaders/sprite_full_color.gdshader` | Full-color billboard shader with tier tint and optional normals |
| `assets/sprites/classes/` | 120×192 sheets; painted art for all 47 standard classes plus Unique `sol_badguy` |
| `assets/portraits/unique/` | Disgaea 5-style 2D portraits for Unique characters |
| `docs/SPRITE_PIPELINE.md` | Drop-in contract for Pixel Art Designer |

## Roster

All **26 humanoid** and **21 monster** Disgaea 5 Complete generic classes are registered, including DLC humanoids Celestial Hostess, Kunoichi, and Sorcerer. A third **Unique Class** category holds named characters; **Sol Badguy** (`sol_badguy`) is the first playable Unique. Generic HP/SP/ATK/DEF/INT/RES/HIT/SPD, aptitudes, MV/JM/TH/CRT/Counter, masteries, resistances, evilities, unique skills, and learned spells load from `res://data/d5/classes_d5.json`. Higher tiers use the authentic tier names and per-tier base stats.

Unique characters can use an optional `portrait_path`. Selecting Sol Badguy in the arena shows his Disgaea 5-style 2D portrait on the HUD card.

## Sprites

All 47 standard classes — 26 humanoids and 21 monsters — plus Unique `sol_badguy` use full-color painted sheets. See `docs/SPRITE_PIPELINE.md` for the drop-in layout, `color_mode` flag, and optional normal-map hook.
