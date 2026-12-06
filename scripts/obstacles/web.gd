extends Area2D

@export var slow_factor := 0.75


func _ready() -> void:
	add_to_group("web")
	rotation = randf_range(-0.35, 0.35)
