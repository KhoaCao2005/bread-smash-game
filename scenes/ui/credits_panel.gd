extends Control

@onready var close_button: Button = %CloseButton


func _ready() -> void:
	close_button.pressed.connect(hide)


func open() -> void:
	show()
