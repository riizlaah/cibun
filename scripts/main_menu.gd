extends Control

const STAGE_PATH := "res://scenes/stages/stage_1.tscn"

@onready var start_button: TextureButton = $StartButton


func _ready() -> void:
	start_button.pressed.connect(_on_start_pressed)
	start_button.grab_focus()


func _on_start_pressed() -> void:
	get_tree().paused = false
	GameState.start_new_run()
	get_tree().change_scene_to_file(STAGE_PATH)
