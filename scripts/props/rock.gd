extends StaticBody2D

enum Variant { ROCK, MUSHROOM, BUSH }

@export var variant: Variant = Variant.ROCK


func _ready() -> void:
	match variant:
		Variant.ROCK:
			modulate = Color(1.0, 1.0, 1.0, 1.0)
			rotation = randf_range(-0.5, 0.5)
		Variant.MUSHROOM:
			modulate = Color(1.0, 0.85, 0.2, 1.0)
			rotation = randf_range(-0.2, 0.2)
		Variant.BUSH:
			modulate = Color(0.45, 0.85, 0.4, 1.0)
			rotation = randf_range(-1.0, 1.0)
	scale = get_scale_by_variant()

func get_scale_by_variant() -> Vector2:
	var scale0 = Vector2.ONE
	match variant:
		Variant.ROCK:
			scale0 = Vector2(0.3, 0.3)
		Variant.MUSHROOM:
			scale0 = Vector2(0.3, 0.3)
		Variant.BUSH:
			scale0 = Vector2(0.4, 0.4)
		_: scale0 = Vector2.ONE
	return scale0
