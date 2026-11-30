extends Area2D

signal collected

const TWIG_TEXTURE: Texture2D = preload("res://assets/Collectibles/Twig.png")
const VISUAL_DIAMETER: float = 34.0
const MIN_TOUCH_DIAMETER: float = 48.0

var pickup_shape: CircleShape2D
var pickup_completed: bool = false
var rotation_elapsed: float = 0.0


func _ready() -> void:
	add_to_group("twig_collectibles")
	visible = false
	input_pickable = false
	var visual := Sprite2D.new()
	visual.name = "Visual"
	visual.texture = TWIG_TEXTURE
	visual.centered = true
	visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visual.z_index = 1
	add_child(visual)
	var collision := CollisionShape2D.new()
	pickup_shape = CircleShape2D.new()
	collision.shape = pickup_shape
	add_child(collision)
	input_event.connect(_on_input_event)
	_update_screen_scale()


func _process(delta: float) -> void:
	_update_screen_scale()
	rotation_elapsed += delta
	rotation = deg_to_rad(15.0) * sin(rotation_elapsed * TAU / 2.4)


func _update_screen_scale() -> void:
	var active_camera := get_viewport().get_camera_2d()
	if active_camera == null:
		return
	var zoom := maxf(active_camera.zoom.x, 0.001)
	var parent_scale := 1.0
	if get_parent() is Node2D:
		parent_scale = maxf((get_parent() as Node2D).global_scale.x, 0.001)
	var scale_factor := VISUAL_DIAMETER / (float(maxi(TWIG_TEXTURE.get_width(), TWIG_TEXTURE.get_height())) * parent_scale * zoom)
	scale = Vector2.ONE * scale_factor
	pickup_shape.radius = MIN_TOUCH_DIAMETER / (2.0 * scale_factor * parent_scale * zoom)
	if not visible:
		visible = true
		input_pickable = true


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


func save_state() -> Dictionary:
	if pickup_completed:
		return {}
	return {"kind": "twig", "x": position.x, "y": position.y}
