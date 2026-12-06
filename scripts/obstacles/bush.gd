extends StaticBody2D

@onready var sprite: Sprite2D = $Sprite

var base_position := Vector2.ZERO
var base_rotation := 0.0
var shake_tween: Tween = null


func _ready() -> void:
	add_to_group("obstacle")
	base_position = sprite.position
	base_rotation = sprite.rotation


func shake(duration: float) -> void:
	if shake_tween != null and shake_tween.is_valid():
		shake_tween.kill()
	sprite.position = base_position
	sprite.rotation = base_rotation

	var steps := maxi(2, int(duration / 0.16))
	shake_tween = create_tween()
	shake_tween.set_loops(steps)
	shake_tween.tween_property(sprite, "position", base_position + Vector2(4.0, -2.0), 0.04)
	shake_tween.tween_property(sprite, "position", base_position + Vector2(-4.0, 2.0), 0.04)
	shake_tween.tween_property(sprite, "rotation", base_rotation + 0.08, 0.04)
	shake_tween.tween_property(sprite, "rotation", base_rotation - 0.08, 0.04)
	shake_tween.tween_callback(_reset_visual)


func reset_bush() -> void:
	if shake_tween != null and shake_tween.is_valid():
		shake_tween.kill()
	_reset_visual()


func _reset_visual() -> void:
	sprite.position = base_position
	sprite.rotation = base_rotation
