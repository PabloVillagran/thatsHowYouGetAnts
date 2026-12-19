class_name MushroomFarm
extends Node2D

const ProteinSprite := preload("res://scripts/protein_sprite.gd")
const GROWING_TEXTURE := preload("res://assets/Food/MushroomGrowing.png")
const MATURE_TEXTURE := preload("res://assets/Food/MushroomMature.png")
const BASE_PROTEIN_YIELD: int = 2
const GROWTH_SECONDS: float = 30.0
const MAX_HEALTH: float = 10.0
const DISPLAY_SCALE: float = 1.5

var mushrooms := Sprite2D.new()
var spores := ProteinSprite.new(true, 8.0)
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
	mushrooms.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mushrooms.scale = Vector2.ONE / DISPLAY_SCALE
	mushrooms.position = Vector2(0, -5) / DISPLAY_SCALE
	add_child(mushrooms)
	spores.position = Vector2(-11, -23) / DISPLAY_SCALE
	add_child(spores)


func _update_visual() -> void:
	mushrooms.texture = MATURE_TEXTURE if is_mature else GROWING_TEXTURE
	spores.visible = is_mature and not is_destroyed
	var damage_fraction := clampf(health / MAX_HEALTH, 0.0, 1.0)
	modulate = Color(0.55 + damage_fraction * 0.45, 0.55 + damage_fraction * 0.45, 0.55 + damage_fraction * 0.45, 1.0)
