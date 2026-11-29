extends Node2D

signal depleted(source: Node2D)

const MIN_FOOD: int = 50
const MAX_FOOD: int = 300
const MIN_RADIUS: float = 8.0
const MAX_RADIUS: float = 24.0
const APPLE_TEXTURES: Array[Texture2D] = [
	preload("res://assets/Food/AppleFull.png"),
	preload("res://assets/Food/AppleOnce.png"),
	preload("res://assets/Food/AppleTwice.png")
]
const GREEN_APPLE_TEXTURES: Array[Texture2D] = [
	preload("res://assets/Food/GreenApple.png"),
	preload("res://assets/Food/GreenAppleOnce.png"),
	preload("res://assets/Food/GreenAppleTwice.png")
]
const LEAF_TEXTURES: Array[Texture2D] = [
	preload("res://assets/Food/Leaf.png"),
	preload("res://assets/Food/LeafOnce.png"),
	preload("res://assets/Food/LeafTwice.png")
]
const CANDY_TEXTURES: Array[Texture2D] = [preload("res://assets/Food/Candy.png")]

var starting_food: int = 0
var food_remaining: int = 0
var _depletion_step: int = 0
var _is_depleted: bool = false
var _texture_family_index: int = 0
var _texture_family: Array[Texture2D] = []
var _food_sprite: Sprite2D


func initialize(random: RandomNumberGenerator, food_multiplier: float = 1.0, food_bonus: int = 0) -> void:
	_food_sprite = get_node("Sprite2D") as Sprite2D
	starting_food = int(ceil(random.randi_range(MIN_FOOD, MAX_FOOD) * food_multiplier)) + maxi(0, food_bonus)
	food_remaining = starting_food
	var size_ratio := clampf(float(starting_food - MIN_FOOD) / float(MAX_FOOD - MIN_FOOD), 0.0, 1.0)
	var radius := lerpf(MIN_RADIUS, MAX_RADIUS, size_ratio)
	scale = Vector2.ONE * radius
	_texture_family_index = random.randi_range(0, 3)
	_set_texture_family(_texture_family_index)
	_apply_depletion_texture()
	add_to_group("food_sources")
	add_to_group("food_polygons")


func _set_texture_family(family_index: int) -> void:
	_texture_family_index = clampi(family_index, 0, 3)
	match _texture_family_index:
		0:
			_texture_family = APPLE_TEXTURES
		1:
			_texture_family = GREEN_APPLE_TEXTURES
		2:
			_texture_family = LEAF_TEXTURES
		_:
			_texture_family = CANDY_TEXTURES


func save_state() -> Dictionary:
	return {
		"kind": "source",
		"x": position.x,
		"y": position.y,
		"starting_food": starting_food,
		"food_remaining": food_remaining,
		"depletion_step": _depletion_step,
		"texture_family": _texture_family_index,
	}


func restore_state(state: Dictionary) -> void:
	_food_sprite = get_node("Sprite2D") as Sprite2D
	starting_food = maxi(1, int(state.get("starting_food", MIN_FOOD)))
	food_remaining = clampi(int(state.get("food_remaining", starting_food)), 1, starting_food)
	_depletion_step = clampi(int(state.get("depletion_step", 0)), 0, 3)
	_is_depleted = false
	_set_texture_family(int(state.get("texture_family", 0)))
	add_to_group("food_sources")
	add_to_group("food_polygons")
	scale = Vector2.ONE * _base_radius() * (1.0 - 0.25 * float(_depletion_step))
	_apply_depletion_texture()


func harvest(requested_amount: int) -> int:
	if requested_amount <= 0 or _is_depleted:
		return 0
	var collected := mini(requested_amount, food_remaining)
	food_remaining -= collected
	var new_step := 4 if food_remaining == 0 else mini(3, int((starting_food - food_remaining) * 4.0 / starting_food))
	if new_step > _depletion_step:
		_depletion_step = new_step
		scale = Vector2.ONE * _base_radius() * (1.0 - 0.25 * float(_depletion_step))
		_apply_depletion_texture()
	if food_remaining == 0:
		_is_depleted = true
		call_deferred("_finish_depletion")
	return collected


func increase_food_capacity(amount: int) -> void:
	if amount <= 0 or _is_depleted:
		return
	starting_food += amount
	food_remaining += amount
	scale = Vector2.ONE * _base_radius() * (1.0 - 0.25 * float(_depletion_step))


func _finish_depletion() -> void:
	depleted.emit(self)
	queue_free()


func _base_radius() -> float:
	var size_ratio := clampf(float(starting_food - MIN_FOOD) / float(MAX_FOOD - MIN_FOOD), 0.0, 1.0)
	return lerpf(MIN_RADIUS, MAX_RADIUS, size_ratio)


func _apply_depletion_texture() -> void:
	var texture_index := mini(_depletion_step, _texture_family.size() - 1)
	_food_sprite.texture = _texture_family[texture_index]
	var visible_region := _food_sprite.texture.get_image().get_used_rect()
	_food_sprite.region_enabled = true
	_food_sprite.region_rect = visible_region
	_food_sprite.scale = Vector2.ONE * (2.0 / maxf(float(visible_region.size.x), float(visible_region.size.y)))
