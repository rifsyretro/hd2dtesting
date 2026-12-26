# Sprite Pipeline Contract

This document is the drop-in contract for final Disgaea 5-style pixel art. Placeholder sheets already live at `res://assets/sprites/classes/<class_id>/` and use the same layout the runtime expects.

## Folder layout

```
res://assets/sprites/classes/<class_id>/
  front_dl.png    # facing down-left (isometric front)
  back_ul.png     # facing up-left (isometric back)
  sheet.json      # optional metadata; runtime does not require it
```

`class_id` values are snake_case roster ids: `warrior`, `valkyrie`, `magician`, `witch`, `martial_artist`, `fight_mistress`, `clergy`, `cleric`, `thief`, `maid`, `archer`, `gunner`, `ninja`, `lady_samurai`, `armor_knight`, `magic_knight`, `celestial_host`, `celestial_hostess`, `professor`, `wrestler`, `pirate`, `sage`, `dark_knight`, `kunoichi`, `sorcerer`, `asagi`, `prinny`, `imp`, `orc`, `rabbit`, `fairy`, `sludge`, `slumber_cat`, `winged_warrior`, `undead`, `shroom`, `flora_beast`, `felynn`, `sea_angel`, `succubus`, `chimera`, `nether_noble`, `bear`, `dragon_king`, `nine_tails`, `twin_dragon`, `horseman`.

## Cell and sheet geometry

| Property | Value |
| --- | --- |
| Cell size | **120 × 192 px** |
| Columns | 4 (unused cells may repeat the last frame) |
| Rows | 9 animation rows, top to bottom |
| Sheet size | **480 × 1728 px** |
| Pivot | Feet sit near the bottom of the cell; runtime uses `Sprite3D.offset = (0, 96)` so the feet meet the tile |
| Filter | Nearest-neighbor only. No anti-aliased fringe, no mipmaps |
| Background | Fully transparent |

World scale: `pixel_size ≈ 0.0092`, so a 192 px cell reads as a ~1.75 m HD-2D billboard on a 1 m tile.

## Animation rows

| Row | Name | Frames | Notes |
| --- | --- | --- | --- |
| 0 | `stand` | 1 | Neutral pose |
| 1 | `idle` | 4 | Subtle bob / cloth / ear motion |
| 2 | `walk` | 4 | Standard movement cycle |
| 3 | `dash` | 4 | Faster lean cycle (enemy AI / future dash) |
| 4 | `jump` | 4 | Crouch, air, apex, land — used on elevation hops |
| 5 | `damage` | 2 | Hit react |
| 6 | `attack` | 4 | Weapon swing / cast |
| 7 | `lift` | 2 | Humanoid lift pose (optional for monsters) |
| 8 | `throw` | 4 | Throw follow-through (optional for monsters) |

Runtime animation names match this table exactly. Missing optional rows should still exist as copies of `stand` so region math stays valid.

## Directional facing

Only **two** isometric drawings are required:

- `front_dl` — character faces **down-left**
- `back_ul` — character faces **up-left**

The other two facings are produced with `Sprite3D.flip_h`:

| Game facing | Sheet | `flip_h` |
| --- | --- | --- |
| SW (down-left) | `front_dl` | false |
| SE (down-right) | `front_dl` | true |
| NW (up-left) | `back_ul` | false |
| NE (up-right) | `back_ul` | true |

Facing is **camera-relative**. When the player presses `Q`/`E`, the camera yaw steps 90° and every unit recomputes SW/SE/NW/NE from its last world-facing vector. Draw both sheets as if the default camera looks from the south-east.

Do **not** bake left/right pairs. Keep lighting and weapon hands consistent so a horizontal flip still reads.

## Palette-swap source colors

Placeholder art (and any final art that should recolor by tier) must use this exact source palette. The shader `res://shaders/palette_swap.gdshader` remaps these RGB values; nearby anti-aliased pixels will not swap cleanly.

| Role | Hex | RGB |
| --- | --- | --- |
| Outline | `#181020` | 24, 16, 32 |
| Skin | `#F0C8A0` | 240, 200, 160 |
| Hair | `#483020` | 72, 48, 32 |
| Primary cloth | `#3A6AD4` | 58, 106, 212 |
| Secondary cloth | `#D4A03A` | 212, 160, 58 |
| Accent | `#E04060` | 224, 64, 96 |
| Metal | `#C0C8D0` | 192, 200, 208 |
| Shadow cloth | `#302438` | 48, 36, 56 |
| White | `#F8F8F0` | 248, 248, 240 |
| Dark | `#101018` | 16, 16, 24 |

Each class stores **6 tier palettes**. A palette is five hex colors, in order:

1. Primary  
2. Secondary  
3. Accent  
4. Hair  
5. Skin  

Outline, metal, white, and dark stay constant so silhouettes remain readable. Tier 1–6 names live on `UnitClassData.tier_names`.

If final art is already fully colored per tier, either:

- keep using the source palette and let the shader recolor, or
- ship per-tier sheets and bypass the shader (requires a small runtime change).

The intended path is **one pair of sheets per class + palette swap**.

## Modular layers

Every unit scene node provides:

- `Sprite3D` billboard (`BILLBOARD_FIXED_Y`, nearest filter)
- `Marker3D` named `WeaponMarker` at local `(0.28, 0.85, 0.05)` for a future weapon sprite / mesh
- Engine-drawn ground ellipse shadow (`CylinderMesh`, unshaded, alpha)

Weapons may be drawn into the body sheet for the prototype. Final art can leave the hand empty and attach a separate weapon sprite to `WeaponMarker`.

## Drop-in checklist

1. Export `front_dl.png` and `back_ul.png` at 480×1728, 120×192 cells, transparent background.
2. Use only the source palette if the class should tier-recolor.
3. Keep row order and frame counts identical.
4. Replace the files under `res://assets/sprites/classes/<class_id>/`.
5. Reimport in Godot with Filter = Nearest, Mipmaps = Off.
6. Spawn the class in `TacticalTestArena` and rotate the camera with `Q`/`E` to confirm all four facings.

Regenerate placeholders at any time with:

```bash
python3 tools/generate_sprites.py
```
