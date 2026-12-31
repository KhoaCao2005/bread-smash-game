extends Node2D

@onready var debug_row: HBoxContainer = %DebugRow
@onready var test_win_button: Button = %TestWinButton
@onready var test_lose_button: Button = %TestLoseButton
@onready var end_game_panel: Control = %EndGamePanel


func _ready() -> void:
	end_game_panel.hide()
	debug_row.show()
	test_win_button.pressed.connect(func() -> void: _finish_game(true, 120))
	test_lose_button.pressed.connect(func() -> void: _finish_game(false, 40))


func _finish_game(is_win: bool, final_score: int) -> void:
	debug_row.hide()
	end_game_panel.show_result(is_win, final_score)
