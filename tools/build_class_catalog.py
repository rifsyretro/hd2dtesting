#!/usr/bin/env python3
"""Build scripts/data/class_catalog.gd from scraped Disgaea 5 class stats."""

from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = Path("/tmp/d5_classes.json")
OUT = ROOT / "scripts" / "data" / "class_catalog.gd"

# display_name, id, category, weapon_forte, attack_range, role, evility, evility_desc, palettes
META = {
    "Warrior": ("warrior", "HUMANOID", "Sword", 1, "Frontline physical fighter with balanced HP, ATK, and DEF.", "Wild Cry", "Increase stats by 15% per adjacent enemy.",
                [["#3d6fd6", "#d4a24a", "#c43c4a", "#4a3020", "#f0c8a0"], ["#2f5bb8", "#e0b85a", "#d44858", "#3a2418", "#f0c8a0"], ["#244a9a", "#f0c868", "#e05060", "#2c1c12", "#f0c8a0"], ["#1c3c80", "#f4d878", "#f06070", "#241810", "#f0c8a0"], ["#142e66", "#ffe090", "#ff7080", "#1c120c", "#f0c8a0"], ["#0e224c", "#fff0b0", "#ff90a0", "#140c08", "#f0c8a0"]]),
    "Valkyrie": ("valkyrie", "HUMANOID", "Spear", 1, "Female frontliner who grows stronger the farther she moves.", "Assault Attack", "Increase damage dealt by 10% per panel moved.",
                [["#d45a8a", "#f0d070", "#7ad0ff", "#6a3040", "#f0c8a0"], ["#c44878", "#f4d880", "#8ad8ff", "#5a2838", "#f0c8a0"], ["#b03868", "#f8e090", "#9ae0ff", "#4a2030", "#f0c8a0"], ["#982858", "#fce8a0", "#aae8ff", "#3a1828", "#f0c8a0"], ["#801848", "#fff0b8", "#baf0ff", "#2c1220", "#f0c8a0"], ["#681038", "#fff8d0", "#d0f8ff", "#200c18", "#f0c8a0"]]),
    "Magician": ("magician", "HUMANOID", "Staff", 3, "Glass-cannon mage with high INT and SP.", "Magic Bundle", "Special skill power +30%, but 50% more SP used.",
                [["#5a3cb0", "#d0c070", "#f0e8c0", "#2a2040", "#f0c8a0"], ["#4c3098", "#dcc880", "#f4ecd0", "#221838", "#f0c8a0"], ["#3e2680", "#e8d090", "#f8f0dc", "#1c1430", "#f0c8a0"], ["#321e6c", "#f0d8a0", "#fcf4e4", "#161028", "#f0c8a0"], ["#261658", "#f8e4b4", "#fff8ec", "#100c20", "#f0c8a0"], ["#1c1044", "#fff0cc", "#ffffff", "#0c0818", "#f0c8a0"]]),
    "Witch": ("witch", "HUMANOID", "Staff", 3, "Efficient elemental mage who conserves SP.", "Magic Moderation", "Special skills use 50% less SP.",
                [["#c04070", "#70d0a0", "#f0d060", "#402030", "#f0c8a0"], ["#b03464", "#80d8a8", "#f4d870", "#381c2c", "#f0c8a0"], ["#a02858", "#90e0b0", "#f8e080", "#301828", "#f0c8a0"], ["#8c204c", "#a0e8b8", "#fce890", "#281420", "#f0c8a0"], ["#781840", "#b0f0c0", "#fff0a0", "#201018", "#f0c8a0"], ["#641034", "#c0f8c8", "#fff8b8", "#180c14", "#f0c8a0"]]),
    "Martial Artist": ("martial_artist", "HUMANOID", "Fist", 1, "High-counter brawler with strong SPD and crits.", "Fury", "Increase ATK by 25% per counterattack.",
                [["#d07030", "#f0e0c0", "#c03030", "#2a2018", "#f0c8a0"], ["#c06028", "#f4e8cc", "#d03838", "#241c14", "#f0c8a0"], ["#b05020", "#f8f0d8", "#e04040", "#1e1810", "#f0c8a0"], ["#984018", "#fcf4e0", "#e84848", "#18140c", "#f0c8a0"], ["#803410", "#fff8e8", "#f05050", "#141008", "#f0c8a0"], ["#68280c", "#ffffff", "#f86868", "#100c08", "#f0c8a0"]]),
    "Fight Mistress": ("fight_mistress", "HUMANOID", "Fist", 1, "Mobile fist fighter who converts movement into evasion.", "Rapid Movement", "Increase evasion by 3% per panel moved (max 64%).",
                [["#e07090", "#f0d0e0", "#70c0f0", "#503040", "#f0c8a0"], ["#d06080", "#f4d8e8", "#80c8f4", "#482838", "#f0c8a0"], ["#c05070", "#f8e0ec", "#90d0f8", "#402030", "#f0c8a0"], ["#a84060", "#fce8f0", "#a0d8fc", "#381828", "#f0c8a0"], ["#903050", "#fff0f4", "#b0e0ff", "#301420", "#f0c8a0"], ["#782440", "#fff8f8", "#c8ecff", "#281018", "#f0c8a0"]]),
    "Clergy": ("clergy", "HUMANOID", "Staff", 3, "Male healer who also handles spears.", "Medical Heal", "Cure all ailments when using healing magic.",
                [["#e8e0c8", "#d0b050", "#70a0e0", "#4a4030", "#f0c8a0"], ["#ece6d0", "#d8b860", "#80a8e8", "#403828", "#f0c8a0"], ["#f0ead8", "#e0c070", "#90b0f0", "#383020", "#f0c8a0"], ["#f4eee0", "#e8c880", "#a0b8f4", "#302818", "#f0c8a0"], ["#f8f2e8", "#f0d090", "#b0c0f8", "#282014", "#f0c8a0"], ["#fcf8f0", "#f8d8a0", "#c0c8fc", "#20180c", "#f0c8a0"]]),
    "Cleric": ("cleric", "HUMANOID", "Staff", 3, "Dedicated healer with strong RES and support magic.", "Expert Hands", "Increase the effect of healing magic by 100%.",
                [["#f0d0e0", "#f0c060", "#90d0f0", "#604050", "#f0c8a0"], ["#f4d8e6", "#f4c870", "#a0d8f4", "#583848", "#f0c8a0"], ["#f8e0ec", "#f8d080", "#b0e0f8", "#503040", "#f0c8a0"], ["#fce8f0", "#fcd890", "#c0e8fc", "#482838", "#f0c8a0"], ["#fff0f4", "#ffe0a0", "#d0f0ff", "#402030", "#f0c8a0"], ["#fff8f8", "#ffe8b0", "#e0f8ff", "#381828", "#f0c8a0"]]),
    "Thief": ("thief", "HUMANOID", "Gun", 5, "Fast scout with high SPD, crit, and movement.", "Thief Skills", "Multiply the success rate of stealing by 2.",
                [["#3a6a4a", "#c0a050", "#d0d0d0", "#2a2018", "#f0c8a0"], ["#325c40", "#c8a860", "#d8d8d8", "#241c14", "#f0c8a0"], ["#2a4e36", "#d0b070", "#e0e0e0", "#1e1810", "#f0c8a0"], ["#22402c", "#d8b880", "#e8e8e8", "#18140c", "#f0c8a0"], ["#1a3222", "#e0c090", "#f0f0f0", "#141008", "#f0c8a0"], ["#122418", "#e8c8a0", "#f8f8f8", "#100c08", "#f0c8a0"]]),
    "Maid": ("maid", "HUMANOID", "Gun", 5, "Support gunner with reliable HIT and utility.", "Efficient Work", "Once per turn, use an item after completing actions.",
                [["#2a2a38", "#f0f0f0", "#d05070", "#3a2830", "#f0c8a0"], ["#242430", "#f4f4f4", "#d86080", "#34242c", "#f0c8a0"], ["#1e1e28", "#f8f8f8", "#e07090", "#2e2028", "#f0c8a0"], ["#181820", "#fcfcfc", "#e880a0", "#281c24", "#f0c8a0"], ["#121218", "#ffffff", "#f090b0", "#221820", "#f0c8a0"], ["#0c0c10", "#ffffff", "#f8a0c0", "#1c141c", "#f0c8a0"]]),
    "Archer": ("archer", "HUMANOID", "Bow", 4, "Ranged specialist with high HIT and support fire.", "Support Attack", "Attack an enemy in range when an ally attacks it.",
                [["#3d8a4a", "#d0b060", "#c07040", "#3a3020", "#f0c8a0"], ["#347a40", "#d8b870", "#c88050", "#342c1c", "#f0c8a0"], ["#2c6a36", "#e0c080", "#d09060", "#2e2818", "#f0c8a0"], ["#245a2c", "#e8c890", "#d8a070", "#282414", "#f0c8a0"], ["#1c4a22", "#f0d0a0", "#e0b080", "#222010", "#f0c8a0"], ["#143a18", "#f8d8b0", "#e8c090", "#1c1c0c", "#f0c8a0"]]),
    "Gunner": ("gunner", "HUMANOID", "Gun", 5, "Long-range marksman who sets up ally accuracy.", "Assist", "Registered attacks give subsequent allies 100% accuracy.",
                [["#4a5a78", "#c0c8d0", "#d08040", "#2a2830", "#f0c8a0"], ["#40506c", "#c8d0d8", "#d89050", "#24242c", "#f0c8a0"], ["#364660", "#d0d8e0", "#e0a060", "#1e2028", "#f0c8a0"], ["#2c3c54", "#d8e0e8", "#e8b070", "#181c24", "#f0c8a0"], ["#223248", "#e0e8f0", "#f0c080", "#141820", "#f0c8a0"], ["#18283c", "#e8f0f8", "#f8d090", "#10141c", "#f0c8a0"]]),
    "Ninja": ("ninja", "HUMANOID", "Sword", 1, "High-mobility assassin with exceptional crit and jump.", "Mirage", "Increase evasion by 50% when attacked from an adjacent panel.",
                [["#2a3048", "#c04050", "#d0d0d8", "#1a1820", "#f0c8a0"], ["#242a40", "#c85060", "#d8d8e0", "#16141c", "#f0c8a0"], ["#1e2438", "#d06070", "#e0e0e8", "#121018", "#f0c8a0"], ["#181e30", "#d87080", "#e8e8f0", "#0e0c14", "#f0c8a0"], ["#121828", "#e08090", "#f0f0f8", "#0a0810", "#f0c8a0"], ["#0c1220", "#e890a0", "#f8f8ff", "#08060c", "#f0c8a0"]]),
    "Lady Samurai": ("lady_samurai", "HUMANOID", "Sword", 1, "Disciplined swordswoman who punishes single targets.", "Bushido", "Increase damage dealt by 50% when attacking a single unit.",
                [["#c04050", "#f0e0c0", "#d0d0d8", "#2a1818", "#f0c8a0"], ["#b03848", "#f4e8cc", "#d8d8e0", "#241414", "#f0c8a0"], ["#a03040", "#f8f0d8", "#e0e0e8", "#1e1010", "#f0c8a0"], ["#8c2838", "#fcf4e0", "#e8e8f0", "#180c0c", "#f0c8a0"], ["#782030", "#fff8e8", "#f0f0f8", "#140808", "#f0c8a0"], ["#641828", "#ffffff", "#f8f8ff", "#100404", "#f0c8a0"]]),
    "Armor Knight": ("armor_knight", "HUMANOID", "Spear", 1, "Walking fortress with huge DEF and low SPD.", "Hero's Shield", "When defending, protect ally units from attacks.",
                [["#c0c8d0", "#d05060", "#70a0e0", "#3a3030", "#f0c8a0"], ["#b0c0c8", "#c84858", "#68a8e8", "#342c2c", "#f0c8a0"], ["#90c090", "#40a060", "#70c090", "#2c342c", "#f0c8a0"], ["#80b0d0", "#4080c0", "#80c0e0", "#2c3038", "#f0c8a0"], ["#d07070", "#c04040", "#e08080", "#382828", "#f0c8a0"], ["#e8e8f0", "#c0c0d0", "#f0f0ff", "#303038", "#f0c8a0"]]),
    "Magic Knight": ("magic_knight", "HUMANOID", "Sword", 1, "Hybrid fighter mixing swordplay and elemental magic.", "Elemental Force", "Reflect elemental resistance values onto elemental attacks.",
                [["#5060b0", "#d0c070", "#e07090", "#2a2840", "#f0c8a0"], ["#4858a4", "#d8c880", "#e880a0", "#242438", "#f0c8a0"], ["#405098", "#e0d090", "#f090b0", "#1e2030", "#f0c8a0"], ["#38488c", "#e8d8a0", "#f8a0c0", "#181c28", "#f0c8a0"], ["#304080", "#f0e0b0", "#ffb0d0", "#141824", "#f0c8a0"], ["#283874", "#f8e8c0", "#ffc0e0", "#101420", "#f0c8a0"]]),
    "Celestial Host": ("celestial_host", "HUMANOID", "Sword", 1, "Flying angel who buffs adjacent allies.", "Angel Song", "Increase ATK of adjacent ally units by 25%.",
                [["#f0f0f8", "#f0d060", "#80c0f0", "#d0c8a0", "#f0c8a0"], ["#e8eef8", "#f4d870", "#90c8f4", "#c8c098", "#f0c8a0"], ["#e0ecf8", "#f8e080", "#a0d0f8", "#c0b890", "#f0c8a0"], ["#d8eaf8", "#fce890", "#b0d8fc", "#b8b088", "#f0c8a0"], ["#d0e8f8", "#fff0a0", "#c0e0ff", "#b0a880", "#f0c8a0"], ["#c8e6f8", "#fff8b0", "#d0e8ff", "#a8a078", "#f0c8a0"]]),
    "Celestial Hostess": ("celestial_hostess", "HUMANOID", "Bow", 4, "Flying angel who shields nearby allies.", "Angel Protection", "Decrease damage taken by ally units within 3 panels by 5% (max 30%).",
                [["#f8e8f0", "#f0d070", "#90d0f0", "#e0c8b0", "#f0c8a0"], ["#f4e0ea", "#f4d880", "#a0d8f4", "#d8c0a8", "#f0c8a0"], ["#f0d8e4", "#f8e090", "#b0e0f8", "#d0b8a0", "#f0c8a0"], ["#ecd0de", "#fce8a0", "#c0e8fc", "#c8b098", "#f0c8a0"], ["#e8c8d8", "#fff0b0", "#d0f0ff", "#c0a890", "#f0c8a0"], ["#e4c0d2", "#fff8c0", "#e0f8ff", "#b8a088", "#f0c8a0"]]),
    "Professor": ("professor", "HUMANOID", "Staff", 3, "Support scholar with huge INT, HIT, and buffs.", "Medical Insertion", "Multiply the effect of support magic by 2.",
                [["#e8e8f0", "#70a0d0", "#d05070", "#3a3040", "#f0c8a0"], ["#e0e0ea", "#80a8d8", "#d86080", "#342c38", "#f0c8a0"], ["#d8d8e4", "#90b0e0", "#e07090", "#2e2830", "#f0c8a0"], ["#d0d0de", "#a0b8e8", "#e880a0", "#282428", "#f0c8a0"], ["#c8c8d8", "#b0c0f0", "#f090b0", "#222024", "#f0c8a0"], ["#c0c0d2", "#c0c8f8", "#f8a0c0", "#1c1c20", "#f0c8a0"]]),
    "Wrestler": ("wrestler", "HUMANOID", "Fist", 1, "Heavy grappler with huge HP, ATK, and throw range.", "Pro Tosser", "A throw without moving does not count as an action.",
                [["#d04040", "#f0d060", "#303040", "#2a2018", "#f0c8a0"], ["#c83838", "#f4d870", "#383848", "#241c14", "#f0c8a0"], ["#c03030", "#f8e080", "#404050", "#1e1810", "#f0c8a0"], ["#b02828", "#fce890", "#484858", "#18140c", "#f0c8a0"], ["#a02020", "#fff0a0", "#505060", "#141008", "#f0c8a0"], ["#901818", "#fff8b0", "#585868", "#100c08", "#f0c8a0"]]),
    "Pirate": ("pirate", "HUMANOID", "Gun", 5, "Mobile gunner who hits harder from farther away.", "Acceleration Shot", "Increase damage by 15% per panel between unit and target.",
                [["#3a4a78", "#d0b050", "#c04040", "#2a2018", "#f0c8a0"], ["#344270", "#d8b860", "#c85050", "#241c14", "#f0c8a0"], ["#2e3a68", "#e0c070", "#d06060", "#1e1810", "#f0c8a0"], ["#283260", "#e8c880", "#d87070", "#18140c", "#f0c8a0"], ["#222a58", "#f0d090", "#e08080", "#141008", "#f0c8a0"], ["#1c2250", "#f8d8a0", "#e89090", "#100c08", "#f0c8a0"]]),
    "Sage": ("sage", "HUMANOID", "Staff", 3, "Elite mage who scales damage with the number of targets.", "Mass Blaster", "Increase damage dealt by 10% per target hit.",
                [["#7050b0", "#f0d070", "#90e0d0", "#3a2850", "#f0c8a0"], ["#6848a4", "#f4d880", "#a0e8d8", "#342448", "#f0c8a0"], ["#604098", "#f8e090", "#b0f0e0", "#2e2040", "#f0c8a0"], ["#58388c", "#fce8a0", "#c0f8e8", "#281c38", "#f0c8a0"], ["#503080", "#fff0b0", "#d0fff0", "#221830", "#f0c8a0"], ["#482874", "#fff8c0", "#e0fff8", "#1c1428", "#f0c8a0"]]),
    "Dark Knight": ("dark_knight", "HUMANOID", "Sword", 1, "Brutal melee knight with huge ATK/DEF and 0% crit.", "Ripple Impact", "Adjacent attacks also damage enemies adjacent to the target.",
                [["#2a2438", "#c04050", "#d0d0d8", "#1a1420", "#f0c8a0"], ["#242030", "#c85060", "#d8d8e0", "#16101c", "#f0c8a0"], ["#1e1c28", "#d06070", "#e0e0e8", "#120c18", "#f0c8a0"], ["#181820", "#d87080", "#e8e8f0", "#0e0814", "#f0c8a0"], ["#121418", "#e08090", "#f0f0f8", "#0a0410", "#f0c8a0"], ["#0c1010", "#e890a0", "#f8f8ff", "#08020c", "#f0c8a0"]]),
    "Kunoichi": ("kunoichi", "HUMANOID", "Sword", 1, "Female ninja with extreme jump and crit.", "Flame Haze", "When an attack targets over 2 units, evasion becomes 50%.",
                [["#8a3058", "#f0c070", "#d0d0d8", "#2a1820", "#f0c8a0"], ["#7c2c50", "#f4c880", "#d8d8e0", "#24141c", "#f0c8a0"], ["#6e2848", "#f8d090", "#e0e0e8", "#1e1018", "#f0c8a0"], ["#602440", "#fcd8a0", "#e8e8f0", "#180c14", "#f0c8a0"], ["#522038", "#ffe0b0", "#f0f0f8", "#140810", "#f0c8a0"], ["#441c30", "#ffe8c0", "#f8f8ff", "#10040c", "#f0c8a0"]]),
    "Sorcerer": ("sorcerer", "HUMANOID", "Staff", 3, "Dark mage who amplifies damage taken by enemies.", "Cursed Dance", "Increase damage enemy units on the map take by 3%.",
                [["#4a2868", "#c070d0", "#f0d060", "#2a1838", "#f0c8a0"], ["#422460", "#c880d8", "#f4d870", "#241430", "#f0c8a0"], ["#3a2058", "#d090e0", "#f8e080", "#1e1028", "#f0c8a0"], ["#321c50", "#d8a0e8", "#fce890", "#180c20", "#f0c8a0"], ["#2a1848", "#e0b0f0", "#fff0a0", "#140818", "#f0c8a0"], ["#221440", "#e8c0f8", "#fff8b0", "#100410", "#f0c8a0"]]),
    "Asagi": ("asagi", "HUMANOID", "Gun", 5, "Unstable gunner whose unique evility shifts each turn.", "Unstable Settings", "Evility randomly changes every turn.",
                [["#d05080", "#f0e0c0", "#70c0f0", "#4a2838", "#f0c8a0"], ["#c44874", "#f4e8cc", "#80c8f4", "#422430", "#f0c8a0"], ["#b84068", "#f8f0d8", "#90d0f8", "#3a2028", "#f0c8a0"], ["#a8385c", "#fcf4e0", "#a0d8fc", "#321c20", "#f0c8a0"], ["#983050", "#fff8e8", "#b0e0ff", "#2a1818", "#f0c8a0"], ["#882844", "#ffffff", "#c0e8ff", "#221410", "#f0c8a0"]]),
    "Prinny": ("prinny", "MONSTER", "Monster Physical", 1, "Expendable penguin soldier that explodes when thrown.", "Explosive Body", "Explode when thrown, dealing 50% of current HP in a radius of 2.",
                [["#3d7ad6", "#f0d050", "#e05050", "#2a4060", "#f0f0f0"], ["#3470c8", "#f4d860", "#e86060", "#243858", "#f0f0f0"], ["#2c66ba", "#f8e070", "#f07070", "#1e3050", "#f0f0f0"], ["#245cac", "#fce880", "#f88080", "#182848", "#f0f0f0"], ["#1c529e", "#fff090", "#ff9090", "#122040", "#f0f0f0"], ["#144890", "#fff8a0", "#ffa0a0", "#0c1838", "#f0f0f0"]]),
    "Imp": ("imp", "MONSTER", "Monster Physical", 1, "Flying trickster that bullies weaker foes.", "Bullying", "Increase damage dealt to lower-level enemies by 30%.",
                [["#d05040", "#f0c050", "#403050", "#4a2020", "#e07060"], ["#c44838", "#f4c860", "#483858", "#421c1c", "#e07868"], ["#b84030", "#f8d070", "#504060", "#3a1818", "#e08070"], ["#a83828", "#fcd880", "#584868", "#321414", "#e08878"], ["#983020", "#ffe090", "#605070", "#2a1010", "#e09080"], ["#882818", "#ffe8a0", "#685878", "#220c0c", "#e09888"]]),
    "Orc": ("orc", "MONSTER", "Monster Physical", 1, "Pack fighter who grows stronger near allies.", "Group Strategy", "Increase stats by 5% per ally within 2 panels.",
                [["#4a8a3a", "#c0a050", "#d0d0d0", "#2a3a20", "#6aaa50"], ["#407c34", "#c8a860", "#d8d8d8", "#24341c", "#64a24a"], ["#366e2e", "#d0b070", "#e0e0e0", "#1e2e18", "#5e9a44"], ["#2c6028", "#d8b880", "#e8e8e8", "#182814", "#58923e"], ["#225222", "#e0c090", "#f0f0f0", "#122210", "#528a38"], ["#18441c", "#e8c8a0", "#f8f8f8", "#0c1c0c", "#4c8232"]]),
    "Rabbit": ("rabbit", "MONSTER", "Monster Physical", 1, "High-jump scout that punishes attacks from above.", "Benefits of Gaea", "Increase damage dealt by 30% when attacking from higher elevation.",
                [["#f0f0f0", "#f0a0b0", "#d05060", "#d0c8c0", "#f8f8f8"], ["#e8e8e8", "#f4a8b8", "#d86070", "#c8c0b8", "#f4f4f4"], ["#e0e0e0", "#f8b0c0", "#e07080", "#c0b8b0", "#f0f0f0"], ["#d8d8d8", "#fcb8c8", "#e88090", "#b8b0a8", "#ececec"], ["#d0d0d0", "#ffc0d0", "#f090a0", "#b0a8a0", "#e8e8e8"], ["#c8c8c8", "#ffc8d8", "#f8a0b0", "#a8a098", "#e4e4e4"]]),
    "Fairy": ("fairy", "MONSTER", "Monster Magical", 3, "Tiny flying mage that regenerates SP.", "Magic Creation", "Recover 10% SP at the end of the turn.",
                [["#f0d070", "#90e0f0", "#f0a0d0", "#d0b060", "#f0c8a0"], ["#f4d880", "#a0e8f4", "#f4a8d8", "#c8a858", "#f0c8a0"], ["#f8e090", "#b0f0f8", "#f8b0e0", "#c0a050", "#f0c8a0"], ["#fce8a0", "#c0f8fc", "#fcb8e8", "#b89848", "#f0c8a0"], ["#fff0b0", "#d0ffff", "#ffc0f0", "#b09040", "#f0c8a0"], ["#fff8c0", "#e0ffff", "#ffc8f8", "#a88838", "#f0c8a0"]]),
    "Sludge": ("sludge", "MONSTER", "Monster Physical", 1, "Slow blob with enormous DEF and throw range.", "Gel Body", "Decrease non-elemental damage taken by 50%.",
                [["#40b050", "#d0f070", "#206030", "#208040", "#50c060"], ["#d05040", "#f0a070", "#802020", "#a03028", "#e06050"], ["#4070d0", "#80b0f0", "#203080", "#3050a0", "#5080e0"], ["#d0a040", "#f0d080", "#806020", "#a07828", "#e0b050"], ["#808890", "#c0c8d0", "#404850", "#606870", "#9098a0"], ["#303038", "#707078", "#101014", "#202028", "#404048"]]),
    "Slumber Cat": ("slumber_cat", "MONSTER", "Monster Physical", 1, "Sleepy feline with high SPD and humanoid resistance.", "Weakening Aura", "Decrease damage taken from humanoid units by 30%.",
                [["#d0a060", "#f0e0c0", "#c07040", "#8a6030", "#e0b070"], ["#c89858", "#f4e8cc", "#c88050", "#7c582c", "#d8a868"], ["#c09050", "#f8f0d8", "#d09060", "#6e5028", "#d0a060"], ["#b88848", "#fcf4e0", "#d8a070", "#604824", "#c89858"], ["#b08040", "#fff8e8", "#e0b080", "#524020", "#c09050"], ["#a87838", "#ffffff", "#e8c090", "#44381c", "#b88848"]]),
    "Winged Warrior": ("winged_warrior", "MONSTER", "Monster Physical", 2, "Flying insect lancer with unmatched movement.", "Spreading Miasma", "Increase ailment and stat-drop chance against enemies on the map by 30%.",
                [["#7050a0", "#d0a0e0", "#f0d060", "#403060", "#8060b0"], ["#684898", "#d8a8e8", "#f4d870", "#3a2c58", "#7858a8"], ["#604090", "#e0b0f0", "#f8e080", "#342850", "#7050a0"], ["#583888", "#e8b8f8", "#fce890", "#2e2448", "#684898"], ["#503080", "#f0c0ff", "#fff0a0", "#282040", "#604090"], ["#482878", "#f8c8ff", "#fff8b0", "#221c38", "#583888"]]),
    "Undead": ("undead", "MONSTER", "Monster Physical", 1, "Durable corpse that heals by dealing damage.", "Predation", "When dealing damage with attacks, recover 10% HP.",
                [["#6a7a58", "#c0c8b0", "#d0d0c0", "#3a4030", "#c8d0b8"], ["#627252", "#c8d0b8", "#d8d8c8", "#343a2c", "#c0c8b0"], ["#5a6a4c", "#d0d8c0", "#e0e0d0", "#2e3428", "#b8c0a8"], ["#526246", "#d8e0c8", "#e8e8d8", "#282e24", "#b0b8a0"], ["#4a5a40", "#e0e8d0", "#f0f0e0", "#22281e", "#a8b098"], ["#42523a", "#e8f0d8", "#f8f8e8", "#1c2218", "#a0a890"]]),
    "Shroom": ("shroom", "MONSTER", "Monster Physical", 2, "Mushroom fighter with long throw and odd reach.", "Shroom Power", "Decrease stats of adjacent female enemy units by 20%.",
                [["#d05050", "#f0e0c0", "#f0f0f0", "#8a3030", "#f0d0b0"], ["#c44848", "#f4e8cc", "#f4f4f4", "#7c2c2c", "#e8c8a8"], ["#b84040", "#f8f0d8", "#f8f8f8", "#6e2828", "#e0c0a0"], ["#a83838", "#fcf4e0", "#fcfcfc", "#602424", "#d8b898"], ["#983030", "#fff8e8", "#ffffff", "#522020", "#d0b090"], ["#882828", "#ffffff", "#ffffff", "#441c1c", "#c8a888"]]),
    "Flora Beast": ("flora_beast", "MONSTER", "Monster Magical", 2, "Plant monster that heals nearby allies.", "Sweet Aroma", "Ally units within 2 panels recover 20% HP at end of turn.",
                [["#40a050", "#f070a0", "#f0d060", "#287038", "#50b060"], ["#389848", "#f480b0", "#f4d870", "#246834", "#48a858"], ["#309040", "#f890c0", "#f8e080", "#206030", "#40a050"], ["#288838", "#fca0d0", "#fce890", "#1c582c", "#389848"], ["#208030", "#ffb0e0", "#fff0a0", "#185028", "#309040"], ["#187828", "#ffc0f0", "#fff8b0", "#144824", "#288838"]]),
    "Felynn": ("felynn", "MONSTER", "Monster Physical", 1, "Aggressive cat warrior that finishes wounded foes.", "Final Blow", "If the target's HP is under 10% after attacking, attack again.",
                [["#e09040", "#f0e0c0", "#d05050", "#8a5020", "#f0a050"], ["#d88838", "#f4e8cc", "#d86060", "#7c481c", "#e89848"], ["#d08030", "#f8f0d8", "#e07070", "#6e4018", "#e09040"], ["#c87828", "#fcf4e0", "#e88080", "#603814", "#d88838"], ["#c07020", "#fff8e8", "#f09090", "#523010", "#d08030"], ["#b86818", "#ffffff", "#f8a0a0", "#44280c", "#c87828"]]),
    "Sea Angel": ("sea_angel", "MONSTER", "Monster Magical", 3, "Floating support monster with long magical reach.", "Lovely Song", "Increase stats of all ally units on the map by 3%.",
                [["#f0f0f8", "#90d0f0", "#f0a0c0", "#d0d8e8", "#f8f8ff"], ["#e8eef8", "#a0d8f4", "#f4a8c8", "#c8d0e0", "#f4f4fc"], ["#e0ecf8", "#b0e0f8", "#f8b0d0", "#c0c8d8", "#f0f0f8"], ["#d8eaf8", "#c0e8fc", "#fcb8d8", "#b8c0d0", "#ececf4"], ["#d0e8f8", "#d0f0ff", "#ffc0e0", "#b0b8c8", "#e8e8f0"], ["#c8e6f8", "#e0f8ff", "#ffc8e8", "#a8b0c0", "#e4e4ec"]]),
    "Succubus": ("succubus", "MONSTER", "Monster Magical", 4, "Seductive flyer who weakens adjacent male foes.", "Sexy Aura", "Decrease stats of adjacent male enemy units by 20%.",
                [["#a03070", "#f0a0d0", "#403050", "#501838", "#e070a0"], ["#982c68", "#f4a8d8", "#483858", "#481434", "#d86898"], ["#902860", "#f8b0e0", "#504060", "#401030", "#d06090"], ["#882458", "#fcb8e8", "#584868", "#380c2c", "#c85888"], ["#802050", "#ffc0f0", "#605070", "#300828", "#c05080"], ["#781c48", "#ffc8f8", "#685878", "#280424", "#b84878"]]),
    "Chimera": ("chimera", "MONSTER", "Monster Magical", 3, "Multi-headed beast that weakens the whole enemy team.", "Evil Eye", "Decrease stats of enemy units on the map by 5%.",
                [["#c0a050", "#80c070", "#d05050", "#6a5020", "#d0b060"], ["#b89848", "#88c878", "#d86060", "#60481c", "#c8a858"], ["#b09040", "#90d080", "#e07070", "#564018", "#c0a050"], ["#a88838", "#98d888", "#e88080", "#4c3814", "#b89848"], ["#a08030", "#a0e090", "#f09090", "#423010", "#b09040"], ["#987828", "#a8e898", "#f8a0a0", "#38280c", "#a88838"]]),
    "Nether Noble": ("nether_noble", "MONSTER", "Monster Physical", 1, "Brutish noble whose power scales with HL.", "Greedy Disposition", "Increase stats by 3% based on money owned.",
                [["#4a3048", "#d0b050", "#c04040", "#2a1828", "#6a4060"], ["#422c40", "#d8b860", "#c85050", "#241424", "#623858"], ["#3a2838", "#e0c070", "#d06060", "#1e101c", "#5a3050"], ["#322430", "#e8c880", "#d87070", "#180c18", "#522848"], ["#2a2028", "#f0d090", "#e08080", "#140814", "#4a2040"], ["#221c20", "#f8d8a0", "#e89090", "#100410", "#421838"]]),
    "Bear": ("bear", "MONSTER", "Monster Physical", 1, "Huge HP tank that grows angrier as it is hit.", "Rage Charge", "Increase ATK by 5% per attack received.",
                [["#8a5a30", "#d0b080", "#c04040", "#5a3818", "#a07040"], ["#82542c", "#d8b888", "#c85050", "#523416", "#986838"], ["#7a4e28", "#e0c090", "#d06060", "#4a3014", "#906030"], ["#724824", "#e8c898", "#d87070", "#422c12", "#885828"], ["#6a4220", "#f0d0a0", "#e08080", "#3a2810", "#805020"], ["#623c1c", "#f8d8a8", "#e89090", "#32240e", "#784818"]]),
    "Dragon King": ("dragon_king", "MONSTER", "Monster Physical", 1, "Massive dragon bruiser with huge HP and ATK.", "Anti-Element", "Decrease adjacent units' elemental resistances except Star by 30%.",
                [["#d05030", "#f0c050", "#f0e0c0", "#8a2818", "#e06040"], ["#c84828", "#f4c860", "#f4e8cc", "#7c2414", "#d85838"], ["#c04020", "#f8d070", "#f8f0d8", "#6e2010", "#d05030"], ["#b83818", "#fcd880", "#fcf4e0", "#601c0c", "#c84828"], ["#b03010", "#ffe090", "#fff8e8", "#521808", "#c04020"], ["#a82808", "#ffe8a0", "#ffffff", "#441404", "#b83818"]]),
    "Nine-Tails": ("nine_tails", "MONSTER", "Monster Magical", 3, "Mystic fox whose power follows the Bonus Gauge.", "Good Fortune", "Increase stats by 5% per Bonus Gauge level.",
                [["#f0e0c0", "#f0c070", "#d05050", "#c0a070", "#f8f0e0"], ["#e8d8b8", "#f4c880", "#d86060", "#b89868", "#f4ece0"], ["#e0d0b0", "#f8d090", "#e07070", "#b09060", "#f0e8d8"], ["#d8c8a8", "#fcd8a0", "#e88080", "#a88858", "#ece4d0"], ["#d0c0a0", "#ffe0b0", "#f09090", "#a08050", "#e8e0c8"], ["#c8b898", "#ffe8c0", "#f8a0a0", "#987848", "#e4dcc0"]]),
    "Twin Dragon": ("twin_dragon", "MONSTER", "Monster Physical", 1, "Two-headed dragon that attacks twice if it stays put.", "Twin Heads", "When attacking without moving, attack again.",
                [["#4070c0", "#d05050", "#f0d060", "#284878", "#5080d0"], ["#3868b4", "#d86060", "#f4d870", "#244070", "#4878c4"], ["#3060a8", "#e07070", "#f8e080", "#203868", "#4070b8"], ["#28589c", "#e88080", "#fce890", "#1c3060", "#3868ac"], ["#205090", "#f09090", "#fff0a0", "#182858", "#3060a0"], ["#184884", "#f8a0a0", "#fff8b0", "#142050", "#285894"]]),
    "Horseman": ("horseman", "MONSTER", "Monster Physical", 1, "Armored lancer that shrugs off physical blows.", "Immortal Body", "Decrease physical attack damage taken by 50%.",
                [["#6a7080", "#c0c8d0", "#d05050", "#3a3e48", "#808898"], ["#626878", "#c8d0d8", "#d86060", "#343840", "#788090"], ["#5a6070", "#d0d8e0", "#e07070", "#2e3238", "#707888"], ["#525868", "#d8e0e8", "#e88080", "#282c30", "#687080"], ["#4a5060", "#e0e8f0", "#f09090", "#222628", "#606878"], ["#424858", "#e8f0f8", "#f8a0a0", "#1c2020", "#586070"]]),
}


def gd_str(s: str) -> str:
    return json.dumps(s, ensure_ascii=False)


def main() -> None:
    data = json.loads(SRC.read_text())
    lines = [
        "class_name ClassCatalog",
        "extends RefCounted",
        "",
        "## Data-driven registry of all 47 Disgaea 5 Complete generic classes.",
        "## Rank-1 base stats, movement, and six tier names/stats are sourced from Disgaea 5.",
        "",
        "const CLASSES: Array[Dictionary] = [",
    ]
    order = list(META.keys())
    for name in order:
        cid, cat, forte, arange, role, ev, evd, pals = META[name]
        tiers = data[name]["tiers"]
        r1 = tiers[0]
        tier_names = [t["name"] for t in tiers]
        lines.append("\t{")
        lines.append(f'\t\t"id": {gd_str(cid)},')
        lines.append(f'\t\t"display_name": {gd_str(name)},')
        lines.append(f'\t\t"category": {gd_str(cat)},')
        lines.append(f'\t\t"role_summary": {gd_str(role)},')
        lines.append(f'\t\t"tier_names": {json.dumps(tier_names)},')
        pal_s = "[" + ", ".join("[" + ", ".join(gd_str(c) for c in pal) + "]" for pal in pals) + "]"
        lines.append(f'\t\t"tier_palettes": {pal_s},')
        lines.append(f'\t\t"hp": {r1["hp"]}, "sp": {r1["sp"]}, "atk": {r1["atk"]}, "def": {r1["def"]},')
        lines.append(f'\t\t"int_stat": {r1["int"]}, "res": {r1["res"]}, "hit": {r1["hit"]}, "spd": {r1["spd"]},')
        lines.append(f'\t\t"move_range": {r1["move"]}, "jump_height": {r1["jump"]}, "throw_range": {r1["throw"]},')
        lines.append(f'\t\t"counter_count": {r1["counter"]}, "critical_rate": {r1["crit"]},')
        lines.append(f'\t\t"attack_range": {arange}, "weapon_range_base": {r1["range"]},')
        lines.append(f'\t\t"weapon_forte": {gd_str(forte)},')
        lines.append(f'\t\t"unique_evility_name": {gd_str(ev)},')
        lines.append(f'\t\t"unique_evility_desc": {gd_str(evd)},')
        lines.append(f'\t\t"flying": {"true" if r1["fly"] else "false"},')
        # per-tier stats for authentic scaling
        lines.append('\t\t"tier_stats": [')
        for t in tiers:
            lines.append(
                "\t\t\t{"
                + f'"hp": {t["hp"]}, "sp": {t["sp"]}, "atk": {t["atk"]}, "def": {t["def"]}, '
                + f'"int_stat": {t["int"]}, "res": {t["res"]}, "hit": {t["hit"]}, "spd": {t["spd"]}, '
                + f'"critical_rate": {t["crit"]}'
                + "},"
            )
        lines.append("\t\t],")
        lines.append("\t},")
    lines.append("]")
    lines.append("")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text("\n".join(lines) + "\n")
    print("wrote", OUT, "classes", len(order))


if __name__ == "__main__":
    main()
