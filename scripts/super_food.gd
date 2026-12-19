extends Area2D

signal collected

const SUGAR_TEXTURE: Texture2D = preload("res://assets/Powerups/PinkSugarCubes.svg")
const VISUAL_DIAMETER: float = 40.0
const VISUAL_RADIUS: float = VISUAL_DIAMETER * 0.5
const LIFETIME_SECONDS: float = 15.0
const BASE_SCREEN_SIZE: float = 20.0
const MIN_SCREEN_SIZE: float = 30.0
const MIN_TOUCH_TARGET_PIXELS: float = 48.0
const SIZE_FACTOR_PER_ZOOM: float = 0.2

var visual := Sprite2D.new()
var base_visual_scale: Vector2
var lifetime_remaining: float = LIFETIME_SECONDS
var pickup_shape: CircleShape2D
var pickup_completed: bool = false
var last_scale_zoom: float = -1.0
var last_scale_parent_scale: float = -1.0


func _ready() -> void:
	add_to_group("super_food_collectibles")
	visible = false
	input_pickable = true
	rotation = 0.0
	visual.name = "Visual"
	visual.texture = SUGAR_TEXTURE
	visual.centered = true
	visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visual.scale = Vector2.ONE * (VISUAL_DIAMETER / float(maxi(SUGAR_TEXTURE.get_width(), SUGAR_TEXTURE.get_height())))
	base_visual_scale = visual.scale
	visual.z_index = 1
	add_child(visual)
	var collision := CollisionShape2D.new()
	collision.name = "PickupArea"
	pickup_shape = CircleShape2D.new()
	pickup_shape.radius = VISUAL_RADIUS
	collision.shape = pickup_shape
	add_child(collision)
	input_event.connect(_on_input_event)
	if _update_screen_scale():
		visible = true
	else:
		input_pickable = false


func _process(delta: float) -> void:
	lifetime_remaining -= delta
	var elapsed := LIFETIME_SECONDS - lifetime_remaining
	visual.scale = base_visual_scale * (1.0 + 0.10 * sin(elapsed * TAU / 2.4))
	if lifetime_remaining <= 0.0:
		queue_free()
		return
	if _update_screen_scale():
		if not visible:
			input_pickable = true
			visible = true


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
