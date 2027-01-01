extends Control

@export var chars_per_second: float = 38.0
@export var fade_duration: float = 0.28
@export var slides: Array[IntroSlide] = []

@onready var story_image: TextureRect = %StoryImage
@onready var story_label: Label = %StoryLabel
@onready var next_button: Button = %NextButton
@onready var skip_button: Button = %SkipButton

var _active_slides: Array[IntroSlide] = []
var _slide_index: int = 0
var _line_index: int = 0
var _is_typing: bool = false
var _type_tween: Tween
var _image_tween: Tween
var _pending_texture: Texture2D


func _ready() -> void:
	next_button.pressed.connect(_on_next_pressed)
	skip_button.pressed.connect(_on_skip_pressed)

	for slide in slides:
		if slide != null and not slide.lines.is_empty():
			_active_slides.append(slide)

	if _active_slides.is_empty():
		_active_slides = _build_default_slides()

	if _active_slides.is_empty():
		GameManager.start_game()
		return

	_show_slide(0, false)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			_on_next_pressed()


func _show_slide(index: int, animate: bool) -> void:
	_slide_index = index
	var slide := _active_slides[index]
	_swap_image(slide.image, animate)
	_show_line(0)


func _show_line(line_idx: int) -> void:
	_line_index = line_idx
	var line := _active_slides[_slide_index].lines[line_idx]
	story_label.text = line
	story_label.visible_characters = 0
	next_button.text = "Start!" if _is_last_line() else "Next"

	if _type_tween != null and _type_tween.is_running():
		_type_tween.kill()

	_is_typing = true
	var duration := maxf(line.length() / maxf(chars_per_second, 1.0), 0.1)
	_type_tween = create_tween()
	_type_tween.tween_property(story_label, "visible_characters", line.length(), duration)
	_type_tween.finished.connect(func() -> void:
		story_label.visible_characters = -1
		_is_typing = false
	)


func _swap_image(next_tex: Texture2D, animate: bool) -> void:
	if _image_tween != null and _image_tween.is_running():
		_image_tween.kill()

	_pending_texture = next_tex

	if not animate or fade_duration <= 0.01:
		story_image.texture = next_tex
		story_image.modulate.a = 1.0
		return

	if next_tex == story_image.texture:
		story_image.modulate.a = 1.0
		return

	_image_tween = create_tween()
	_image_tween.tween_property(story_image, "modulate:a", 0.0, fade_duration * 0.45)
	_image_tween.tween_callback(func() -> void:
		story_image.texture = _pending_texture
	)
	_image_tween.tween_property(story_image, "modulate:a", 1.0, fade_duration * 0.55)


func _is_last_line() -> bool:
	return _slide_index == _active_slides.size() - 1 \
		and _line_index == _active_slides[_slide_index].lines.size() - 1


func _on_next_pressed() -> void:
	if _image_tween != null and _image_tween.is_running():
		_image_tween.kill()
		story_image.texture = _pending_texture
		story_image.modulate.a = 1.0

	if _is_typing:
		if _type_tween != null and _type_tween.is_running():
			_type_tween.kill()
		story_label.visible_characters = -1
		_is_typing = false
		return

	var current_lines := _active_slides[_slide_index].lines
	if _line_index + 1 < current_lines.size():
		_show_line(_line_index + 1)
	elif _slide_index + 1 < _active_slides.size():
		_show_slide(_slide_index + 1, true)
	else:
		GameManager.start_game()


func _on_skip_pressed() -> void:
	if _type_tween != null and _type_tween.is_running():
		_type_tween.kill()
	if _image_tween != null and _image_tween.is_running():
		_image_tween.kill()
	GameManager.start_game()


func _build_default_slides() -> Array[IntroSlide]:
	var defaults: Array[IntroSlide] = []

	var s1 := IntroSlide.new()
	s1.lines = [
		"End of the month. Wallet: $0.02.",
		"The fridge is empty... and my stomach is screaming."
	]
	defaults.append(s1)

	var s2 := IntroSlide.new()
	s2.lines = [
		"Suddenly, a golden beam pierces the kitchen!",
		"\"Fear not, hungry student. Help is here!\""
	]
	defaults.append(s2)

	var s3 := IntroSlide.new()
	s3.lines = [
		"An angel descends with two sacred slices of bread.",
		"\"Catch the falling feast before it hits the floor!\""
	]
	defaults.append(s3)

	var s4 := IntroSlide.new()
	s4.lines = [
		"Watch for fiery chilies! Hold Space to crack walnuts.",
		"Move with WASD/Arrows. Tap Space to smash!"
	]
	defaults.append(s4)

	return defaults
