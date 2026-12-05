extends Area2D

var food_type := "normal"
var phase := 0.0
var elapsed := 0.0
var collected := false
var collect_tween: Tween = null


func _ready() -> void:
	add_to_group("food")


func setup(new_type: String, new_phase: float) -> void:
	food_type = new_type
	phase = new_phase
	queue_redraw()


func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()


func _draw() -> void:
	var bob := sin(elapsed * 3.0 + phase) * 3.0
	var center := Vector2(0.0, bob)

	draw_circle(Vector2(0.0, 8.0), 12.0, Color(0.1, 0.05, 0.0, 0.22))

	if food_type == "restorative":
		var pulse := 1.0 + sin(elapsed * 5.0 + phase) * 0.12
		draw_circle(center, 21.0 * pulse, Color(1.0, 0.9, 0.3, 0.16))
		draw_arc(center, 19.0 * pulse, 0.0, TAU, 32, Color(1.0, 0.92, 0.45, 0.85), 2.0)
		draw_circle(center, 12.0, Color(1.0, 0.82, 0.18, 1.0))
		draw_circle(center + Vector2(-3.5, -3.5), 4.0, Color(1.0, 0.98, 0.75, 1.0))
	else:
		draw_circle(center, 12.0, Color(0.82, 0.2, 0.12, 1.0))
		draw_circle(center + Vector2(-3.5, -3.5), 3.8, Color(1.0, 0.6, 0.45, 1.0))

	var leaf_base := center + Vector2(3.0, -12.0)
	draw_line(leaf_base, leaf_base + Vector2(5.0, -7.0), Color(0.25, 0.45, 0.12, 1.0), 2.0)
	draw_colored_polygon(
		PackedVector2Array([
			leaf_base + Vector2(5.0, -7.0),
			leaf_base + Vector2(13.0, -8.0),
			leaf_base + Vector2(8.0, -3.0),
		]),
		Color(0.4, 0.75, 0.2, 1.0)
	)


func get_prompt() -> String:
	return "Ambil makanan pemulih" if food_type == "restorative" else "Ambil makanan"


func collect() -> void:
	if collected:
		return
	collected = true
	monitorable = false
	GameState.collect_food(food_type)

	collect_tween = create_tween()
	collect_tween.set_parallel(true)
	collect_tween.tween_property(self, "scale", Vector2(1.7, 1.7), 0.16)
	collect_tween.tween_property(self, "modulate:a", 0.0, 0.16)
	collect_tween.chain().tween_callback(_deactivate)


func reset() -> void:
	if collect_tween != null and collect_tween.is_valid():
		collect_tween.kill()
	collected = false
	monitorable = true
	visible = true
	scale = Vector2.ONE
	modulate = Color(1.0, 1.0, 1.0, 1.0)


func _deactivate() -> void:
	if collected:
		visible = false
