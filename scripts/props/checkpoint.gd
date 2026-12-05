extends Area2D

var active := false
var elapsed := 0.0


func _ready() -> void:
	add_to_group("checkpoint")
	body_entered.connect(_on_body_entered)

	var label := Label.new()
	label.text = "CHECKPOINT"
	label.position = Vector2(-70.0, -168.0)
	label.size = Vector2(140.0, 24.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", Color(0.95, 1.0, 0.8, 0.9))
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.08, 0.02, 0.9))
	label.add_theme_constant_override("outline_size", 4)
	add_child(label)


func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(elapsed * 3.0)
	var color := Color(0.35, 1.0, 0.55, 1.0) if active else Color(1.0, 0.82, 0.28, 1.0)

	draw_circle(Vector2.ZERO, 52.0, Color(color.r, color.g, color.b, 0.08 + pulse * 0.05))
	draw_arc(Vector2.ZERO, 44.0, 0.0, TAU, 48, Color(color.r, color.g, color.b, 0.75), 3.0)
	draw_arc(Vector2.ZERO, 30.0 + pulse * 8.0, 0.0, TAU, 40, Color(color.r, color.g, color.b, 0.18), 2.0)

	draw_line(Vector2(0.0, -4.0), Vector2(0.0, -118.0), Color(0.78, 0.63, 0.38, 1.0), 5.0)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(2.0, -116.0),
			Vector2(46.0, -102.0),
			Vector2(2.0, -84.0),
		]),
		color
	)


func _on_body_entered(body: Node) -> void:
	if active or not body.is_in_group("player"):
		return
	active = true
	GameState.activate_checkpoint(global_position)
	queue_redraw()
