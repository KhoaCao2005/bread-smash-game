extends Area2D

signal missed(ingredient: Area2D)

@export var screen_width: float = 480.0
@export var screen_height: float = 270.0
@export var play_x_min: float = 36.0
@export var play_x_max: float = 444.0
@export var side_despawn_margin: float = 24.0

@onready var placeholder: ColorRect = %Placeholder
@onready var sprite: Sprite2D = %Sprite
@onready var collision_shape: CollisionShape2D = %CollisionShape2D

var data: IngredientData

var _is_resolved: bool = false
var _half_size: Vector2 = Vector2(8.0, 8.0)
var _speed_scale: float = 1.0
var _slow_mult: float = 1.0
var _zigzag_dir: float = 1.0
var _zigzag_timer: float = 0.6


func setup(ingredient_data: IngredientData, start_pos: Vector2, speed_scale: float = 1.0) -> void:
	data = ingredient_data
	_half_size = data.hitbox_size * 0.5
	_speed_scale = speed_scale

	var min_x := _get_safe_min_x()
	var max_x := _get_safe_max_x()
	global_position = Vector2(clampf(start_pos.x, min_x, max_x), start_pos.y)

	var rect := RectangleShape2D.new()
	rect.size = data.hitbox_size
	collision_shape.shape = rect

	if data.texture != null:
		sprite.texture = data.texture
		sprite.show()
		placeholder.hide()
	else:
		sprite.hide()
		placeholder.size = data.hitbox_size
		placeholder.pivot_offset = _half_size
		placeholder.position = -_half_size
		placeholder.color = data.fallback_color
		placeholder.show()

	if data.kind == IngredientData.Kind.SHRIMP:
		_zigzag_dir = 1.0 if randf() < 0.5 else -1.0
		_zigzag_timer = data.zigzag_interval
		_apply_shrimp_tilt()


func set_slow_multiplier(mult: float) -> void:
	_slow_mult = mult


func is_resolved() -> bool:
	return _is_resolved


func resolve_squish() -> void:
	_despawn_silently()


func _process(delta: float) -> void:
	if _is_resolved or data == null:
		return

	var eff_mult := _speed_scale * _slow_mult
	global_position.y += data.fall_speed * eff_mult * delta

	if data.kind == IngredientData.Kind.SHRIMP:
		var min_x := _get_safe_min_x()
		var max_x := _get_safe_max_x()
		global_position.x += _zigzag_dir * data.zigzag_speed * eff_mult * delta
		_zigzag_timer -= delta * _slow_mult

		if global_position.x <= min_x:
			global_position.x = min_x
			_zigzag_dir = 1.0
			_zigzag_timer = data.zigzag_interval
			_apply_shrimp_tilt()
		elif global_position.x >= max_x:
			global_position.x = max_x
			_zigzag_dir = -1.0
			_zigzag_timer = data.zigzag_interval
			_apply_shrimp_tilt()
		elif _zigzag_timer <= 0.0:
			_zigzag_dir *= -1.0
			_zigzag_timer = data.zigzag_interval
			_apply_shrimp_tilt()

	# Rơi/bị đẩy ra ngoài 2 biên trái/phải: despawn để tối ưu, KHÔNG tính Trash
	if global_position.x < -side_despawn_margin or global_position.x > screen_width + side_despawn_margin:
		_despawn_silently()
		return

	# Rơi khuất khỏi mép dưới màn hình: despawn và chỉ cộng Trash nếu vẫn nằm trong bề ngang màn hình
	if global_position.y - _half_size.y >= screen_height:
		var fell_inside_screen := global_position.x >= 0.0 and global_position.x <= screen_width
		_is_resolved = true
		set_deferred("monitorable", false)
		if fell_inside_screen:
			missed.emit(self)
		queue_free()


func _despawn_silently() -> void:
	if _is_resolved:
		return
	_is_resolved = true
	set_deferred("monitorable", false)
	queue_free()


func _get_safe_min_x() -> float:
	return maxf(play_x_min, _half_size.x)


func _get_safe_max_x() -> float:
	return minf(play_x_max, screen_width - _half_size.x)


func _apply_shrimp_tilt() -> void:
	sprite.flip_h = _zigzag_dir < 0.0
	sprite.rotation = deg_to_rad(12.0 * _zigzag_dir)
	placeholder.rotation = deg_to_rad(8.0 * _zigzag_dir)
