class_name AntParticle
extends Polygon2D

enum AntType {
	QUEEN,
	WORKER,
	WARRIOR,
	FARMER,
	COLLECTOR,
}

enum State {
	idle,
	walking,
	gathering,
}

const QUEEN_TEXTURE: Texture2D = preload("res://assets/Ants/Queen.png")
const WORKER_TEXTURE: Texture2D = preload("res://assets/Ants/Worker.png")
const WARRIOR_TEXTURE: Texture2D = preload("res://assets/Ants/Warrior.png")
const STANDARD_BROWN_SHADER: Shader = preload("res://shaders/ant_standard_brown.gdshader")
const ANT_DISPLAY_SCALE: float = 2.0
static var _role_texture_cache: Dictionary = {}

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
var is_food_carrying_visual: bool = false
var standard_base_modulate: Color = Color.WHITE
var minimalist_base_fill: Color = Color.BLACK
var delivery_glow: float = 0.0:
	set(value):
		delivery_glow = clampf(value, 0.0, 1.0)
		_apply_food_carrying_visual()
var carried_proteins: int = 0
var farm_source: Node2D
var is_returning_food: bool = false
var food_gather_remaining: float = 0.0
var is_dead: bool = false
var combat_health: int = 0
var combat_max_health: int = 0
var displayed_health: int = -1
var displayed_max_health: int = -1
var combat_target_id: int = 0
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
	_update_health_legs()


func _process(_delta: float) -> void:
	if ant_type not in [AntType.QUEEN, AntType.WARRIOR]:
		return
	var max_health := combat_max_health
	if max_health <= 0:
		max_health = 20 if ant_type == AntType.QUEEN else 10 + 4 * GameState.warrior_endurance_level
	if displayed_health != combat_health or displayed_max_health != max_health:
		_update_health_legs()


func apply_type_appearance() -> void:
	polygon = PackedVector2Array()
	var old_segments := get_node_or_null("SkinSegments")
	if old_segments != null:
		old_segments.free()
	var old_outline := get_node_or_null("Outline")
	if old_outline != null:
		old_outline.free()
	var old_role_mark := get_node_or_null("RoleMark")
	if old_role_mark != null:
		old_role_mark.free()
	var ant_sprite := get_node_or_null("AntSprite") as Sprite2D
	if ant_sprite == null:
		ant_sprite = Sprite2D.new()
		ant_sprite.name = "AntSprite"
		add_child(ant_sprite)
	_clear_health_legs()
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
			ant_texture = _role_texture(AntType.FARMER)
			display_size = Vector2(3.5, 6.0)
		AntType.COLLECTOR:
			ant_texture = _role_texture(AntType.COLLECTOR)
			display_size = Vector2(3.4, 6.2)
	standard_base_modulate = Color.WHITE
	ant_sprite.modulate = standard_base_modulate
	if GameState.ant_skin != "standard":
		ant_sprite.visible = false
		ant_sprite.material = null
		_build_minimalist_skin()
		_apply_food_carrying_visual()
		return
	ant_sprite.visible = true
	ant_sprite.texture = ant_texture
	var brown_material := ShaderMaterial.new()
	brown_material.shader = STANDARD_BROWN_SHADER
	ant_sprite.material = brown_material
	ant_sprite.centered = true
	ant_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ant_sprite.scale = Vector2(display_size.x / ant_texture.get_width(), display_size.y / ant_texture.get_height()) * ANT_DISPLAY_SCALE
	_apply_food_carrying_visual()
	_build_health_legs()
	_update_health_legs()


func _build_minimalist_skin() -> void:
	var fill := Color("#000000")
	var outline := Color.WHITE
	match GameState.ant_skin:
		"blue":
			fill = Color("#2585e8")
			outline = Color("#173c70")
		"green":
			fill = Color("#35c85a")
			outline = Color("#2478d0")
		"pink":
			fill = Color("#ed62a6")
			outline = Color.WHITE
	var body_length := 3.0
	var body_width := 1.2
	match ant_type:
		AntType.QUEEN:
			body_length = 6.0
			body_width = 2.2
		AntType.WARRIOR:
			body_length = 5.0
			body_width = 1.8
		AntType.FARMER:
			body_length = 6.2
			body_width = 2.5
		AntType.COLLECTOR:
			body_length = 6.8
			body_width = 1.8
	var size := Vector2(body_width * 2.0, body_length)
	var corner_radius := 0.7 if ant_type == AntType.WORKER else 1.25
	polygon = _rounded_rectangle(size, corner_radius)
	minimalist_base_fill = fill
	color = fill
	var edge := Line2D.new()
	edge.name = "Outline"
	edge.points = PackedVector2Array(polygon)
	edge.points.append(polygon[0])
	edge.width = 0.5
	edge.default_color = outline
	edge.joint_mode = Line2D.LINE_JOINT_ROUND
	add_child(edge)
	_build_health_legs()
	_update_health_legs()
	_build_role_mark()


func _build_role_mark() -> void:
	if ant_type not in [AntType.FARMER, AntType.COLLECTOR]:
		return
	var mark := Polygon2D.new()
	mark.name = "RoleMark"
	mark.z_index = 1
	if ant_type == AntType.FARMER:
		mark.color = Color("#a5b95c")
		mark.polygon = PackedVector2Array([Vector2(0, -1.8), Vector2(0.8, -0.4), Vector2(0, 1.0), Vector2(-0.8, -0.4)])
		mark.position = Vector2(0, 1.0)
	else:
		mark.color = Color("#c5b6ec")
		mark.polygon = PackedVector2Array([Vector2(-1.0, -0.6), Vector2(1.0, -0.6), Vector2(1.0, 0.6), Vector2(-1.0, 0.6)])
		mark.position = Vector2(0, 1.0)
	add_child(mark)


static func _role_texture(role: AntType) -> Texture2D:
	if _role_texture_cache.has(role):
		return _role_texture_cache[role] as Texture2D
	var image := Image.create(24, 36, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var body_color := Color("#638a43") if role == AntType.FARMER else Color("#5867ad")
	var dark_color := Color("#354f2a") if role == AntType.FARMER else Color("#303956")
	var accent_color := Color("#b3c97a") if role == AntType.FARMER else Color("#c8b7ee")
	# Pixel stepped antennae, six legs, and an outlined three-part body.
	for index in range(4):
		_paint_pixel(image, 8 - index, 4 - index, dark_color)
		_paint_pixel(image, 15 + index, 4 - index, dark_color)
	for y in [13, 18, 23]:
		_paint_block(image, 3, y, 5, 1, dark_color)
		_paint_block(image, 16, y, 5, 1, dark_color)
	_paint_block(image, 8, 4, 8, 8, dark_color)
	_paint_block(image, 9, 5, 6, 6, body_color)
	_paint_pixel(image, 10, 8, accent_color)
	_paint_pixel(image, 13, 8, accent_color)
	_paint_block(image, 9, 12, 6, 7, dark_color)
	_paint_block(image, 10, 13, 4, 5, body_color)
	if role == AntType.FARMER:
		_paint_block(image, 5, 18, 14, 14, dark_color)
		_paint_block(image, 6, 19, 12, 12, body_color)
		_paint_block(image, 10, 22, 4, 2, accent_color)
		_paint_pixel(image, 12, 21, accent_color)
	else:
		_paint_block(image, 6, 19, 12, 13, dark_color)
		_paint_block(image, 7, 20, 10, 11, body_color)
		_paint_block(image, 8, 23, 8, 2, accent_color)
		_paint_block(image, 9, 27, 6, 2, accent_color)
	var texture := ImageTexture.create_from_image(image)
	_role_texture_cache[role] = texture
	return texture


static func _paint_block(image: Image, x: int, y: int, width: int, height: int, color_value: Color) -> void:
	for pixel_y in range(y, y + height):
		for pixel_x in range(x, x + width):
			_paint_pixel(image, pixel_x, pixel_y, color_value)


static func _paint_pixel(image: Image, x: int, y: int, color_value: Color) -> void:
	if x >= 0 and x < image.get_width() and y >= 0 and y < image.get_height():
		image.set_pixel(x, y, color_value)


func _clear_health_legs() -> void:
	var legs := get_node_or_null("HealthLegs")
	if legs != null:
		legs.free()


func _build_health_legs() -> void:
	_clear_health_legs()
	if ant_type not in [AntType.QUEEN, AntType.WARRIOR]:
		return
	var container := Node2D.new()
	container.name = "HealthLegs"
	add_child(container)
	for side_index in range(2):
		var side: float = -1.0 if side_index == 0 else 1.0
		for index in range(3):
			var y := float(index - 1) * 2.5
			var leg := Line2D.new()
			leg.name = "Leg%d_%d" % [int(side), index]
			leg.points = PackedVector2Array([
				Vector2(side * 1.8, y),
				Vector2(side * 3.0, y - 0.8),
				Vector2(side * 3.8, y + 0.6),
			])
			leg.width = 0.65
			leg.default_color = Color("#241a16")
			leg.antialiased = false
			container.add_child(leg)


func _update_health_legs() -> void:
	var container := get_node_or_null("HealthLegs")
	if container == null:
		return
	var max_health := combat_max_health
	if max_health <= 0:
		max_health = 20 if ant_type == AntType.QUEEN else 10 + 4 * GameState.warrior_endurance_level
	max_health = maxi(max_health, 1)
	var visible_legs := clampi(roundi(6.0 * float(combat_health) / float(max_health)), 0, 6)
	for index in range(6):
		var leg := container.get_child(index) as Line2D
		leg.visible = index < visible_legs
	displayed_health = combat_health
	displayed_max_health = max_health


func take_combat_damage(damage: int) -> void:
	if damage <= 0:
		return
	if combat_health == 0:
		combat_health -= damage
		_update_health_legs()
		return
	combat_health -= damage
	if combat_health <= 0:
		combat_health = 0
	_update_health_legs()


func set_food_carrying_visual(carrying_food: bool) -> void:
	is_food_carrying_visual = carrying_food
	_apply_food_carrying_visual()


func flash_delivery() -> void:
	var tween := create_tween()
	tween.tween_property(self, "delivery_glow", 1.0, 0.12)
	tween.tween_property(self, "delivery_glow", 0.0, 0.55)


func _apply_food_carrying_visual() -> void:
	if GameState.ant_skin == "standard":
		var ant_sprite := get_node_or_null("AntSprite") as Sprite2D
		if ant_sprite != null:
			var food_tint := Color(1.8, 1.55, 0.75, 1.0) if is_food_carrying_visual else Color.WHITE
			var glow_tint := Color.WHITE.lerp(Color(1.8, 1.55, 0.75, 1.0), delivery_glow)
			ant_sprite.modulate = standard_base_modulate * food_tint * glow_tint
	else:
		var fill := minimalist_base_fill.lightened(0.65) if is_food_carrying_visual else minimalist_base_fill
		color = fill.lerp(Color(1.0, 0.88, 0.48, 1.0), delivery_glow)


func _rounded_rectangle(size: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var half := size * 0.5
	var corner_radius := minf(radius, minf(half.x, half.y))
	var centers: Array[Vector2] = [
		Vector2(half.x - corner_radius, -half.y + corner_radius),
		Vector2(half.x - corner_radius, half.y - corner_radius),
		Vector2(-half.x + corner_radius, half.y - corner_radius),
		Vector2(-half.x + corner_radius, -half.y + corner_radius),
	]
	var start_angles: Array[float] = [-PI * 0.5, 0.0, PI * 0.5, PI]
	for corner in range(4):
		var center: Vector2 = centers[corner]
		for step in range(4):
			var angle: float = start_angles[corner] + (PI * 0.5) * float(step) / 3.0
			points.append(center + Vector2(cos(angle), sin(angle)) * corner_radius)
	return points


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
