extends CanvasLayer

@onready var soil_rect: ColorRect = $SoilTexture


func _ready() -> void:
	set_background_skin(GameState.background_skin)


func set_background_skin(skin_id: String) -> void:
	var soil_material := soil_rect.material as ShaderMaterial
	soil_material.set_shader_parameter("background_texture", GameState.get_background_skin_texture(skin_id))


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return
	var soil_material := soil_rect.material as ShaderMaterial
	soil_material.set_shader_parameter("camera_position", camera.global_position)
	soil_material.set_shader_parameter("camera_zoom", camera.zoom)
	soil_material.set_shader_parameter("view_size", get_viewport().get_visible_rect().size)
