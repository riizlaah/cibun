extends Node2D

const LOG_TEXTURE := preload("res://assets/images/tree1.png")
const ROCK_SCENE := preload("res://scenes/props/rock.tscn")
const FOOD_SCENE := preload("res://scenes/props/food.tscn")
const CHECKPOINT_SCENE := preload("res://scenes/props/checkpoint.tscn")
const CAT_SCENE := preload("res://scenes/enemies/cat.tscn")

const LOG_SCALE := 0.32
const LOG_WIDTH := 3840.0 * LOG_SCALE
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

const CAT_FIRST_X := 4200.0
const CAT_SPACING_MIN := 3000.0
const CAT_SPACING_MAX := 4500.0
const CAT_CLEAR_RADIUS := 190.0
const CAT_CHECKPOINT_CLEAR := 480.0
const OBSTACLE_FOOD_CLEAR := 170.0
const OBSTACLE_SAFE_LANE_GAP := 2

@export var rng_seed := 20261205

var rng := RandomNumberGenerator.new()
var player: Node2D = null
var segments: Array[Dictionary] = []
var cats: Array[Node2D] = []
var next_x := 0.0
var next_checkpoint_x := CHECKPOINT_FIRST_X
var next_cat_x := CAT_FIRST_X
var next_segment_index := 0
var started := false


func initialize(new_player: Node2D) -> void:
	player = new_player
	rng.seed = rng_seed

	for segment in segments:
		if is_instance_valid(segment.node):
			segment.node.queue_free()
	segments.clear()

	for cat in cats:
		if is_instance_valid(cat):
			cat.queue_free()
	cats.clear()

	next_x = -LOG_STEP * 2.0
	next_checkpoint_x = CHECKPOINT_FIRST_X
	next_cat_x = CAT_FIRST_X
	next_segment_index = 0
	started = true
	_spawn_until(player.global_position.x + SEGMENT_AHEAD)


func _process(_delta: float) -> void:
	if not started or not is_instance_valid(player):
		return
	_spawn_until(player.global_position.x + SEGMENT_AHEAD)
	_prune_segments()
	_prune_cats()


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

	var count := 1 if x_start < 3200.0 else rng.randi_range(1, 2)
	if rng.randf() < 0.18:
		count = 0
	if count == 0:
		return

	var usable := LOG_WIDTH - 600.0
	for i in count:
		var x := 300.0 + (float(i) + 0.5) * usable / float(count)
		x += rng.randf_range(-70.0, 70.0)
		x = clampf(x, 220.0, LOG_WIDTH - 220.0)

		var lane := _random_lane_excluding(safe_lane)
		_try_add_rock(props, Vector2(x, lane_y(lane)), obstacles)

		if rng.randf() < 0.28:
			var second_lane := _random_lane_excluding(safe_lane, lane)
			if second_lane >= 0:
				_try_add_rock(
					props,
					Vector2(x + rng.randf_range(-45.0, 45.0), lane_y(second_lane)),
					obstacles
				)


func _try_add_rock(props: Node2D, position: Vector2, obstacles: Array[Vector2]) -> void:
	for existing in obstacles:
		if existing.distance_to(position) < 140.0:
			return

	var rock := ROCK_SCENE.instantiate()
	var roll := rng.randi_range(0, 99)
	if roll < 45:
		rock.variant = 0
	elif roll < 75:
		rock.variant = 1
	else:
		rock.variant = 2
	props.add_child(rock)
	rock.position = position
	obstacles.append(position)


func _spawn_cat_if_needed(
	x_start: float,
	x_end: float,
	checkpoint_local_x: float,
	obstacles: Array[Vector2]
) -> void:
	if next_cat_x < x_start or next_cat_x >= x_end:
		return

	if checkpoint_local_x >= 0.0:
		next_cat_x = x_end + rng.randf_range(CAT_SPACING_MIN, CAT_SPACING_MAX)
		return

	var attempts := 0
	while _near_checkpoint(next_cat_x) and attempts < 4:
		next_cat_x += rng.randf_range(CAT_SPACING_MIN, CAT_SPACING_MAX)
		attempts += 1
	if next_cat_x < x_start or next_cat_x >= x_end:
		return

	var local_x := next_cat_x - x_start
	var spot := _find_cat_spot(local_x, obstacles)
	_spawn_cat(Vector2(x_start + spot.x, spot.y))
	next_cat_x += rng.randf_range(CAT_SPACING_MIN, CAT_SPACING_MAX)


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


func _spawn_cat(position: Vector2) -> void:
	var cat: Node2D = CAT_SCENE.instantiate()
	cat.position = position
	add_child(cat)
	cats.append(cat)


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

		var food_type := "normal"
		if not GameState.lost_parts.is_empty() and rng.randf() < 0.25:
			food_type = "restorative"

		var food := FOOD_SCENE.instantiate()
		props.add_child(food)
		food.position = spot
		food.setup(food_type, rng.randf() * TAU)
		placed.append(spot)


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
			if other.distance_to(spot) < 75.0:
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


func reset_cats() -> void:
	for cat in cats:
		if is_instance_valid(cat):
			cat.reset_cat()


func _prune_cats() -> void:
	if not is_instance_valid(player):
		return

	var limit := player.global_position.x - 2200.0
	for i in range(cats.size() - 1, -1, -1):
		var cat := cats[i]
		if not is_instance_valid(cat) or cat.global_position.x < limit:
			cats.remove_at(i)
			if is_instance_valid(cat):
				cat.queue_free()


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
