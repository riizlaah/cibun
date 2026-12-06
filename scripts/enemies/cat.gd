extends CharacterBody2D

enum State { SLEEPING, WAKING, CHASING, DISTRACTED }

const WAKE_RADIUS := 400.0
const WAKE_DELAY := 0.6
const CHASE_SPEED := 265.0
const GIVE_UP_DISTANCE := 720.0
const GIVE_UP_TIME := 1.5
const PLAY_TOP := 150.0
const PLAY_BOTTOM := 570.0
const FLIP_INTERVAL := 0.22
const SLEEP_FLIP_INTERVAL := 1.0
const TAIL_DISTRACTION_TIME := 6.0
const LEG_DISTRACTION_TIME := 4.5
const DISTRACTION_REACH := 45.0
const DISTRACTION_SEARCH_INTERVAL := 0.1
const PART_ATTRACT_RADIUS := 720.0
const PART_SEARCH_RADIUS := 900.0

@onready var sprite: Sprite2D = $Sprite
@onready var alert: Label = $Alert
@onready var catch_area: Area2D = $CatchArea

var state := State.SLEEPING
var spawn_position := Vector2.ZERO
var player: Node2D = null
var base_scale := Vector2.ONE
var chase_speed := CHASE_SPEED
var wake_timer := 0.0
var give_up_timer := 0.0
var distraction_timer := 0.0
var distraction_position := Vector2.INF
var distraction_search_timer := 0.0
var flip_timer := 0.0
var elapsed := 0.0
var scripted_lock := false


func _ready() -> void:
	add_to_group("cat")
	spawn_position = global_position
	base_scale = sprite.scale
	catch_area.body_entered.connect(_on_body_entered)
	GameState.part_lost.connect(_on_part_lost)
	alert.hide()


func _physics_process(delta: float) -> void:
	elapsed += delta
	_update_animation(delta)

	if GameState.run_state != GameState.RunState.RUNNING:
		velocity = Vector2.ZERO
		return

	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")
	if player == null:
		return

	match state:
		State.SLEEPING:
			velocity = Vector2.ZERO
			var dist_x = (player.global_position.x - global_position.x)
			if (float(WAKE_RADIUS) / 2) < dist_x && dist_x < WAKE_RADIUS:
				_wake()
		State.WAKING:
			velocity = Vector2.ZERO
			wake_timer -= delta
			_face(player.global_position - global_position)
			if wake_timer <= 0.0:
				state = State.CHASING
				alert.hide()
				AudioManager.play_sfx("cat_chase", -4.0, 0.05)
		State.CHASING:
			_update_chase(delta)
		State.DISTRACTED:
			_update_distraction(delta)

	if velocity != Vector2.ZERO:
		move_and_slide()
		global_position.y = clampf(global_position.y, PLAY_TOP, PLAY_BOTTOM)


func _update_chase(delta: float) -> void:
	var to_player := player.global_position - global_position
	if to_player.length() > GIVE_UP_DISTANCE:
		give_up_timer += delta
		if give_up_timer >= GIVE_UP_TIME:
			_fall_asleep()
			return
	else:
		give_up_timer = 0.0

	velocity = to_player.normalized() * chase_speed
	_face(to_player)


func _update_distraction(delta: float) -> void:
	distraction_timer -= delta
	distraction_search_timer -= delta

	if distraction_search_timer <= 0.0:
		distraction_search_timer = DISTRACTION_SEARCH_INTERVAL
		var part := _nearest_dropped_part(PART_SEARCH_RADIUS)
		if part != null:
			distraction_position = part.global_position

	if distraction_timer <= 0.0:
		_fall_asleep()
		return

	if distraction_position == Vector2.INF:
		velocity = Vector2.ZERO
		return

	var to_target := distraction_position - global_position
	if to_target.length() <= DISTRACTION_REACH:
		velocity = Vector2.ZERO
	else:
		velocity = to_target.normalized() * chase_speed
		_face(to_target)


func _nearest_dropped_part(max_distance: float) -> Node2D:
	var nearest: Node2D = null
	var best := max_distance
	for node in get_tree().get_nodes_in_group("dropped_part"):
		if not is_instance_valid(node):
			continue
		var distance := global_position.distance_to(node.global_position)
		if distance < best:
			best = distance
			nearest = node
	return nearest


func _wake() -> void:
	AudioManager.play_sfx("cat_wake", -3.0, 0.05)
	var part := _nearest_dropped_part(PART_ATTRACT_RADIUS)
	if part != null:
		_enter_distraction(part.global_position, String(part.get("part")))
		return

	state = State.WAKING
	wake_timer = WAKE_DELAY
	give_up_timer = 0.0
	alert.text = "!"
	alert.show()
	GameState.notify_predator("cat")


func _distraction_time(part_id: String) -> float:
	return TAIL_DISTRACTION_TIME if part_id == "tail" else LEG_DISTRACTION_TIME


func _enter_distraction(fallback_position: Vector2, part_id := "tail") -> void:
	state = State.DISTRACTED
	distraction_timer = _distraction_time(part_id)
	distraction_search_timer = 0.0
	distraction_position = fallback_position
	give_up_timer = 0.0
	alert.hide()


func _fall_asleep() -> void:
	state = State.SLEEPING
	velocity = Vector2.ZERO
	alert.hide()
	give_up_timer = 0.0
	distraction_timer = 0.0
	distraction_position = Vector2.INF
	distraction_search_timer = 0.0
	sprite.flip_v = false
	sprite.scale = base_scale
	sprite.position = Vector2.ZERO


func _on_part_lost(part: String) -> void:
	if state == State.SLEEPING:
		if not is_instance_valid(player):
			return
		if global_position.distance_to(player.global_position) > WAKE_RADIUS:
			return
		_enter_distraction(player.global_position, part)
		return

	if state != State.WAKING and state != State.CHASING and state != State.DISTRACTED:
		return

	var fallback := global_position
	if is_instance_valid(player):
		fallback = player.global_position
	_enter_distraction(fallback, part)


func _on_body_entered(body: Node2D) -> void:
	if scripted_lock:
		return
	if state != State.WAKING and state != State.CHASING:
		return
	if not body.is_in_group("player"):
		return

	velocity = Vector2.ZERO
	if GameState.current_stage == 1 and not GameState.stage1_cat_event_done:
		if GameState.trigger_stage1_catch(self):
			return
	GameState.fail_run("Cibun tertangkap kucing!")


func begin_scripted_catch() -> void:
	scripted_lock = true
	velocity = Vector2.ZERO
	alert.hide()


func end_scripted_catch() -> void:
	scripted_lock = false


func configure(speed_mult: float) -> void:
	chase_speed = CHASE_SPEED * speed_mult


func reset_cat() -> void:
	global_position = spawn_position
	velocity = Vector2.ZERO
	state = State.SLEEPING
	wake_timer = 0.0
	give_up_timer = 0.0
	distraction_timer = 0.0
	distraction_position = Vector2.INF
	distraction_search_timer = 0.0
	flip_timer = 0.0
	alert.hide()
	scripted_lock = false
	sprite.flip_v = false
	sprite.scale = base_scale
	sprite.position = Vector2.ZERO


func _face(direction: Vector2) -> void:
	if absf(direction.x) > 1.0:
		sprite.flip_h = direction.x < 0.0


func _update_animation(delta: float) -> void:
	flip_timer += delta
	var interval := FLIP_INTERVAL if state != State.SLEEPING else SLEEP_FLIP_INTERVAL
	if flip_timer >= interval:
		flip_timer -= interval
		sprite.flip_v = not sprite.flip_v

	if state == State.SLEEPING:
		var breathe := 1.0 + sin(elapsed * 2.2) * 0.015
		sprite.scale = Vector2(base_scale.x, base_scale.y * breathe)
	else:
		sprite.scale = base_scale
		sprite.position.y = sin(elapsed * 14.0) * (2.0 if state == State.CHASING else 0.6)

	if state == State.SLEEPING:
		sprite.position.y = 0.0
