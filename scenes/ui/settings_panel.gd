extends Control

@onready var bgm_slider: HSlider = %BgmSlider
@onready var sfx_slider: HSlider = %SfxSlider
@onready var mute_check: CheckBox = %MuteCheck
@onready var close_button: Button = %CloseButton


func _ready() -> void:
	_sync_from_audio_manager()
	bgm_slider.value_changed.connect(_on_bgm_changed)
	sfx_slider.value_changed.connect(_on_sfx_changed)
	mute_check.toggled.connect(_on_mute_toggled)
	close_button.pressed.connect(hide)


func open() -> void:
	_sync_from_audio_manager()
	show()


func _sync_from_audio_manager() -> void:
	bgm_slider.set_value_no_signal(AudioManager.bgm_volume)
	sfx_slider.set_value_no_signal(AudioManager.sfx_volume)
	mute_check.set_pressed_no_signal(AudioManager.is_muted)


func _on_bgm_changed(value: float) -> void:
	AudioManager.set_bgm_volume(value)


func _on_sfx_changed(value: float) -> void:
	AudioManager.set_sfx_volume(value)


func _on_mute_toggled(toggled_on: bool) -> void:
	AudioManager.set_muted(toggled_on)
