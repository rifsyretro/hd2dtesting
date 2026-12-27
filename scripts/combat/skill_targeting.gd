class_name SkillTargeting
extends RefCounted

## 3D grid skill targeting, height limits, and rotated AoE footprints.


static func effective_range(unit: Dictionary, skill: SkillData) -> int:
	var rng := skill.skill_range
	if skill.is_spell() or skill.range_type == "variable_spell":
		rng += int(unit.get("spell_range_bonus", 0))
	return rng


static func height_ok(from_h: int, to_h: int, skill: SkillData) -> bool:
	var delta := to_h - from_h
	if delta > 0:
		return delta <= skill.height_up
	return absi(delta) <= skill.height_down


static func cast_tiles(
	width: int,
	height: int,
	elevations: Dictionary,
	unit: Dictionary,
	skill: SkillData
) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	if unit.is_empty() or skill == null:
		return tiles
	var origin: Vector2i = unit["pos"]
	var origin_h: int = int(elevations.get(origin, 0))
	var rng := effective_range(unit, skill)
	if skill.range_type == "self" or rng <= 0:
		tiles.append(origin)
		return tiles
	if skill.aoe_shape == "map_wide":
		for y in height:
			for x in width:
				tiles.append(Vector2i(x, y))
		return tiles
	for y in height:
		for x in width:
			var pos := Vector2i(x, y)
			if not _in_range(origin, pos, rng, skill.range_type):
				continue
			if pos != origin and not height_ok(origin_h, int(elevations.get(pos, 0)), skill):
				continue
			if pos == origin and skill.target_type == "enemy":
				continue
			tiles.append(pos)
	return tiles


static func aoe_tiles(
	width: int,
	height: int,
	unit: Dictionary,
	skill: SkillData,
	target: Vector2i
) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	if skill == null:
		return tiles
	if skill.aoe_shape == "map_wide":
		for y in height:
			for x in width:
				tiles.append(Vector2i(x, y))
		return tiles
	var origin: Vector2i = unit.get("pos", target)
	var facing := facing_dir(origin, target)
	if skill.range_type == "self" or skill.aoe_shape in ["self", "around_self_4", "around_self_8", "front_left_right"]:
		origin = unit.get("pos", target)
		target = origin
		facing = Vector2i(0, 1)
	var seen := {}
	var offsets: Array = skill.aoe_tiles
	if offsets.is_empty():
		offsets = [Vector2i(0, 0)]
	for offset in offsets:
		var local: Vector2i = offset if typeof(offset) == TYPE_VECTOR2I else Vector2i(int(offset[0]), int(offset[1]))
		var rotated := rotate_offset(local, facing)
		var pos: Vector2i = target + rotated
		if skill.range_type == "self" or skill.aoe_shape in ["around_self_4", "around_self_8"]:
			pos = origin + rotated
		if not Pathfinder.in_bounds(pos, width, height):
			continue
		if seen.has(pos):
			continue
		seen[pos] = true
		tiles.append(pos)
	if tiles.is_empty() and Pathfinder.in_bounds(target, width, height):
		tiles.append(target)
	return tiles


static func facing_dir(origin: Vector2i, target: Vector2i) -> Vector2i:
	var delta := target - origin
	if delta == Vector2i.ZERO:
		return Vector2i(0, 1)
	if absi(delta.x) > absi(delta.y):
		return Vector2i(1 if delta.x > 0 else -1, 0)
	return Vector2i(0, 1 if delta.y > 0 else -1)


static func rotate_offset(offset: Vector2i, facing: Vector2i) -> Vector2i:
	# Local space: +z forward, +x right. Default facing is +Z (0, 1).
	if facing == Vector2i(0, 1):
		return offset
	if facing == Vector2i(0, -1):
		return Vector2i(-offset.x, -offset.y)
	if facing == Vector2i(1, 0):
		return Vector2i(offset.y, -offset.x)
	if facing == Vector2i(-1, 0):
		return Vector2i(-offset.y, offset.x)
	return offset


static func _in_range(origin: Vector2i, pos: Vector2i, skill_range: int, range_type: String) -> bool:
	var dist := Pathfinder.manhattan(origin, pos)
	if range_type == "self":
		return pos == origin
	if range_type == "line":
		if pos == origin:
			return false
		if pos.x != origin.x and pos.y != origin.y:
			return false
		return dist >= 1 and dist <= skill_range
	if pos == origin:
		return true
	return dist >= 1 and dist <= skill_range
