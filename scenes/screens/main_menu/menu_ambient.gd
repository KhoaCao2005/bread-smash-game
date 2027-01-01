extends Control

@export var item_textures: Array[Texture2D] = []
@export var item_count: int = 7
@export var float_y_min: float = 10.0
@export var float_y_max: float = 52.0
@export var drift_speed_min: float = 8.0
@export var drift_speed_max: float = 16.0
@export var bob_amp_min: float = 3.0
@export var bob_amp_max: float = 6.0
@export var bob_speed_min: float = 1.4
@export var bob_speed_max: float = 2.4
@export var item_alpha: float = 0.85

var _items: Array[Dictionary] = []
var _time: float = 0.0


func _ready() -> void:
	if item_textures.is_empty():
		return
	var width := size.x if size.x > 0.0 else 480.0
	var slot_w := width / float(maxi(item_count, 1))
	for i in item_count:
		var start_x := slot_w * i + randf_range(0.0, maxf(slot_w - 20.0, 4.0))
		_spawn_item(i, start_x)


func _process(delta: float) -> void:
	if _items.is_empty():
		return
	_time += delta
	var width := size.x if size.x > 0.0 else 480.0

	for item in _items:
		var node: TextureRect = item["node"]
		var x_pos: float = float(item["x"]) + float(item["drift"]) * delta
		if x_pos > width + 8.0:
			x_pos = -node.size.x - 8.0
			item["base_y"] = randf_range(float_y_min, float_y_max)
		item["x"] = x_pos

		var base_y: float = float(item["base_y"])
		var y_pos := base_y + sin(_time * float(item["bob_speed"]) + float(item["phase"])) * float(item["bob_amp"])
		node.position = Vector2(roundf(x_pos), roundf(y_pos))


func _spawn_item(index: int, start_x: float) -> void:
	var tex: Texture2D = item_textures[index % item_textures.size()]
	if tex == null:
		return

	var tex_rect := TextureRect.new()
	tex_rect.texture = tex
	tex_rect.expand_mode = TextureRect.EXPAND_KEEP_SIZE
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tex_rect.modulate = Color(1.0, 1.0, 1.0, item_alpha)
	add_child(tex_rect)
	tex_rect.size = tex.get_size()

	var base_y := randf_range(float_y_min, float_y_max)
	tex_rect.position = Vector2(roundf(start_x), roundf(base_y))

	_items.append({
		"node": tex_rect,
		"x": start_x,
		"base_y": base_y,
		"drift": randf_range(drift_speed_min, drift_speed_max),
		"bob_amp": randf_range(bob_amp_min, bob_amp_max),
		"bob_speed": randf_range(bob_speed_min, bob_speed_max),
		"phase": randf_range(0.0, TAU),
	})
