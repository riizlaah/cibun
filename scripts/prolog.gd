extends Control

@onready var background: TextureRect = $Background
@onready var black: ColorRect = $Black


func _ready() -> void:
	get_tree().paused = false
	AudioManager.play_music("cutscene")

	background.pivot_offset = size * 0.5
	background.scale = Vector2(1.08, 1.08)

	var intro := create_tween()
	intro.set_parallel(true)
	intro.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	intro.tween_property(black, "modulate:a", 0.0, 0.9)
	intro.tween_property(background, "scale", Vector2.ONE, 18.0) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	await get_tree().create_timer(1.0).timeout
	await Dialog.play(Dialogs.PROLOG)
	Transition.transition_to_stage(1, true)
