extends Node2D

const LOG_TEXTURE := preload("res://assets/images/tree1.png")
const ROCK_SCENE := preload("res://scenes/props/rock.tscn")
const FOOD_SCENE := preload("res://scenes/props/food.tscn")
const CHECKPOINT_SCENE := preload("res://scenes/props/checkpoint.tscn")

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

@export var rng_seed := 20261205

var rng := RandomNumberGenerator.new()
var player: Node2D = null
var segments: Array[Dictionary] = []
var next_x := 0.0
var next_checkpoint_x := CHECKPOINT_FIRST_X
var next_segment_index := 0
var started := false


func initialize(new_player: Node2D) -> void:
	player = new_player
	rng.seed = rng_seed

	for segment in segments:
		if is_instance_valid(segment.node):
			segment.node.queue_free()
	segments.clear()

	next_x = -LOG_STEP * 2.0
	next_checkpoint_x = CHECKPOINT_FIRST_X
	next_segment_index = 0
	started = true
	_spawn_until(player.global_position.x + SEGMENT_AHEAD)


func _process(_delta: float) -> void:
	if not started or not is_instance_valid(player):
		return
	_spawn_until(player.global_position.x + SEGMENT_AHEAD)
	_prune_segments()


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
		if existing.distance_to(position) < 90.0:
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
	rock.position = position * (rock.get_scale_by_variant() + Vector2.ONE)
	obstacles.append(position)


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
			if obstacle.distance_to(spot) < 100.0:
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


func _random_lane_excluding(excluded_a: int, excluded_b: int = -1) -> int:
	var available: Array[int] = []
	for lane in LANES:
		if lane != excluded_a and lane != excluded_b:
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
