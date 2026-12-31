extends Control

@export var menu_bgm: AudioStream

@onready var play_button: Button = %PlayButton
@onready var setting_button: Button = %SettingButton
@onready var credit_button: Button = %CreditButton
@onready var settings_panel: Control = %SettingsPanel
@onready var credits_panel: Control = %CreditsPanel


func _ready() -> void:
	settings_panel.hide()
	credits_panel.hide()

	play_button.pressed.connect(GameManager.go_to_intro_story)
	setting_button.pressed.connect(settings_panel.open)
	credit_button.pressed.connect(credits_panel.open)

	AudioManager.play_bgm(menu_bgm)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			settings_panel.hide()
			credits_panel.hide()
