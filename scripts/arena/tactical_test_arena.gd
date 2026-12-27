extends Node3D

const TEAM_PLAYER := 0
const TEAM_ENEMY := 1

var battle: BattleState
var grid: TacticalGrid
var cam_rig: TacticalCamera
var hud: ArenaHUD
var unit_nodes: Dictionary = {}
var spawn_mode: bool = true
var busy: bool = false
var hover_tile: Vector2i = Vector2i(-1, -1)
var rng := RandomNumberGenerator.new()

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var sun: DirectionalLight3D = $Sun


func _ready() -> void:
	rng.randomize()
	_setup_environment()
	battle = BattleState.new()
	grid = TacticalGrid.new()
	grid.name = "TacticalGrid"
	add_child(grid)
	battle.setup_flat(TacticalGrid.WIDTH, TacticalGrid.HEIGHT)
	# Copy elevations after grid builds in its _ready; defer one frame.
	await get_tree().process_frame
	battle.elevations = grid.elevations.duplicate()

	cam_rig = TacticalCamera.new()
	cam_rig.name = "TacticalCamera"
	add_child(cam_rig)
	cam_rig.yaw_changed.connect(_on_yaw_changed)

	hud = ArenaHUD.new()
	hud.name = "HUD"
	add_child(hud)
	hud.spawn_requested.connect(_on_spawn_mode)
	hud.sample_squad_requested.connect(_spawn_sample_squad)
	hud.clear_units_requested.connect(_clear_units)
	hud.action_pressed.connect(_on_action)
	hud.end_phase_pressed.connect(_on_end_phase)
	hud.weapon_equip_requested.connect(_on_weapon_equip)
	hud.skill_chosen.connect(_on_skill_chosen)
	hud.set_status("Spawn mode: choose a class and click an open tile.")
	_spawn_sample_squad()


func _setup_environment() -> void:
	if world_env and world_env.environment:
		var env := world_env.environment
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.55, 0.42, 0.38)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.72, 0.58, 0.48)
		env.ambient_light_energy = 0.55
		env.glow_enabled = true
		env.glow_intensity = 0.35
		env.glow_bloom = 0.12
		env.glow_hdr_threshold = 0.85
		env.fog_enabled = true
		env.fog_light_color = Color(0.85, 0.7, 0.55)
		env.fog_density = 0.006
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	if sun:
		sun.light_color = Color(1.0, 0.92, 0.78)
		sun.light_energy = 1.15
		sun.shadow_enabled = true
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_Q:
			cam_rig.rotate_steps(-1)
		elif event.keycode == KEY_E:
			cam_rig.rotate_steps(1)
		elif event.keycode == KEY_ESCAPE:
			_cancel_or_deselect()
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_cancel_or_deselect()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_on_left_click(event.position)
	if event is InputEventMouseMotion:
		_on_hover(event.position)


func _on_yaw_changed(steps: int) -> void:
	for id in unit_nodes.keys():
		unit_nodes[id].set_camera_yaw_steps(steps)


func _on_spawn_mode() -> void:
	spawn_mode = true
	battle.mode = "spawn"
	hud.set_status("Spawn mode: click an open tile to place %s." % hud.selected_class_id)


func _on_action(action: String) -> void:
	if action == "spawn_base":
		_try_spawn_at(grid.base_panel)
		return
	if battle.selected_id == "":
		hud.set_status("Select a unit first.")
		return
	match action:
		"move":
			_begin_move()
		"attack":
			_begin_attack()
		"skill":
			_begin_skill_menu()
		"lift":
			_begin_lift()
		"wait":
			battle.wait_unit(battle.selected_id)
			_refresh_unit_visual(battle.selected_id)
			hud.set_status("Unit waited.")
			grid.clear_highlights()
			battle.mode = "idle"


func _on_end_phase() -> void:
	if busy:
		return
	battle.end_phase()
	hud.set_phase(battle.phase)
	grid.clear_highlights()
	if battle.phase == TEAM_ENEMY:
		hud.set_status("Enemy Phase")
		await _run_enemy_phase()
	else:
		hud.set_status("Player Phase")


func _on_left_click(screen_pos: Vector2) -> void:
	if busy:
		return
	var tile := grid.pick_tile(cam_rig.camera, screen_pos)
	if tile.x < 0:
		return
	if spawn_mode or battle.mode == "spawn":
		_try_spawn_at(tile)
		return
	var clicked := battle.unit_at(tile)
	match battle.mode:
		"move":
			if battle.selected_id != "" and tile in battle.landing_for(battle.selected_id):
				await _execute_move(battle.selected_id, tile)
			elif not clicked.is_empty():
				_select_unit(String(clicked["id"]))
		"attack":
			if not clicked.is_empty():
				await _execute_attack(battle.selected_id, String(clicked["id"]))
		"skill":
			await _execute_skill(battle.selected_id, battle.pending_skill_id, tile)
		"lift":
			if not clicked.is_empty():
				_execute_lift(battle.selected_id, String(clicked["id"]))
		"throw":
			await _execute_throw(battle.selected_id, tile)
		_:
			if not clicked.is_empty():
				_select_unit(String(clicked["id"]))
			else:
				battle.selected_id = ""
				grid.clear_highlights()
				_refresh_selection_rings()


func _on_hover(screen_pos: Vector2) -> void:
	var tile := grid.pick_tile(cam_rig.camera, screen_pos)
	if tile == hover_tile:
		return
	hover_tile = tile
	if battle.mode == "move" and battle.selected_id != "":
		_show_move_highlights()
		if tile.x >= 0:
			var path := battle.path_to(battle.selected_id, tile)
			if path.size() > 1:
				grid.highlight(path, "path")
	elif battle.mode == "skill" and battle.selected_id != "" and battle.pending_skill_id != "":
		_show_skill_highlights(tile)


func _try_spawn_at(tile: Vector2i) -> void:
	var data: UnitClassData = ClassRegistry.get_class_data(hud.selected_class_id)
	if data == null:
		return
	var unit := battle.spawn_from_class(data, hud.selected_tier, hud.selected_team, tile)
	if unit.is_empty():
		# Base panel may be occupied; find nearest free tile.
		if tile == grid.base_panel:
			var found := _nearest_free(tile)
			if found.x >= 0:
				unit = battle.spawn_from_class(data, hud.selected_tier, hud.selected_team, found)
		if unit.is_empty():
			hud.set_status("That tile is occupied or invalid.")
			return
	_create_unit_node(unit)
	hud.set_status("Spawned %s T%d on %s." % [data.display_name, hud.selected_tier, str(unit["pos"])])


func _nearest_free(origin: Vector2i) -> Vector2i:
	for r in range(0, 8):
		for z in range(origin.y - r, origin.y + r + 1):
			for x in range(origin.x - r, origin.x + r + 1):
				var p := Vector2i(x, z)
				if Pathfinder.in_bounds(p, battle.width, battle.height) and battle.unit_at(p).is_empty():
					return p
	return Vector2i(-1, -1)


func _create_unit_node(unit: Dictionary) -> void:
	var data: UnitClassData = ClassRegistry.get_class_data(String(unit["class_id"]))
	var node := TacticalUnit.new()
	node.name = String(unit["id"])
	add_child(node)
	node.setup(unit, data)
	node.set_camera_yaw_steps(cam_rig.yaw_steps)
	node.global_position = grid.world_stand(unit["pos"])
	unit_nodes[unit["id"]] = node


func _select_unit(id: String) -> void:
	spawn_mode = false
	battle.select(id)
	battle.mode = "idle"
	var unit := battle.get_unit(id)
	hud.show_unit_card(unit)
	_refresh_selection_rings()
	grid.clear_highlights()
	if int(unit.get("team", -1)) == battle.phase and not bool(unit.get("has_acted", false)):
		_begin_move()
	hud.set_combat_log(battle.combat_log)
	hud.set_status("Selected %s. Move, Attack, Skill, Lift, or Wait." % unit.get("display_name", id))


func _begin_move() -> void:
	if battle.selected_id == "":
		return
	battle.mode = "move"
	_show_move_highlights()
	hud.set_status("Move: click a blue tile. RMB/Esc cancels after moving.")


func _show_move_highlights() -> void:
	grid.clear_highlights()
	var land := battle.landing_for(battle.selected_id)
	grid.highlight(land, "move")


func _begin_attack() -> void:
	var attacker := battle.get_unit(battle.selected_id)
	if attacker.is_empty():
		return
	battle.mode = "attack"
	grid.clear_highlights()
	var tiles: Array[Vector2i] = []
	for id in battle.units.keys():
		var t: Dictionary = battle.units[id]
		if CombatRules.can_attack(attacker, t):
			tiles.append(t["pos"])
	grid.highlight(tiles, "attack")
	hud.set_status("Attack: click a red-highlighted enemy.")


func _begin_lift() -> void:
	var lifter := battle.get_unit(battle.selected_id)
	if lifter.is_empty() or not bool(lifter.get("can_lift", lifter.get("humanoid", false))):
		hud.set_status("Only units with Lift can pick someone up.")
		return
	battle.mode = "lift"
	grid.clear_highlights()
	var tiles: Array[Vector2i] = []
	for d in Pathfinder.DIRS:
		var p: Vector2i = lifter["pos"] + d
		var t := battle.unit_at(p)
		if not t.is_empty():
			tiles.append(p)
	grid.highlight(tiles, "throw")
	hud.set_status("Lift: click an adjacent unit.")


func _execute_move(id: String, goal: Vector2i) -> void:
	var path := battle.path_to(id, goal)
	if path.size() < 2:
		return
	if not battle.try_move(id, goal):
		hud.set_status("Cannot move there.")
		return
	busy = true
	var node: TacticalUnit = unit_nodes[id]
	node.play("walk")
	for i in range(1, path.size()):
		var a: Vector2i = path[i - 1]
		var b: Vector2i = path[i]
		var from := grid.world_stand(a)
		var to := grid.world_stand(b)
		node.face_world_delta(to - from)
		var hop: bool = absi(grid.elevation_at(b) - grid.elevation_at(a)) >= 8
		if hop:
			node.play("jump")
		else:
			node.play("walk")
		var steps := 8
		for s in range(1, steps + 1):
			var t := float(s) / float(steps)
			var pos := from.lerp(to, t)
			if hop:
				pos.y += sin(t * PI) * 0.45
			node.global_position = pos
			await get_tree().process_frame
			await get_tree().process_frame
	node.play("idle")
	node.global_position = grid.world_stand(goal)
	busy = false
	_refresh_unit_visual(id)
	_begin_move()
	hud.set_status("Moved. Act, Wait, or Cancel (RMB/Esc) to snap back.")


func _execute_attack(attacker_id: String, target_id: String) -> void:
	var result := battle.try_attack(attacker_id, target_id, rng)
	if not bool(result.get("ok", false)):
		hud.set_status("Attack failed: %s" % result.get("reason", "?"))
		return
	busy = true
	var a_node: TacticalUnit = unit_nodes[attacker_id]
	var t_node: TacticalUnit = unit_nodes[target_id]
	a_node.face_world_delta(t_node.global_position - a_node.global_position)
	a_node.play("attack")
	await get_tree().create_timer(0.28).timeout
	t_node.flash_damage()
	_spawn_damage_number(t_node.global_position, int(result["damage"]), bool(result["crit"]))
	await get_tree().create_timer(0.35).timeout
	_refresh_unit_visual(target_id)
	_refresh_unit_visual(attacker_id)
	if bool(result.get("defeated", false)):
		_remove_unit_node(target_id)
	a_node.play("idle")
	busy = false
	grid.clear_highlights()
	battle.mode = "idle"
	hud.show_unit_card(battle.get_unit(attacker_id))
	hud.set_combat_log(battle.combat_log)
	hud.set_status("Hit for %d%s." % [int(result["damage"]), " CRIT!" if result["crit"] else ""])


func _execute_lift(lifter_id: String, target_id: String) -> void:
	if not battle.try_lift(lifter_id, target_id):
		hud.set_status("Cannot lift that unit.")
		return
	var lifter_node: TacticalUnit = unit_nodes[lifter_id]
	var target_node: TacticalUnit = unit_nodes[target_id]
	lifter_node.play("lift")
	target_node.visible = false
	var tiles := CombatRules.throw_tiles(
		battle.get_unit(lifter_id)["pos"],
		int(battle.get_unit(lifter_id)["throw_range"]),
		battle.width, battle.height, battle.occupants()
	)
	grid.clear_highlights()
	grid.highlight(tiles, "throw")
	battle.mode = "throw"
	hud.set_status("Throw: click a purple tile in a cardinal line.")


func _execute_throw(lifter_id: String, dest: Vector2i) -> void:
	var result := battle.try_throw(lifter_id, dest)
	if not bool(result.get("ok", false)):
		hud.set_status("Cannot throw there.")
		return
	busy = true
	var thrown_id := String(result["thrown_id"])
	var thrown_node: TacticalUnit = unit_nodes[thrown_id]
	var lifter_node: TacticalUnit = unit_nodes[lifter_id]
	lifter_node.play("throw")
	thrown_node.visible = true
	var from := lifter_node.global_position + Vector3(0, 1.1, 0)
	var to := grid.world_stand(dest)
	for s in range(1, 13):
		var t := float(s) / 12.0
		var pos := from.lerp(to, t)
		pos.y += sin(t * PI) * 1.4
		thrown_node.global_position = pos
		await get_tree().process_frame
	thrown_node.global_position = to
	var explosion: Dictionary = result.get("explosion", {})
	if not explosion.is_empty():
		hud.set_status("Prinny exploded for %d!" % int(explosion.get("damage", 0)))
		for hit in explosion.get("hits", []):
			var vid := String(hit["id"])
			if unit_nodes.has(vid):
				unit_nodes[vid].flash_damage()
				_spawn_damage_number(unit_nodes[vid].global_position, int(hit["damage"]), false)
				_refresh_unit_visual(vid)
				if int(hit["hp"]) <= 0:
					_remove_unit_node(vid)
		_remove_unit_node(thrown_id)
	else:
		thrown_node.play("damage")
		_refresh_unit_visual(thrown_id)
	lifter_node.play("idle")
	_refresh_unit_visual(lifter_id)
	busy = false
	grid.clear_highlights()
	battle.mode = "idle"


func _cancel_or_deselect() -> void:
	if battle.mode == "skill":
		battle.mode = "idle"
		battle.pending_skill_id = ""
		hud.hide_skill_picker()
		grid.clear_highlights()
		if battle.selected_id != "":
			_begin_move()
		hud.set_status("Skill targeting cancelled.")
		return
	if battle.selected_id != "":
		var u := battle.get_unit(battle.selected_id)
		if String(u.get("lifted_id", "")) != "":
			# Drop lifted unit back onto lifter tile if cancel during throw.
			var lifted_id := String(u["lifted_id"])
			u["lifted_id"] = ""
			var lifted := battle.get_unit(lifted_id)
			lifted["lifted_by"] = ""
			battle.units[battle.selected_id] = u
			battle.units[lifted_id] = lifted
			if unit_nodes.has(lifted_id):
				unit_nodes[lifted_id].visible = true
				unit_nodes[lifted_id].global_position = grid.world_stand(lifted["pos"])
			battle.mode = "idle"
			grid.clear_highlights()
			hud.set_status("Lift cancelled.")
			return
		if battle.cancel_move(battle.selected_id):
			var node: TacticalUnit = unit_nodes[battle.selected_id]
			node.global_position = grid.world_stand(battle.get_unit(battle.selected_id)["pos"])
			node.play("idle")
			_begin_move()
			hud.set_status("Move cancelled. Unit snapped back.")
			return
	battle.selected_id = ""
	battle.mode = "idle"
	spawn_mode = false
	grid.clear_highlights()
	_refresh_selection_rings()
	hud.set_status("Selection cleared.")


func _spawn_sample_squad() -> void:
	_clear_units()
	var samples := [
		["warrior", 1, 0, Vector2i(1, 14)],
		["valkyrie", 2, 0, Vector2i(2, 14)],
		["magician", 1, 0, Vector2i(1, 13)],
		["cleric", 1, 0, Vector2i(2, 13)],
		["archer", 3, 0, Vector2i(0, 14)],
		["prinny", 1, 0, Vector2i(3, 14)],
		["orc", 2, 1, Vector2i(13, 1)],
		["imp", 1, 1, Vector2i(14, 1)],
		["rabbit", 1, 1, Vector2i(12, 2)],
		["dark_knight", 4, 1, Vector2i(14, 3)],
	]
	for s in samples:
		var data: UnitClassData = ClassRegistry.get_class_data(s[0])
		var unit := battle.spawn_from_class(data, int(s[1]), int(s[2]), s[3])
		if not unit.is_empty():
			_create_unit_node(unit)
	spawn_mode = false
	hud.set_phase(battle.phase)
	# Start with the Warrior selected so move range is immediately visible.
	for id in battle.units.keys():
		var u: Dictionary = battle.units[id]
		if String(u.get("class_id", "")) == "warrior" and int(u.get("team", -1)) == TEAM_PLAYER:
			_select_unit(String(id))
			break
	if battle.selected_id == "":
		hud.set_status("Sample squad spawned. Click a unit to command it.")


func _clear_units() -> void:
	for id in unit_nodes.keys():
		unit_nodes[id].queue_free()
	unit_nodes.clear()
	battle.clear_units()
	grid.clear_highlights()
	hud.set_status("All units cleared.")


func _on_weapon_equip(weapon_id: String) -> void:
	if battle.selected_id == "":
		hud.set_status("Select a unit before swapping weapons.")
		return
	if not battle.equip_weapon(battle.selected_id, weapon_id):
		hud.set_status("That weapon is incompatible with this unit.")
		return
	var unit := battle.get_unit(battle.selected_id)
	if unit_nodes.has(battle.selected_id):
		unit_nodes[battle.selected_id].equipped_weapon_id = weapon_id
		unit_nodes[battle.selected_id].refresh_label(unit)
	hud.show_unit_card(unit)
	hud.set_combat_log(battle.combat_log)
	hud.set_status("Equipped %s." % unit.get("weapon_name", weapon_id))
	if battle.mode == "move":
		_show_move_highlights()


func _begin_skill_menu() -> void:
	if battle.selected_id == "":
		return
	var unit := battle.get_unit(battle.selected_id)
	var skills := battle.available_skills(battle.selected_id)
	hud.show_skill_picker(unit, skills)
	hud.set_status("Skill: choose a skill, then click a highlighted tile.")
	battle.mode = "skill_menu"


func _on_skill_chosen(skill_id: String) -> void:
	if battle.selected_id == "":
		return
	var unit := battle.get_unit(battle.selected_id)
	var skill := SkillDatabase.get_skill(skill_id)
	if skill == null:
		return
	if int(unit.get("sp", 0)) < skill.sp_cost:
		hud.set_status("Not enough SP for %s." % skill.display_name)
		return
	battle.pending_skill_id = skill_id
	battle.mode = "skill"
	_show_skill_highlights(hover_tile)
	hud.set_status("Target %s: click a cyan tile. Orange tiles show the AoE." % skill.display_name)


func _show_skill_highlights(hover: Vector2i) -> void:
	grid.clear_highlights()
	if battle.selected_id == "" or battle.pending_skill_id == "":
		return
	var casts := battle.skill_cast_tiles(battle.selected_id, battle.pending_skill_id)
	grid.highlight(casts, "skill")
	if hover.x >= 0 and hover in casts:
		var aoe := battle.skill_aoe_tiles(battle.selected_id, battle.pending_skill_id, hover)
		grid.highlight(aoe, "aoe")


func preview_skill_targeting(skill_id: String, hover: Vector2i) -> void:
	_on_skill_chosen(skill_id)
	hover_tile = hover
	_show_skill_highlights(hover)


func _execute_skill(caster_id: String, skill_id: String, tile: Vector2i) -> void:
	var result := battle.try_skill(caster_id, skill_id, tile, rng)
	if not bool(result.get("ok", false)):
		hud.set_status("Skill failed: %s" % result.get("reason", "?"))
		return
	busy = true
	var a_node: TacticalUnit = unit_nodes.get(caster_id)
	if a_node:
		a_node.play("attack")
	await get_tree().create_timer(0.28).timeout
	for hit in result.get("hits", []):
		var tid := String(hit.get("id", ""))
		if unit_nodes.has(tid):
			if hit.has("damage"):
				unit_nodes[tid].flash_damage()
				_spawn_damage_number(unit_nodes[tid].global_position, int(hit["damage"]), bool(hit.get("crit", false)))
			elif hit.has("heal"):
				_spawn_heal_number(unit_nodes[tid].global_position, int(hit["heal"]))
			_refresh_unit_visual(tid)
			if bool(hit.get("defeated", false)):
				_remove_unit_node(tid)
	_refresh_unit_visual(caster_id)
	if a_node:
		a_node.play("idle")
	busy = false
	grid.clear_highlights()
	battle.mode = "idle"
	battle.pending_skill_id = ""
	hud.hide_skill_picker()
	hud.show_unit_card(battle.get_unit(caster_id))
	hud.set_combat_log(battle.combat_log)
	hud.set_status(String(result.get("summary", "Skill resolved.")))


func _spawn_heal_number(world_pos: Vector3, amount: int) -> void:
	var lab := Label3D.new()
	lab.text = "+%d" % amount
	lab.font_size = 48
	lab.pixel_size = 0.01
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.modulate = Color(0.45, 1.0, 0.55)
	lab.position = world_pos + Vector3(0, 1.6, 0)
	add_child(lab)
	var tw := create_tween()
	tw.tween_property(lab, "position", lab.position + Vector3(0, 0.8, 0), 0.7)
	tw.parallel().tween_property(lab, "modulate:a", 0.0, 0.7)
	tw.tween_callback(lab.queue_free)


func _refresh_unit_visual(id: String) -> void:
	if not unit_nodes.has(id):
		return
	var unit := battle.get_unit(id)
	if unit.is_empty() or int(unit.get("hp", 0)) <= 0:
		_remove_unit_node(id)
		return
	unit_nodes[id].refresh_label(unit)
	unit_nodes[id].global_position = grid.world_stand(unit["pos"])


func _refresh_selection_rings() -> void:
	for id in unit_nodes.keys():
		unit_nodes[id].set_selected(id == battle.selected_id)


func _remove_unit_node(id: String) -> void:
	if unit_nodes.has(id):
		unit_nodes[id].queue_free()
		unit_nodes.erase(id)


func _spawn_damage_number(world_pos: Vector3, amount: int, crit: bool) -> void:
	var lab := Label3D.new()
	lab.text = str(amount) + ("!" if crit else "")
	lab.font_size = 64 if crit else 48
	lab.pixel_size = 0.01
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.modulate = Color(1.0, 0.85, 0.2) if crit else Color(1.0, 0.35, 0.3)
	lab.position = world_pos + Vector3(0, 1.6, 0)
	add_child(lab)
	var tw := create_tween()
	tw.tween_property(lab, "position", lab.position + Vector3(0, 0.8, 0), 0.7)
	tw.parallel().tween_property(lab, "modulate:a", 0.0, 0.7)
	tw.tween_callback(lab.queue_free)


func _run_enemy_phase() -> void:
	busy = true
	var ids: Array = battle.units.keys()
	for id in ids:
		var u := battle.get_unit(String(id))
		if u.is_empty() or int(u.get("hp", 0)) <= 0:
			continue
		if int(u.get("team", -1)) != TEAM_ENEMY:
			continue
		if bool(u.get("has_acted", false)):
			continue
		var target := _nearest_player(u)
		if target.is_empty():
			battle.wait_unit(String(id))
			continue
		# Move closer if needed.
		if not CombatRules.can_attack(u, target):
			var land := battle.landing_for(String(id))
			var best: Vector2i = u["pos"]
			var best_d := Pathfinder.manhattan(u["pos"], target["pos"])
			for p in land:
				var d := Pathfinder.manhattan(p, target["pos"])
				if d < best_d:
					best_d = d
					best = p
			if best != u["pos"]:
				battle.try_move(String(id), best)
				if unit_nodes.has(String(id)):
					unit_nodes[String(id)].global_position = grid.world_stand(best)
					unit_nodes[String(id)].play("dash")
				await get_tree().create_timer(0.12).timeout
			u = battle.get_unit(String(id))
			target = _nearest_player(u)
		if not target.is_empty() and CombatRules.can_attack(u, target):
			await _execute_attack(String(id), String(target["id"]))
		else:
			battle.wait_unit(String(id))
	busy = false
	battle.end_phase()
	hud.set_phase(battle.phase)
	hud.set_status("Player Phase")


func _nearest_player(enemy: Dictionary) -> Dictionary:
	var best := {}
	var best_d := 999
	for id in battle.units.keys():
		var u: Dictionary = battle.units[id]
		if int(u.get("hp", 0)) <= 0:
			continue
		if int(u.get("team", -1)) != TEAM_PLAYER:
			continue
		var d := Pathfinder.manhattan(enemy["pos"], u["pos"])
		if d < best_d:
			best_d = d
			best = u
	return best
