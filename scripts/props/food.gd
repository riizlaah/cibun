extends Area2D

const TEXTURES := {
	"nyamuk": preload("res://assets/images/foods/nyamuk/nyamuk.png"),
	"semut": preload("res://assets/images/foods/semut/semut.png"),
	"ngengat": preload("res://assets/images/foods/ngengat/ngengat.png"),
	"laba-laba": preload("res://assets/images/foods/laba-laba/laba-laba.png"),
	"ulat": preload("res://assets/images/foods/ulat/ulat.png"),
}
const BASE_SCALES := {
	"nyamuk": Vector2(0.015, 0.015),
	"semut": Vector2(0.015, 0.015),
	"ngengat": Vector2(0.04, 0.04),
	"laba-laba": Vector2(0.01, 0.01),
	"ulat": Vector2(0.03, 0.03),
}
const PLAY_TOP := 150.0
const PLAY_BOTTOM := 570.0

@onready var sprite: Sprite2D = $Sprite

var species := "nyamuk"
var restorative := false
var variant := "free"
var phase := 0.0
var elapsed := 0.0
var collected := false
var collect_tween: Tween = null
var home_position := Vector2.ZERO
var home_variant := "free"
var spawn_position := Vector2.ZERO
var spawn_variant := "free"
var wander_target := Vector2.ZERO
var wander_timer := 0.0
var web_target: Node2D = null
var web_search_timer := 0.0
var flip_timer := 0.0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("food")
	rng.randomize()


func setup(new_species: String, is_restorative: bool, new_phase: float, new_variant: String = "free") -> void:
	species = new_species
	restorative = is_restorative
	variant = new_variant
	home_variant = new_variant
	spawn_variant = new_variant
	phase = new_phase
	home_position = position
	spawn_position = position
	wander_target = home_position
	wander_timer = 0.0
	web_target = null
	web_search_timer = 0.0
	flip_timer = 0.0
	elapsed = 0.0

	sprite.texture = TEXTURES.get(species, TEXTURES["nyamuk"])
	sprite.scale = BASE_SCALES.get(species, Vector2(0.035, 0.035))
	sprite.rotation = 0.0
	sprite.flip_h = rng.randf() < 0.5
	sprite.modulate = Color(1.0, 0.95, 0.72, 1.0) if restorative else Color.WHITE
	queue_redraw()


func _process(delta: float) -> void:
	if collected:
		return
	elapsed += delta
	_update_movement(delta)
	sprite.position.y = sin(elapsed * 3.0 + phase) * 2.5

	flip_timer += delta
	var flip_interval := 0.16 if species == "nyamuk" else 0.28
	if species == "ulat":
		flip_interval = 0.55
	if flip_timer >= flip_interval:
		flip_timer -= flip_interval
		sprite.flip_h = not sprite.flip_h
	sprite.rotation = sin(elapsed * 4.0 + phase) * 0.07 if species == "ulat" else 0.0

	if restorative:
		queue_redraw()


func _update_movement(delta: float) -> void:
	if variant == "web":
		position = home_position
		return

	match species:
		"nyamuk":
			wander_timer -= delta
			if wander_timer <= 0.0:
				wander_timer = rng.randf_range(0.35, 0.8)
				wander_target = home_position + Vector2(
					rng.randf_range(-38.0, 38.0),
					rng.randf_range(-28.0, 28.0)
				)
				wander_target.y = clampf(wander_target.y, PLAY_TOP + 20.0, PLAY_BOTTOM - 20.0)
			position = position.move_toward(wander_target, 48.0 * delta)
		"semut":
			position = home_position + Vector2(
				sin(elapsed * 1.7 + phase) * 38.0,
				sin(elapsed * 3.2 + phase * 1.7) * 11.0
			)
		"ngengat":
			position = home_position + Vector2(
				sin(elapsed * 1.15 + phase) * 58.0 + sin(elapsed * 0.4 + phase) * 8.0,
				sin(elapsed * 2.1 + phase * 1.4) * 22.0
			)
		"laba-laba":
			_update_spider(delta)
		"ulat":
			position = home_position + Vector2(
				sin(elapsed * 0.9 + phase) * 26.0,
				sin(elapsed * 2.4 + phase * 1.2) * 8.0
			)

	position.y = clampf(position.y, PLAY_TOP + 18.0, PLAY_BOTTOM - 18.0)


func _update_spider(delta: float) -> void:
	web_search_timer -= delta
	if web_search_timer <= 0.0 or not is_instance_valid(web_target):
		web_search_timer = 0.8
		web_target = _find_nearest_web()

	if is_instance_valid(web_target):
		position = position.move_toward(to_local(web_target.global_position), 55.0 * delta)
		if global_position.distance_to(web_target.global_position) < 6.0:
			variant = "web"
			home_position = position
		return

	wander_timer -= delta
	if wander_timer <= 0.0:
		wander_timer = rng.randf_range(0.8, 1.5)
		wander_target = home_position + Vector2(
			rng.randf_range(-24.0, 24.0),
			rng.randf_range(-18.0, 18.0)
		)
	position = position.move_toward(wander_target, 28.0 * delta)


func _find_nearest_web() -> Node2D:
	var nearest: Node2D = null
	var best := 700.0
	for node in get_tree().get_nodes_in_group("web"):
		if not is_instance_valid(node):
			continue
		var distance := global_position.distance_to(node.global_position)
		if distance < best:
			best = distance
			nearest = node
	return nearest


func _draw() -> void:
	draw_circle(Vector2(0.0, 9.0), 10.0, Color(0.1, 0.05, 0.0, 0.2))
	if restorative:
		var pulse := 1.0 + sin(elapsed * 5.0 + phase) * 0.12
		draw_circle(Vector2.ZERO, 22.0 * pulse, Color(1.0, 0.9, 0.3, 0.13))
		draw_arc(Vector2.ZERO, 20.0 * pulse, 0.0, TAU, 32, Color(1.0, 0.92, 0.45, 0.85), 2.0)


func get_prompt() -> String:
	return "Ambil makanan pemulih" if restorative else "Ambil makanan"


func collect() -> void:
	if collected:
		return
	collected = true
	monitorable = false
	GameState.collect_food(species, restorative)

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
	home_position = spawn_position
	home_variant = spawn_variant
	position = spawn_position
	variant = spawn_variant
	web_target = null
	web_search_timer = 0.0
	wander_timer = 0.0
	wander_target = spawn_position
	elapsed = 0.0
	flip_timer = 0.0
	sprite.position = Vector2.ZERO
	sprite.scale = BASE_SCALES.get(species, Vector2(0.035, 0.035))
	sprite.rotation = 0.0
	sprite.modulate = Color(1.0, 0.95, 0.72, 1.0) if restorative else Color.WHITE
	queue_redraw()


func _deactivate() -> void:
	if collected:
		visible = false
