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

var selected_class_id: String = "warrior"
var selected_tier: int = 1
var selected_team: int = 0
var category_filter: String = "ALL"
var search_text: String = ""
var collapsed: bool = false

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
	_side.offset_right = 372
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
	_class_list.custom_minimum_size = Vector2(0, 240)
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
	_portrait.custom_minimum_size = Vector2(0, 168)
	_portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_portrait.visible = false
	v.add_child(_portrait)

	_stat_card = RichTextLabel.new()
	_stat_card.custom_minimum_size = Vector2(300, 200)
	_stat_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stat_card.bbcode_enabled = true
	_stat_card.fit_content = false
	_stat_card.scroll_active = true
	v.add_child(_stat_card)

	_action_box = HBoxContainer.new()
	v.add_child(_action_box)
	for act in ["Move", "Attack", "Lift", "Wait"]:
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
	_phase.position = Vector2(390, 16)

	_status = Label.new()
	_status.text = "Select a class, then click a tile to spawn."
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_status)
	_status.position = Vector2(390, 42)

	_hint = Label.new()
	_hint.text = "Q/E rotate  |  WASD pan  |  Wheel zoom  |  RMB/Esc cancel move  |  Click unit to inspect"
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_hint)
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_hint.offset_left = 390
	_hint.offset_top = -36
	_hint.offset_right = 1200
	_hint.offset_bottom = -12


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
	var stats := data.stats_for_tier(tier)
	_show_portrait(data.portrait_path)
	_stat_card.text = _format_card(data.display_name, data.tier_name(tier), data.category_name(), stats, data, "")


func show_unit_card(unit: Dictionary) -> void:
	var stats := {
		"hp": unit.get("hp", 0), "sp": unit.get("sp", 0),
		"atk": unit.get("atk", 0), "def": unit.get("def", 0),
		"int_stat": unit.get("int_stat", 0), "res": unit.get("res", 0),
		"hit": unit.get("hit", 0), "spd": unit.get("spd", 0),
	}
	var extra := "HP %d/%d   Team %s" % [
		int(unit.get("hp", 0)), int(unit.get("max_hp", 0)),
		"Player" if int(unit.get("team", 0)) == 0 else "Enemy"
	]
	_show_portrait(String(unit.get("portrait_path", "")))
	_stat_card.text = "[b]%s[/b]  %s\n%s  |  %s\n%s\nHP %s  SP %s\nATK %s  DEF %s  INT %s  RES %s\nHIT %s  SPD %s\nMV %s  JM %s  TH %s\nWeapon: %s   Range %s\nEvility: [b]%s[/b]\n%s" % [
		unit.get("display_name", ""), unit.get("tier_name", ""),
		unit.get("category", ""), extra,
		"",
		stats.hp, stats.sp, stats.atk, stats.def, stats.int_stat, stats.res, stats.hit, stats.spd,
		unit.get("move_range", 0), unit.get("jump_height", 0), unit.get("throw_range", 0),
		unit.get("weapon_forte", ""), unit.get("attack_range", 1),
		unit.get("evility_name", ""), unit.get("evility_desc", ""),
	]


func portrait_visible() -> bool:
	return _portrait != null and _portrait.visible and _portrait.texture != null


func current_portrait_path() -> String:
	if _portrait == null or _portrait.texture == null:
		return ""
	return String(_portrait.texture.resource_path)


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
	return "[b]%s[/b]  %s\n%s\n%s\nHP %s  SP %s\nATK %s  DEF %s  INT %s  RES %s\nHIT %s  SPD %s\nMV %s  JM %s  TH %s\nWeapon: %s\nEvility: [b]%s[/b]\n%s" % [
		name, tier_name, category, data.role_summary,
		stats.get("hp", data.hp), stats.get("sp", data.sp),
		stats.get("atk", data.atk), stats.get("def", data.def),
		stats.get("int_stat", data.int_stat), stats.get("res", data.res),
		stats.get("hit", data.hit), stats.get("spd", data.spd),
		data.move_range, data.jump_height, data.throw_range,
		data.weapon_forte, data.unique_evility_name, data.unique_evility_desc,
	]


func set_status(text: String) -> void:
	_status.text = text


func set_phase(phase: int) -> void:
	_phase.text = "Player Phase" if phase == 0 else "Enemy Phase"
	_phase.modulate = Color(0.7, 0.9, 1.0) if phase == 0 else Color(1.0, 0.7, 0.7)
