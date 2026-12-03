extends CanvasLayer

const ANT_SKINS := ["Standard", "Blue Minimalist", "Black Minimalist", "Green Minimalist", "Pink Minimalist"]
const ANT_SKIN_IDS := ["standard", "blue", "black", "green", "pink"]
const BACKGROUND_SKINS := ["Grass", "Beach", "Void", "Soil"]
const BACKGROUND_SKIN_IDS := ["grass", "beach", "void", "soil"]
const UI_ATLAS: Texture2D = preload("res://assets/GUI/FreeDemo.png")

var menu_panel: PanelContainer
var selected_label: Label
var options_list: VBoxContainer
var ant_tab: Button
var background_tab: Button
var current_category: String = "ants"


func _ready() -> void:
	var button := Button.new()
	button.name = "SkinsButton"
	button.text = "SKINS"
	button.position = Vector2(12, 160)
	button.custom_minimum_size = Vector2(110, 44)
	_apply_button_style(button)
	button.pressed.connect(_toggle_menu)
	add_child(button)
	_build_picker()


func _build_picker() -> void:
	menu_panel = PanelContainer.new()
	menu_panel.name = "SkinPicker"
	menu_panel.position = Vector2(12, 208)
	menu_panel.size = Vector2(326, 396)
	menu_panel.visible = false
	menu_panel.z_index = 10
	menu_panel.add_theme_stylebox_override("panel", _make_panel_style())
	add_child(menu_panel)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18 if side != "top" else 14)
	menu_panel.add_child(margin)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 4)
	margin.add_child(content)
	var heading := Label.new()
	heading.text = "COLONY SKINS"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_color_override("font_color", Color("#f9e8b0"))
	heading.add_theme_font_size_override("font_size", 20)
	content.add_child(heading)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	content.add_child(tabs)
	ant_tab = _make_tab("ANT SKINS", "ants")
	background_tab = _make_tab("BACKGROUND SKINS", "backgrounds")
	ant_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	background_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ant_tab.add_theme_font_size_override("font_size", 12)
	background_tab.add_theme_font_size_override("font_size", 12)
	tabs.add_child(ant_tab)
	tabs.add_child(background_tab)
	selected_label = Label.new()
	selected_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	selected_label.add_theme_color_override("font_color", Color("#f9e8b0"))
	selected_label.add_theme_font_size_override("font_size", 13)
	content.add_child(selected_label)
	options_list = VBoxContainer.new()
	options_list.add_theme_constant_override("separation", 4)
	content.add_child(options_list)
	_refresh_category()


func _make_tab(text_value: String, category: String) -> Button:
	var tab := Button.new()
	tab.text = text_value
	tab.toggle_mode = true
	_apply_button_style(tab)
	tab.pressed.connect(_set_category.bind(category))
	return tab


func _make_panel_style() -> StyleBoxTexture:
	var panel_texture := AtlasTexture.new()
	panel_texture.atlas = UI_ATLAS
	panel_texture.region = Rect2(138, 149, 57, 20)
	var style := StyleBoxTexture.new()
	style.texture = panel_texture
	style.texture_margin_left = 12
	style.texture_margin_top = 7
	style.texture_margin_right = 12
	style.texture_margin_bottom = 7
	style.draw_center = true
	return style


func _apply_button_style(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _button_style(Rect2(138, 149, 57, 20)))
	button.add_theme_stylebox_override("hover", _button_style(Rect2(138, 182, 57, 20)))
	button.add_theme_stylebox_override("pressed", _button_style(Rect2(138, 215, 57, 20)))
	button.add_theme_color_override("font_color", Color("#f9e8b0"))
	button.add_theme_color_override("font_hover_color", Color("#fff2c5"))
	button.focus_mode = Control.FOCUS_NONE


func _button_style(region: Rect2) -> StyleBoxTexture:
	var atlas_texture := AtlasTexture.new()
	atlas_texture.atlas = UI_ATLAS
	atlas_texture.region = region
	var style := StyleBoxTexture.new()
	style.texture = atlas_texture
	style.texture_margin_left = 8
	style.texture_margin_top = 7
	style.texture_margin_right = 8
	style.texture_margin_bottom = 7
	return style


func _toggle_menu() -> void:
	menu_panel.visible = not menu_panel.visible
	_refresh_category()


func _set_category(category: String) -> void:
	current_category = category
	_refresh_category()


func _refresh_category() -> void:
	if options_list == null:
		return
	ant_tab.button_pressed = current_category == "ants"
	background_tab.button_pressed = current_category == "backgrounds"
	var names: Array = ANT_SKINS if current_category == "ants" else BACKGROUND_SKINS
	var ids: Array = ANT_SKIN_IDS if current_category == "ants" else BACKGROUND_SKIN_IDS
	var current_id := GameState.ant_skin if current_category == "ants" else GameState.background_skin
	var selected_index := ids.find(current_id)
	selected_label.text = "Selected: " + names[maxi(selected_index, 0)]
	for child in options_list.get_children():
		options_list.remove_child(child)
		child.queue_free()
	for index in range(names.size()):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		options_list.add_child(row)
		var preview := Control.new()
		preview.set_script(preload("res://scripts/skin_preview.gd"))
		preview.custom_minimum_size = Vector2(58, 36)
		preview.set("preview_type", current_category)
		preview.set("skin_id", ids[index])
		row.add_child(preview)
		var skin_button := Button.new()
		skin_button.text = names[index]
		skin_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		skin_button.custom_minimum_size = Vector2(0, 36)
		_apply_button_style(skin_button)
		skin_button.add_theme_font_size_override("font_size", 13)
		skin_button.pressed.connect(_select_skin.bind(current_category, ids[index]))
		row.add_child(skin_button)


func _select_skin(category: String, skin_id: String) -> void:
	if category == "ants":
		GameState.set_ant_skin(skin_id)
	else:
		GameState.set_background_skin(skin_id)
	_refresh_category()
