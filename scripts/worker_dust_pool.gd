extends Node2D

const SPEC_CAPACITY: int = 3000
const SPEC_SIZE: float = 0.25
const SPEC_LIFETIME: float = 7.0

var spec_positions: PackedVector2Array
var spec_colors: PackedColorArray
var spec_lifetimes: PackedFloat32Array
var spec_active: PackedByteArray
var available_specs: Array[int] = []
var active_specs: Array[int] = []
var recycle_index: int = 0
var random := RandomNumberGenerator.new()


func _ready() -> void:
	random.randomize()
	spec_positions.resize(SPEC_CAPACITY)
	spec_colors.resize(SPEC_CAPACITY)
	spec_lifetimes.resize(SPEC_CAPACITY)
	spec_active.resize(SPEC_CAPACITY)
	for index in range(SPEC_CAPACITY - 1, -1, -1):
		available_specs.append(index)


func add_spec(spec_position: Vector2) -> void:
	var spec_index: int
	if available_specs.is_empty():
		spec_index = recycle_index
		recycle_index = (recycle_index + 1) % SPEC_CAPACITY
	else:
		spec_index = available_specs.pop_back()
		active_specs.append(spec_index)
	spec_positions[spec_index] = spec_position
	spec_lifetimes[spec_index] = SPEC_LIFETIME * random.randf_range(0.75, 1.25)
	spec_colors[spec_index] = Color(0.48, 0.39, 0.27, random.randf_range(0.35, 0.7))
	spec_active[spec_index] = 1
	queue_redraw()


func _process(delta: float) -> void:
	var changed := false
	for active_index in range(active_specs.size() - 1, -1, -1):
		var index: int = active_specs[active_index]
		spec_lifetimes[index] -= delta
		changed = true
		if spec_lifetimes[index] <= 0.0:
			spec_active[index] = 0
			available_specs.append(index)
			active_specs.remove_at(active_index)
	if changed:
		queue_redraw()


func _draw() -> void:
	var half_size := SPEC_SIZE * 0.5
	var spec_rect := Vector2(SPEC_SIZE, SPEC_SIZE)
	for index in active_specs:
		var fade := clampf(spec_lifetimes[index] / SPEC_LIFETIME, 0.0, 1.0)
		var color := spec_colors[index]
		color.a *= fade
		draw_rect(Rect2(spec_positions[index] - Vector2(half_size, half_size), spec_rect), color)
