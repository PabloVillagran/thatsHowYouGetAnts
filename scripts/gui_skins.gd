extends RefCounted

const ATLASES := {
	"standard": preload("res://assets/GUI/standard.png"),
	"blue": preload("res://assets/GUI/blue.png"),
	"black": preload("res://assets/GUI/black.png"),
	"green": preload("res://assets/GUI/green.png"),
	"pink": preload("res://assets/GUI/pink.png"),
}
const TEXT := {
	"standard": Color("#fff0c7"), "blue": Color("#dcfaff"), "black": Color.WHITE,
	"green": Color("#edfbd5"), "pink": Color("#fff0fa"),
}
static var _themes: Dictionary = {}


static func get_theme_for(id: String) -> Theme:
	if not _themes.has(id):
		_themes[id] = _build_theme(id)
	return _themes[id]


static func _build_theme(id: String) -> Theme:
	var result := Theme.new()
	var atlas: Texture2D = ATLASES[id]
	var normal := _frame(atlas, 0)
	var hover := _frame(atlas, 1)
	var pressed := _frame(atlas, 2)
	var panel := _frame(atlas, 3)
	var disabled := normal.duplicate() as StyleBoxTexture
	disabled.modulate_color = Color(0.74, 0.74, 0.74)
	result.set_stylebox("normal", "Button", normal)
	result.set_stylebox("hover", "Button", hover)
	result.set_stylebox("pressed", "Button", pressed)
	result.set_stylebox("hover_pressed", "Button", pressed)
	result.set_stylebox("disabled", "Button", disabled)
	result.set_stylebox("panel", "Panel", panel)
	result.set_stylebox("panel", "PanelContainer", panel)
	var text: Color = TEXT[id]
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0, 0, 0, 0.55)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color({"standard": "#ffcb62", "blue": "#72edff", "black": "#ffffff", "green": "#bce971", "pink": "#ff9ccd"}[id])
	result.set_stylebox("background", "ProgressBar", track)
	result.set_stylebox("fill", "ProgressBar", fill)
	result.set_color("font_color", "Label", text)
	result.set_color("font_color", "Button", text)
	result.set_color("font_disabled_color", "Button", text.darkened(0.25))
	result.set_color("font_hover_color", "Button", Color.WHITE)
	result.set_color("font_focus_color", "Button", text)
	_style_slider(result, text)
	for state in ["font_pressed_color", "font_hover_pressed_color"]:
		result.set_color(state, "Button", Color.BLACK if id == "black" else Color.WHITE)
	return result


# The four rows are normal, hovered, pressed and panel. Preserve pixel corners.
static func _frame(atlas: Texture2D, row: int) -> StyleBoxTexture:
	var frame := StyleBoxTexture.new()
	frame.texture = atlas
	frame.region_rect = Rect2(0, row * 32, 64, 32)
	frame.set_texture_margin_all(15)
	frame.content_margin_left = 12
	frame.content_margin_right = 12
	frame.content_margin_top = 7
	frame.content_margin_bottom = 7
	return frame


static func _style_slider(result: Theme, text: Color) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = text.darkened(0.72)
	track.set_content_margin_all(3)
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = text.darkened(0.22)
	result.set_stylebox("slider", "HSlider", track)
	result.set_stylebox("grabber_area", "HSlider", fill)
	result.set_stylebox("grabber_area_highlight", "HSlider", fill)
