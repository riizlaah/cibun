extends Control

const MENU_SCENE := "res://scenes/main_menu.tscn"
const FALLBACK_TIME := 5.4

@onready var video: VideoStreamPlayer = $Video

var _finished := false


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		# Deferred agar tidak mengubah scene saat parent masih menambahkan anak.
		get_tree().change_scene_to_file.call_deferred(MENU_SCENE)
		return

	# Video splash tidak memiliki audio, tetapi tetap dibisukan di Web agar
	# browser tidak memblokir pemutaran otomatis (VideoStreamPlayer tidak punya
	# properti muted, jadi volume diredam).
	if OS.has_feature("web"):
		video.volume_db = -80.0
	video.finished.connect(_on_video_finished)
	video.play()

	await get_tree().create_timer(FALLBACK_TIME).timeout
	_on_video_finished()


func _on_video_finished() -> void:
	if _finished:
		return
	_finished = true
	Transition.fade_to_scene(MENU_SCENE)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey: if event.keycode == KEY_SPACE or event.keycode == KEY_ENTER: _on_video_finished()
