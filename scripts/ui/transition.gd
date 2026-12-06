extends CanvasLayer

signal intro_finished

const STAGE_PATH := "res://scenes/stages/stage.tscn"
#const StageConfig = preload("res://scripts/stages/stage_config.gd")

var pending_intro := false
var busy := false

@onready var overlay: Control = $Overlay
@onready var title: Label = $Overlay/Center/VBox/Title
@onready var subtitle: Label = $Overlay/Center/VBox/Subtitle


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	overlay.visible = false
	overlay.modulate.a = 0.0


func transition_to_stage(index: int, change_scene: bool) -> void:
	if busy:
		return
	busy = true
	pending_intro = true
	get_tree().paused = true
	_set_text(StageConfig.get_stage(index))
	overlay.visible = true
	overlay.modulate.a = 0.0

	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(overlay, "modulate:a", 1.0, 0.35)
	await tween.finished

	if change_scene:
		get_tree().change_scene_to_file(STAGE_PATH)
	else:
		get_tree().reload_current_scene()


func play_stage_intro() -> void:
	if not pending_intro:
		return
	pending_intro = false
	_set_text(StageConfig.get_stage(GameState.current_stage))
	overlay.visible = true
	overlay.modulate.a = 1.0

	await get_tree().create_timer(1.0, true).timeout
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(overlay, "modulate:a", 0.0, 0.45)
	await tween.finished

	overlay.visible = false
	get_tree().paused = false
	busy = false
	intro_finished.emit()


func fade_to_scene(path: String, fade_out := 0.45, fade_in := 0.5) -> void:
	if busy:
		return
	busy = true
	$Overlay/Center.hide()
	overlay.visible = true
	overlay.modulate.a = 0.0

	var out_tween := create_tween()
	out_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	out_tween.tween_property(overlay, "modulate:a", 1.0, fade_out)
	await out_tween.finished

	get_tree().paused = false
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame

	var in_tween := create_tween()
	in_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	in_tween.tween_property(overlay, "modulate:a", 0.0, fade_in)
	await in_tween.finished

	overlay.visible = false
	$Overlay/Center.show()
	busy = false


func fade_to_black() -> void:
	overlay.visible = true
	overlay.modulate.a = 0.0
	_set_text(StageConfig.get_stage(StageConfig.STAGE_COUNT))
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(overlay, "modulate:a", 1.0, 0.4)
	await tween.finished


func hide_overlay() -> void:
	overlay.visible = false
	overlay.modulate.a = 0.0
	busy = false


func _set_text(config: Dictionary) -> void:
	title.text = "STAGE %d — %s" % [
		int(config.get("index", 1)),
		String(config.get("name", "")).to_upper(),
	]
	subtitle.text = String(config.get("subtitle", ""))
