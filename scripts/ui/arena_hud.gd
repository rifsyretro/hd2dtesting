class_name ArenaHUD
extends CanvasLayer

signal spawn_requested
signal sample_squad_requested
signal clear_units_requested
signal class_chosen(class_id: String)
signal filter_changed
signal action_pressed(action: String)
signal end_phase_pressed
signal collapse_toggled
signal weapon_equip_requested(weapon_id: String)
signal skill_chosen(skill_id: String)

var selected_class_id: String = "warrior"
var selected_tier: int = 1
var selected_team: int = 0
var category_filter: String = "ALL"
var search_text: String = ""
var collapsed: bool = false
var inspected_unit: Dictionary = {}

var _root: Control
var _side: PanelContainer
var _class_list: ItemList
var _search: LineEdit
var _tier: OptionButton
var _team: OptionButton
var _stat_card: RichTextLabel
var _portrait: TextureRect
var _status: Label
var _phase: Label
var _action_box: HBoxContainer
var _hint: Label
var _registry: Node
var _weapon_type: OptionButton
var _weapon_rank: OptionButton
var _weapon_list: ItemList
var _skill_panel: PanelContainer
var _skill_list: ItemList
var _skill_detail: RichTextLabel
var _combat_log: RichTextLabel
var _current_skills: Array = []


func _ready() -> void:
	_registry = get_node("/root/ClassRegistry")
	_build()
	refresh_class_list()
	var preview: UnitClassData = _registry.get_class_data(selected_class_id)
	if preview:
		show_class_preview(preview, selected_tier)


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_side = PanelContainer.new()
	_side.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_side.offset_left = 12
	_side.offset_top = 12
	_side.offset_right = 412
	_side.offset_bottom = -12
	_side.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.07, 0.12, 0.92)
	style.border_color = Color(0.85, 0.7, 0.35, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	_side.add_theme_stylebox_override("panel", style)
	_root.add_child(_side)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_side.add_child(scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	scroll.add_child(v)

	var header := HBoxContainer.new()
	v.add_child(header)
	var title := Label.new()
	title.text = "Disgaea 5 Roster"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var collapse_btn := Button.new()
	collapse_btn.text = "Hide"
	collapse_btn.pressed.connect(_on_collapse)
	header.add_child(collapse_btn)

	var filters := HBoxContainer.new()
	v.add_child(filters)
	for pair in [["All", "ALL"], ["Humanoid", "HUMANOID"], ["Monster", "MONSTER"], ["Unique", "UNIQUE"]]:
		var b := Button.new()
		b.text = pair[0]
		b.pressed.connect(_on_filter.bind(pair[1]))
		filters.add_child(b)

	_search = LineEdit.new()
	_search.placeholder_text = "Search class..."
	_search.text_changed.connect(_on_search)
	v.add_child(_search)

	_class_list = ItemList.new()
	_class_list.custom_minimum_size = Vector2(0, 118)
	_class_list.item_selected.connect(_on_class_selected)
	v.add_child(_class_list)

	var row := HBoxContainer.new()
	v.add_child(row)
	var tier_l := Label.new()
	tier_l.text = "Tier"
	row.add_child(tier_l)
	_tier = OptionButton.new()
	for i in range(1, 7):
		_tier.add_item("Tier %d" % i, i)
	_tier.item_selected.connect(func(i): selected_tier = i + 1)
	row.add_child(_tier)
	var team_l := Label.new()
	team_l.text = "Team"
	row.add_child(team_l)
	_team = OptionButton.new()
	_team.add_item("Player", 0)
	_team.add_item("Enemy", 1)
	_team.item_selected.connect(func(i): selected_team = i)
	row.add_child(_team)

	var spawn_btn := Button.new()
	spawn_btn.text = "Spawn Mode: click an open tile"
	spawn_btn.pressed.connect(func(): spawn_requested.emit())
	v.add_child(spawn_btn)

	var base_btn := Button.new()
	base_btn.text = "Quick Spawn on Base Panel"
	base_btn.pressed.connect(func(): spawn_requested.emit(); action_pressed.emit("spawn_base"))
	v.add_child(base_btn)

	var sample := Button.new()
	sample.text = "Spawn Sample Squad"
	sample.pressed.connect(func(): sample_squad_requested.emit())
	v.add_child(sample)

	var clear := Button.new()
	clear.text = "Clear Units"
	clear.pressed.connect(func(): clear_units_requested.emit())
	v.add_child(clear)

	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(0, 120)
	_portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_portrait.visible = false
	v.add_child(_portrait)

	_stat_card = RichTextLabel.new()
	_stat_card.custom_minimum_size = Vector2(360, 228)
	_stat_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stat_card.bbcode_enabled = true
	_stat_card.fit_content = false
	_stat_card.scroll_active = true
	v.add_child(_stat_card)

	var wlabel := Label.new()
	wlabel.text = "Weapon Picker"
	v.add_child(wlabel)
	var wrow := HBoxContainer.new()
	v.add_child(wrow)
	_weapon_type = OptionButton.new()
	_weapon_type.add_item("All Types", 0)
	_weapon_type.set_item_metadata(0, "ALL")
	var type_i := 1
	for weapon_type in WeaponDatabase.ALL_TYPES:
		_weapon_type.add_item(weapon_type, type_i)
		_weapon_type.set_item_metadata(type_i, weapon_type)
		type_i += 1
	_weapon_type.item_selected.connect(func(_i): _refresh_weapon_list())
	wrow.add_child(_weapon_type)
	_weapon_rank = OptionButton.new()
	_weapon_rank.add_item("All Ranks", 0)
	for rank in range(1, 41):
		_weapon_rank.add_item("R%d" % rank, rank)
	_weapon_rank.item_selected.connect(func(_i): _refresh_weapon_list())
	wrow.add_child(_weapon_rank)
	_weapon_list = ItemList.new()
	_weapon_list.custom_minimum_size = Vector2(0, 110)
	_weapon_list.item_activated.connect(_on_weapon_activated)
	_weapon_list.item_selected.connect(_on_weapon_selected)
	v.add_child(_weapon_list)
	var equip_btn := Button.new()
	equip_btn.text = "Equip Selected Weapon"
	equip_btn.pressed.connect(_equip_selected_weapon)
	v.add_child(equip_btn)

	_action_box = HBoxContainer.new()
	v.add_child(_action_box)
	for act in ["Move", "Attack", "Skill", "Lift", "Wait"]:
		var b := Button.new()
		b.text = act
		b.pressed.connect(func(): action_pressed.emit(act.to_lower()))
		_action_box.add_child(b)

	var endp := Button.new()
	endp.text = "End Phase"
	endp.pressed.connect(func(): end_phase_pressed.emit())
	v.add_child(endp)

	_phase = Label.new()
	_phase.text = "Player Phase"
	_phase.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_phase)
	_phase.position = Vector2(430, 16)

	_status = Label.new()
	_status.text = "Select a class, then click a tile to spawn."
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_status)
	_status.position = Vector2(430, 42)

	_hint = Label.new()
	_hint.text = "Q/E rotate  |  WASD pan  |  Wheel zoom  |  RMB/Esc cancel  |  Skill opens the picker"
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_hint)
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_hint.offset_left = 430
	_hint.offset_top = -36
	_hint.offset_right = 1400
	_hint.offset_bottom = -12

	_skill_panel = PanelContainer.new()
	_skill_panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_skill_panel.offset_left = -392
	_skill_panel.offset_top = 12
	_skill_panel.offset_right = -12
	_skill_panel.offset_bottom = -220
	_skill_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_skill_panel.visible = false
	var sstyle := StyleBoxFlat.new()
	sstyle.bg_color = Color(0.07, 0.08, 0.14, 0.94)
	sstyle.border_color = Color(0.45, 0.85, 0.95, 0.9)
	sstyle.set_border_width_all(2)
	sstyle.set_corner_radius_all(8)
	sstyle.content_margin_left = 10
	sstyle.content_margin_right = 10
	sstyle.content_margin_top = 10
	sstyle.content_margin_bottom = 10
	_skill_panel.add_theme_stylebox_override("panel", sstyle)
	_root.add_child(_skill_panel)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 6)
	_skill_panel.add_child(sv)
	var stitle := Label.new()
	stitle.text = "Skill Picker"
	sv.add_child(stitle)
	_skill_list = ItemList.new()
	_skill_list.custom_minimum_size = Vector2(0, 280)
	_skill_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_skill_list.item_selected.connect(_on_skill_selected)
	_skill_list.item_activated.connect(_on_skill_activated)
	sv.add_child(_skill_list)
	_skill_detail = RichTextLabel.new()
	_skill_detail.custom_minimum_size = Vector2(0, 140)
	_skill_detail.bbcode_enabled = true
	_skill_detail.scroll_active = true
	sv.add_child(_skill_detail)
	var use_skill := Button.new()
	use_skill.text = "Target Selected Skill"
	use_skill.pressed.connect(_confirm_skill)
	sv.add_child(use_skill)

	_combat_log = RichTextLabel.new()
	_combat_log.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_combat_log.offset_left = -392
	_combat_log.offset_top = -208
	_combat_log.offset_right = -12
	_combat_log.offset_bottom = -12
	_combat_log.bbcode_enabled = true
	_combat_log.scroll_active = true
	_combat_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_combat_log)


func _on_collapse() -> void:
	collapsed = not collapsed
	_side.visible = not collapsed
	collapse_toggled.emit()


func _on_filter(cat: String) -> void:
	category_filter = cat
	refresh_class_list()
	filter_changed.emit()


func _on_search(text: String) -> void:
	search_text = text
	refresh_class_list()
	filter_changed.emit()


func refresh_class_list() -> void:
	_class_list.clear()
	var classes: Array = _registry.filter_classes(category_filter, search_text)
	var select_idx := 0
	for i in classes.size():
		var data: UnitClassData = classes[i]
		_class_list.add_item("%s  [%s]" % [data.display_name, data.category_name()])
		_class_list.set_item_metadata(i, data.id)
		if data.id == selected_class_id:
			select_idx = i
	if classes.size() > 0:
		_class_list.select(select_idx)
		selected_class_id = String(_class_list.get_item_metadata(select_idx))


func _on_class_selected(index: int) -> void:
	selected_class_id = String(_class_list.get_item_metadata(index))
	class_chosen.emit(selected_class_id)
	var data: UnitClassData = _registry.get_class_data(selected_class_id)
	if data:
		show_class_preview(data, selected_tier)


func show_class_preview(data: UnitClassData, tier: int) -> void:
	inspected_unit = {}
	var stats := data.stats_for_tier(tier)
	_show_portrait(data.portrait_path)
	_stat_card.text = _format_card(data.display_name, data.tier_name(tier), data.category_name(), stats, data, "")
	_refresh_weapon_list()
	hide_skill_picker()


func show_unit_card(unit: Dictionary) -> void:
	inspected_unit = unit
	_show_portrait(String(unit.get("portrait_path", "")))
	_stat_card.text = _format_unit(unit)
	_refresh_weapon_list()


func portrait_visible() -> bool:
	return _portrait != null and _portrait.visible and _portrait.texture != null


func current_portrait_path() -> String:
	if _portrait == null or _portrait.texture == null:
		return ""
	return String(_portrait.texture.resource_path)


func show_skill_picker(unit: Dictionary, skills: Array) -> void:
	inspected_unit = unit
	_current_skills = skills
	_skill_panel.visible = true
	_skill_list.clear()
	var sp := int(unit.get("sp", 0))
	for i in skills.size():
		var skill: SkillData = skills[i]
		var locked := sp < skill.sp_cost
		var grade := skill.power_grade if skill.power_grade != "" else "-"
		var label := "%s  SP %d  %s  %s  R%s" % [
			skill.display_name, skill.sp_cost, grade, skill.element, str(skill.skill_range)
		]
		_skill_list.add_item(label)
		_skill_list.set_item_metadata(i, skill.id)
		if locked:
			_skill_list.set_item_disabled(i, true)
			_skill_list.set_item_custom_fg_color(i, Color(0.55, 0.55, 0.6))
	if skills.size() > 0:
		_skill_list.select(0)
		_on_skill_selected(0)


func hide_skill_picker() -> void:
	if _skill_panel:
		_skill_panel.visible = false


func skill_picker_visible() -> bool:
	return _skill_panel != null and _skill_panel.visible


func set_combat_log(lines: Array) -> void:
	if _combat_log == null:
		return
	var text := "[b]Combat Log[/b]\n"
	var start := maxi(0, lines.size() - 8)
	for i in range(start, lines.size()):
		text += str(lines[i]) + "\n"
	_combat_log.text = text


func _show_portrait(path: String) -> void:
	if _portrait == null:
		return
	var cleaned := path.strip_edges()
	if cleaned == "" or not ResourceLoader.exists(cleaned):
		_portrait.texture = null
		_portrait.visible = false
		return
	_portrait.texture = load(cleaned)
	_portrait.visible = _portrait.texture != null


func _format_card(name: String, tier_name: String, category: String, stats: Dictionary, data: UnitClassData, extra: String) -> String:
	var apt := data.aptitudes_for_tier(selected_tier)
	return "[b]%s[/b]  %s\n%s\n%s\nHP %s  SP %s\nATK %s  DEF %s  INT %s  RES %s\nHIT %s  SPD %s\nMV %s  JM %s  TH %s  CRT %s  CTR %s\nWeapon: %s\nApt HP %s ATK %s INT %s\nEvility: [b]%s[/b]\n%s" % [
		name, tier_name, category, data.role_summary,
		stats.get("hp", data.hp), stats.get("sp", data.sp),
		stats.get("atk", data.atk), stats.get("def", data.def),
		stats.get("int_stat", data.int_stat), stats.get("res", data.res),
		stats.get("hit", data.hit), stats.get("spd", data.spd),
		data.move_range, data.jump_height, data.throw_range, data.critical_rate, data.counter_count,
		data.weapon_forte,
		apt.get("hp", 100), apt.get("atk", 100), apt.get("int", 100),
		data.unique_evility_name, data.unique_evility_desc,
	]


func _format_unit(unit: Dictionary) -> String:
	var extra := "HP %d/%d   SP %d/%d   Team %s" % [
		int(unit.get("hp", 0)), int(unit.get("max_hp", 0)),
		int(unit.get("sp", 0)), int(unit.get("max_sp", 0)),
		"Player" if int(unit.get("team", 0)) == 0 else "Enemy"
	]
	var apt: Dictionary = unit.get("aptitudes", {})
	var eres: Dictionary = unit.get("elemental_resist", {})
	var wres: Dictionary = unit.get("weapon_resist", {})
	var buffs: Dictionary = unit.get("buffs", {})
	var ailments: Array = unit.get("ailments", [])
	return "[b]%s[/b]  %s\n%s  |  %s\nHP %s/%s  SP %s/%s\nATK %s  DEF %s  INT %s  RES %s\nHIT %s  SPD %s\nMV %s  JM %s  TH %s  CRT %s  CTR %s\nWeapon: %s  [%s R%s]  Range %s\nApt HP %s SP %s ATK %s DEF %s INT %s RES %s HIT %s SPD %s\nElem F%s W%s I%s S%s\nWpn F%s Sw%s Sp%s B%s G%s A%s St%s M%s\nEvility: [b]%s[/b]\n%s\nBuffs: %s\nAilments: %s" % [
		unit.get("display_name", ""), unit.get("tier_name", ""),
		unit.get("category", ""), extra,
		unit.get("hp", 0), unit.get("max_hp", 0), unit.get("sp", 0), unit.get("max_sp", 0),
		unit.get("atk", 0), unit.get("def", 0), unit.get("int_stat", 0), unit.get("res", 0),
		unit.get("hit", 0), unit.get("spd", 0),
		unit.get("move_range", 0), unit.get("jump_height", 0), unit.get("throw_range", 0),
		unit.get("critical_rate", 0), unit.get("counter_count", 0),
		unit.get("weapon_name", unit.get("weapon_forte", "")), unit.get("weapon_type", ""), unit.get("weapon_rank", 0),
		unit.get("attack_range", 1),
		apt.get("hp", "-"), apt.get("sp", "-"), apt.get("atk", "-"), apt.get("def", "-"),
		apt.get("int", "-"), apt.get("res", "-"), apt.get("hit", "-"), apt.get("spd", "-"),
		eres.get("fire", 0), eres.get("wind", 0), eres.get("ice", 0), eres.get("star", 0),
		wres.get("fist", 0), wres.get("sword", 0), wres.get("spear", 0), wres.get("bow", 0),
		wres.get("gun", 0), wres.get("axe", 0), wres.get("staff", 0), wres.get("monster", 0),
		unit.get("evility_name", ""), unit.get("evility_desc", ""),
		str(buffs) if not buffs.is_empty() else "none",
		", ".join(ailments) if ailments.size() > 0 else "none",
	]


func _refresh_weapon_list() -> void:
	if _weapon_list == null:
		return
	_weapon_list.clear()
	var type_filter := "ALL"
	if _weapon_type and _weapon_type.selected >= 0:
		type_filter = String(_weapon_type.get_item_metadata(_weapon_type.selected))
	var rank_filter := 0
	if _weapon_rank:
		rank_filter = _weapon_rank.selected
	var data: UnitClassData = null
	if not inspected_unit.is_empty():
		data = _registry.get_class_data(String(inspected_unit.get("class_id", "")))
	elif selected_class_id != "":
		data = _registry.get_class_data(selected_class_id)
	var weapons := WeaponDatabase.filter_weapons(type_filter, rank_filter)
	var shown := 0
	for weapon in weapons:
		if data and not WeaponDatabase.can_equip(data, weapon):
			continue
		_weapon_list.add_item("R%d  %s  [%s]  ATK %d INT %d" % [weapon.rank, weapon.display_name, weapon.weapon_type, weapon.atk, weapon.int_stat])
		_weapon_list.set_item_metadata(shown, weapon.id)
		shown += 1
		if shown >= 80:
			break


func _on_weapon_selected(_index: int) -> void:
	pass


func _on_weapon_activated(index: int) -> void:
	weapon_equip_requested.emit(String(_weapon_list.get_item_metadata(index)))


func _equip_selected_weapon() -> void:
	var selected := _weapon_list.get_selected_items()
	if selected.is_empty():
		return
	weapon_equip_requested.emit(String(_weapon_list.get_item_metadata(selected[0])))


func _on_skill_selected(index: int) -> void:
	if index < 0 or index >= _current_skills.size():
		return
	var skill: SkillData = _current_skills[index]
	_skill_detail.text = "[b]%s[/b]\nSP %d   Power %s %s%%\nElement %s   Scaling %s\nRange %s (%s)   Height +%s/-%s\nAoE %s   Target %s\nMastery %s\n%s" % [
		skill.display_name, skill.sp_cost, skill.power_grade, str(skill.power_percent),
		skill.element, skill.stat_scaling, str(skill.skill_range), skill.range_type,
		str(skill.height_up), str(skill.height_down), skill.aoe_shape, skill.target_type,
		str(skill.mastery_required) if skill.mastery_required > 0 else "-",
		skill.description
	]


func _on_skill_activated(index: int) -> void:
	if _skill_list.is_item_disabled(index):
		return
	skill_chosen.emit(String(_skill_list.get_item_metadata(index)))


func _confirm_skill() -> void:
	var selected := _skill_list.get_selected_items()
	if selected.is_empty():
		return
	if _skill_list.is_item_disabled(selected[0]):
		return
	skill_chosen.emit(String(_skill_list.get_item_metadata(selected[0])))


func set_status(text: String) -> void:
	_status.text = text


func set_phase(phase: int) -> void:
	_phase.text = "Player Phase" if phase == 0 else "Enemy Phase"
	_phase.modulate = Color(0.7, 0.9, 1.0) if phase == 0 else Color(1.0, 0.7, 0.7)
