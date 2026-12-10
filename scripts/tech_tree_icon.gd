extends Control

var icon_kind: String = "worker"

const INK := Color("#49351f")
const GOLD := Color("#f3d88f")
const LEAF := Color("#a5b95c")
const PALE := Color("#f5e8c4")


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.40
	draw_circle(center, radius, Color("#513c24"))
	draw_arc(center, radius, 0.0, TAU, 48, GOLD, 2.0, true)
	var scale_factor := radius / 24.0
	draw_set_transform(center, 0.0, Vector2.ONE * scale_factor)
	match icon_kind:
		"worker", "ant_worker": _draw_ant()
		"queen", "ant_queen":
			_draw_ant()
			_draw_crown()
		"warrior", "ant_defender", "farmer", "ant_farmer":
			_draw_ant()
			if icon_kind in ["farmer", "ant_farmer"]:
				_draw_leaf()
			else:
				_draw_shield()
		"collector", "ant_collector":
			_draw_ant()
			_draw_basket()
		"farm_yield": _draw_mushroom()
		"collector_speed": _draw_boot()
		"carry_capacity": _draw_crate()
		"speed": _draw_lightning()
		"gathering_time": _draw_hourglass()
		"food_source_size": _draw_apple(false)
		"food_source_amount": _draw_apple(true)
		"warrior_damage": _draw_sword()
		"warrior_endurance": _draw_shield()
		"warrior_training": _draw_boot()
		"warrior_patrol_radius": _draw_radar()
		_: _draw_ant()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_ant() -> void:
	draw_line(Vector2(-13, -6), Vector2(-20, -13), PALE, 2.0, true)
	draw_line(Vector2(-9, -8), Vector2(-11, -17), PALE, 2.0, true)
	draw_circle(Vector2(-10, 0), 5.5, PALE)
	draw_circle(Vector2(0, 0), 7.0, Color("#a85836"))
	draw_circle(Vector2(12, 0), 9.0, PALE)
	for side in [-1.0, 1.0]:
		draw_line(Vector2(-8, 3), Vector2(-17, 11 * side), PALE, 2.0, true)
		draw_line(Vector2(0, 4), Vector2(-1, 14 * side), PALE, 2.0, true)
		draw_line(Vector2(8, 3), Vector2(16, 11 * side), PALE, 2.0, true)


func _draw_crown() -> void:
	var points := PackedVector2Array([Vector2(-14, -13), Vector2(-8, -5), Vector2(0, -13), Vector2(8, -5), Vector2(14, -13), Vector2(12, -1), Vector2(-12, -1)])
	draw_colored_polygon(points, GOLD)
	draw_rect(Rect2(-12, 1, 24, 3), GOLD)


func _draw_shield() -> void:
	var points := PackedVector2Array([Vector2(0, -17), Vector2(14, -12), Vector2(12, 5), Vector2(0, 17), Vector2(-12, 5), Vector2(-14, -12)])
	draw_colored_polygon(points, GOLD)
	draw_polyline(PackedVector2Array([Vector2(0, -11), Vector2(8, -8), Vector2(7, 3), Vector2(0, 10), Vector2(-7, 3), Vector2(-8, -8), Vector2(0, -11)]), INK, 2.0, true)


func _draw_leaf() -> void:
	var points := PackedVector2Array([Vector2(-15, 10), Vector2(-11, -7), Vector2(1, -15), Vector2(15, -12), Vector2(11, 2), Vector2(-2, 13)])
	draw_colored_polygon(points, LEAF)
	draw_line(Vector2(-13, 12), Vector2(10, -11), PALE, 2.0, true)
	draw_line(Vector2(-3, 2), Vector2(-3, -7), PALE, 1.5, true)
	draw_line(Vector2(3, -4), Vector2(10, -3), PALE, 1.5, true)


func _draw_basket() -> void:
	draw_rect(Rect2(-12, 0, 24, 15), GOLD, false, 3.0)
	draw_line(Vector2(-9, 3), Vector2(9, 3), PALE, 2.0, true)
	draw_line(Vector2(-7, 8), Vector2(7, 8), PALE, 2.0, true)
	draw_line(Vector2(-15, -1), Vector2(0, -12), GOLD, 2.0, true)
	draw_line(Vector2(0, -12), Vector2(15, -1), GOLD, 2.0, true)


func _draw_mushroom() -> void:
	draw_rect(Rect2(-4, -1, 8, 17), PALE)
	var cap := PackedVector2Array([
		Vector2(-16, 1), Vector2(-14, -5), Vector2(-9, -11), Vector2(-3, -14),
		Vector2(4, -14), Vector2(11, -10), Vector2(15, -4), Vector2(16, 1),
	])
	draw_colored_polygon(cap, Color("#bd7655"))
	draw_circle(Vector2(-6, -5), 2.0, PALE)
	draw_circle(Vector2(5, -8), 2.0, PALE)


func _draw_crate() -> void:
	draw_rect(Rect2(-14, -12, 28, 25), GOLD, false, 3.0)
	draw_line(Vector2(-14, -4), Vector2(14, -4), PALE, 2.0, true)
	draw_line(Vector2(0, -12), Vector2(0, 13), PALE, 2.0, true)


func _draw_lightning() -> void:
	var points := PackedVector2Array([Vector2(3, -18), Vector2(-11, 2), Vector2(-2, 2), Vector2(-6, 18), Vector2(12, -5), Vector2(3, -5)])
	draw_colored_polygon(points, GOLD)


func _draw_hourglass() -> void:
	draw_line(Vector2(-12, -15), Vector2(12, -15), GOLD, 3.0, true)
	draw_line(Vector2(-12, 15), Vector2(12, 15), GOLD, 3.0, true)
	draw_line(Vector2(-9, -13), Vector2(9, 13), PALE, 2.5, true)
	draw_line(Vector2(9, -13), Vector2(-9, 13), PALE, 2.5, true)
	draw_line(Vector2(-6, 7), Vector2(6, 7), GOLD, 2.0, true)


func _draw_apple(multiple: bool) -> void:
	if multiple:
		_draw_apple_shape(Vector2(-8, 2), 0.62)
		_draw_apple_shape(Vector2(8, 2), 0.62)
		_draw_apple_shape(Vector2(0, -8), 0.62)
	else:
		_draw_apple_shape(Vector2.ZERO, 1.0)


func _draw_apple_shape(offset: Vector2, factor: float) -> void:
	draw_circle(offset + Vector2(-6, 1) * factor, 8.0 * factor, Color("#bd6340"))
	draw_circle(offset + Vector2(6, 1) * factor, 8.0 * factor, Color("#bd6340"))
	draw_circle(offset + Vector2(0, 5) * factor, 10.0 * factor, Color("#bd6340"))
	draw_line(offset + Vector2(0, -5) * factor, offset + Vector2(2, -13) * factor, INK, 2.0 * factor, true)


func _draw_eggs() -> void:
	for point in [Vector2(-8, 5), Vector2(7, 5), Vector2(0, -7)]:
		draw_circle(point, 7, PALE)
		draw_arc(point, 7, 0.0, TAU, 20, GOLD, 1.5, true)


func _draw_sword() -> void:
	draw_line(Vector2(-12, 12), Vector2(11, -13), PALE, 4.0, true)
	draw_line(Vector2(6, -9), Vector2(14, -17), GOLD, 2.0, true)
	draw_line(Vector2(-17, 7), Vector2(-7, 17), GOLD, 4.0, true)
	draw_line(Vector2(-13, 3), Vector2(-3, 13), GOLD, 2.0, true)


func _draw_boot() -> void:
	var points := PackedVector2Array([Vector2(-10, -15), Vector2(2, -15), Vector2(2, 2), Vector2(14, 8), Vector2(14, 15), Vector2(-15, 15), Vector2(-15, 8), Vector2(-8, 4)])
	draw_colored_polygon(points, GOLD)
	draw_line(Vector2(-7, 1), Vector2(2, 1), INK, 2.0, true)


func _draw_radar() -> void:
	draw_arc(Vector2.ZERO, 17, 0.0, TAU, 32, GOLD, 2.0, true)
	draw_arc(Vector2.ZERO, 10, 0.0, TAU, 24, PALE, 1.5, true)
	draw_line(Vector2.ZERO, Vector2(13, -11), LEAF, 3.0, true)
	draw_circle(Vector2.ZERO, 3, PALE)
