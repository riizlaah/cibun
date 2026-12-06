extends Control

@onready var start_button: TextureButton = $StartButton


func _ready() -> void:
	start_button.pressed.connect(_on_start_pressed)
	start_button.grab_focus()


func _on_start_pressed() -> void:
	get_tree().paused = false
	GameState.start_new_run()
	Transition.transition_to_stage(1, true)
