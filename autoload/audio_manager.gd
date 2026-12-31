extends Node

var bgm_volume: float = 0.8
var sfx_volume: float = 0.8
var is_muted: bool = false

var _bgm_player: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.bus = &"BGM"
	add_child(_bgm_player)
	_apply_volumes()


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
	if _bgm_player.stream == stream and _bgm_player.playing and not restart:
		return
	_bgm_player.stream = stream
	_bgm_player.play()


func play_sfx(stream: AudioStream, pitch_min: float = 0.92, pitch_max: float = 1.08) -> void:
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = &"SFX"
	player.pitch_scale = randf_range(pitch_min, pitch_max)
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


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
