class_name Pathfinder
extends RefCounted

## Disgaea-style 4-dir BFS: MV budget, JM elevation delta, ally pass-through, enemy block.
## Flying units may pass through occupied tiles, including enemies, but still land on empty tiles.

const DIRS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)
]


static func in_bounds(pos: Vector2i, width: int, height: int) -> bool:
	return pos.x >= 0 and pos.y >= 0 and pos.x < width and pos.y < height


static func manhattan(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


static func can_step(from_h: int, to_h: int, jump_height: int, flying: bool) -> bool:
	if flying:
		return true
	return absi(to_h - from_h) <= jump_height


static func reachable(
	width: int,
	height: int,
	elevations: Dictionary,
	occupants: Dictionary,
	start: Vector2i,
	move_range: int,
	jump_height: int,
	flying: bool,
	mover_team: int
) -> Dictionary:
	## Returns { Vector2i: { "cost": int, "parent": Vector2i } }
	var result: Dictionary = {}
	if not in_bounds(start, width, height):
		return result
	var queue: Array[Vector2i] = [start]
	result[start] = {"cost": 0, "parent": start}
	var head := 0
	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		var cost: int = int(result[cur]["cost"])
		if cost >= move_range:
			continue
		var from_h: int = int(elevations.get(cur, 0))
		for d in DIRS:
			var nxt: Vector2i = cur + d
			if not in_bounds(nxt, width, height):
				continue
			if result.has(nxt):
				continue
			var to_h: int = int(elevations.get(nxt, 0))
			if not can_step(from_h, to_h, jump_height, flying):
				continue
			if occupants.has(nxt) and not flying:
				var occ: Dictionary = occupants[nxt]
				var occ_team: int = int(occ.get("team", -1))
				if occ_team != mover_team:
					continue
			result[nxt] = {"cost": cost + 1, "parent": cur}
			queue.append(nxt)
	return result


static func landing_tiles(reach: Dictionary, occupants: Dictionary, start: Vector2i) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	for pos in reach.keys():
		if pos == start:
			tiles.append(pos)
			continue
		if occupants.has(pos):
			continue
		tiles.append(pos)
	return tiles


static func reconstruct(reach: Dictionary, start: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	if not reach.has(goal):
		return path
	var cur := goal
	var guard := 0
	while cur != start and guard < 256:
		path.push_front(cur)
		cur = reach[cur]["parent"]
		guard += 1
	path.push_front(start)
	return path
