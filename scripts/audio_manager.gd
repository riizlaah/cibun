extends Node

## Central audio hub. Music cross-fades between tracks, SFX use a small
## round-robin pool, and Web builds wait for the first user gesture before
## starting playback (browser autoplay policy).

const MUSIC := {
	"menu": "res://assets/sounds/main-menu-ambient.ogg",
	"cutscene": "res://assets/sounds/cutscene-bgm.ogg",
	"game": "res://assets/sounds/ingame-bgm.ogg",
}
const SFX := {
	"checkpoint": "res://assets/sounds/checkpoint.ogg",
	"cat_wake": "res://assets/sounds/kucing-ngeong.ogg",
	"cat_chase": "res://assets/sounds/kucing-marah.ogg",
	"bird_dive": "res://assets/sounds/bird-dash.ogg",
	"snake": "res://assets/sounds/ular-berderit.ogg",
	"cicak": "res://assets/sounds/cicak.ogg",
}

const MUSIC_DB := -9.0
const DUCK_DB := -16.0
const SILENT_DB := -60.0
const SFX_DB := -3.0
const VOICE_DB := -2.0
const SFX_POOL_SIZE := 8
const AMBIENCE_MIN := 22.0
const AMBIENCE_MAX := 46.0

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _active_music: AudioStreamPlayer
var _current_key := ""
var _pending_key := ""
var _music_tween: Tween
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_index := 0
var _voice_player: AudioStreamPlayer
var _ducked := false
var _web_locked := false
var _unlocked := false
var _ambience_timer := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_web_locked = OS.has_feature("web")
	_unlocked = not _web_locked

	_music_a = _make_music_player("MusicA")
	_music_b = _make_music_player("MusicB")
	_active_music = _music_a

	_voice_player = AudioStreamPlayer.new()
	_voice_player.name = "Voice"
	_voice_player.bus = "SFX"
	add_child(_voice_player)

	for i in SFX_POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.name = "SFX%d" % i
		player.bus = "SFX"
		add_child(player)
		_sfx_players.append(player)

	_ambience_timer = randf_range(AMBIENCE_MIN, AMBIENCE_MAX)


func _process(delta: float) -> void:
	if _current_key != "game" or not _unlocked:
		return
	_ambience_timer -= delta
	if _ambience_timer > 0.0:
		return
	_ambience_timer = randf_range(AMBIENCE_MIN, AMBIENCE_MAX)
	play_sfx("cicak", -12.0, 0.04)


func _make_music_player(node_name: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = node_name
	player.bus = "Music"
	player.volume_db = SILENT_DB
	add_child(player)
	return player


func _input(_event: InputEvent) -> void:
	if not _web_locked:
		return
	_web_locked = false
	_unlocked = true
	if not _pending_key.is_empty():
		var key := _pending_key
		_pending_key = ""
		play_music(key)


func play_music(key: String, fade := 0.9) -> void:
	if not MUSIC.has(key):
		push_warning("AudioManager: unknown music key %s" % key)
		return
	if _web_locked:
		_pending_key = key
		return
	if key == _current_key and is_instance_valid(_active_music) and _active_music.playing:
		return

	var stream: AudioStream = load(MUSIC[key])
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	if stream == null:
		return

	var old := _active_music
	var next := _music_b if old == _music_a else _music_a
	next.stream = stream
	next.volume_db = SILENT_DB
	next.play()
	_active_music = next
	_current_key = key

	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	_music_tween = create_tween()
	_music_tween.set_parallel(true)
	_music_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_music_tween.tween_property(next, "volume_db", DUCK_DB if _ducked else MUSIC_DB, fade)
	if is_instance_valid(old) and old.playing:
		_music_tween.tween_property(old, "volume_db", SILENT_DB, fade)
		_music_tween.chain().tween_callback(old.stop)


func stop_music(fade := 0.6) -> void:
	_current_key = ""
	if not is_instance_valid(_active_music):
		return
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	_music_tween = create_tween()
	_music_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_music_tween.tween_property(_active_music, "volume_db", SILENT_DB, fade)
	_music_tween.tween_callback(_active_music.stop)


func duck_music(on: bool) -> void:
	_ducked = on
	if not is_instance_valid(_active_music) or not _active_music.playing:
		return
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	_music_tween = create_tween()
	_music_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_music_tween.tween_property(
		_active_music, "volume_db", DUCK_DB if on else MUSIC_DB, 0.3
	)


func play_voice(path: String, volume_offset := 0.0) -> void:
	if path.is_empty():
		stop_voice()
		return
	var stream: AudioStream = load(path)
	if stream == null:
		push_warning("AudioManager: cannot load voice %s" % path)
		return
	_voice_player.stream = stream
	_voice_player.volume_db = VOICE_DB + volume_offset
	_voice_player.play()


func stop_voice() -> void:
	if is_instance_valid(_voice_player) and _voice_player.playing:
		_voice_player.stop()


func is_voice_playing() -> bool:
	return is_instance_valid(_voice_player) and _voice_player.playing


func play_sfx(key: String, volume_offset := 0.0, pitch_jitter := 0.0) -> void:
	if not SFX.has(key):
		push_warning("AudioManager: unknown sfx key %s" % key)
		return
	var stream: AudioStream = load(SFX[key])
	if stream == null:
		return
	var player := _sfx_players[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_players.size()
	player.stream = stream
	player.volume_db = SFX_DB + volume_offset
	player.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	player.play()
