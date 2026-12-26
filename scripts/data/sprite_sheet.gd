class_name SpriteSheet
extends RefCounted

## Runtime metadata for class sprite sheets.
## sheet.json is optional; missing files fall back to indexed palette-swap art.

const COLOR_INDEXED := "indexed"
const COLOR_FULL := "full_color"
const SHEET_W := 480
const SHEET_H := 1728
const INDEXED_COLOR_LIMIT := 32

const BATCH1_FULL_COLOR := [
	"warrior", "valkyrie", "magician", "cleric", "archer", "prinny",
]
const BATCH2_FULL_COLOR := [
	"witch", "martial_artist", "fight_mistress", "clergy", "thief", "maid", "gunner",
]
const BATCH3_FULL_COLOR := [
	"ninja", "lady_samurai", "armor_knight", "magic_knight",
]
const BATCH4_FULL_COLOR := [
	"celestial_host", "celestial_hostess", "professor", "wrestler", "pirate",
]
const BATCH5_FULL_COLOR := [
	"sage", "dark_knight", "kunoichi", "sorcerer", "asagi",
]
const BATCH6_FULL_COLOR := [
	"imp", "orc", "rabbit", "fairy", "sludge",
]
const BATCH7_FULL_COLOR := [
	"slumber_cat", "winged_warrior", "undead", "shroom", "flora_beast",
]
const BATCH8_FULL_COLOR := [
	"felynn", "sea_angel", "succubus", "chimera", "nether_noble",
]
const BATCH9_FULL_COLOR := [
	"bear", "dragon_king", "nine_tails", "twin_dragon", "horseman",
]
const FULL_COLOR_CLASSES := [
	"warrior", "valkyrie", "magician", "cleric", "archer", "prinny",
	"witch", "martial_artist", "fight_mistress", "clergy", "thief", "maid", "gunner",
	"ninja", "lady_samurai", "armor_knight", "magic_knight",
	"celestial_host", "celestial_hostess", "professor", "wrestler", "pirate",
	"sage", "dark_knight", "kunoichi", "sorcerer", "asagi",
	"imp", "orc", "rabbit", "fairy", "sludge",
	"slumber_cat", "winged_warrior", "undead", "shroom", "flora_beast",
	"felynn", "sea_angel", "succubus", "chimera", "nether_noble",
	"bear", "dragon_king", "nine_tails", "twin_dragon", "horseman",
]

const UNIQUE_FULL_COLOR := [
	"sol_badguy",
]


static func full_color_ids() -> Array:
	var ids: Array = []
	ids.append_array(FULL_COLOR_CLASSES)
	ids.append_array(UNIQUE_FULL_COLOR)
	return ids


static func folder(class_id: String) -> String:
	return "res://assets/sprites/classes/%s" % class_id


static func meta_path(class_id: String) -> String:
	return "%s/sheet.json" % folder(class_id)


static func front_path(class_id: String) -> String:
	return "%s/front_dl.png" % folder(class_id)


static func back_path(class_id: String) -> String:
	return "%s/back_ul.png" % folder(class_id)


static func load_meta(class_id: String) -> Dictionary:
	var path := meta_path(class_id)
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed


static func declared_color_mode(class_id: String) -> String:
	var meta := load_meta(class_id)
	var mode := String(meta.get("color_mode", "")).strip_edges().to_lower()
	if mode == COLOR_FULL or mode == COLOR_INDEXED:
		return mode
	return ""


static func resolve_color_mode(class_id: String, texture: Texture2D = null) -> String:
	var declared := declared_color_mode(class_id)
	if declared != "":
		return declared
	if texture != null and _looks_full_color(texture):
		return COLOR_FULL
	return COLOR_INDEXED


static func is_full_color(class_id: String, texture: Texture2D = null) -> bool:
	return resolve_color_mode(class_id, texture) == COLOR_FULL


static func optional_normal_path(class_id: String, facing_sheet: String, meta: Dictionary = {}) -> String:
	var key := "normal_%s" % facing_sheet
	var declared := String(meta.get(key, "")).strip_edges()
	if declared != "":
		if declared.begins_with("res://"):
			return declared
		return "%s/%s" % [folder(class_id), declared]
	return "%s/%s_n.png" % [folder(class_id), facing_sheet]


static func load_optional_normal(class_id: String, facing_sheet: String, meta: Dictionary = {}) -> Texture2D:
	var path := optional_normal_path(class_id, facing_sheet, meta)
	if path == "" or not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


static func texture_size(texture: Texture2D) -> Vector2i:
	if texture == null:
		return Vector2i.ZERO
	return Vector2i(texture.get_width(), texture.get_height())


static func _looks_full_color(texture: Texture2D) -> bool:
	var image := texture.get_image()
	if image == null:
		return false
	if image.is_compressed():
		image.decompress()
	var seen := {}
	var w := image.get_width()
	var h := image.get_height()
	# Sample a coarse grid first; full-color sheets explode past the indexed limit immediately.
	var step_x := maxi(1, w / 48)
	var step_y := maxi(1, h / 48)
	for y in range(0, h, step_y):
		for x in range(0, w, step_x):
			var c := image.get_pixel(x, y)
			if c.a < 0.1:
				continue
			var key := "%d,%d,%d" % [int(c.r * 255.0), int(c.g * 255.0), int(c.b * 255.0)]
			seen[key] = true
			if seen.size() > INDEXED_COLOR_LIMIT:
				return true
	return false
