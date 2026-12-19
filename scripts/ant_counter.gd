extends Label

const ROLE_ICONS := {
	"Queens": AntParticle.QUEEN_TEXTURE,
	"Workers": AntParticle.WORKER_TEXTURE,
	"Defenders": AntParticle.WARRIOR_TEXTURE,
	"Farmers": AntParticle.FARMER_TEXTURE,
	"Collectors": AntParticle.COLLECTOR_TEXTURE,
}

@onready var ant_source: Node = get_node("../../AntSource")
@onready var progress: ProgressBar = $Milestone
@onready var flash: ColorRect = $Milestone/Flash
var flash_tween: Tween
var details := PanelContainer.new()
var counts: Dictionary = {}
var held_touch := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_HELP
	_build_details()
	mouse_exited.connect(_on_mouse_exited)
	get_window().focus_exited.connect(_dismiss)
	GameState.economy_changed.connect(_refresh)
	_refresh()


func _build_details() -> void:
	details.name = "ColonyDetails"
	details.hide()
	details.z_index = 20
	details.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	add_child(details)
	details.set_anchors_preset(Control.PRESET_CENTER_TOP)
	details.offset_left = -144
	details.offset_right = 144
	details.offset_top = 48
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 6)
	details.add_child(grid)
	for role in ROLE_ICONS:
		var icon := TextureRect.new()
		icon.texture = ROLE_ICONS[role]
		icon.custom_minimum_size = Vector2(26, 32)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		grid.add_child(icon)
		var caption := Label.new()
		caption.text = role
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(caption)
		var count := Label.new()
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(count)
		counts[role] = count


func _refresh() -> void:
	var population := {
		"Queens": _count_role("Queens", ant_source.queen_ants),
		"Workers": _count_role("Workers", ant_source.worker_ants),
		"Defenders": _count_role("Defenders", ant_source.warrior_ants),
		"Farmers": _count_role("Farmers", ant_source.farmer_ants),
		"Collectors": _count_role("Collectors", ant_source.collector_ants),
	}
	var total := 0
	for amount in population.values():
		total += amount
	var previous := GameState.completed_milestones
	GameState.advance_milestones(population)
	if GameState.completed_milestones == GameState.MILESTONES.size():
		text = "Live ants: %d  ·  All milestones completed" % total
		progress.value = progress.max_value
	else:
		var goal: Dictionary = GameState.MILESTONES[GameState.completed_milestones]
		progress.max_value = goal.target
		progress.value = population[goal.role]
		text = "Live ants: %d  ·  %s: %d/%d" % [total, goal.role, population[goal.role], goal.target]
	if GameState.completed_milestones > previous:
		if flash_tween != null:
			flash_tween.kill()
		flash.modulate.a = 0.95
		flash_tween = create_tween()
		flash_tween.tween_property(flash, "modulate:a", 0.0, 0.45)


func _count_role(role: String, ants: Array[AntParticle]) -> int:
	var living := 0
	for ant in ants:
		if is_instance_valid(ant) and not ant.is_dead and not ant.is_queued_for_deletion():
			living += 1
	counts[role].text = str(living)
	return living


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed and held_touch == -1:
		held_touch = event.index
		accept_event()
	elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		if not Rect2(Vector2.ZERO, size).has_point(event.position):
			return
	else:
		return
	if not details.visible:
		_refresh()
		details.show()


func _input(event: InputEvent) -> void:
	# A touch can end outside the counter after a drag.
	if event is InputEventScreenTouch and event.index == held_touch and (not event.pressed or event.canceled):
		_dismiss()


func _on_mouse_exited() -> void:
	if held_touch == -1:
		details.hide()


func _dismiss() -> void:
	held_touch = -1
	details.hide()
