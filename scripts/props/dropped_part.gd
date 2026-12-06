extends Sprite2D

const LIFETIME := 5.5
const FADE_TIME := 1.2
const WIGGLE_SPEED := 17.0
const WIGGLE_ANGLE := 0.16
const BOB_SPEED := 9.0
const BOB_HEIGHT := 3.0

var part := ""
var _base_position := Vector2.ZERO
var _base_rotation := 0.0
var _base_scale := Vector2.ONE
var _elapsed := 0.0
var _life_tween: Tween


func _ready() -> void:
	z_index = 5
	add_to_group("dropped_part")
	if part == "tail":
		add_to_group("dropped_tail")
	set_process(false)


func setup(
	new_part: String,
	tex: Texture2D,
	flip_h_value: bool,
	flip_v_value: bool,
	sprite_offset: Vector2
) -> void:
	part = new_part
	texture = tex
	flip_h = flip_h_value
	flip_v = flip_v_value
	offset = sprite_offset


func begin() -> void:
	_base_position = position
	_base_rotation = rotation
	_base_scale = scale
	set_process(true)

	_life_tween = create_tween()
	_life_tween.tween_interval(LIFETIME)
	_life_tween.tween_property(self, "modulate:a", 0.0, FADE_TIME)
	_life_tween.tween_callback(queue_free)


func _process(delta: float) -> void:
	_elapsed += delta
	rotation = _base_rotation + sin(_elapsed * WIGGLE_SPEED) * WIGGLE_ANGLE
	scale = _base_scale * (1.0 + sin(_elapsed * WIGGLE_SPEED * 0.6) * 0.05)
	position = _base_position + Vector2(0.0, sin(_elapsed * BOB_SPEED) * BOB_HEIGHT)
