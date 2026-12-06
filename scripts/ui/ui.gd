extends CanvasLayer

signal retry_requested
signal restart_requested
signal main_menu_requested

const TUTORIAL_STEP_TIME := 2.0
const TUTORIAL_STEPS := [
	"Cibun bergerak maju otomatis",
	"W / S atau Panah: bergerak naik & turun",
	"Shift: dash 2x kecepatan (cooldown 4 detik)",
	"E: ambil makanan",
	"Q: korbankan bagian tubuh",
	"Esc: pause",
]

@onready var growth_bar: ProgressBar = $HUD/GrowthPanel/VBox/GrowthBar
@onready var growth_value: Label = $HUD/GrowthPanel/VBox/GrowthValue
@onready var dash_label: Label = $HUD/StatusPanel/VBox/DashLabel
@onready var distance_label: Label = $HUD/StatusPanel/VBox/DistanceLabel
@onready var interact_prompt: Label = $HUD/InteractPrompt
@onready var toast: Label = $HUD/Toast
@onready var tail_label: Label = $HUD/PartsPanel/HBox/TailLabel
@onready var back_left_label: Label = $HUD/PartsPanel/HBox/BackLeftLabel
@onready var back_right_label: Label = $HUD/PartsPanel/HBox/BackRightLabel
@onready var front_left_label: Label = $HUD/PartsPanel/HBox/FrontLeftLabel
@onready var front_right_label: Label = $HUD/PartsPanel/HBox/FrontRightLabel
@onready var pause_overlay: Control = $PauseOverlay
@onready var game_over_overlay: Control = $GameOverOverlay
@onready var game_over_subtitle: Label = $GameOverOverlay/Panel/VBox/Subtitle
@onready var complete_overlay: Control = $StageCompleteOverlay
@onready var tutorial_panel: PanelContainer = $HUD/TutorialPanel
@onready var tutorial_step: Label = $HUD/TutorialPanel/VBox/StepLabel
@onready var tutorial_text: Label = $HUD/TutorialPanel/VBox/Text

var player: Node = null
var toast_tween: Tween = null
var part_labels: Dictionary = {}
var tutorial_active := false
var tutorial_index := 0
var tutorial_time_left := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	part_labels = {
		"tail": tail_label,
		"back_left": back_left_label,
		"back_right": back_right_label,
		"front_left": front_left_label,
		"front_right": front_right_label,
	}

	GameState.growth_changed.connect(_on_growth_changed)
	GameState.parts_changed.connect(_on_parts_changed)
	GameState.checkpoint_activated.connect(_on_checkpoint_activated)
	GameState.stage_completed.connect(_on_stage_completed)
	GameState.all_legs_lost.connect(_on_all_legs_lost)

	$PauseOverlay/Panel/VBox/ResumeButton.pressed.connect(_on_resume_pressed)
	$PauseOverlay/Panel/VBox/RestartButton.pressed.connect(_on_restart_pressed)
	$PauseOverlay/Panel/VBox/MainMenuButton.pressed.connect(_on_main_menu_pressed)
	$GameOverOverlay/Panel/VBox/RetryButton.pressed.connect(_on_retry_pressed)
	$GameOverOverlay/Panel/VBox/MainMenuButton.pressed.connect(_on_main_menu_pressed)
	$StageCompleteOverlay/Panel/VBox/RestartButton.pressed.connect(_on_restart_pressed)
	$StageCompleteOverlay/Panel/VBox/MainMenuButton.pressed.connect(_on_main_menu_pressed)

	pause_overlay.hide()
	game_over_overlay.hide()
	complete_overlay.hide()
	interact_prompt.hide()
	toast.hide()
	tutorial_panel.hide()
	refresh()


func initialize(new_player: Node) -> void:
	player = new_player
	if not player.interaction_changed.is_connected(_on_interaction_changed):
		player.interaction_changed.connect(_on_interaction_changed)
	refresh()
	_start_tutorial()


func _process(delta: float) -> void:
	if is_instance_valid(player):
		var distance := int(maxf(0.0, player.global_position.x) / 100.0)
		distance_label.text = "%d m" % distance
		if player.dash_ready():
			dash_label.text = "Dash: Siap  [Shift]"
			dash_label.add_theme_color_override("font_color", Color(0.55, 1.0, 0.6, 1.0))
		else:
			dash_label.text = "Dash: %.1f s" % player.dash_cooldown_remaining()
			dash_label.add_theme_color_override("font_color", Color(1.0, 0.75, 0.35, 1.0))
	_update_tutorial(delta)


func _start_tutorial() -> void:
	tutorial_active = true
	tutorial_index = 0
	tutorial_time_left = TUTORIAL_STEP_TIME
	_show_tutorial_step()
	tutorial_panel.show()


func _update_tutorial(delta: float) -> void:
	if not tutorial_active:
		return
	if GameState.run_state != GameState.RunState.RUNNING:
		stop_tutorial()
		return
	if get_tree().paused:
		return

	tutorial_time_left -= delta
	if tutorial_time_left > 0.0:
		return

	tutorial_index += 1
	if tutorial_index >= TUTORIAL_STEPS.size():
		stop_tutorial()
		return

	tutorial_time_left += TUTORIAL_STEP_TIME
	_show_tutorial_step()


func _show_tutorial_step() -> void:
	tutorial_step.text = "TUTORIAL %d / %d" % [tutorial_index + 1, TUTORIAL_STEPS.size()]
	tutorial_text.text = TUTORIAL_STEPS[tutorial_index]


func stop_tutorial() -> void:
	tutorial_active = false
	tutorial_panel.hide()


func refresh() -> void:
	_on_growth_changed(GameState.growth, GameState.GROWTH_MAX)
	_on_parts_changed(GameState.lost_parts)


func _on_growth_changed(value: float, max_value: float) -> void:
	growth_bar.max_value = max_value
	growth_bar.value = value
	growth_value.text = "%d / %d" % [int(value), int(max_value)]


func _on_parts_changed(lost: Array) -> void:
	for part in part_labels:
		var label: Label = part_labels[part]
		var is_lost := lost.has(part)
		label.text = GameState.PART_NAMES[part]
		label.add_theme_color_override(
			"font_color",
			Color(0.95, 0.35, 0.3, 1.0) if is_lost else Color(0.62, 0.95, 0.55, 1.0)
		)
		label.modulate.a = 0.45 if is_lost else 1.0


func _on_interaction_changed(text: String) -> void:
	if text.is_empty():
		interact_prompt.hide()
	else:
		interact_prompt.text = "[E]  %s" % text
		interact_prompt.show()


func _on_checkpoint_activated(_position: Vector2) -> void:
	show_toast("Checkpoint tersimpan")


func show_toast(text: String) -> void:
	if toast_tween != null and toast_tween.is_valid():
		toast_tween.kill()
	toast.text = text
	toast.modulate.a = 1.0
	toast.show()
	toast_tween = create_tween()
	toast_tween.tween_interval(1.4)
	toast_tween.tween_property(toast, "modulate:a", 0.0, 0.5)
	toast_tween.tween_callback(toast.hide)


func _on_stage_completed() -> void:
	get_tree().paused = true
	interact_prompt.hide()
	stop_tutorial()
	complete_overlay.show()


func _on_all_legs_lost() -> void:
	get_tree().paused = true
	interact_prompt.hide()
	stop_tutorial()
	game_over_subtitle.text = GameState.game_over_reason
	game_over_overlay.show()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause_game"):
		return
	if GameState.run_state != GameState.RunState.RUNNING:
		return
	if pause_overlay.visible:
		_resume()
	else:
		_pause()
	get_viewport().set_input_as_handled()


func _pause() -> void:
	pause_overlay.show()
	get_tree().paused = true


func _resume() -> void:
	pause_overlay.hide()
	get_tree().paused = false


func _on_resume_pressed() -> void:
	_resume()


func _on_retry_pressed() -> void:
	retry_requested.emit()


func _on_restart_pressed() -> void:
	restart_requested.emit()


func _on_main_menu_pressed() -> void:
	main_menu_requested.emit()


func hide_game_over() -> void:
	game_over_overlay.hide()
	stop_tutorial()
	_resume()


func hide_complete() -> void:
	complete_overlay.hide()
	_resume()
