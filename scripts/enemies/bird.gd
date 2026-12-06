extends Node2D

enum State { TELEGRAPH, DIVE, RETREAT }

const START_OFFSET := Vector2(0.0, -320.0)
const HOVER_OFFSET := Vector2(0.0, -70.0)
const DIVE_TIME := 0.24
const RETREAT_TIME := 0.8
const SHADOW_START_SCALE := Vector2(0.03, 0.03)
const SHADOW_END_SCALE := Vector2(0.09, 0.09)

@onready var sprite: Sprite2D = $Sprite
@onready var shadow: Sprite2D = $Shadow
@onready var catch_area: Area2D = $CatchArea

var state := State.TELEGRAPH
var telegraph_time := 1.4
var elapsed := 0.0
var dive_elapsed := 0.0
var retreat_elapsed := 0.0


func _ready() -> void:
	add_to_group("bird")
	sprite.position = START_OFFSET
	sprite.rotation = deg_to_rad(-8.0)
	shadow.scale = SHADOW_START_SCALE
	shadow.modulate = Color(0.0, 0.0, 0.0, 0.12)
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
			sprite.position = START_OFFSET.lerp(HOVER_OFFSET, t)
			shadow.scale = SHADOW_START_SCALE.lerp(SHADOW_END_SCALE, t)
			shadow.modulate.a = lerpf(0.12, 0.75, t)
			if t >= 1.0:
				state = State.DIVE
				dive_elapsed = 0.0
				catch_area.monitoring = true
		State.DIVE:
			dive_elapsed += delta
			var t := clampf(dive_elapsed / DIVE_TIME, 0.0, 1.0)
			sprite.position = HOVER_OFFSET.lerp(Vector2.ZERO, t)
			if t >= 1.0:
				state = State.RETREAT
				retreat_elapsed = 0.0
				catch_area.monitoring = false
		State.RETREAT:
			retreat_elapsed += delta
			sprite.position += Vector2(180.0, -280.0) * delta
			shadow.modulate.a = lerpf(0.6, 0.0, clampf(retreat_elapsed / RETREAT_TIME, 0.0, 1.0))
			if retreat_elapsed >= RETREAT_TIME:
				queue_free()


func _on_body_entered(body: Node2D) -> void:
	if state != State.DIVE:
		return
	if body.is_in_group("player"):
		GameState.fail_run("Cibun disambar burung!")
