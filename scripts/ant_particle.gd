class_name AntParticle
extends Polygon2D

enum AntType {
	QUEEN,
	WORKER,
	WARRIOR,
	FARMER,
}

enum State {
	idle,
	walking,
	gathering,
}

const QUEEN_TEXTURE: Texture2D = preload("res://assets/Ants/Queen.png")
const WORKER_TEXTURE: Texture2D = preload("res://assets/Ants/Worker.png")
const WARRIOR_TEXTURE: Texture2D = preload("res://assets/Ants/Warrior.png")

@export var ant_type: AntType = AntType.WORKER
@export var move_speed: float = 28.0

var state: State = State.idle
var heading: Vector2 = Vector2.RIGHT
var target_position: Vector2
var idle_anchor: Vector2
var has_reached_destination: bool = false
var scatter_started_this_trip: bool = false
var gathered_this_trip: bool = false
var carried_food: int = 0
var carried_proteins: int = 0
var is_returning_food: bool = false
var food_gather_remaining: float = 0.0
var lifetime_remaining: float = -1.0
var is_dead: bool = false
var combat_health: int = 0
var attack_cooldown: float = 0.0
var food_source: Node2D
var forage_state: String = "exploring"
var forage_commitment: float = 0.0
var forage_decision_remaining: float = 0.0
var forage_stuck_timer: float = 0.0
var forage_stuck_check_remaining: float = 0.0
var forage_last_check_position: Vector2 = Vector2.ZERO
var forage_explore_remaining: float = 0.0
var forage_avoid_remaining: float = 0.0
var forage_return_position: Vector2 = Vector2.ZERO
var forage_last_trail_cell: Vector2i = Vector2i(-2147483648, -2147483648)


func _ready() -> void:
	add_to_group("ants")
	apply_type_appearance()
	target_position = position
	idle_anchor = position


func apply_type_appearance() -> void:
	polygon = PackedVector2Array()
	var ant_sprite := get_node_or_null("AntSprite") as Sprite2D
	if ant_sprite == null:
		ant_sprite = Sprite2D.new()
		ant_sprite.name = "AntSprite"
		add_child(ant_sprite)
	var ant_texture: Texture2D = WORKER_TEXTURE
	var display_size := Vector2(4.0, 8.0)
	match ant_type:
		AntType.QUEEN:
			ant_texture = QUEEN_TEXTURE
			display_size = Vector2(6.0, 9.0)
		AntType.WORKER:
			ant_texture = WORKER_TEXTURE
			display_size = Vector2(2.0, 3.0)
		AntType.WARRIOR:
			ant_texture = WARRIOR_TEXTURE
			display_size = Vector2(4.0, 8.0)
		AntType.FARMER:
			ant_texture = WORKER_TEXTURE
			display_size = Vector2(2.5, 3.75)
			ant_sprite.modulate = Color(1.25, 1.25, 1.25, 1.0)
	if ant_type != AntType.FARMER:
		ant_sprite.modulate = Color.WHITE
	ant_sprite.texture = ant_texture
	ant_sprite.centered = true
	ant_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ant_sprite.scale = Vector2(display_size.x / ant_texture.get_width(), display_size.y / ant_texture.get_height())


func set_state(next_state: State) -> void:
	state = next_state


func set_target(next_target: Vector2) -> void:
	target_position = next_target


func move_step(delta: float) -> void:
	var offset := target_position - position
	if offset.length_squared() <= 0.0001:
		return

	heading = offset.normalized()
	position = position.move_toward(target_position, move_speed * delta)
	rotation = heading.angle() + PI * 0.5


func is_at_target(tolerance: float = 1.0) -> bool:
	return position.distance_to(target_position) <= tolerance


func mark_dead() -> void:
	if is_dead:
		return
	is_dead = true
	queue_free()
