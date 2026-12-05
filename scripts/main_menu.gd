extends Control

const STAGE_PATH := "res://scenes/stages/stage_1.tscn"


func _ready() -> void:
	$Center/Panel/VBox/StartButton.pressed.connect(_on_start_pressed)
	$Center/Panel/VBox/QuitButton.pressed.connect(_on_quit_pressed)


func _on_start_pressed() -> void:
	get_tree().paused = false
	GameState.start_new_run()
	get_tree().change_scene_to_file(STAGE_PATH)


func _on_quit_pressed() -> void:
	get_tree().quit()
