extends Node

const SCENE_MAIN_MENU := "res://scenes/screens/main_menu/main_menu.tscn"
const SCENE_INTRO_STORY := "res://scenes/screens/intro_story/intro_story.tscn"
const SCENE_GAME := "res://scenes/screens/game/game.tscn"

var score: int = 0
var high_score: int = 0


func go_to_main_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(SCENE_MAIN_MENU)


func go_to_intro_story() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(SCENE_INTRO_STORY)


func start_game() -> void:
	get_tree().paused = false
	score = 0
	get_tree().change_scene_to_file(SCENE_GAME)


func register_score(final_score: int) -> void:
	score = final_score
	high_score = maxi(high_score, final_score)