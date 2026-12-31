extends Control

@onready var result_label: Label = %ResultLabel
@onready var score_label: Label = %ScoreLabel
@onready var best_label: Label = %BestLabel
@onready var play_again_button: Button = %PlayAgainButton
@onready var main_menu_button: Button = %MainMenuButton


func _ready() -> void:
	play_again_button.pressed.connect(GameManager.start_game)
	main_menu_button.pressed.connect(GameManager.go_to_main_menu)


func show_result(is_win: bool, final_score: int) -> void:
	GameManager.register_score(final_score)
	if is_win:
		result_label.text = "YOU WIN!"
		result_label.modulate = Color(1.0, 0.9, 0.4)
	else:
		result_label.text = "YOU LOSE!"
		result_label.modulate = Color(1.0, 0.45, 0.4)
	score_label.text = "Score: %d" % GameManager.score
	best_label.text = "Best: %d" % GameManager.high_score
	show()
