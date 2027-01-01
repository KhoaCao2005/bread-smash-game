extends Node

const BGM_PATH := "res://assets/audio/bgm/bgm_main.ogg"
const BGM_BASE_DB := -7.0

const SFX_PATHS := {
	&"charge_ready": "res://assets/audio/sfx/sfx_charge_ready.wav",
	&"slam_normal": "res://assets/audio/sfx/sfx_slam_normal.wav",
	&"slam_charge": "res://assets/audio/sfx/sfx_slam_charge.wav",
	&"squish": "res://assets/audio/sfx/sfx_squish.wav",
	&"combo_ping": "res://assets/audio/sfx/sfx_combo_ping.wav",
	&"walnut_crack": "res://assets/audio/sfx/sfx_walnut_crack.wav",
	&"walnut_bounce": "res://assets/audio/sfx/sfx_walnut_bounce.wav",
	&"chilli_stun": "res://assets/audio/sfx/sfx_chilli_stun.wav",
	&"sauce_slow": "res://assets/audio/sfx/sfx_sauce_slow.wav",
	&"sauce_clean": "res://assets/audio/sfx/sfx_sauce_clean.wav",
	&"trash_drop": "res://assets/audio/sfx/sfx_trash_drop.wav",
	&"win": "res://assets/audio/sfx/sfx_win.wav",
	&"lose": "res://assets/audio/sfx/sfx_lose.wav",
	&"ui_click": "res://assets/audio/sfx/sfx_ui_click.wav",
}

var bgm_volume: float = 0.8
var sfx_volume: float = 0.8
var is_muted: bool = false

var _bgm_player: AudioStreamPlayer
var _default_bgm: AudioStream
var _sfx_cache: Dictionary = {}
var _target_bgm_pitch: float = 1.0
var _target_duck_db: float = 0.0
var _pitch_tween: Tween
var _duck_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.bus = &"BGM"
	_bgm_player.volume_db = BGM_BASE_DB
	add_child(_bgm_player)
	_apply_volumes()
	_preload_audio()
	if _default_bgm != null:
		play_bgm(_default_bgm)


func _input(event: InputEvent) -> void:
	# Dự phòng cho bản HTML5/WebGL: trình duyệt thường chặn phát nhạc trước tương tác đầu tiên
	if _default_bgm == null or _bgm_player.playing:
		return
	if (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed):
		_bgm_player.play()


func set_bgm_volume(value: float) -> void:
	bgm_volume = clampf(value, 0.0, 1.0)
	_apply_volumes()


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	_apply_volumes()


func set_muted(muted: bool) -> void:
	is_muted = muted
	_apply_volumes()


func play_bgm(stream: AudioStream, restart: bool = false) -> void:
	if stream == null:
		return
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	elif stream is AudioStreamMP3:
		stream.loop = true
	if _bgm_player.stream == stream and _bgm_player.playing and not restart:
		return
	_bgm_player.stream = stream
	_bgm_player.play()


func set_bgm_pitch(target_pitch: float, fade_time: float = 0.2) -> void:
	if is_equal_approx(_target_bgm_pitch, target_pitch):
		return
	_target_bgm_pitch = target_pitch
	if _pitch_tween != null and _pitch_tween.is_running():
		_pitch_tween.kill()
	if fade_time <= 0.0:
		_bgm_player.pitch_scale = target_pitch
		return
	_pitch_tween = create_tween()
	_pitch_tween.tween_property(_bgm_player, "pitch_scale", target_pitch, fade_time)


func set_bgm_duck(duck_db: float, fade_time: float = 0.25) -> void:
	if is_equal_approx(_target_duck_db, duck_db):
		return
	_target_duck_db = duck_db
	if _duck_tween != null and _duck_tween.is_running():
		_duck_tween.kill()
	var target_vol := BGM_BASE_DB + duck_db
	if fade_time <= 0.0:
		_bgm_player.volume_db = target_vol
		return
	_duck_tween = create_tween()
	_duck_tween.tween_property(_bgm_player, "volume_db", target_vol, fade_time)


func play_sfx_id(
	id: StringName,
	pitch_min: float = 0.92,
	pitch_max: float = 1.08,
	volume_db: float = 0.0
) -> void:
	var stream: AudioStream = _sfx_cache.get(id)
	if stream == null:
		# Fallback thông minh khi chưa làm đủ file tùy chọn
		match id:
			&"slam_charge":
				stream = _sfx_cache.get(&"slam_normal")
				pitch_min = 0.68
				pitch_max = 0.76
			&"sauce_clean":
				stream = _sfx_cache.get(&"sauce_slow")
				pitch_min = 1.24
				pitch_max = 1.32
	if stream != null:
		play_sfx(stream, pitch_min, pitch_max, volume_db)


func play_sfx(
	stream: AudioStream,
	pitch_min: float = 0.92,
	pitch_max: float = 1.08,
	volume_db: float = 0.0
) -> void:
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = &"SFX"
	player.volume_db = volume_db
	player.pitch_scale = randf_range(pitch_min, pitch_max)
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func _preload_audio() -> void:
	if ResourceLoader.exists(BGM_PATH):
		_default_bgm = load(BGM_PATH) as AudioStream
	for id: StringName in SFX_PATHS:
		var path: String = SFX_PATHS[id]
		if ResourceLoader.exists(path):
			_sfx_cache[id] = load(path) as AudioStream


func _apply_volumes() -> void:
	var master_idx := AudioServer.get_bus_index(&"Master")
	if master_idx != -1:
		AudioServer.set_bus_mute(master_idx, is_muted)
	_apply_single_bus(&"BGM", bgm_volume)
	_apply_single_bus(&"SFX", sfx_volume)


func _apply_single_bus(bus_name: StringName, volume_01: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	var clamped := clampf(volume_01, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, clamped <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(clamped, 0.001)))
