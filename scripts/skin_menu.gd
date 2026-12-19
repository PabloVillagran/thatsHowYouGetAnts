extends CanvasLayer

const GuiSkins = preload("res://scripts/gui_skins.gd")
const SKIN_NAMES := ["Standard", "Blue Minimalist", "Black Minimalist", "Green Minimalist", "Pink Minimalist"]
const SKIN_IDS := GameState.SKIN_IDS
const BACKGROUND_SKINS := ["Grass", "Beach", "Void", "Soil", "Street"]
const BACKGROUND_SKIN_IDS := ["grass", "beach", "void", "soil", "street"]

var menu_panel: PanelContainer
var selected_label: Label
var unlock_button: Button
var pending_skin := ""
var options_list: VBoxContainer
var ant_tab: Button
var background_tab: Button
var gui_tab: Button
var current_category: String = "ants"


func _ready() -> void:
	child_entered_tree.connect(_theme_child)
	GameState.gui_skin_changed.connect(_apply_theme)
	_apply_theme(GameState.gui_skin)
	var button := Button.new()
	button.name = "SkinsButton"
	button.text = "SKINS"
	button.position = Vector2(12, 160)
	button.custom_minimum_size = Vector2(110, 44)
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
	heading.add_theme_font_size_override("font_size", 20)
	content.add_child(heading)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	content.add_child(tabs)
	ant_tab = _make_tab("ANTS", "ants")
	background_tab = _make_tab("BACKGROUND", "backgrounds")
	gui_tab = _make_tab("GUI", "gui")
	for tab in [ant_tab, background_tab, gui_tab]:
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.add_theme_font_size_override("font_size", 12)
		tabs.add_child(tab)
	selected_label = Label.new()
	selected_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	selected_label.add_theme_font_size_override("font_size", 13)
	content.add_child(selected_label)
	options_list = VBoxContainer.new()
	options_list.add_theme_constant_override("separation", 4)
	content.add_child(options_list)
	unlock_button = Button.new()
	unlock_button.custom_minimum_size.y = 40
	unlock_button.pressed.connect(_confirm_unlock)
	content.add_child(unlock_button)
	GameState.proteins_changed.connect(_refresh_price)
	_refresh_category()


func _make_tab(text_value: String, category: String) -> Button:
	var tab := Button.new()
	tab.text = text_value
	tab.toggle_mode = true
	tab.pressed.connect(_set_category.bind(category))
	return tab


func _theme_child(child: Node) -> void:
	if child is Control:
		child.theme = GuiSkins.get_theme_for(GameState.gui_skin)
		child.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _apply_theme(_skin_id: String) -> void:
	for child in get_children():
		_theme_child(child)


func _toggle_menu() -> void:
	menu_panel.visible = not menu_panel.visible
	_refresh_category()


func _set_category(category: String) -> void:
	current_category = category
	_refresh_category()


func _refresh_category() -> void:
	if options_list == null:
		return
	pending_skin = ""
	unlock_button.hide()
	ant_tab.button_pressed = current_category == "ants"
	background_tab.button_pressed = current_category == "backgrounds"
	gui_tab.button_pressed = current_category == "gui"
	var names: Array = BACKGROUND_SKINS if current_category == "backgrounds" else SKIN_NAMES
	var ids: Array = BACKGROUND_SKIN_IDS if current_category == "backgrounds" else SKIN_IDS
	var current_id := GameState.ant_skin
	if current_category == "backgrounds":
		current_id = GameState.background_skin
	elif current_category == "gui":
		current_id = GameState.gui_skin
	var selected_index := ids.find(current_id)
	selected_label.text = "Selected: " + names[maxi(selected_index, 0)]
	for child in options_list.get_children():
		options_list.remove_child(child)
		child.queue_free()
	for index in range(names.size()):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		options_list.add_child(row)
		if current_category != "gui":
			var preview := Control.new()
			preview.set_script(preload("res://scripts/skin_preview.gd"))
			preview.custom_minimum_size = Vector2(58, 36)
			preview.set("preview_type", current_category)
			if current_category == "backgrounds":
				preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
			preview.set("skin_id", ids[index])
			row.add_child(preview)
		var skin_button := Button.new()
		var owned := GameState.owns_skin(current_category, ids[index])
		skin_button.text = names[index] if owned else "%s · %d protein" % [names[index], GameState.SKIN_PRICE]
		if current_category == "gui":
			skin_button.theme = GuiSkins.get_theme_for(ids[index])
			skin_button.toggle_mode = owned
			skin_button.button_pressed = ids[index] == current_id
		skin_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		skin_button.custom_minimum_size = Vector2(0, 36)
		skin_button.add_theme_font_size_override("font_size", 13)
		if owned:
			skin_button.pressed.connect(_select_skin.bind(current_category, ids[index]))
		else:
			skin_button.pressed.connect(_request_unlock.bind(ids[index], names[index]))
		row.add_child(skin_button)


func _request_unlock(skin_id: String, skin_name: String) -> void:
	pending_skin = skin_id
	selected_label.text = "Unlock %s?" % skin_name
	unlock_button.show()
	_refresh_price(GameState.proteins)


func _refresh_price(balance: int) -> void:
	if pending_skin.is_empty():
		return
	var shortfall := GameState.SKIN_PRICE - balance
	unlock_button.disabled = shortfall > 0
	if shortfall > 0:
		unlock_button.text = "Need %d more protein" % shortfall
	else:
		unlock_button.text = "Unlock for %d protein" % GameState.SKIN_PRICE


func _confirm_unlock() -> void:
	if pending_skin.is_empty() or unlock_button.disabled:
		return
	if GameState.purchase_skin(current_category, pending_skin):
		_select_skin(current_category, pending_skin)
	else:
		_refresh_category()
		selected_label.text = "Purchase failed. No protein spent."


func _select_skin(category: String, skin_id: String) -> void:
	if category == "ants":
		GameState.set_ant_skin(skin_id)
	elif category == "gui":
		GameState.set_gui_skin(skin_id)
	else:
		GameState.set_background_skin(skin_id)
	_refresh_category()
