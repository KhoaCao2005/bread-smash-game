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
	timer_label.text = "%d" % ceili(time_left)

	trash_bar.max_value = max_trash
	trash_bar.value = trash
	trash_label.text = "%d/%d" % [trash, max_trash]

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
