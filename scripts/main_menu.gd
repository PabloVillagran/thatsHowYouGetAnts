extends Control

const GuiSkins = preload("res://scripts/gui_skins.gd")
@onready var _options_overlay: Control = $OptionsOverlay
@onready var _music_slider: HSlider = $OptionsOverlay/OptionsPanel/MusicSlider
@onready var _effects_slider: HSlider = $OptionsOverlay/OptionsPanel/EffectsSlider
@onready var _music_label: Label = $OptionsOverlay/OptionsPanel/MusicLabel
@onready var _effects_label: Label = $OptionsOverlay/OptionsPanel/EffectsLabel
@onready var _background: TextureRect = $Background


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	theme = GuiSkins.get_theme_for(GameState.gui_skin)
	_update_background(GameState.background_skin)
	GameState.background_skin_changed.connect(_update_background)
	$CenterContainer/MenuArt/PlayButton.pressed.connect(_on_play_pressed)
	$CenterContainer/MenuArt/OptionsButton.pressed.connect(_on_options_pressed)
	$CenterContainer/MenuArt/ExitButton.pressed.connect(_on_exit_pressed)
	$OptionsOverlay/OptionsPanel/CloseButton.pressed.connect(_on_options_closed)
	_music_slider.value = MusicManager.music_volume_percent
	_effects_slider.value = MusicManager.effects_volume_percent
	_music_slider.value_changed.connect(_on_music_volume_changed)
	_effects_slider.value_changed.connect(_on_effects_volume_changed)
	_effects_slider.drag_ended.connect(_on_effects_slider_drag_ended)
	_update_volume_labels()


func _update_background(skin_id: String) -> void:
	var background_texture := GameState.get_background_skin_texture(skin_id)
	_background.texture = background_texture
	var background_material := _background.material as ShaderMaterial
	background_material.set_shader_parameter("background_texture", background_texture)


func _on_play_pressed() -> void:
	var error := get_tree().change_scene_to_file("res://MainScene.tscn")
	if error != OK:
		push_error("Could not start the game: %s" % error_string(error))


func _on_options_pressed() -> void:
	_options_overlay.show()


func _on_options_closed() -> void:
	_options_overlay.hide()


func _on_music_volume_changed(value: float) -> void:
	MusicManager.set_music_volume(value)
	_update_volume_labels()


func _on_effects_volume_changed(value: float) -> void:
	MusicManager.set_effects_volume(value)
	_update_volume_labels()


func _on_effects_slider_drag_ended(_value_changed: bool) -> void:
	MusicManager.play_crunch_preview()


func _update_volume_labels() -> void:
	_music_label.text = "MUSIC  %d%%" % roundi(_music_slider.value)
	_effects_label.text = "SOUND EFFECTS  %d%%" % roundi(_effects_slider.value)


func _on_exit_pressed() -> void:
	get_tree().quit()
