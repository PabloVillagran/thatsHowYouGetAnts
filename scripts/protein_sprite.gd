extends Sprite2D

const PASTE := preload("res://assets/Food/InvaderPaste.png")
const SPORES := preload("res://assets/Food/MushroomSpores.png")


func _init(from_farm: bool, diameter: float) -> void:
	name = "ProteinVisual"
	texture = SPORES if from_farm else PASTE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scale = Vector2.ONE * (diameter / texture.get_width())
	z_index = 1
