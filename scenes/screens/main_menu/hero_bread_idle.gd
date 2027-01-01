extends Control

@export var bob_amplitude: float = 4.0
@export var bob_speed: float = 2.0
@export var open_amplitude: float = 5.0
@export var open_speed: float = 2.4

@onready var hero_left: TextureRect = %HeroLeft
@onready var hero_right: TextureRect = %HeroRight

var _time: float = 0.0
var _base_y: float = 0.0
var _left_base_x: float = 0.0
var _right_base_x: float = 0.0


func _ready() -> void:
	_base_y = position.y
	_left_base_x = hero_left.position.x
	_right_base_x = hero_right.position.x


func _process(delta: float) -> void:
	_time += delta
	position.y = roundf(_base_y + sin(_time * bob_speed) * bob_amplitude)
	var offset := roundf((0.5 + 0.5 * sin(_time * open_speed)) * open_amplitude)
	hero_left.position.x = _left_base_x - offset
	hero_right.position.x = _right_base_x + offset
