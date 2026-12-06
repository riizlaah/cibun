extends Node2D

enum State { TELEGRAPH, DIVE, RETREAT }

const DIVE_TIME := 0.13
const RETREAT_TIME := 0.7
const RETREAT_SPEED := 1300.0
const HEAD_OFFSET := 134.0
const DIVE_START_HIGH := Vector2(-560.0, -560.0)
const DIVE_START_LOW := Vector2(-560.0, 560.0)
const SHADOW_START_SCALE := Vector2(0.025, 0.025)
const SHADOW_END_SCALE := Vector2(0.1, 0.1)
const SHADOW_START_ALPHA := 0.12
const SHADOW_END_ALPHA := 0.8
const CATCH_WINDOW := 0.5

@onready var sprite: Sprite2D = $Sprite
@onready var shadow: Sprite2D = $Shadow
@onready var catch_area: Area2D = $CatchArea

var state := State.TELEGRAPH
var telegraph_time := 1.5
var elapsed := 0.0
var dive_elapsed := 0.0
var retreat_elapsed := 0.0
var dive_start := DIVE_START_HIGH
var dive_end := Vector2.ZERO
var dive_direction := Vector2.LEFT


func _ready() -> void:
	add_to_group("bird")
	sprite.visible = false
	sprite.position = DIVE_START_HIGH
	shadow.scale = SHADOW_START_SCALE
	shadow.modulate = Color(0.0, 0.0, 0.0, SHADOW_START_ALPHA)
	catch_area.monitoring = false
	catch_area.body_entered.connect(_on_body_entered)
	GameState.notify_predator("bird")


func _physics_process(delta: float) -> void:
	if GameState.run_state != GameState.RunState.RUNNING:
		return

	match state:
		State.TELEGRAPH:
			elapsed += delta
			var t := clampf(elapsed / telegraph_time, 0.0, 1.0)
			var pulse := 1.0 + sin(elapsed * 14.0) * 0.06 * t
			shadow.scale = SHADOW_START_SCALE.lerp(SHADOW_END_SCALE, t) * pulse
			shadow.modulate.a = lerpf(SHADOW_START_ALPHA, SHADOW_END_ALPHA, t)
			if t >= 1.0:
				_start_dive()
		State.DIVE:
			dive_elapsed += delta
			var t := clampf(dive_elapsed / DIVE_TIME, 0.0, 1.0)
			sprite.position = dive_start.lerp(dive_end, t)
			if t >= CATCH_WINDOW:
				catch_area.monitoring = true
			if t >= 1.0:
				sprite.position = dive_end
				catch_area.monitoring = false
				_start_retreat()
		State.RETREAT:
			retreat_elapsed += delta
			sprite.position += (-dive_direction) * RETREAT_SPEED * delta
			shadow.modulate.a = lerpf(
				SHADOW_END_ALPHA,
				0.0,
				clampf(retreat_elapsed / RETREAT_TIME, 0.0, 1.0)
			)
			if retreat_elapsed >= RETREAT_TIME:
				queue_free()


func _start_dive() -> void:
	state = State.DIVE
	dive_elapsed = 0.0
	AudioManager.play_sfx("bird_dive", -2.0, 0.05)
	dive_start = DIVE_START_LOW if global_position.y > 360.0 else DIVE_START_HIGH
	dive_direction = (Vector2.ZERO - dive_start).normalized()
	dive_end = -dive_direction * HEAD_OFFSET
	sprite.position = dive_start
	sprite.rotation = dive_direction.angle()
	sprite.visible = true
	catch_area.monitoring = false


func _start_retreat() -> void:
	state = State.RETREAT
	retreat_elapsed = 0.0
	sprite.rotation = (-dive_direction).angle()


func _on_body_entered(body: Node2D) -> void:
	if state != State.DIVE:
		return
	if body.is_in_group("player"):
		GameState.fail_run("Cibun disambar burung!")
