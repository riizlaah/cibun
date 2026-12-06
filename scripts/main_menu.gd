extends Control

const PROLOG_SCENE := "res://scenes/prolog.tscn"

@onready var start_button: TextureButton = $StartButton
@onready var credits_button: Button = $CreditsButton
@onready var credits_overlay: Control = $CreditsOverlay
@onready var close_button: Button = $CreditsOverlay/Panel/VBox/CloseButton


func _ready() -> void:
	get_tree().paused = false
	start_button.pressed.connect(_on_start_pressed)
	credits_button.pressed.connect(_open_credits)
	close_button.pressed.connect(_close_credits)
	credits_overlay.hide()
	start_button.grab_focus()
	AudioManager.play_music("menu")


func _on_start_pressed() -> void:
	get_tree().paused = false
	GameState.start_new_run()
	Transition.fade_to_scene(PROLOG_SCENE)


func _open_credits() -> void:
	credits_overlay.show()
	close_button.grab_focus()


func _close_credits() -> void:
	credits_overlay.hide()
	start_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if credits_overlay.visible:
			_close_credits()
			get_viewport().set_input_as_handled()
		return

	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_I:
			if credits_overlay.visible:
				_close_credits()
			else:
				_open_credits()
			get_viewport().set_input_as_handled()
