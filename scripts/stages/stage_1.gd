extends Node2D

const CAMERA_LEAD := 220.0
const CAMERA_Y := 360.0

@onready var player: CharacterBody2D = $Player
@onready var world: Node2D = $World
@onready var camera: Camera2D = $Camera2D
@onready var ui: CanvasLayer = $UI


func _ready() -> void:
	if not GameState.run_active or GameState.run_state != GameState.RunState.RUNNING:
		GameState.start_new_run()

	world.initialize(player)
	ui.initialize(player)
	ui.retry_requested.connect(_on_retry_requested)
	ui.restart_requested.connect(_on_restart_requested)
	ui.main_menu_requested.connect(_on_main_menu_requested)

	camera.global_position = Vector2(player.global_position.x + CAMERA_LEAD, CAMERA_Y)
	camera.reset_smoothing()


func _process(_delta: float) -> void:
	if is_instance_valid(player):
		camera.global_position = Vector2(player.global_position.x + CAMERA_LEAD, CAMERA_Y)


func _on_retry_requested() -> void:
	get_tree().paused = false
	var respawn_position := GameState.restore_checkpoint()
	player.respawn(respawn_position)
	world.reset_foods()
	world.reset_cats()
	ui.hide_game_over()
	ui.refresh()
	ui.show_toast("Kembali ke checkpoint")
	camera.global_position = Vector2(respawn_position.x + CAMERA_LEAD, CAMERA_Y)
	camera.reset_smoothing()


func _on_restart_requested() -> void:
	get_tree().paused = false
	GameState.start_new_run()
	get_tree().reload_current_scene()


func _on_main_menu_requested() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
