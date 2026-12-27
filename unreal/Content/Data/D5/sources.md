# Disgaea 5 Complete Data Sources & Notes

All character class stats, weapons, and skills under `/workspace/hd2d-d5-data/` were extracted directly from authoritative Disgaea Wiki (Fandom) Disgaea 5: Alliance of Vengeance / Complete pages and cross-validated against the existing `rifsyretro/hd2dtesting` repository schema (`scripts/data/class_catalog.gd`). No values were fabricated.

## Primary Sources

1. **Generic Classes (47 classes: 26 Humanoids + 21 Monsters)**
   - Index: `https://disgaea.fandom.com/wiki/List_of_Disgaea_5_Classes`
   - Individual class pages (37 under `<Class>_(Disgaea_5)`, 9 Disgaea 5 debut classes under `<Class>`, and `Asagi_(Disgaea_5_Class)`):
     - Humanoids (26): `Warrior_(Disgaea_5)`, `Valkyrie_(Disgaea_5)`, `Magician_(Disgaea_5)`, `Witch_(Disgaea_5)`, `Martial_Artist_(Disgaea_5)`, `Fight_Mistress_(Disgaea_5)`, `Clergy_(Disgaea_5)`, `Cleric_(Disgaea_5)`, `Thief_(Disgaea_5)`, `Maid_(Disgaea_5)`, `Archer_(Disgaea_5)`, `Gunner_(Disgaea_5)`, `Ninja_(Disgaea_5)`, `Lady_Samurai_(Disgaea_5)`, `Armor_Knight_(Disgaea_5)`, `Magic_Knight_(Disgaea_5)`, `Celestial_Host_(Disgaea_5)`, `Celestial_Hostess_(Disgaea_5)`, `Professor_(Disgaea_5)`, `Wrestler`, `Pirate_(Disgaea_5)`, `Sage`, `Dark_Knight_(Disgaea_5)`, `Kunoichi_(Disgaea_5)`, `Sorcerer_(Disgaea_5)`, `Asagi_(Disgaea_5_Class)`
     - Monsters (21): `Prinny_(Disgaea_5)`, `Imp_(Disgaea_5)`, `Orc_(Disgaea_5)`, `Rabbit`, `Fairy`, `Sludge_(Disgaea_5)`, `Slumber_Cat_(Disgaea_5)`, `Winged_Warrior_(Disgaea_5)`, `Undead_(Disgaea_5)`, `Shroom_(Disgaea_5)`, `Flora_Beast_(Disgaea_5)`, `Felynn_(Disgaea_5)`, `Sea_Angel_(Disgaea_5)`, `Succubus_(Disgaea_5)`, `Chimera`, `Nether_Noble_(Disgaea_5)`, `Bear`, `Dragon_King`, `Nine-Tails`, `Twin_Dragon`, `Horseman_(Disgaea_5)`

2. **Weapons & Weapon Skills (9 Weapon Categories, 378 Weapons, 42 Weapon Skills)**
   - `https://disgaea.fandom.com/wiki/List_of_Disgaea_5_Weapons`

3. **Spells & Support Magic (48 Spells)**
   - `https://disgaea.fandom.com/wiki/List_of_Disgaea_5_Spells`
   - Item World Geo/Bonus utility spells (`Geo Change`, `Geo Blast`, `Bonus Change`, `Geo Warp`, `Bonus Blast`) verified from `https://disgaea.fandom.com/wiki/Sage`, `https://disgaea.fandom.com/wiki/Pirate_(Disgaea_5)`, and `https://disgaea.fandom.com/wiki/Nine-Tails`.

4. **Repository Schema Alignment**
   - `https://github.com/rifsyretro/hd2dtesting` (`scripts/data/class_catalog.gd`, `scripts/data/unit_class_data.gd`, `scripts/data/class_registry.gd`)
   - All 47 standard `class_id` values match `ClassCatalog.CLASSES` 1:1. `sol_badguy` (`category: "UNIQUE"`) is intentionally excluded from `classes_d5.json` so the Unique Class entry remains untouched.

## Authentic Disgaea 5 Details & Caveats

- **Weapon Skills per Weapon Type (42 total, not 56):** In *Disgaea 5: Alliance of Vengeance / Complete*, each of the 6 physical humanoid weapon types (Fist, Sword, Spear, Bow, Gun, Axe) has **7 weapon skills** (6 learned via Weapon Mastery levels 1, 3, 7, 15, 25, 50 + 1 ultimate Secret Scroll skill from the Old Prinny Master in Chara World requiring Mastery 50+). **Staves have 0 weapon skills in Disgaea 5** — they instead grant +1 spell range (main or sub-weapon) and scale magic spells with INT. No fictional 8th skills or Staff weapon skills were invented.
- **Rank 40 Weapons (42 per category = 378 total):** Disgaea 5 has 3 distinct Rank 40 weapons per category — `item_god_2` (stolen from Item God 2), `nether_research` (Nether Research Squad Overlord reward), and `mystery_room` (Item World Mystery Room). All 3 variants are included for all 9 categories.
- **Monster Throw (`combat.th`):** Monsters in Disgaea 5 cannot lift (`can_lift: false`), but have a bounce-throw range (`Thr` on the wiki, e.g., 4). Both `combat.th` (the official bounce-throw value) and `can_lift: false` are recorded.
- **Monster Weapon Mastery:** Monsters use `monster_phys`, `monster_mag`, and `armor` mastery keys (rather than humanoid weapon types) and include `magichange_weapon` for Magichange compatibility.
- **Spell Range & AoE:** All elemental, healing, buff, debuff, and ailment spells start at base range 1 (single-panel AoE) and scale in range with Skill Level (Lv 2, 6, 11, 21, 41, 61, 81, 91) + 1 when a Staff or Magical Monster Weapon is equipped; AoE expands up to 9 panels via the Skill Shop.
- **AoE Tile Offsets (`aoe_tiles`):** Relative `[dx, dz]` tile offsets (forward = `+z`, right = `+x`) were derived deterministically from each skill's official wiki range/shape text. For map-wide skills (e.g., Sage's Land Decimator), `aoe_shape` is `"map_wide"` with `aoe_tiles: [[0, 0]]` as a sentinel for the battle engine.
- **Non-Damaging Skills:** Buff, debuff, ailment, and utility skills use `power_grade: null` and `power_percent: null`.
