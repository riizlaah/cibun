extends CharacterBody2D

signal interaction_changed(text: String)

const SPEED_BASE := 240.0
const SPEED_BACK := 144.0
const SPEED_LATERAL := 260.0
const DASH_MULTIPLIER := 2.0
const DASH_DURATION := 0.35
const DASH_COOLDOWN := 4.0
const SACRIFICE_COOLDOWN := 0.45
const WEB_SLOW := 0.75
const TONGUE_LENGTH := 293.0
const TONGUE_BASE := 18.0
const TONGUE_REST_SCALE := 0.06
const TONGUE_EXTEND_SCALE := 0.2
const PLAY_TOP := 150.0
const PLAY_BOTTOM := 570.0
const RIG_BASE_SCALE := 0.5
const GROW_TIME := 0.5
const BODY_RADIUS := 12.0
const INTERACT_X := 32.0
const INTERACT_RADIUS := 24.0
const WEB_RADIUS := 14.0
const DROPPED_PART_SCENE := preload("res://scenes/props/dropped_part.tscn")

@onready var rig: Node2D = $Rig
@onready var body_collision: CollisionShape2D = $CollisionShape2D
@onready var interact_area: Area2D = $InteractArea
@onready var interact_collision: CollisionShape2D = $InteractArea/CollisionShape2D
@onready var web_detector: Area2D = $WebDetector
@onready var web_collision: CollisionShape2D = $WebDetector/CollisionShape2D
@onready var tongue: Sprite2D = $Rig/Tongue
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
var tongue_tween: Tween = null
var grow_tween: Tween = null
var blood_tween: Tween = null


func _ready() -> void:
	add_to_group("player")
	GameState.parts_changed.connect(_on_parts_changed)
	_prepare_scaling()
	_apply_rig_scale(GameState.last_rig_scale)
	tongue.hide()
	_sync_parts(GameState.lost_parts)
	_update_speed()
	_loop_animation()
	_animate_growth()


func _prepare_scaling() -> void:
	body_collision.shape = body_collision.shape.duplicate()
	interact_collision.shape = interact_collision.shape.duplicate()
	web_collision.shape = web_collision.shape.duplicate()


func _animate_growth() -> void:
	var target := float(GameState.stage_config.get("rig_scale", RIG_BASE_SCALE))
	var start := GameState.last_rig_scale
	GameState.last_rig_scale = target
	if is_equal_approx(start, target):
		_apply_rig_scale(target)
		return

	if grow_tween != null and grow_tween.is_valid():
		grow_tween.kill()
	grow_tween = create_tween()
	grow_tween.tween_method(_apply_rig_scale, start, target, GROW_TIME) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _apply_rig_scale(scale_value: float) -> void:
	var factor := scale_value / RIG_BASE_SCALE
	rig.scale = Vector2(scale_value, scale_value)
	(body_collision.shape as CircleShape2D).radius = BODY_RADIUS * factor
	interact_area.position = Vector2(INTERACT_X * factor, 0.0)
	(interact_collision.shape as CircleShape2D).radius = INTERACT_RADIUS * factor
	(web_collision.shape as CircleShape2D).radius = WEB_RADIUS * factor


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

	var reversing := Input.is_action_pressed("move_back")
	if Input.is_action_just_pressed("dash") and dash_cooldown_left <= 0.0 and not reversing and GameState.can_sacrifice():
		dash_timer = DASH_DURATION
		dash_cooldown_left = DASH_COOLDOWN

	var movement_mult := speed_multiplier * _web_slow_factor()
	if reversing:
		dash_timer = 0.0
		velocity.x = -SPEED_BACK * movement_mult
	else:
		var forward_speed := SPEED_BASE * movement_mult
		if dash_timer > 0.0:
			forward_speed *= DASH_MULTIPLIER
		velocity.x = forward_speed

	velocity.y = Input.get_axis("move_up", "move_down") * SPEED_LATERAL * movement_mult
	move_and_slide()
	global_position.y = clampf(global_position.y, PLAY_TOP, PLAY_BOTTOM)
	global_position.x = maxf(global_position.x, 0.0)
	tween.set_speed_scale(velocity.length() / 220.0)

	_refresh_interaction()
	if Input.is_action_just_pressed("interact") and is_instance_valid(current_interaction):
		var target := current_interaction.global_position
		current_interaction.collect()
		_play_tongue(target)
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


func _web_slow_factor() -> float:
	if not is_instance_valid(web_detector):
		return 1.0
	for area in web_detector.get_overlapping_areas():
		if area.is_in_group("web"):
			return WEB_SLOW
	return 1.0


func _play_tongue(target_global: Vector2) -> void:
	if tongue_tween != null and tongue_tween.is_valid():
		tongue_tween.kill()

	var direction := rig.to_local(target_global).normalized()
	if direction.length() < 0.01:
		direction = Vector2(0.0, -1.0)
	var rest_center := TONGUE_BASE + TONGUE_LENGTH * TONGUE_REST_SCALE * 0.5
	var extend_center := TONGUE_BASE + TONGUE_LENGTH * TONGUE_EXTEND_SCALE * 0.5

	tongue.rotation = direction.angle() + PI * 0.5
	tongue.position = direction * rest_center
	tongue.scale = Vector2(0.1, TONGUE_REST_SCALE)
	tongue.modulate.a = 0.95
	tongue.show()

	tongue_tween = create_tween()
	tongue_tween.tween_property(tongue, "scale:y", TONGUE_EXTEND_SCALE, 0.09)
	tongue_tween.parallel().tween_property(tongue, "position", direction * extend_center, 0.09)
	tongue_tween.tween_property(tongue, "scale:y", TONGUE_REST_SCALE, 0.12)
	tongue_tween.parallel().tween_property(tongue, "position", direction * rest_center, 0.12)
	tongue_tween.tween_callback(tongue.hide)


func _try_sacrifice() -> void:
	if not GameState.can_sacrifice():
		GameState.notify_sacrifice_blocked()
		return
	_sacrifice()


func force_sacrifice() -> String:
	return _sacrifice()


func _sacrifice() -> String:
	var part: String = GameState.sacrifice_next()
	if part.is_empty():
		return ""

	sacrifice_cooldown_left = SACRIFICE_COOLDOWN
	var sprite: Sprite2D = part_sprites[part]
	_spawn_dropped_part(sprite, part)
	_sync_parts(GameState.lost_parts)
	_update_speed()
	return part


func _spawn_dropped_part(sprite: Sprite2D, part: String) -> void:
	var drop: Sprite2D = DROPPED_PART_SCENE.instantiate()
	drop.setup(part, sprite.texture, sprite.flip_h, sprite.flip_v, sprite.offset)
	get_parent().add_child(drop)
	drop.global_transform = sprite.global_transform
	drop.begin()

	blood_particle.global_position = sprite.global_position
	blood_particle.restart()
	blood_particle.emitting = true
	blood_particle.show()

	if blood_tween != null and blood_tween.is_valid():
		blood_tween.kill()
	blood_tween = create_tween()
	blood_tween.tween_interval(1.0)
	blood_tween.tween_callback(_stop_blood)


func _stop_blood() -> void:
	blood_particle.emitting = false
	blood_particle.hide()


func _on_parts_changed(lost: Array) -> void:
	_sync_parts(lost)
	_update_speed()


func _sync_parts(lost: Array) -> void:
	for part in part_sprites:
		var sprite: Sprite2D = part_sprites[part]
		sprite.visible = not lost.has(part)


func _update_speed() -> void:
	speed_multiplier = GameState.speed_multiplier()


func respawn(pos: Vector2) -> void:
	global_position = pos
	velocity = Vector2.ZERO
	for drop in get_tree().get_nodes_in_group("dropped_part"):
		if is_instance_valid(drop):
			drop.queue_free()
	dash_timer = 0.0
	dash_cooldown_left = 0.0
	sacrifice_cooldown_left = 0.0
	current_interaction = null
	if blood_tween != null and blood_tween.is_valid():
		blood_tween.kill()
	blood_particle.emitting = false
	blood_particle.hide()
	if tongue_tween != null and tongue_tween.is_valid():
		tongue_tween.kill()
	tongue.hide()
	_set_prompt("")
	_sync_parts(GameState.lost_parts)
	_update_speed()


func dash_ready() -> bool:
	return dash_cooldown_left <= 0.0


func dash_cooldown_remaining() -> float:
	return dash_cooldown_left


func is_dashing() -> bool:
	return dash_timer > 0.0
