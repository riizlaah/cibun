extends Node2D

const MAIN_MENU_PATH := "res://scenes/main_menu.tscn"
const CAMERA_LEAD := 220.0
const CAMERA_Y := 360.0
const STAGE_COUNT := 3
const CATCH_CAT_OFFSET := -190.0

signal stage1_catch_finished

@onready var player: CharacterBody2D = $Player
@onready var world: Node2D = $World
@onready var camera: Camera2D = $Camera2D
@onready var ui: CanvasLayer = $UI
@onready var background: Sprite2D = $Background/Leaves

var config: Dictionary = {}
var stage1_sequence := false


func _ready() -> void:
	if not GameState.run_active or GameState.run_state != GameState.RunState.RUNNING:
		GameState.start_new_run()

	config = GameState.stage_config
	background.modulate = config.get("background_modulate", Color.WHITE)

	world.initialize(player, config)
	ui.initialize(player, config)

	ui.retry_requested.connect(_on_retry_requested)
	ui.restart_requested.connect(_on_restart_requested)
	ui.run_restart_requested.connect(_on_run_restart_requested)
	ui.main_menu_requested.connect(_on_main_menu_requested)
	GameState.stage_completed.connect(_on_stage_completed)
	GameState.stage1_cat_caught.connect(_on_stage1_cat_caught)
	AudioManager.play_music("game")

	camera.global_position = Vector2(player.global_position.x + CAMERA_LEAD, CAMERA_Y)
	camera.reset_smoothing()

	if Transition.pending_intro:
		await Transition.play_stage_intro()

	if GameState.current_stage == 1 and not GameState.stage1_cat_event_done:
		await _start_stage1_catch()

	if not config.get("tutorial_steps", []).is_empty():
		ui.start_tutorial()


func _process(_delta: float) -> void:
	if is_instance_valid(player):
		camera.global_position = Vector2(player.global_position.x + CAMERA_LEAD, CAMERA_Y)


func _on_retry_requested() -> void:
	get_tree().paused = false
	var respawn_position := GameState.restore_checkpoint()
	player.respawn(respawn_position)
	world.reset_foods()
	world.reset_predators(respawn_position.x)
	ui.hide_game_over()
	ui.refresh()
	ui.show_toast("Kembali ke checkpoint")
	camera.global_position = Vector2(respawn_position.x + CAMERA_LEAD, CAMERA_Y)
	camera.reset_smoothing()


func _on_restart_requested() -> void:
	get_tree().paused = false
	GameState.lost_parts.clear()
	GameState.enter_stage(GameState.current_stage)
	Transition.transition_to_stage(GameState.current_stage, false)


func _on_run_restart_requested() -> void:
	get_tree().paused = false
	GameState.start_new_run()
	Transition.transition_to_stage(1, false)


func _on_main_menu_requested() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU_PATH)


func _start_stage1_catch() -> void:
	if not is_instance_valid(player):
		return

	var cat_position := player.global_position + Vector2(CATCH_CAT_OFFSET, 0.0)
	cat_position.y = clampf(cat_position.y, 150.0, 570.0)
	var cat: Node2D = world.spawn_cat_at(cat_position)
	if not is_instance_valid(cat):
		return

	GameState.trigger_stage1_catch(cat)
	await stage1_catch_finished


func _on_stage1_cat_caught(cat: Node) -> void:
	if stage1_sequence:
		return
	stage1_sequence = true

	if is_instance_valid(cat) and cat.has_method("begin_scripted_catch"):
		cat.begin_scripted_catch()

	await Dialog.play(Dialogs.STAGE1_CATCH_PRE)

	if is_instance_valid(player):
		player.force_sacrifice()

	await Dialog.play(Dialogs.STAGE1_CATCH_POST)

	GameState.sacrifice_unlocked = true
	if is_instance_valid(cat):
		if cat.has_method("end_scripted_catch"):
			cat.end_scripted_catch()
		if is_instance_valid(player):
			player.global_position.x = maxf(
				player.global_position.x, cat.global_position.x + 170.0
			)

	ui.show_toast("Sekarang tekan Q untuk melepaskan bagian tubuh.", 3.5)
	stage1_sequence = false
	stage1_catch_finished.emit()


func _on_stage_completed() -> void:
	get_tree().paused = true
	ui.on_stage_completed()

	if GameState.current_stage < STAGE_COUNT:
		await get_tree().create_timer(0.7, true).timeout
		var next_stage := GameState.current_stage + 1
		GameState.enter_stage(next_stage)
		Transition.transition_to_stage(next_stage, false)
		return

	await Transition.fade_to_black()
	AudioManager.play_music("cutscene", 1.2)
	await Dialog.play(Dialogs.ENDING)
	ui.show_ending()
	Transition.hide_overlay()
