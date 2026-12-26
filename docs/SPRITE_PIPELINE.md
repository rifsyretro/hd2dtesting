# Sprite Pipeline Contract

This document is the drop-in contract for final Disgaea 5-style pixel art. Painted sheets live at `res://assets/sprites/classes/<class_id>/` and use the same layout the runtime expects.

Batch 1 (`warrior`, `valkyrie`, `magician`, `cleric`, `archer`, `prinny`), Batch 2 (`witch`, `martial_artist`, `fight_mistress`, `clergy`, `thief`, `maid`, `gunner`), Batch 3 (`ninja`, `lady_samurai`, `armor_knight`, `magic_knight`), Batch 4 (`celestial_host`, `celestial_hostess`, `professor`, `wrestler`, `pirate`), Batch 5 (`sage`, `dark_knight`, `kunoichi`, `sorcerer`, `asagi`), Batch 6 (`imp`, `orc`, `rabbit`, `fairy`, `sludge`), Batch 7 (`slumber_cat`, `winged_warrior`, `undead`, `shroom`, `flora_beast`), Batch 8 (`felynn`, `sea_angel`, `succubus`, `chimera`, `nether_noble`), Batch 9 (`bear`, `dragon_king`, `nine_tails`, `twin_dragon`, `horseman`), and Unique `sol_badguy` ship **full-color cel-shaded** sheets. All 47 standard classes — 26 humanoids and 21 monsters — plus the Unique class are painted.

## Folder layout

```
res://assets/sprites/classes/<class_id>/
  front_dl.png      # facing down-left (isometric front)
  back_ul.png       # facing up-left (isometric back)
  sheet.json        # metadata; set color_mode for painted sheets
  front_dl_n.png    # optional sprite normal map, same geometry as front_dl
  back_ul_n.png     # optional sprite normal map, same geometry as back_ul
```

`class_id` values are snake_case roster ids: `warrior`, `valkyrie`, `magician`, `witch`, `martial_artist`, `fight_mistress`, `clergy`, `cleric`, `thief`, `maid`, `archer`, `gunner`, `ninja`, `lady_samurai`, `armor_knight`, `magic_knight`, `celestial_host`, `celestial_hostess`, `professor`, `wrestler`, `pirate`, `sage`, `dark_knight`, `kunoichi`, `sorcerer`, `asagi`, `prinny`, `imp`, `orc`, `rabbit`, `fairy`, `sludge`, `slumber_cat`, `winged_warrior`, `undead`, `shroom`, `flora_beast`, `felynn`, `sea_angel`, `succubus`, `chimera`, `nether_noble`, `bear`, `dragon_king`, `nine_tails`, `twin_dragon`, `horseman`, `sol_badguy`.

Unique named characters also live under this sprite folder. Optional 2D portraits go in `res://assets/portraits/unique/<class_id>.png` and are referenced from `UnitClassData.portrait_path`.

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

## Color modes

`sheet.json` selects the billboard material:

| `color_mode` | Art | Shader |
| --- | --- | --- |
| omitted or `"indexed"` | Exact 10-color source palette | `res://shaders/palette_swap.gdshader` |
| `"full_color"` | Painted / cel-shaded RGBA | `res://shaders/sprite_full_color.gdshader` |

If `color_mode` is missing, the runtime samples the sheet. More than 32 unique opaque colors is treated as `full_color`; otherwise the class stays on the indexed palette swap.

Example for a painted class:

```json
{
  "class_id": "warrior",
  "cell_w": 120,
  "cell_h": 192,
  "columns": 4,
  "color_mode": "full_color",
  "filter": "nearest",
  "directions": ["front_dl", "back_ul"]
}
```

### Full-color sheets

Painted sheets **must not** go through the 10-color palette swap. Nearby cel-shaded pixels would remap incorrectly and destroy the original art.

- Tier 1 draws the source pixels unchanged, with nearest-neighbor filtering, no mipmaps, and alpha discard so edges stay crisp.
- Tiers 2–6 apply a small hue / saturation / value shift in `sprite_full_color.gdshader` so ranks stay distinguishable without replacing the painted colors.
- Enemy team tint and damage flash still apply.
- Billboard units keep the HD-2D ground contact shadow, and the sprite quad can cast a directional shadow onto the arena.

Import painted PNGs with **Filter = Nearest**, **Mipmaps = Off**, and **Fix Alpha Border = Off** so transparent edges do not pick up a dark fringe.

### Indexed palette-swap source colors

Placeholder art (and any final art that should recolor by exact palette) must use this source palette. The shader `res://shaders/palette_swap.gdshader` remaps these RGB values; nearby anti-aliased pixels will not swap cleanly.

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

Indexed sheets remain available for any future class that still uses the source palette. `tools/generate_sprites.py` skips any class whose `sheet.json` already declares `"color_mode": "full_color"`.

## Optional sprite normal maps

Both billboard shaders expose:

- `normal_texture` — tangent-space normal map, same UVs / sheet layout as the albedo sheet
- `use_normal_map` — defaults to `false`

When no normal map is assigned, lighting from the normal slot stays **flat / disabled** and the albedo is unchanged. Drop in Octopath / Triangle Strategy-style maps later as:

- `front_dl_n.png` and `back_ul_n.png` beside the color sheets, or
- `sheet.json` fields `"normal_front_dl"` and `"normal_back_ul"` (filename or `res://` path)

When a normal map is present, the shader applies a wrapped directional light so the sprite can pick up HD-2D form lighting without changing the sheet geometry.

## Modular layers

Every unit scene node provides:

- `Sprite3D` billboard (`BILLBOARD_FIXED_Y`, nearest filter)
- `Marker3D` named `WeaponMarker` at local `(0.28, 0.85, 0.05)` for a future weapon sprite / mesh
- Engine-drawn ground ellipse shadow (`CylinderMesh`, unshaded, alpha)

Weapons may be drawn into the body sheet for the prototype. Final art can leave the hand empty and attach a separate weapon sprite to `WeaponMarker`.

## Drop-in checklist

1. Export `front_dl.png` and `back_ul.png` at 480×1728, 120×192 cells, transparent background.
2. Set `"color_mode": "full_color"` in `sheet.json` for painted sheets. Use the source palette only when the class should keep indexed tier recoloring.
3. Keep row order and frame counts identical.
4. Replace the files under `res://assets/sprites/classes/<class_id>/`.
5. Reimport in Godot with Filter = Nearest, Mipmaps = Off. For full-color sheets, also disable Fix Alpha Border.
6. Optionally add `front_dl_n.png` / `back_ul_n.png` normal maps with the same layout.
7. Spawn the class in `TacticalTestArena` and rotate the camera with `Q`/`E` to confirm all four facings.

Regenerate indexed placeholder sheets for any class that is not yet marked `full_color` with:

```bash
python3 tools/generate_sprites.py
```

Capture the batch-1 showcase from the arena with:

```bash
godot --path . --script res://tools/capture_batch1_showcase.gd
```

Capture the batch-2 showcase from the arena with:

```bash
godot --path . --script res://tools/capture_batch2_showcase.gd
```

Capture the batch-3 showcase from the arena with:

```bash
godot --path . --script res://tools/capture_batch3_showcase.gd
```

Capture the batch-4 showcase from the arena with:

```bash
godot --path . --script res://tools/capture_batch4_showcase.gd
```

Capture the batch-5 showcase from the arena with:

```bash
godot --path . --script res://tools/capture_batch5_showcase.gd
```

Capture the batch-6 showcase from the arena with:

```bash
godot --path . --script res://tools/capture_batch6_showcase.gd
```

Capture the batch-7 showcase from the arena with:

```bash
godot --path . --script res://tools/capture_batch7_showcase.gd
```

Capture the batch-8 showcase from the arena with:

```bash
godot --path . --script res://tools/capture_batch8_showcase.gd
```

Capture the batch-9 showcase from the arena with:

```bash
godot --path . --script res://tools/capture_batch9_showcase.gd
```
