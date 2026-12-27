extends Node

## Autoload that materializes UnitClassData resources for every roster class.

var _by_id: Dictionary = {}
var _all: Array[UnitClassData] = []


func _ready() -> void:
	reload()


func reload() -> void:
	_by_id.clear()
	_all.clear()
	WeaponDatabase.ensure_loaded()
	SkillDatabase.ensure_loaded()
	if ClassCatalog.CLASSES.is_empty():
		ClassCatalog.CLASSES = ClassCatalog._build_classes()
	for entry in ClassCatalog.CLASSES:
		var data := UnitClassData.from_dict(entry)
		_by_id[data.id] = data
		_all.append(data)


func all_classes() -> Array[UnitClassData]:
	if _all.is_empty():
		reload()
	return _all


func get_class_data(class_id: String) -> UnitClassData:
	if _by_id.is_empty():
		reload()
	return _by_id.get(class_id, null)


func count() -> int:
	return all_classes().size()


func filter_classes(category: String, query: String) -> Array[UnitClassData]:
	var q := query.strip_edges().to_lower()
	var out: Array[UnitClassData] = []
	for data in all_classes():
		if category == "HUMANOID" and not data.is_humanoid():
			continue
		if category == "MONSTER" and not data.is_monster():
			continue
		if category == "UNIQUE" and not data.is_unique():
			continue
		if q != "" and data.display_name.to_lower().find(q) == -1 and data.id.find(q) == -1:
			continue
		out.append(data)
	return out
