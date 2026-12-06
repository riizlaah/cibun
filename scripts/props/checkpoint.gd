extends Area2D

var active := false:
	set(v):
		active = v
		if sprite_2d:
			sprite_2d.modulate = Color.YELLOW if active else Color.WHITE
var tween: Tween

@onready var sprite_2d: Sprite2D = $Sprite2D

func _ready() -> void:
	add_to_group("checkpoint")
	body_entered.connect(_on_body_entered)
	tween = create_tween()
	tween.set_loops()
	tween.tween_property(sprite_2d, "modulate:a", 0.9, 0.75)
	tween.tween_property(sprite_2d, "modulate:a", 1, 0.75)
	#var label := Label.new()
	#label.text = "CHECKPOINT"
	#label.position = Vector2(-70.0, -168.0)
	#label.size = Vector2(140.0, 24.0)
	#label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	#label.add_theme_font_size_override("font_size", 13)
	#label.add_theme_color_override("font_color", Color(0.95, 1.0, 0.8, 0.9))
	#label.add_theme_color_override("font_outline_color", Color(0.05, 0.08, 0.02, 0.9))
	#label.add_theme_constant_override("outline_size", 4)
	#add_child(label)


func _on_body_entered(body: Node) -> void:
	if active or not body.is_in_group("player"):
		return
	active = true
	AudioManager.play_sfx("checkpoint", -1.0)
	GameState.activate_checkpoint(global_position)
