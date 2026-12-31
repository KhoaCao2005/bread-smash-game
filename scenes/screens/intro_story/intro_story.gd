extends Control

@export var chars_per_second: float = 35.0
@export_multiline var story_lines: Array[String] = [
	"Oh shit!"
]

@onready var story_label: Label = %StoryLabel
@onready var next_button: Button = %NextButton
@onready var skip_button: Button = %SkipButton

var _current_index: int = 0
var _is_typing: bool = false
var _type_tween: Tween


func _ready() -> void:
	next_button.pressed.connect(_on_next_pressed)
	skip_button.pressed.connect(_on_skip_pressed)

	if story_lines.is_empty():
		GameManager.start_game()
		return
	_show_line(0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
			_on_next_pressed()


func _show_line(index: int) -> void:
	_current_index = index
	var line := story_lines[index]
	story_label.text = line
	story_label.visible_characters = 0
	next_button.text = "Start!" if index == story_lines.size() - 1 else "Next"

	if _type_tween != null and _type_tween.is_running():
		_type_tween.kill()

	_is_typing = true
	var duration := maxf(line.length() / maxf(chars_per_second, 1.0), 0.1)
	_type_tween = create_tween()
	_type_tween.tween_property(story_label, "visible_characters", line.length(), duration)
	_type_tween.finished.connect(func() -> void:
		_is_typing = false
	)


func _on_next_pressed() -> void:
	if _is_typing:
		if _type_tween != null and _type_tween.is_running():
			_type_tween.kill()
		story_label.visible_characters = -1
		_is_typing = false
		return

	if _current_index + 1 < story_lines.size():
		_show_line(_current_index + 1)
	else:
		GameManager.start_game()


func _on_skip_pressed() -> void:
	GameManager.start_game()
