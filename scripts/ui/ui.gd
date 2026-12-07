extends CanvasLayer

signal retry_requested
signal restart_requested
signal run_restart_requested
signal main_menu_requested

const DEFAULT_TUTORIAL_STEP_TIME := 3.0
const DASH_READY_TEXTURE := preload("res://assets/images/components/dash-active.png")
const DASH_COOLDOWN_TEXTURE := preload("res://assets/images/components/dash-default.png")
const KEYCAP_TEXTURES := {
	"w": preload("res://assets/images/controls/w.png"),
	"a": preload("res://assets/images/controls/a.png"),
	"s": preload("res://assets/images/controls/s.png"),
	"e": preload("res://assets/images/controls/e.png"),
	"q": preload("res://assets/images/controls/q.png"),
	"esc": preload("res://assets/images/controls/esc.png"),
	"shift": preload("res://assets/images/controls/shift.png"),
}
const KEYCAP_SIZE := Vector2(46.0, 46.0)
const KEYCAP_WIDE_SIZE := Vector2(106.0, 46.0)
const KEYCAP_WIDE_KEYS := ["esc", "shift"]

@onready var growth_bar: TextureProgressBar = $HUD/GrowthPanel/TextureRect/GrowthBar
@onready var growth_value: Label = $HUD/GrowthPanel/TextureRect/GrowthValue
@onready var dash_icon: TextureRect = $HUD/StatusPanel/VBox/DashIcon
@onready var distance_label: Label = $HUD/StatusPanel/VBox/DistanceLabel
@onready var sacrifice_label: Label = $HUD/StatusPanel/VBox/SacrificeLabel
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
@onready var tutorial_keycaps: HBoxContainer = $HUD/TutorialPanel/VBox/Keycaps
@onready var tutorial_text: Label = $HUD/TutorialPanel/VBox/Text
@onready var complete_title: Label = $StageCompleteOverlay/Title
@onready var complete_subtitle: Label = $StageCompleteOverlay/Subtitle

var player: Node = null
var config: Dictionary = {}
var tutorial_steps: Array = []
var tutorial_step_time := DEFAULT_TUTORIAL_STEP_TIME
var toast_tween: Tween = null
var part_labels: Dictionary = {}
var tutorial_active := false
var tutorial_index := 0
var tutorial_time_left := 0.0
var seen_hints: Dictionary = {}
var hud_timer := 0.0
var last_sacrifice_state := false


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
	GameState.part_lost.connect(_on_part_lost)
	GameState.part_restored.connect(_on_part_restored)
	GameState.checkpoint_activated.connect(_on_checkpoint_activated)
	GameState.all_legs_lost.connect(_on_all_legs_lost)
	GameState.predator_alerted.connect(_on_predator_alerted)
	GameState.sacrifice_blocked.connect(_on_sacrifice_blocked)

	$PauseOverlay/Panel/Buttons/ContinueButton.pressed.connect(_on_resume_pressed)
	$PauseOverlay/Panel/Buttons/RestartButton.pressed.connect(_on_restart_pressed)
	$PauseOverlay/Panel/Buttons/MainMenuButton.pressed.connect(_on_main_menu_pressed)
	$GameOverOverlay/Panel/VBox/RetryButton.pressed.connect(_on_retry_pressed)
	$GameOverOverlay/Panel/VBox/MainMenuButton.pressed.connect(_on_main_menu_pressed)
	$StageCompleteOverlay/RestartButton.pressed.connect(_on_run_restart_pressed)
	$StageCompleteOverlay/MainMenuButton.pressed.connect(_on_main_menu_pressed)

	pause_overlay.hide()
	game_over_overlay.hide()
	complete_overlay.hide()
	interact_prompt.hide()
	toast.hide()
	tutorial_panel.hide()
	last_sacrifice_state = GameState.sacrifice_unlocked
	dash_icon.texture = DASH_COOLDOWN_TEXTURE
	dash_icon.modulate.a = 0.5
	_refresh_sacrifice_hint()
	refresh()


func initialize(new_player: Node, new_config: Dictionary) -> void:
	player = new_player
	config = new_config
	tutorial_steps = config.get("tutorial_steps", [])
	tutorial_step_time = float(config.get("tutorial_step_time", DEFAULT_TUTORIAL_STEP_TIME))
	seen_hints.clear()
	if not player.interaction_changed.is_connected(_on_interaction_changed):
		player.interaction_changed.connect(_on_interaction_changed)
	refresh()


func _process(delta: float) -> void:
	if is_instance_valid(player):
		_update_hud(delta)
	_update_tutorial(delta)


func _update_hud(delta: float) -> void:
	hud_timer -= delta
	if hud_timer > 0.0:
		return
	hud_timer = 0.1

	var distance := int(maxf(0.0, player.global_position.x) / 100.0)
	distance_label.text = "%d m" % distance
	var dash_ready: bool = player.dash_ready()
	dash_icon.texture = DASH_READY_TEXTURE if dash_ready else DASH_COOLDOWN_TEXTURE
	dash_icon.modulate.a = 1.0 if dash_ready else 0.5

	if GameState.sacrifice_unlocked != last_sacrifice_state:
		last_sacrifice_state = GameState.sacrifice_unlocked
		_refresh_sacrifice_hint()


func _refresh_sacrifice_hint() -> void:
	if GameState.sacrifice_unlocked:
		sacrifice_label.text = "Q: Lepaskan bagian tubuh"
		sacrifice_label.add_theme_color_override("font_color", Color(0.95, 0.85, 0.5, 1.0))
	else:
		sacrifice_label.text = "Q: Terkunci"
		sacrifice_label.add_theme_color_override("font_color", Color(0.6, 0.62, 0.55, 1.0))


func start_tutorial() -> void:
	if tutorial_steps.is_empty():
		return
	tutorial_active = true
	tutorial_index = 0
	tutorial_time_left = tutorial_step_time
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
	if tutorial_index >= tutorial_steps.size():
		stop_tutorial()
		return

	tutorial_time_left = tutorial_step_time
	_show_tutorial_step()


func _show_tutorial_step() -> void:
	tutorial_step.text = "TUTORIAL %d / %d" % [tutorial_index + 1, tutorial_steps.size()]
	tutorial_text.text = String(tutorial_steps[tutorial_index][0])
	_refresh_tutorial_keycaps(_tutorial_step_keys(tutorial_steps[tutorial_index]))


func _tutorial_step_keys(step: Array) -> Array:
	if step.size() < 2 or not step[1] is Array:
		return []
	return step[1]


func _refresh_tutorial_keycaps(keys: Array) -> void:
	for child in tutorial_keycaps.get_children():
		tutorial_keycaps.remove_child(child)
		child.queue_free()

	for key in keys:
		var key_name := String(key).to_lower()
		if not KEYCAP_TEXTURES.has(key_name):
			push_warning("Unknown tutorial keycap: %s" % key_name)
			continue

		var keycap := TextureRect.new()
		keycap.texture = KEYCAP_TEXTURES[key_name]
		keycap.custom_minimum_size = KEYCAP_WIDE_SIZE if KEYCAP_WIDE_KEYS.has(key_name) else KEYCAP_SIZE
		keycap.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		keycap.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tutorial_keycaps.add_child(keycap)

	tutorial_keycaps.visible = tutorial_keycaps.get_child_count() > 0


func stop_tutorial() -> void:
	tutorial_active = false
	tutorial_panel.hide()


func refresh() -> void:
	_on_growth_changed(GameState.growth, GameState.growth_target)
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


func _on_part_lost(part: String) -> void:
	if Dialog.is_active():
		return
	if part == "tail":
		show_toast("Ekor mengalihkan kucing!", 2.2)
	elif part in GameState.LEG_PARTS:
		show_toast("Kaki hilang: kecepatan turun 25%. Kucing teralihkan.", 2.6)


func _on_part_restored(part: String) -> void:
	show_toast("Bagian dipulihkan: %s" % GameState.PART_NAMES.get(part, part), 1.8)


func _on_predator_alerted(kind: String) -> void:
	if GameState.current_stage == 1:
		if kind == "cat":
			_hint("stage1_cat", "Aku coba cari ke sana deh.", 2.4)
	elif GameState.current_stage == 2:
		if kind == "cat":
			_hint("cat_alert", "Kucing mengejar! Tekan Q untuk mengalihkannya.", 3.5)
		elif kind == "bird":
			_hint("bird_alert", "Bayangan burung! Berpindah lane untuk menghindar.", 3.0)
	elif GameState.current_stage == 3:
		if kind == "cat":
			_hint("cat_alert", "Kucing mengejar! Tekan Q untuk mengalihkannya.", 3.5)
		elif kind == "snake":
			_hint("snake_alert", "Semak bergetar! Ular akan menyerang.", 3.0)


func _on_sacrifice_blocked() -> void:
	show_toast("Belum bisa melepaskan bagian tubuh.", 1.8)


func _hint(key: String, text: String, duration: float = 3.0) -> void:
	if seen_hints.has(key):
		return
	seen_hints[key] = true
	show_toast(text, duration)


func show_toast(text: String, duration: float = 1.4) -> void:
	if toast_tween != null and toast_tween.is_valid():
		toast_tween.kill()
	toast.text = text
	toast.modulate.a = 1.0
	toast.show()
	toast_tween = create_tween()
	toast_tween.tween_interval(duration)
	toast_tween.tween_property(toast, "modulate:a", 0.0, 0.5)
	toast_tween.tween_callback(toast.hide)


func on_stage_completed() -> void:
	interact_prompt.hide()
	stop_tutorial()


func show_ending() -> void:
	complete_title.text = "Cibun Dewasa"
	complete_subtitle.text = "Namun Cibun tetap meneruskan perjalanannya."
	get_tree().paused = true
	complete_overlay.show()


func _on_all_legs_lost() -> void:
	get_tree().paused = true
	interact_prompt.hide()
	stop_tutorial()
	game_over_subtitle.text = GameState.game_over_reason
	game_over_overlay.show()


func _unhandled_input(event: InputEvent) -> void:
	if Dialog.is_active():
		return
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


func _on_run_restart_pressed() -> void:
	run_restart_requested.emit()


func _on_main_menu_pressed() -> void:
	main_menu_requested.emit()


func hide_game_over() -> void:
	game_over_overlay.hide()
	stop_tutorial()
	_resume()


func hide_complete() -> void:
	complete_overlay.hide()
	_resume()
