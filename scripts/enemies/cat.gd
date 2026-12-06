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
const DISTRACTION_TIME := 6.0
const DISTRACTION_REACH := 45.0
const DISTRACTION_SEARCH_INTERVAL := 0.1
const TAIL_ATTRACT_RADIUS := 720.0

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
	queue_redraw()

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
		var tail := get_tree().get_first_node_in_group("dropped_tail")
		if tail != null and is_instance_valid(tail):
			distraction_position = tail.global_position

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


func _wake() -> void:
	var tail := get_tree().get_first_node_in_group("dropped_tail")
	if tail != null and is_instance_valid(tail):
		if global_position.distance_to(tail.global_position) <= TAIL_ATTRACT_RADIUS:
			_enter_distraction(tail.global_position)
			return

	state = State.WAKING
	wake_timer = WAKE_DELAY
	give_up_timer = 0.0
	alert.text = "!"
	alert.show()
	GameState.notify_predator("cat")


func _enter_distraction(fallback_position: Vector2) -> void:
	state = State.DISTRACTED
	distraction_timer = DISTRACTION_TIME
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
	if part != "tail":
		return
	if state != State.WAKING and state != State.CHASING:
		return

	var fallback := global_position
	if is_instance_valid(player):
		fallback = player.global_position
	_enter_distraction(fallback)


func _on_body_entered(body: Node2D) -> void:
	if state != State.WAKING and state != State.CHASING:
		return
	if body.is_in_group("player"):
		velocity = Vector2.ZERO
		GameState.fail_run("Cibun tertangkap kucing!")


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


#func _draw() -> void:
	#if state == State.SLEEPING:
		#return
	#var pulse := 0.5 + 0.5 * sin(elapsed * 8.0)
	#draw_circle(Vector2.ZERO, 48.0, Color(1.0, 0.25, 0.1, 0.05 + 0.04 * pulse))
	#draw_arc(
		#Vector2.ZERO,
		#46.0,
		#0.0,
		#TAU,
		#40,
		#Color(1.0, 0.35, 0.2, 0.35 + 0.25 * pulse),
		#2.0
	#)
