class_name JsonLoader
extends RefCounted

## Shared JSON file helper for Disgaea 5 data tables.


static func load_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_error("Missing JSON data file: %s" % path)
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Could not open JSON data file: %s" % path)
		return null
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed == null:
		push_error("Failed to parse JSON data file: %s" % path)
	return parsed


static func as_int(value: Variant, fallback: int = 0) -> int:
	if value == null:
		return fallback
	return int(value)


static func as_dict(value: Variant) -> Dictionary:
	if typeof(value) == TYPE_DICTIONARY:
		return value
	return {}


static func as_array(value: Variant) -> Array:
	if typeof(value) == TYPE_ARRAY:
		return value
	return []
