extends CanvasLayer

signal finished

const CHARS_PER_SECOND := 42.0
const HINT_TEXT := "[E] / [Space] / Klik untuk lanjut"

@onready var root: Control = $Root
@onready var panel: PanelContainer = $Root/Panel
@onready var speaker_label: Label = $Root/Panel/VBox/Speaker
@onready var text_label: Label = $Root/Panel/VBox/Text
@onready var hint_label: Label = $Root/Panel/VBox/Hint

var _lines: Array = []
var _index := -1
var _typing := false
var _chars := 0.0
var _active := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	root.hide()


func is_active() -> bool:
	return _active


func play(lines: Array, _options: Dictionary = {}) -> void:
	if _active or lines.is_empty():
		return

	_active = true
	_lines = lines
	_index = -1
	root.show()
	root.modulate.a = 0.0
	get_tree().paused = true
	AudioManager.duck_music(true)

	var fade := create_tween()
	fade.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	fade.tween_property(root, "modulate:a", 1.0, 0.22)
	await fade.finished

	_next_line()
	await finished


func _process(delta: float) -> void:
	if not _active or not _typing:
		return
	_chars += CHARS_PER_SECOND * delta
	text_label.visible_characters = int(_chars)
	if _chars >= float(text_label.text.length()):
		_finish_typing()


func _next_line() -> void:
	_index += 1
	if _index >= _lines.size():
		_close()
		return

	var entry: Dictionary = _lines[_index]
	var narration := entry.has("narration")
	var text := String(entry.get("narration", entry.get("text", "")))
	var speaker := String(entry.get("speaker", ""))

	if narration:
		speaker_label.hide()
		text_label.text = "— %s —" % text
		text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		text_label.add_theme_font_size_override("font_size", 30)
	else:
		speaker_label.show()
		speaker_label.text = speaker if not speaker.is_empty() else "Cibun"
		text_label.text = text
		text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		text_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		text_label.add_theme_font_size_override("font_size", 27)

	text_label.visible_characters = 0
	hint_label.text = ""
	if entry.has("vo"):
		AudioManager.play_voice(String(entry["vo"]))
	_chars = 0.0
	_typing = true


func _finish_typing() -> void:
	_typing = false
	text_label.visible_characters = -1
	hint_label.text = HINT_TEXT


func _advance() -> void:
	if not _active:
		return
	if _typing:
		_finish_typing()
		return
	_next_line()


func _close() -> void:
	_active = false
	AudioManager.stop_voice()
	root.hide()
	get_tree().paused = false
	AudioManager.duck_music(false)
	finished.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	var advance := event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		advance = mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT
	if not advance:
		return
	_advance()
	get_viewport().set_input_as_handled()
