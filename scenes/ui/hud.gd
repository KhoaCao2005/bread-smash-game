extends Control

@onready var score_label: Label = %ScoreLabel
@onready var combo_label: Label = %ComboLabel
@onready var timer_label: Label = %TimerLabel
@onready var slow_label: Label = %SlowLabel
@onready var trash_bar: ProgressBar = %TrashBar
@onready var trash_label: Label = %TrashLabel
@onready var ready_label: Label = %ReadyLabel


func update_hud(
	score: int,
	combo: int,
	mult: int,
	time_left: float,
	trash: int,
	max_trash: int,
	slow_left: float
) -> void:
	score_label.text = "Score: %d" % score
	combo_label.text = "x%d (%d)" % [mult, combo] if combo > 0 else "x1"

	match mult:
		1:
			combo_label.modulate = Color.WHITE
		2:
			combo_label.modulate = Color(1.0, 0.94, 0.54)
		3:
			combo_label.modulate = Color(1.0, 0.68, 0.25)
		_:
			combo_label.modulate = Color(1.0, 0.40, 0.35)

	timer_label.text = "%d" % ceili(time_left)
	if time_left <= 10.0 and time_left > 0.0:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.015)
		timer_label.modulate = Color.WHITE.lerp(Color(1.0, 0.35, 0.30), pulse)
	else:
		timer_label.modulate = Color.WHITE

	trash_bar.max_value = max_trash
	trash_bar.value = trash
	trash_label.text = "%d/%d" % [trash, max_trash]
	if trash >= max_trash - 2 and trash > 0:
		var warn := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012)
		var warn_color := Color.WHITE.lerp(Color(1.0, 0.35, 0.30), warn)
		trash_bar.modulate = warn_color
		trash_label.modulate = warn_color
	else:
		trash_bar.modulate = Color.WHITE
		trash_label.modulate = Color.WHITE

	if slow_left > 0.0:
		slow_label.text = "SLOW %.1fs" % slow_left
		slow_label.show()
	else:
		slow_label.hide()


func set_ready_text(text: String) -> void:
	if text.is_empty():
		ready_label.hide()
	else:
		ready_label.text = text
		ready_label.show()
