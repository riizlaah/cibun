extends Node2D

const LOG_TEXTURE := preload("res://assets/images/tree1.png")
const MUSHROOM_SCENE := preload("res://scenes/obstacles/mushroom.tscn")
const BUSH_SCENE := preload("res://scenes/obstacles/bush.tscn")
const WEB_SCENE := preload("res://scenes/obstacles/web.tscn")
const FOOD_SCENE := preload("res://scenes/props/food.tscn")
const CHECKPOINT_SCENE := preload("res://scenes/props/checkpoint.tscn")
const CAT_SCENE := preload("res://scenes/enemies/cat.tscn")
const BIRD_SCENE := preload("res://scenes/enemies/bird.tscn")
const SNAKE_SCENE := preload("res://scenes/enemies/snake.tscn")

# tree1.png diimpor pada maksimal 1920 px, jadi skala digandakan agar
# lebar log di dunia tetap sama (1920 * 0.64 = 3840 * 0.32).
const LOG_SCALE := 0.64
const LOG_WIDTH := 1920.0 * LOG_SCALE
const LOG_STEP := LOG_WIDTH - 10.0
const LOG_Y := 14.0

const PLAY_TOP := 150.0
const PLAY_BOTTOM := 570.0
const PLAY_CENTER := 360.0

const LANES := 5
const SEGMENT_AHEAD := 2500.0
const SEGMENT_KEEP_BEHIND := 1800.0
const CHECKPOINT_FIRST_X := 3000.0
const CHECKPOINT_SPACING := 3600.0
const CHECKPOINT_CLEAR_RADIUS := 260.0

const CAT_CLEAR_RADIUS := 190.0
const CAT_CHECKPOINT_CLEAR := 480.0
const OBSTACLE_FOOD_CLEAR := 150.0
const OBSTACLE_SAFE_LANE_GAP := 2
const OBSTACLE_MIN_DISTANCE := 150.0
const FOOD_MIN_DISTANCE := 85.0

@export var rng_seed := 20261205

var rng := RandomNumberGenerator.new()
var player: Node2D = null
var stage_config: Dictionary = {}
var segments: Array[Dictionary] = []
var cats: Array[Node2D] = []
var birds: Array[Node2D] = []
var snakes: Array[Node2D] = []
var next_x := 0.0
var next_checkpoint_x := CHECKPOINT_FIRST_X
var next_cat_x := INF
var next_bird_x := INF
var next_segment_index := 0
var started := false


func initialize(new_player: Node2D, config: Dictionary) -> void:
	player = new_player
	stage_config = config
	rng.seed = rng_seed

	for segment in segments:
		if is_instance_valid(segment.node):
			segment.node.queue_free()
	segments.clear()

	_clear_predators()

	next_x = -LOG_STEP * 2.0
	next_checkpoint_x = CHECKPOINT_FIRST_X
	next_cat_x = float(config.get("cat_first_x", 5200.0)) if config.get("cats_enabled", false) else INF
	next_bird_x = float(config.get("bird_first_x", 7000.0)) if config.get("birds_enabled", false) else INF
	next_segment_index = 0
	started = true
	_spawn_until(player.global_position.x + SEGMENT_AHEAD)


func _process(_delta: float) -> void:
	if not started or not is_instance_valid(player):
		return
	_spawn_until(player.global_position.x + SEGMENT_AHEAD)
	_maybe_spawn_bird()
	_prune_segments()
	_prune_predators()


func _spawn_until(target_x: float) -> void:
	while next_x < target_x:
		_spawn_segment(next_x)
		next_x += LOG_STEP


func _spawn_segment(x_start: float) -> void:
	var x_end := x_start + LOG_WIDTH
	var segment_node := Node2D.new()
	segment_node.position = Vector2(x_start, 0.0)
	add_child(segment_node)

	var log_sprite := Sprite2D.new()
	log_sprite.texture = LOG_TEXTURE
	log_sprite.centered = false
	log_sprite.scale = Vector2(LOG_SCALE, LOG_SCALE)
	log_sprite.position = Vector2(0.0, LOG_Y)
	log_sprite.modulate = stage_config.get("log_modulate", Color.WHITE)
	log_sprite.z_index = 0
	segment_node.add_child(log_sprite)

	var props := Node2D.new()
	props.name = "Props"
	segment_node.add_child(props)

	var checkpoint_local_x := -1.0
	if next_checkpoint_x >= x_start and next_checkpoint_x < x_end:
		checkpoint_local_x = next_checkpoint_x - x_start
		if checkpoint_local_x < 240.0 or checkpoint_local_x > LOG_WIDTH - 240.0:
			checkpoint_local_x = LOG_WIDTH * 0.5
		var checkpoint := CHECKPOINT_SCENE.instantiate()
		props.add_child(checkpoint)
		checkpoint.position = Vector2(checkpoint_local_x, PLAY_CENTER)
		next_checkpoint_x += CHECKPOINT_SPACING

	var safe_lane := rng.randi_range(0, LANES - 1)
	var obstacles: Array[Vector2] = []
	_spawn_obstacles(props, x_start, x_end, safe_lane, checkpoint_local_x, obstacles)
	_spawn_cat_if_needed(x_start, x_end, checkpoint_local_x, obstacles)
	_spawn_food(props, x_start, x_end, safe_lane, checkpoint_local_x, obstacles)

	segments.append({
		"node": segment_node,
		"x_start": x_start,
		"x_end": x_end,
		"has_checkpoint": checkpoint_local_x >= 0.0,
	})
	next_segment_index += 1


func _spawn_obstacles(
	props: Node2D,
	x_start: float,
	x_end: float,
	safe_lane: int,
	checkpoint_local_x: float,
	obstacles: Array[Vector2]
) -> void:
	if x_start < 400.0 or checkpoint_local_x >= 0.0:
		return

	var min_count := int(stage_config.get("obstacle_min", 1))
	var max_count := int(stage_config.get("obstacle_max", 1))
	var count := rng.randi_range(min_count, max_count)
	if rng.randf() < float(stage_config.get("obstacle_none_chance", 0.18)):
		count = 0
	if count <= 0:
		return

	var usable := LOG_WIDTH - 600.0
	var web_chance := float(stage_config.get("web_chance", 0.0))
	var bush_chance := float(stage_config.get("bush_chance", 0.5))
	for i in count:
		var local_x := 300.0 + (float(i) + 0.5) * usable / float(count)
		local_x += rng.randf_range(-70.0, 70.0)
		local_x = clampf(local_x, 220.0, LOG_WIDTH - 220.0)
		var global_x := x_start + local_x

		var kind := "mushroom"
		var roll := rng.randf()
		if roll < web_chance:
			kind = "web"
		elif roll < web_chance + bush_chance:
			kind = "bush"

		var pos := Vector2.ZERO
		if kind == "bush":
			var edge_lane := 4 if safe_lane <= 2 else 0
			pos = Vector2(local_x, PLAY_BOTTOM if edge_lane == 4 else PLAY_TOP)
		else:
			var lane := rng.randi_range(0, LANES - 1) if kind == "web" else _random_lane_excluding(safe_lane)
			if lane < 0:
				continue
			pos = Vector2(local_x, lane_y(lane))

		var obstacle := _try_add_obstacle(props, pos, obstacles, kind)
		if obstacle == null:
			continue

		if kind == "web":
			if rng.randf() < float(stage_config.get("web_spider_chance", 0.0)):
				var web_restorative := _roll_restorative()
				_spawn_food_at(
					props,
					obstacle.position + Vector2(0.0, -8.0),
					"laba-laba",
					web_restorative,
					"web"
				)
		elif kind == "bush":
			var snake_from := float(stage_config.get("snake_from_x", 3500.0))
			if global_x >= snake_from and rng.randf() < float(stage_config.get("snake_bush_chance", 0.0)):
				_spawn_snake(props, obstacle)


func _try_add_obstacle(
	props: Node2D,
	pos: Vector2,
	obstacles: Array[Vector2],
	kind: String
) -> Node2D:
	for existing in obstacles:
		if existing.distance_to(pos) < OBSTACLE_MIN_DISTANCE:
			return null

	var scene: PackedScene
	match kind:
		"bush":
			scene = BUSH_SCENE
		"web":
			scene = WEB_SCENE
		_:
			scene = MUSHROOM_SCENE

	var obstacle: Node2D = scene.instantiate()
	props.add_child(obstacle)
	obstacle.position = pos
	var obstacle_scale := _obstacle_scale(kind)
	obstacle.scale = Vector2(obstacle_scale, obstacle_scale)
	obstacles.append(pos)
	return obstacle


func _obstacle_scale(kind: String) -> float:
	match kind:
		"bush":
			return rng.randf_range(2, 3)
		"web":
			return rng.randf_range(2, 3)
		_:
			return rng.randf_range(2, 3)


func _spawn_snake(props: Node2D, bush: Node2D) -> void:
	var snake: Node2D = SNAKE_SCENE.instantiate()
	snake.position = bush.position
	props.add_child(snake)
	snake.setup(bush, float(stage_config.get("snake_telegraph", 0.9)))
	snakes.append(snake)


func _spawn_cat_if_needed(
	x_start: float,
	x_end: float,
	checkpoint_local_x: float,
	obstacles: Array[Vector2]
) -> void:
	if not stage_config.get("cats_enabled", false):
		return
	if next_cat_x < x_start or next_cat_x >= x_end:
		return

	if checkpoint_local_x >= 0.0:
		next_cat_x = x_end + rng.randf_range(
			float(stage_config.get("cat_spacing_min", 3500.0)),
			float(stage_config.get("cat_spacing_max", 5000.0))
		)
		return

	var attempts := 0
	while _near_checkpoint(next_cat_x) and attempts < 4:
		next_cat_x += rng.randf_range(
			float(stage_config.get("cat_spacing_min", 3500.0)),
			float(stage_config.get("cat_spacing_max", 5000.0))
		)
		attempts += 1
	if next_cat_x < x_start or next_cat_x >= x_end:
		return

	var local_x := next_cat_x - x_start
	var spot := _find_cat_spot(local_x, obstacles)
	_spawn_cat(Vector2(x_start + spot.x, spot.y))
	next_cat_x += rng.randf_range(
		float(stage_config.get("cat_spacing_min", 3500.0)),
		float(stage_config.get("cat_spacing_max", 5000.0))
	)


func _near_checkpoint(x: float) -> bool:
	var index := roundi((x - CHECKPOINT_FIRST_X) / CHECKPOINT_SPACING)
	var checkpoint_x := CHECKPOINT_FIRST_X + float(index) * CHECKPOINT_SPACING
	return absf(x - checkpoint_x) < CAT_CHECKPOINT_CLEAR


func _find_cat_spot(local_x: float, obstacles: Array[Vector2]) -> Vector2:
	for attempt in 10:
		var lane := rng.randi_range(0, LANES - 1)
		var spot := Vector2(local_x, lane_y(lane))
		var blocked := false
		for obstacle in obstacles:
			if obstacle.distance_to(spot) < CAT_CLEAR_RADIUS:
				blocked = true
				break
		if not blocked:
			return spot

	return Vector2(local_x, lane_y(rng.randi_range(0, LANES - 1)))


func _spawn_cat(pos: Vector2) -> void:
	var cat: Node2D = CAT_SCENE.instantiate()
	cat.position = pos
	add_child(cat)
	cat.configure(float(stage_config.get("cat_speed_mult", 1.0)))
	cats.append(cat)


func spawn_cat_at(pos: Vector2) -> Node2D:
	_spawn_cat(pos)
	return cats[cats.size() - 1]


func _maybe_spawn_bird() -> void:
	if not stage_config.get("birds_enabled", false):
		return
	if not is_instance_valid(player):
		return
	if player.global_position.x < next_bird_x:
		return

	var telegraph := float(stage_config.get("bird_telegraph", 1.4))
	var target := player.global_position + Vector2(240.0 * telegraph, 0.0)
	target.y = clampf(target.y, PLAY_TOP, PLAY_BOTTOM)

	var bird: Node2D = BIRD_SCENE.instantiate()
	bird.position = target
	bird.telegraph_time = telegraph
	add_child(bird)
	birds.append(bird)

	next_bird_x = player.global_position.x + rng.randf_range(
		float(stage_config.get("bird_spacing_min", 6000.0)),
		float(stage_config.get("bird_spacing_max", 8000.0))
	)


func _spawn_food(
	props: Node2D,
	x_start: float,
	x_end: float,
	safe_lane: int,
	checkpoint_local_x: float,
	obstacles: Array[Vector2]
) -> void:
	var count := rng.randi_range(2, 3)
	var placed: Array[Vector2] = []

	for i in count:
		var spot := _find_food_spot(
			x_start, x_end, safe_lane, checkpoint_local_x, obstacles, placed
		)
		if spot == Vector2.INF:
			continue

		var species := _pick_food_species()
		var restorative := _roll_restorative()

		_spawn_food_at(props, spot, species, restorative, "free")
		placed.append(spot)


func _spawn_food_at(
	props: Node2D,
	pos: Vector2,
	species: String,
	restorative: bool,
	variant: String
) -> void:
	var food := FOOD_SCENE.instantiate()
	props.add_child(food)
	food.position = pos
	food.setup(species, restorative, rng.randf() * TAU, variant)


func _roll_restorative() -> bool:
	var chance := float(stage_config.get("restorative_chance", 0.0))
	if chance <= 0.0 or GameState.lost_parts.is_empty():
		return false
	return rng.randf() < chance


func _pick_food_species() -> String:
	var species: Array = stage_config.get("food_species", ["nyamuk", "semut"])
	if species.is_empty():
		return "nyamuk"
	var weights: Array = stage_config.get("food_weights", [])

	var total := 0.0
	for i in species.size():
		total += float(weights[i]) if i < weights.size() else 1.0
	if total <= 0.0:
		return String(species[0])

	var roll := rng.randf() * total
	for i in species.size():
		var weight := float(weights[i]) if i < weights.size() else 1.0
		roll -= weight
		if roll <= 0.0:
			return String(species[i])
	return String(species[species.size() - 1])


func _find_food_spot(
	x_start: float,
	x_end: float,
	safe_lane: int,
	checkpoint_local_x: float,
	obstacles: Array[Vector2],
	placed: Array[Vector2]
) -> Vector2:
	for attempt in 12:
		var x := rng.randf_range(140.0, LOG_WIDTH - 140.0)
		var lane := safe_lane if rng.randf() < 0.55 else rng.randi_range(0, LANES - 1)
		var spot := Vector2(x, lane_y(lane))

		if checkpoint_local_x >= 0.0 and absf(x - checkpoint_local_x) < 140.0:
			continue

		var blocked := false
		for obstacle in obstacles:
			if obstacle.distance_to(spot) < OBSTACLE_FOOD_CLEAR:
				blocked = true
				break
		if blocked:
			continue

		for other in placed:
			if other.distance_to(spot) < FOOD_MIN_DISTANCE:
				blocked = true
				break
		if blocked:
			continue

		return spot

	return Vector2.INF


func _random_lane_excluding(safe_lane: int, excluded_lane: int = -1) -> int:
	var available: Array[int] = []
	for lane in LANES:
		if absi(lane - safe_lane) < OBSTACLE_SAFE_LANE_GAP:
			continue
		if lane == excluded_lane:
			continue
		available.append(lane)
	if available.is_empty():
		return -1
	return available[rng.randi_range(0, available.size() - 1)]


func lane_y(lane: int) -> float:
	return PLAY_TOP + (PLAY_BOTTOM - PLAY_TOP) * (float(lane) + 0.5) / float(LANES)


func reset_foods() -> void:
	for segment in segments:
		if is_instance_valid(segment.node):
			_reset_foods_in(segment.node)


func _reset_foods_in(node: Node) -> void:
	for child in node.get_children():
		if child.is_in_group("food"):
			child.reset()
		else:
			_reset_foods_in(child)


func reset_predators(respawn_x: float) -> void:
	for cat in cats:
		if is_instance_valid(cat):
			cat.reset_cat()
	for bird in birds:
		if is_instance_valid(bird):
			bird.queue_free()
	birds.clear()
	for snake in snakes:
		if is_instance_valid(snake):
			snake.reset_snake()

	if stage_config.get("birds_enabled", false):
		next_bird_x = maxf(next_bird_x, respawn_x + 1200.0)


func _clear_predators() -> void:
	for cat in cats:
		if is_instance_valid(cat):
			cat.queue_free()
	cats.clear()
	for bird in birds:
		if is_instance_valid(bird):
			bird.queue_free()
	birds.clear()
	for snake in snakes:
		if is_instance_valid(snake):
			snake.queue_free()
	snakes.clear()


func _prune_predators() -> void:
	if not is_instance_valid(player):
		return
	var limit := player.global_position.x - 2200.0

	for i in range(cats.size() - 1, -1, -1):
		var cat := cats[i]
		if not is_instance_valid(cat) or cat.global_position.x < limit:
			cats.remove_at(i)
			if is_instance_valid(cat):
				cat.queue_free()

	for i in range(birds.size() - 1, -1, -1):
		var bird := birds[i]
		if not is_instance_valid(bird) or bird.global_position.x < limit:
			birds.remove_at(i)
			if is_instance_valid(bird):
				bird.queue_free()

	for i in range(snakes.size() - 1, -1, -1):
		var snake := snakes[i]
		if not is_instance_valid(snake) or snake.global_position.x < limit:
			snakes.remove_at(i)
			if is_instance_valid(snake):
				snake.queue_free()


func _prune_segments() -> void:
	var keep_x := -1600.0
	if GameState.has_checkpoint:
		keep_x = minf(
			player.global_position.x - SEGMENT_KEEP_BEHIND,
			GameState.checkpoint_position.x - 1600.0
		)
	else:
		keep_x = minf(player.global_position.x - SEGMENT_KEEP_BEHIND, -1600.0)

	while not segments.is_empty() and segments[0].x_end < keep_x:
		var oldest: Dictionary = segments.pop_front()
		if is_instance_valid(oldest.node):
			oldest.node.queue_free()
