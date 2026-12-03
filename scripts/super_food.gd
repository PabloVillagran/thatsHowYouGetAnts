extends Area2D

signal collected

const BEE_TEXTURE: Texture2D = preload("res://assets/Powerups/Bee.png")
const VISUAL_DIAMETER: float = 40.0
const VISUAL_RADIUS: float = VISUAL_DIAMETER * 0.5
const LIFETIME_SECONDS: float = 15.0
const BASE_SCREEN_SIZE: float = 20.0
const MIN_SCREEN_SIZE: float = 30.0
const MIN_TOUCH_TARGET_PIXELS: float = 48.0
const SIZE_FACTOR_PER_ZOOM: float = 0.2

var lifetime_remaining: float = LIFETIME_SECONDS
var pickup_shape: CircleShape2D
var pickup_completed: bool = false
var path_elapsed: float = 0.0
var path_origin_screen: Vector2 = Vector2.ZERO
var path_initialized: bool = false
var last_scale_zoom: float = -1.0
var last_scale_parent_scale: float = -1.0


func _ready() -> void:
	add_to_group("super_food_collectibles")
	visible = false
	input_pickable = true
	rotation = 0.0
	var visual := Sprite2D.new()
	visual.name = "Visual"
	visual.texture = BEE_TEXTURE
	visual.centered = true
	visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visual.scale = Vector2.ONE * (VISUAL_DIAMETER / float(maxi(BEE_TEXTURE.get_width(), BEE_TEXTURE.get_height())))
	visual.z_index = 1
	add_child(visual)
	var collision := CollisionShape2D.new()
	collision.name = "PickupArea"
	pickup_shape = CircleShape2D.new()
	pickup_shape.radius = VISUAL_RADIUS
	collision.shape = pickup_shape
	add_child(collision)
	_add_glitter()
	input_event.connect(_on_input_event)
	if _update_screen_scale():
		_initialize_screen_path()
		visible = true
	else:
		input_pickable = false


func _process(delta: float) -> void:
	lifetime_remaining -= delta
	if lifetime_remaining <= 0.0:
		queue_free()
		return
	if _update_screen_scale():
		if not path_initialized:
			_initialize_screen_path()
		if not visible:
			input_pickable = true
			visible = true
		path_elapsed += delta
		_update_screen_path()


func _initialize_screen_path() -> void:
	path_origin_screen = get_viewport().get_canvas_transform() * global_position
	path_initialized = true


func _update_screen_path() -> void:
	if not path_initialized:
		return
	var viewport_size := get_viewport_rect().size
	var margin := MIN_SCREEN_SIZE * 0.5
	var horizontal_room := maxf(0.0, minf(path_origin_screen.x - margin, viewport_size.x - margin - path_origin_screen.x))
	var vertical_room := maxf(0.0, minf(path_origin_screen.y - margin, viewport_size.y - margin - path_origin_screen.y))
	var horizontal_radius := minf(viewport_size.x * 0.2, horizontal_room)
	var vertical_radius := minf(viewport_size.y * 0.16, vertical_room)
	var phase := path_elapsed * TAU / 5.0
	var screen_position := path_origin_screen + Vector2(horizontal_radius * sin(phase), vertical_radius * sin(phase * 2.0))
	global_position = get_viewport().get_canvas_transform().affine_inverse() * screen_position


func _update_screen_scale() -> bool:
	var active_camera := get_viewport().get_camera_2d()
	if active_camera == null:
		return false
	var camera_zoom := maxf(active_camera.zoom.x, 0.001)
	var parent_scale := 1.0
	if get_parent() is Node2D:
		parent_scale = maxf((get_parent() as Node2D).global_scale.x, 0.001)
	if is_equal_approx(camera_zoom, last_scale_zoom) and is_equal_approx(parent_scale, last_scale_parent_scale):
		return true
	last_scale_zoom = camera_zoom
	last_scale_parent_scale = parent_scale
	var screen_size := maxf(MIN_SCREEN_SIZE, BASE_SCREEN_SIZE * pow(SIZE_FACTOR_PER_ZOOM, camera_zoom - 1.0))
	var world_diameter := VISUAL_DIAMETER
	var scale_factor := screen_size / (world_diameter * parent_scale * camera_zoom)
	scale = Vector2.ONE * scale_factor
	if pickup_shape != null:
		var touch_diameter := maxf(MIN_TOUCH_TARGET_PIXELS, screen_size)
		pickup_shape.radius = touch_diameter / (2.0 * scale_factor * parent_scale * camera_zoom)
	return true


func _add_glitter() -> void:
	var glitter := CPUParticles2D.new()
	glitter.name = "Glitter"
	glitter.amount = 10
	glitter.lifetime = 0.8
	glitter.preprocess = 0.8
	glitter.local_coords = true
	glitter.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	glitter.emission_sphere_radius = VISUAL_RADIUS
	glitter.direction = Vector2.UP
	glitter.spread = 180.0
	glitter.gravity = Vector2.ZERO
	glitter.initial_velocity_min = 0.5
	glitter.initial_velocity_max = 5.0
	glitter.scale_amount_min = 0.35
	glitter.scale_amount_max = 0.8
	glitter.color = Color(1.0, 0.94, 0.55, 0.9)
	glitter.z_index = 3
	add_child(glitter)


func _on_input_event(_viewport: Node, event: InputEvent, _shape_index: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_pick_up()
	elif event is InputEventScreenTouch and event.pressed:
		_pick_up()


func _pick_up() -> void:
	if pickup_completed:
		return
	pickup_completed = true
	input_pickable = false
	collected.emit()
	queue_free()
