class_name MushroomFarm
extends Node2D

const BASE_PROTEIN_YIELD: int = 2
const GROWTH_SECONDS: float = 30.0
const MAX_HEALTH: float = 10.0
const DISPLAY_SCALE: float = 1.5

var resource_type: String = "protein"
var growth_elapsed: float = 0.0
var health: float = MAX_HEALTH
var is_mature: bool = false
var is_destroyed: bool = false
var food_remaining: int:
	get:
		return BASE_PROTEIN_YIELD + GameState.farm_yield_upgrade_level if is_mature and not is_destroyed else 0


func _ready() -> void:
	add_to_group("mushroom_farms")
	_build_visual()
	_update_visual()


func _process(delta: float) -> void:
	if is_mature or is_destroyed:
		return
	growth_elapsed = minf(GROWTH_SECONDS, growth_elapsed + delta)
	if growth_elapsed >= GROWTH_SECONDS:
		is_mature = true
		_update_visual()


func initialize_from_state(state: Dictionary) -> void:
	health = clampf(float(state.get("health", MAX_HEALTH)), 0.0, MAX_HEALTH)
	is_mature = bool(state.get("mature", false))
	growth_elapsed = GROWTH_SECONDS if is_mature else clampf(float(state.get("growth_elapsed", 0.0)), 0.0, GROWTH_SECONDS)
	if health <= 0.0:
		is_destroyed = true
	_update_visual()


func apply_intruder_damage(amount: float) -> bool:
	if amount <= 0.0 or is_destroyed:
		return false
	health = maxf(0.0, health - amount)
	if health <= 0.0:
		is_destroyed = true
		queue_free()
	else:
		_update_visual()
	return is_destroyed


func harvest() -> int:
	if not is_mature or is_destroyed:
		return 0
	var yield_amount := food_remaining
	is_destroyed = true
	queue_free()
	return yield_amount


func save_state() -> Dictionary:
	if is_destroyed or not is_inside_tree():
		return {}
	return {
		"x": position.x,
		"y": position.y,
		"growth_elapsed": growth_elapsed,
		"mature": is_mature,
		"health": health,
	}


func _build_visual() -> void:
	z_index = 1
	scale = Vector2.ONE * DISPLAY_SCALE
	var ground := Polygon2D.new()
	ground.name = "Soil"
	ground.color = Color("#58653a")
	ground.polygon = _stepped_ellipse(12.0, 7.0)
	add_child(ground)
	_add_mushroom(Vector2(-5.0, -1.0), 0.78)
	_add_mushroom(Vector2(4.0, -2.0), 1.0)
	_add_mushroom(Vector2(0.0, 3.0), 0.68)


func _add_mushroom(offset: Vector2, scale_factor: float) -> void:
	var stem := Polygon2D.new()
	stem.color = Color("#e9d7a3")
	stem.polygon = PackedVector2Array([
		Vector2(-1.5, 0.0), Vector2(1.5, 0.0), Vector2(1.25, 5.0), Vector2(-1.25, 5.0),
	])
	stem.position = offset + Vector2(0.0, 0.5)
	stem.scale = Vector2.ONE * scale_factor
	add_child(stem)
	var cap := Polygon2D.new()
	cap.name = "Cap"
	cap.color = Color("#a96046")
	cap.polygon = PackedVector2Array([
		Vector2(-5.0, 1.5), Vector2(-4.0, -1.5), Vector2(-2.0, -3.0), Vector2(2.0, -3.0),
		Vector2(4.0, -1.5), Vector2(5.0, 1.5), Vector2(3.0, 2.0), Vector2(-3.0, 2.0),
	])
	cap.position = offset
	cap.scale = Vector2.ONE * scale_factor
	add_child(cap)
	var spot := Polygon2D.new()
	spot.color = Color("#e8c28d")
	spot.polygon = PackedVector2Array([Vector2(-1.0, -0.5), Vector2(1.0, -0.5), Vector2(1.0, 0.5), Vector2(-1.0, 0.5)])
	spot.position = offset + Vector2(0.0, -1.0)
	spot.scale = Vector2.ONE * scale_factor
	add_child(spot)


func _stepped_ellipse(radius_x: float, radius_y: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in range(12):
		var angle := TAU * float(index) / 12.0
		var x := snappedf(cos(angle) * radius_x, 2.0)
		var y := snappedf(sin(angle) * radius_y, 2.0)
		points.append(Vector2(x, y))
	return points


func _update_visual() -> void:
	for child in get_children():
		if child is Polygon2D and child.name == "Cap":
			child.color = Color("#c27a50") if is_mature else Color("#78904a")
	var damage_fraction := clampf(health / MAX_HEALTH, 0.0, 1.0)
	modulate = Color(0.55 + damage_fraction * 0.45, 0.55 + damage_fraction * 0.45, 0.55 + damage_fraction * 0.45, 1.0)
