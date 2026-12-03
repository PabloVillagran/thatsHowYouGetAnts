extends Control

const UI_ATLAS: Texture2D = preload("res://assets/GUI/FreeDemo.png")
const WORKER_TEXTURE: Texture2D = preload("res://assets/Ants/Worker.png")
const BACKGROUND_TEXTURES := {
	"grass": preload("res://assets/Backgrounds/Grass.png"),
	"beach": preload("res://assets/Backgrounds/BeachSand.png"),
	"void": preload("res://assets/Backgrounds/Void.png"),
	"soil": preload("res://assets/Backgrounds/ColonySoil.png"),
}

var skin_id: String = "standard":
	set(value):
		skin_id = value
		queue_redraw()
var preview_type: String = "ants":
	set(value):
		preview_type = value
		queue_redraw()


func _draw() -> void:
	if preview_type == "backgrounds":
		var background: Texture2D = BACKGROUND_TEXTURES.get(skin_id, BACKGROUND_TEXTURES["grass"])
		draw_texture_rect(background, Rect2(Vector2.ZERO, size), false)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.98, 0.91, 0.69, 0.75), false, 1.0)
		return
	draw_texture_rect_region(UI_ATLAS, Rect2(Vector2.ZERO, size), Rect2(138, 149, 57, 20))
	if skin_id == "standard":
		var ant_size := Vector2(17, 26)
		draw_texture_rect(WORKER_TEXTURE, Rect2((size - ant_size) * 0.5, ant_size), false)
		return
	var fill := Color("#000000")
	var outline := Color.WHITE
	match skin_id:
		"blue":
			fill = Color("#2585e8")
			outline = Color("#173c70")
		"green":
			fill = Color("#35c85a")
			outline = Color("#2478d0")
		"pink":
			fill = Color("#ed62a6")
	var rect := Rect2((size - Vector2(12, 28)) * 0.5, Vector2(12, 28))
	var points := _rounded_rect_points(rect, 3.0)
	draw_colored_polygon(points, fill)
	var closed_points := points.duplicate()
	closed_points.append(points[0])
	draw_polyline(closed_points, outline, 1.25, true)


func _rounded_rect_points(rect: Rect2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var r := minf(radius, minf(rect.size.x, rect.size.y) * 0.5)
	var centers: Array[Vector2] = [
		Vector2(rect.end.x - r, rect.position.y + r),
		Vector2(rect.end.x - r, rect.end.y - r),
		Vector2(rect.position.x + r, rect.end.y - r),
		Vector2(rect.position.x + r, rect.position.y + r),
	]
	var start_angles: Array[float] = [-PI * 0.5, 0.0, PI * 0.5, PI]
	for corner in range(4):
		var center: Vector2 = centers[corner]
		for step in range(4):
			var angle: float = start_angles[corner] + PI * 0.5 * float(step) / 3.0
			points.append(center + Vector2(cos(angle), sin(angle)) * r)
	return points
