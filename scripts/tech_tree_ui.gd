extends Node

const TechTreeIcon = preload("res://scripts/tech_tree_icon.gd")
const BRANCHES := {
	"Colony Upgrades": ["carry_capacity", "speed", "food_source_size", "food_source_amount", "gathering_time"],
	"Defense Upgrades": ["warrior_damage", "warrior_endurance", "warrior_training", "warrior_patrol_radius"],
	"Protein Production": ["farm_yield", "collector_speed"]
}
const NODE_DETAILS := {
	"carry_capacity": ["Carry Capacity", "Workers carry more food each trip.", "Unlocks at 10 workers."],
	"speed": ["Ant Speed", "Raises movement speed for the colony.", "Requires 20 workers and a Carry Capacity level."],
	"food_source_size": ["Food Source Size", "Adds food capacity to each source.", "Incremental: requires Carry Capacity level 5."],
	"food_source_amount": ["Food Source Amount", "Adds another food source.", "Incremental: requires 2 queens."],
	"gathering_time": ["Gathering Time", "Reduces the time workers spend gathering.", "Incremental: requires Speed level 1."],
	"warrior_damage": ["Warrior Damage", "Raises damage dealt per attack.", "Requires 25 workers."],
	"warrior_endurance": ["Warrior Endurance", "Raises warrior maximum health.", "Requires 25 workers."],
	"warrior_training": ["Warrior Training", "Raises warrior movement speed. Maximum level 5.", "Requires 25 workers."],
	"warrior_patrol_radius": ["Patrol Radius", "Expands the defended patrol area.", "Requires 25 workers."],
	"farm_yield": ["Mushroom Yield", "Raises protein yield from all farms by 1.", "Costs food and protein; both costs grow by 1.4x."],
	"collector_speed": ["Collector Speed", "Raises collector movement speed by 10% per level.", "Available after the first defender; maximum level 5."],
	"ant_worker": ["Worker", "Workers forage and bring food back to the colony.", "Available from the start."],
	"ant_defender": ["Defender", "Defenders protect the colony from intruders.", "Unlocks at 25 workers."],
	"ant_queen": ["Queen", "Queens lead the colony and generate food.", "Buy additional queens after reaching 5 active defenders."],
	"ant_farmer": ["Farmer", "Farmers plant and replant mushroom farms.", "One farm per farmer; planting is free."],
	"ant_collector": ["Collector", "Collectors bring protein drops and mature mushrooms back to queens.", "Unlocks after buying your first defender."]
}

@onready var ui: CanvasLayer = get_parent()

var panel: PanelContainer
var tree_button: Button
var detail_title: Label
var detail_body: Label
var confirmation_button: Button
var selected_upgrade: Button
var role_nodes: Dictionary = {}
var button_style: StyleBox
var hover_style: StyleBox
var pressed_style: StyleBox


func _ready() -> void:
	call_deferred("_setup")


func _setup() -> void:
	var purchase_menu: VBoxContainer = ui.get_node("PurchaseScroll/PurchaseMenu")
	var upgrade_list: VBoxContainer = purchase_menu.get_node("UpgradeList")
	var unit_list: VBoxContainer = purchase_menu.get_node("UnitList")
	var sample_button: Button = unit_list.get_child(0) as Button
	button_style = sample_button.get_theme_stylebox("normal").duplicate()
	hover_style = sample_button.get_theme_stylebox("hover").duplicate()
	pressed_style = sample_button.get_theme_stylebox("pressed").duplicate()

	ui.get_node("PurchaseListToggle").hide()
	ui.get_node("PurchaseScroll").offset_top = -242.0
	ui.get_node("PurchaseScroll").offset_bottom = 0.0
	upgrade_list.hide()

	tree_button = Button.new()
	tree_button.name = "TechTreeButton"
	tree_button.text = "Tech Tree"
	tree_button.anchor_left = 1.0
	tree_button.anchor_right = 1.0
	tree_button.offset_left = -164.0
	tree_button.offset_right = -12.0
	tree_button.offset_top = 160.0
	tree_button.offset_bottom = 208.0
	tree_button.add_theme_stylebox_override("normal", button_style)
	tree_button.add_theme_stylebox_override("hover", hover_style)
	tree_button.add_theme_stylebox_override("pressed", pressed_style)
	tree_button.add_theme_color_override("font_color", Color(0.98, 0.91, 0.69, 1))
	tree_button.pressed.connect(_toggle_tree)
	ui.add_child(tree_button)

	panel = PanelContainer.new()
	panel.name = "TechTreePanel"
	panel.anchor_left = 0.06
	panel.anchor_top = 0.20
	panel.anchor_right = 0.94
	panel.anchor_bottom = 0.78
	panel.add_theme_stylebox_override("panel", button_style.duplicate())
	panel.visible = false
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.add_child(panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 7)
	panel.add_child(layout)
	var header := HBoxContainer.new()
	layout.add_child(header)
	var title := Label.new()
	title.text = "TECH TREE"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 23)
	title.add_theme_color_override("font_color", Color(0.98, 0.91, 0.69, 1))
	header.add_child(title)
	var close_button := Button.new()
	close_button.text = "Close"
	close_button.add_theme_stylebox_override("normal", button_style.duplicate())
	close_button.add_theme_stylebox_override("hover", hover_style.duplicate())
	close_button.add_theme_stylebox_override("pressed", pressed_style.duplicate())
	close_button.pressed.connect(_toggle_tree)
	header.add_child(close_button)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	scroll.add_child(content)
	_build_ant_path(content)

	var buttons_by_kind := {}
	for child in upgrade_list.get_children():
		var button := child as Button
		if button != null:
			buttons_by_kind[button.purchase_kind] = button
			_configure_upgrade_button(button, button.purchase_kind)
	var ant_source = get_tree().current_scene.get_node("AntSource")

	for branch_name in BRANCHES:
		var branch := VBoxContainer.new()
		branch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		branch.add_theme_constant_override("separation", 4)
		content.add_child(branch)
		var branch_title := Label.new()
		branch_title.text = branch_name
		branch_title.add_theme_font_size_override("font_size", 18)
		branch_title.add_theme_color_override("font_color", Color(0.98, 0.91, 0.69, 1))
		branch.add_child(branch_title)
		if branch_name == "Colony Upgrades":
			_add_dependency_row(branch, ["ant_worker"], "carry_capacity", "10 workers", buttons_by_kind, upgrade_list)
			_add_dependency_row(branch, ["ant_worker", "carry_capacity"], "speed", "20 workers + Carry I", buttons_by_kind, upgrade_list)
			_add_dependency_row(branch, ["carry_capacity"], "food_source_size", "Carry V", buttons_by_kind, upgrade_list)
			_add_dependency_row(branch, ["speed"], "gathering_time", "Speed I", buttons_by_kind, upgrade_list)
			_add_dependency_row(branch, ["ant_queen"], "food_source_amount", "2 queens", buttons_by_kind, upgrade_list)
		elif branch_name == "Defense Upgrades":
			for purchase_kind in BRANCHES[branch_name]:
				_add_dependency_row(branch, ["ant_worker"], purchase_kind, "25 workers", buttons_by_kind, upgrade_list)
		else:
			_add_independent_nodes(branch, BRANCHES[branch_name], buttons_by_kind, upgrade_list)

	upgrade_list.show()
	_build_description(layout)
	_refresh_ant_path()
	GameState.economy_changed.connect(_refresh_confirmation)
	GameState.food_changed.connect(_refresh_confirmation)
	GameState.proteins_changed.connect(_refresh_confirmation)


func _build_ant_path(content: VBoxContainer) -> void:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 4)
	content.add_child(section)
	var heading := Label.new()
	heading.text = "Ant Path"
	heading.add_theme_font_size_override("font_size", 18)
	heading.add_theme_color_override("font_color", Color(0.98, 0.91, 0.69, 1))
	section.add_child(heading)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 0)
	section.add_child(grid)
	var worker := _make_role_node("ant_worker")
	var defender := _make_role_node("ant_defender")
	var queen := _make_role_node("ant_queen")
	var farmer := _make_role_node("ant_farmer")
	var collector := _make_role_node("ant_collector")
	grid.add_child(worker)
	grid.add_child(_make_arrow("→", "25 workers"))
	grid.add_child(defender)
	grid.add_child(_make_arrow("→", "5 defenders"))
	grid.add_child(queen)
	grid.add_child(Control.new())
	grid.add_child(_make_arrow("↓", "1 defender"))
	grid.add_child(Control.new())
	grid.add_child(_make_arrow("↓", "1 defender"))
	grid.add_child(Control.new())
	grid.add_child(Control.new())
	grid.add_child(farmer)
	grid.add_child(Control.new())
	grid.add_child(collector)
	grid.add_child(Control.new())


func _make_role_node(kind: String) -> Button:
	var node := _create_icon_button(kind)
	role_nodes[kind] = node
	node.mouse_entered.connect(_show_description.bind(kind, null))
	node.focus_entered.connect(_show_description.bind(kind, null))
	node.pressed.connect(_show_description.bind(kind, null))
	return node


func _make_arrow(symbol: String, requirement: String) -> VBoxContainer:
	var arrow := VBoxContainer.new()
	arrow.custom_minimum_size = Vector2(30, 76)
	arrow.alignment = BoxContainer.ALIGNMENT_CENTER
	arrow.add_theme_constant_override("separation", 0)
	var glyph := Label.new()
	glyph.text = symbol
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph.add_theme_font_size_override("font_size", 23)
	glyph.add_theme_color_override("font_color", Color(0.96, 0.78, 0.40, 1))
	arrow.add_child(glyph)
	var caption := Label.new()
	caption.text = requirement
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 9)
	caption.add_theme_color_override("font_color", Color(0.89, 0.79, 0.60, 1))
	arrow.add_child(caption)
	return arrow


func _add_independent_nodes(parent: VBoxContainer, kinds: Array, buttons_by_kind: Dictionary, upgrade_list: VBoxContainer) -> void:
	var row := HFlowContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 7)
	parent.add_child(row)
	for kind in kinds:
		if buttons_by_kind.has(kind):
			_move_upgrade_button(buttons_by_kind[kind], row, upgrade_list)


func _add_dependency_row(parent: VBoxContainer, source_kinds: Array, target_kind: String, requirement: String, buttons_by_kind: Dictionary, upgrade_list: VBoxContainer) -> void:
	if not buttons_by_kind.has(target_kind):
		return
	var row := VBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 0)
	parent.add_child(row)
	var path := HBoxContainer.new()
	path.alignment = BoxContainer.ALIGNMENT_CENTER
	path.add_theme_constant_override("separation", 3)
	row.add_child(path)
	for index in range(source_kinds.size()):
		if index > 0:
			var plus := Label.new()
			plus.text = "+"
			plus.add_theme_color_override("font_color", Color(0.96, 0.78, 0.40, 1))
			path.add_child(plus)
		path.add_child(_make_prerequisite_icon(source_kinds[index]))
	path.add_child(_make_arrow("→", ""))
	_move_upgrade_button(buttons_by_kind[target_kind], path, upgrade_list)
	var caption := Label.new()
	caption.text = requirement
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 11)
	caption.add_theme_color_override("font_color", Color(0.89, 0.79, 0.60, 1))
	row.add_child(caption)


func _make_prerequisite_icon(kind: String) -> Control:
	var holder := PanelContainer.new()
	holder.custom_minimum_size = Vector2(58, 58)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_theme_stylebox_override("panel", button_style.duplicate())
	var icon = TechTreeIcon.new()
	icon.icon_kind = kind
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.custom_minimum_size = Vector2(44, 44)
	holder.add_child(icon)
	return holder


func _configure_upgrade_button(button: Button, kind: String) -> void:
	button.icon_only = true
	button.custom_minimum_size = Vector2(76, 76)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_stylebox_override("normal", button_style.duplicate())
	button.add_theme_stylebox_override("hover", hover_style.duplicate())
	button.add_theme_stylebox_override("pressed", pressed_style.duplicate())
	button.add_theme_stylebox_override("disabled", button_style.duplicate())
	_add_icon(button, kind)
	button.mouse_entered.connect(_show_description.bind(kind, button))
	button.focus_entered.connect(_show_description.bind(kind, button))
	button.pressed.connect(_show_description.bind(kind, button))
	button._refresh_state()


func _move_upgrade_button(button: Button, parent: Control, upgrade_list: VBoxContainer) -> void:
	upgrade_list.remove_child(button)
	parent.add_child(button)


func _create_icon_button(kind: String) -> Button:
	var node := Button.new()
	node.custom_minimum_size = Vector2(76, 76)
	node.focus_mode = Control.FOCUS_ALL
	node.add_theme_stylebox_override("normal", button_style.duplicate())
	node.add_theme_stylebox_override("hover", hover_style.duplicate())
	node.add_theme_stylebox_override("pressed", pressed_style.duplicate())
	node.add_theme_color_override("font_color", Color(0.98, 0.91, 0.69, 1))
	_add_icon(node, kind)
	return node


func _add_icon(node: Button, kind: String) -> void:
	var icon = TechTreeIcon.new()
	icon.icon_kind = kind
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.set_anchors_preset(Control.PRESET_CENTER)
	icon.offset_left = -26
	icon.offset_top = -26
	icon.offset_right = 26
	icon.offset_bottom = 26
	node.add_child(icon)


func _build_description(layout: VBoxContainer) -> void:
	var details := PanelContainer.new()
	details.custom_minimum_size = Vector2(0, 112)
	details.add_theme_stylebox_override("panel", button_style.duplicate())
	layout.add_child(details)
	var detail_layout := VBoxContainer.new()
	detail_layout.add_theme_constant_override("separation", 3)
	details.add_child(detail_layout)
	detail_title = Label.new()
	detail_title.text = "Select a node"
	detail_title.add_theme_font_size_override("font_size", 18)
	detail_title.add_theme_color_override("font_color", Color(0.98, 0.91, 0.69, 1))
	detail_layout.add_child(detail_title)
	detail_body = Label.new()
	detail_body.text = "Hover over an icon to read what it does and how to unlock it."
	detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_body.add_theme_color_override("font_color", Color(0.98, 0.91, 0.69, 1))
	detail_layout.add_child(detail_body)
	confirmation_button = Button.new()
	confirmation_button.text = "Confirm Purchase"
	confirmation_button.custom_minimum_size = Vector2(0, 44)
	confirmation_button.disabled = true
	confirmation_button.add_theme_stylebox_override("normal", button_style.duplicate())
	confirmation_button.add_theme_stylebox_override("hover", hover_style.duplicate())
	confirmation_button.add_theme_stylebox_override("pressed", pressed_style.duplicate())
	confirmation_button.add_theme_color_override("font_color", Color(0.98, 0.91, 0.69, 1))
	confirmation_button.pressed.connect(_confirm_selected_upgrade)
	detail_layout.add_child(confirmation_button)


func _show_description(kind: String, button: Button = null) -> void:
	if not NODE_DETAILS.has(kind):
		return
	selected_upgrade = button if button != null and button.icon_only else null
	var details: Array = NODE_DETAILS[kind]
	detail_title.text = details[0]
	detail_body.text = "%s\n%s" % [details[1], details[2]]
	if button != null and button.has_method("tech_tree_status"):
		detail_body.text += "\n" + button.call("tech_tree_status")
	if kind.begins_with("ant_"):
		var ant_source = get_tree().current_scene.get_node("AntSource")
		var role_counts := {
			"ant_worker": ant_source.worker_ants.size(),
			"ant_defender": ant_source.warrior_ants.size(),
			"ant_queen": ant_source.queen_ants.size(),
			"ant_farmer": ant_source.farmer_ants.size(),
			"ant_collector": ant_source.collector_ants.size()
		}
		detail_body.text += "\nCurrently active: %s" % role_counts[kind]
	_refresh_confirmation()


func _confirm_selected_upgrade() -> void:
	if selected_upgrade == null or not is_instance_valid(selected_upgrade) or selected_upgrade.disabled:
		return
	var purchase_kind: String = selected_upgrade.purchase_kind
	if selected_upgrade.purchase_from_tech_tree():
		_show_description(purchase_kind, selected_upgrade)


func _refresh_confirmation(_unused: int = 0) -> void:
	if not is_instance_valid(confirmation_button):
		return
	confirmation_button.disabled = selected_upgrade == null or not is_instance_valid(selected_upgrade) or not selected_upgrade.can_purchase_from_tech_tree()


func _toggle_tree() -> void:
	panel.visible = not panel.visible
	if panel.visible:
		_refresh_ant_path()
	get_viewport().gui_release_focus()


func _refresh_ant_path() -> void:
	var ant_source = get_tree().current_scene.get_node("AntSource")
	_set_role_state("ant_worker", true)
	_set_role_state("ant_defender", ant_source.worker_ants.size() >= ant_source.DEFENDER_UNLOCK_WORKERS)
	_set_role_state("ant_queen", ant_source.warrior_ants.size() >= ant_source.QUEEN_UNLOCK_DEFENDERS)
	_set_role_state("ant_farmer", GameState.farmer_unlocked)
	_set_role_state("ant_collector", GameState.farmer_unlocked)


func _set_role_state(kind: String, unlocked: bool) -> void:
	if role_nodes.has(kind):
		role_nodes[kind].modulate = Color.WHITE if unlocked else Color(0.48, 0.43, 0.34, 1)
