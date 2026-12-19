extends Polygon2D

const ProteinSprite := preload("res://scripts/protein_sprite.gd")
const LEAF_TEXTURE: Texture2D = preload("res://assets/Food/Leaf.png")

signal depleted(drop: Node2D)
signal player_collected(amount: int)

var food_remaining: int = 0
var resource_type: String = "food"
var player_collectible: bool = false
var pickup_completed: bool = false
var pickup_area: Area2D
var pickup_shape: CircleShape2D
var last_pickup_zoom: float = -1.0
var last_pickup_world_scale: float = -1.0
var collectible_kind: String = "drop"


func initialize(amount: int, tint: Color = Color(1.0, 0.78, 0.18, 1.0), size: float = 1.0, can_player_collect: bool = false) -> void:
	resource_type = "food"
	food_remaining = maxi(amount, 0)
	player_collectible = can_player_collect
	polygon = PackedVector2Array([
		Vector2(-0.5, -0.5),
		Vector2(0.5, -0.5),
		Vector2(0.5, 0.5),
		Vector2(-0.5, 0.5),
	])
	color = tint
	scale = Vector2.ONE * size
	add_to_group("food_drops")
	if player_collectible:
		pickup_area = Area2D.new()
		pickup_area.name = "PlayerPickupArea"
		pickup_area.input_pickable = true
		pickup_area.collision_layer = 1
		pickup_shape = CircleShape2D.new()
		var collision := CollisionShape2D.new()
		collision.name = "PickupShape"
		collision.shape = pickup_shape
		pickup_area.add_child(collision)
		pickup_area.input_event.connect(_on_pickup_input)
		add_child(pickup_area)


func initialize_protein(amount: int) -> void:
	initialize(amount, Color.TRANSPARENT)
	resource_type = "protein"
	add_to_group("protein_drops")
	add_child(ProteinSprite.new(false, 10.0))


func initialize_leaf(amount: int) -> void:
	initialize(amount, Color.WHITE, 1.0, false)
	# Leaves dropped by a twig are food for workers as well as player pickups.
	add_to_group("food_polygons")
	collectible_kind = "leaf"
	color = Color(1.0, 1.0, 1.0, 0.0)
	var leaf_sprite := Sprite2D.new()
	leaf_sprite.name = "LeafVisual"
	leaf_sprite.texture = LEAF_TEXTURE
	leaf_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	leaf_sprite.scale = Vector2.ONE * (12.0 / float(maxi(LEAF_TEXTURE.get_width(), LEAF_TEXTURE.get_height())))
	leaf_sprite.z_index = 1
	add_child(leaf_sprite)


func _process(_delta: float) -> void:
	if not player_collectible or pickup_shape == null:
		return
	var active_camera := get_viewport().get_camera_2d()
	if active_camera == null:
		return
	var world_scale := maxf(global_scale.x, 0.001)
	var camera_zoom := maxf(active_camera.zoom.x, 0.001)
	if is_equal_approx(camera_zoom, last_pickup_zoom) and is_equal_approx(world_scale, last_pickup_world_scale):
		return
	last_pickup_zoom = camera_zoom
	last_pickup_world_scale = world_scale
	pickup_shape.radius = 24.0 / (world_scale * camera_zoom)


func _on_pickup_input(_viewport: Node, event: InputEvent, _shape_index: int) -> void:
	if pickup_completed:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_collect_for_player()
	elif event is InputEventScreenTouch and event.pressed:
		_collect_for_player()


func _collect_for_player() -> void:
	if pickup_completed or food_remaining <= 0:
		return
	pickup_completed = true
	player_collectible = false
	if is_instance_valid(pickup_area):
		pickup_area.input_pickable = false
	var collected_amount := food_remaining
	food_remaining = 0
	if resource_type == "protein":
		GameState.add_proteins(collected_amount)
		GameState._save_active_game()
	else:
		player_collected.emit(collected_amount)
	call_deferred("_finish_depletion")


func save_state() -> Dictionary:
	if food_remaining <= 0:
		return {}
	return {
		"kind": "protein" if resource_type == "protein" else collectible_kind,
		"x": position.x,
		"y": position.y,
		"food_remaining": food_remaining,
		"tint": [color.r, color.g, color.b, color.a],
		"size": scale.x,
		"player_collectible": player_collectible,
		"forage_target": is_in_group("food_polygons"),
		"collectible_kind": collectible_kind,
	}


func harvest(requested_amount: int) -> int:
	if requested_amount <= 0 or food_remaining <= 0:
		return 0
	var collected := mini(requested_amount, food_remaining)
	food_remaining -= collected
	if food_remaining == 0:
		call_deferred("_finish_depletion")
	return collected


func _finish_depletion() -> void:
	depleted.emit(self)
	queue_free()
