extends CharacterBody2D

signal interaction_changed(text: String)

const SPEED_BASE := 240.0
const SPEED_LATERAL := 260.0
const DASH_MULTIPLIER := 2.0
const DASH_DURATION := 0.35
const DASH_COOLDOWN := 4.0
const SACRIFICE_COOLDOWN := 0.45
const PLAY_TOP := 150.0
const PLAY_BOTTOM := 570.0

@onready var rig: Node2D = $Rig
@onready var interact_area: Area2D = $InteractArea
@onready var part_sprites: Dictionary = {
	"tail": $Rig/Tail,
	"back_left": $Rig/BackLeft,
	"back_right": $Rig/BackRight,
	"front_left": $Rig/FrontLeft,
	"front_right": $Rig/FrontRight,
}
@onready var blood_particle: CPUParticles2D = $Blood

var dash_timer := 0.0
var dash_cooldown_left := 0.0
var sacrifice_cooldown_left := 0.0
var speed_multiplier := 1.0
var current_interaction: Area2D = null
var last_prompt := ""
var bob_time := 0.0
var tween: Tween


func _ready() -> void:
	add_to_group("player")
	GameState.parts_changed.connect(_on_parts_changed)
	_sync_parts(GameState.lost_parts)
	_update_speed()
	_loop_animation()


func _process(delta: float) -> void:
	bob_time += delta
	rig.position.y = sin(bob_time * 9.0) * 1.5


func _physics_process(delta: float) -> void:
	if GameState.run_state != GameState.RunState.RUNNING:
		velocity = Vector2.ZERO
		return

	if dash_cooldown_left > 0.0:
		dash_cooldown_left = maxf(0.0, dash_cooldown_left - delta)
	if dash_timer > 0.0:
		dash_timer = maxf(0.0, dash_timer - delta)
	if sacrifice_cooldown_left > 0.0:
		sacrifice_cooldown_left = maxf(0.0, sacrifice_cooldown_left - delta)

	if Input.is_action_just_pressed("dash") and dash_cooldown_left <= 0.0:
		dash_timer = DASH_DURATION
		dash_cooldown_left = DASH_COOLDOWN

	var forward_speed := SPEED_BASE * speed_multiplier
	if dash_timer > 0.0:
		forward_speed *= DASH_MULTIPLIER

	velocity.x = forward_speed
	velocity.y = Input.get_axis("move_up", "move_down") * SPEED_LATERAL * speed_multiplier
	move_and_slide()
	global_position.y = clampf(global_position.y, PLAY_TOP, PLAY_BOTTOM)
	tween.set_speed_scale(velocity.length() / 220.0)

	_refresh_interaction()
	if Input.is_action_just_pressed("interact") and is_instance_valid(current_interaction):
		current_interaction.collect()
		current_interaction = null
		_set_prompt("")

	if Input.is_action_just_pressed("sacrifice") and sacrifice_cooldown_left <= 0.0:
		_try_sacrifice()

func _loop_animation():
	const val = deg_to_rad(10)
	tween = create_tween()
	tween.set_loops()
	# origin
	tween.tween_property(part_sprites["front_left"], "rotation", val, 0.05)
	tween.tween_property(part_sprites["back_right"], "rotation", -val, 0.05)
	tween.tween_property(part_sprites["front_right"], "rotation", val, 0.05)
	tween.tween_property(part_sprites["back_left"], "rotation", -val, 0.05)
	# rev
	tween.tween_property(part_sprites["front_left"], "rotation", -val, 0.05)
	tween.tween_property(part_sprites["back_right"], "rotation", val, 0.05)
	tween.tween_property(part_sprites["front_right"], "rotation", -val, 0.05)
	tween.tween_property(part_sprites["back_left"], "rotation", val, 0.05)

func _refresh_interaction() -> void:
	var nearest: Area2D = null
	var best_distance := INF
	for area in interact_area.get_overlapping_areas():
		if not area.is_in_group("food") or not is_instance_valid(area):
			continue
		var distance := global_position.distance_squared_to(area.global_position)
		if distance < best_distance:
			best_distance = distance
			nearest = area

	if nearest != current_interaction:
		current_interaction = nearest
		_set_prompt(nearest.get_prompt() if nearest != null else "")


func _set_prompt(text: String) -> void:
	if text == last_prompt:
		return
	last_prompt = text
	interaction_changed.emit(text)


func _try_sacrifice() -> void:
	var part: String = GameState.sacrifice_next()
	if part.is_empty():
		return

	sacrifice_cooldown_left = SACRIFICE_COOLDOWN
	var sprite: Sprite2D = part_sprites[part]
	_spawn_dropped_part(sprite, part)
	_sync_parts(GameState.lost_parts)
	_update_speed()


func _spawn_dropped_part(sprite: Sprite2D, part: String) -> void:
	var drop := Sprite2D.new()
	drop.texture = sprite.texture
	drop.flip_h = sprite.flip_h
	drop.flip_v = sprite.flip_v
	drop.offset = sprite.offset
	drop.z_index = 5
	drop.set_meta("part", part)
	drop.add_to_group("dropped_part")
	if part == "tail":
		drop.add_to_group("dropped_tail")
	get_parent().add_child(drop)
	drop.global_transform = sprite.global_transform
	blood_particle.global_position = sprite.global_position
	blood_particle.show()
	blood_particle.emitting = true
	#print(blood_particle.visible, blood_particle.emitting)

	var tween := drop.create_tween()
	tween.tween_interval(4.0)
	tween.tween_property(drop, "modulate:a", 0.0, 1.5)
	tween.tween_callback(drop.queue_free)
	tween.tween_callback(func(): 
		blood_particle.hide()
		blood_particle.emitting = false
		)


func _on_parts_changed(lost: Array) -> void:
	_sync_parts(lost)
	_update_speed()


func _sync_parts(lost: Array) -> void:
	for part in part_sprites:
		var sprite: Sprite2D = part_sprites[part]
		sprite.visible = not lost.has(part)


func _update_speed() -> void:
	speed_multiplier = GameState.speed_multiplier()


func respawn(position: Vector2) -> void:
	global_position = position
	velocity = Vector2.ZERO
	dash_timer = 0.0
	dash_cooldown_left = 0.0
	sacrifice_cooldown_left = 0.0
	current_interaction = null
	blood_particle.emitting = false
	blood_particle.hide()
	_set_prompt("")
	_sync_parts(GameState.lost_parts)
	_update_speed()


func dash_ready() -> bool:
	return dash_cooldown_left <= 0.0


func dash_cooldown_remaining() -> float:
	return dash_cooldown_left


func is_dashing() -> bool:
	return dash_timer > 0.0
