extends Node2D

enum State { HIDDEN, SHAKING, STRIKING, RETURNING, DONE }

const TRIGGER_DISTANCE := 330.0
const STRIKE_DISTANCE := 300.0
const STRIKE_SPEED := 900.0
const RETURN_SPEED := 520.0
const SWAY_ANGLE := 0.05
const SWAY_DISTANCE := 3.0

@onready var body: Node2D = $Body
@onready var sprite: CanvasItem = $Body/Sprite
@onready var catch_area: Area2D = $Body/CatchArea

var state := State.HIDDEN
var bush: Node2D = null
var player: Node2D = null
var telegraph_time := 0.9
var timer := 0.0
var home_position := Vector2.ZERO
var strike_direction := Vector2.LEFT
var strike_target := Vector2.ZERO
var base_rotation := 0.0
var elapsed := 0.0


func _ready() -> void:
	add_to_group("snake")
	home_position = global_position
	sprite.visible = false
	catch_area.monitoring = false
	catch_area.body_entered.connect(_on_body_entered)


func setup(bush_node: Node2D, shock_time: float) -> void:
	bush = bush_node
	telegraph_time = shock_time
	home_position = global_position


func _physics_process(delta: float) -> void:
	elapsed += delta
	if GameState.run_state != GameState.RunState.RUNNING:
		return
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")
	if player == null:
		return

	match state:
		State.HIDDEN:
			var dx := player.global_position.x - global_position.x
			if dx < 0.0 and absf(dx) < TRIGGER_DISTANCE:
				_start_shaking()
		State.SHAKING:
			timer -= delta
			if timer <= 0.0:
				_start_strike()
		State.STRIKING:
			timer -= delta
			global_position = global_position.move_toward(strike_target, STRIKE_SPEED * delta)
			_apply_sway()
			if global_position.distance_to(strike_target) < 1.0 or timer <= 0.0:
				state = State.RETURNING
				timer = 0.6
				catch_area.monitoring = false
		State.RETURNING:
			timer -= delta
			global_position = global_position.move_toward(home_position, RETURN_SPEED * delta)
			_apply_sway()
			if global_position.distance_to(home_position) < 2.0 or timer <= 0.0:
				global_position = home_position
				_hide_snake()


func _start_shaking() -> void:
	state = State.SHAKING
	timer = telegraph_time
	AudioManager.play_sfx("snake", -3.0, 0.06)
	if is_instance_valid(bush):
		bush.shake(telegraph_time)
	GameState.notify_predator("snake")


func _start_strike() -> void:
	state = State.STRIKING
	timer = 0.45
	catch_area.monitoring = true
	sprite.visible = true

	var target := player.global_position
	var offset := target - global_position
	if offset.length() < 1.0:
		offset = Vector2.LEFT
	strike_direction = offset.normalized()
	var reach := minf(STRIKE_DISTANCE, maxf(offset.length() + 40.0, 140.0))
	strike_target = global_position + strike_direction * reach
	base_rotation = strike_direction.angle() + PI * 0.5
	body.rotation = base_rotation
	body.position = Vector2.ZERO


func _apply_sway() -> void:
	body.rotation = base_rotation + sin(elapsed * 18.0) * SWAY_ANGLE
	body.position = strike_direction.orthogonal() * sin(elapsed * 15.0) * SWAY_DISTANCE


func _hide_snake() -> void:
	state = State.DONE
	sprite.visible = false
	catch_area.monitoring = false
	body.rotation = 0.0
	body.position = Vector2.ZERO


func _on_body_entered(body_node: Node2D) -> void:
	if state != State.STRIKING:
		return
	if body_node.is_in_group("player"):
		GameState.fail_run("Cibun dipatuk ular!")


func reset_snake() -> void:
	if is_instance_valid(bush):
		bush.reset_bush()
	state = State.HIDDEN
	timer = 0.0
	elapsed = 0.0
	global_position = home_position
	sprite.visible = false
	catch_area.monitoring = false
	body.rotation = 0.0
	body.position = Vector2.ZERO
