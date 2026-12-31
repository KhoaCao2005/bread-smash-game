extends Node

signal ingredient_spawned(ingredient: Area2D)

@export var ingredient_scene: PackedScene
@export var ingredient_pool: Array[IngredientData] = []
@export var target_container: Node2D

@export_group("Timing & Limits")
@export var initial_spawn_delay: float = 2.0
@export var start_interval: float = 1.25
@export var min_interval: float = 0.55
@export var ramp_duration: float = 60.0
@export var max_speed_scale: float = 1.35
@export var max_active_ingredients: int = 8
@export var retry_when_full_delay: float = 0.2

@export_group("Spawn Area")
@export var screen_width: float = 480.0
@export var screen_height: float = 270.0
@export var spawn_x_min: float = 36.0
@export var spawn_x_max: float = 444.0
@export var spawn_y: float = -18.0

@export_group("Spawn Rates")
# Chỉnh tỷ lệ rơi tại đây hoặc trên Inspector (tự chuẩn hóa, không bắt buộc tổng = 100)
@export var rate_meat: float = 28.0
@export var rate_cheese: float = 28.0
@export var rate_chilli: float = 12.0
@export var rate_walnut: float = 11.0
@export var rate_shrimp: float = 11.0
@export var rate_sauce_slow: float = 5.0
@export var rate_sauce_clean: float = 5.0

var _is_running: bool = false
var _elapsed: float = 0.0
var _spawn_timer: float = 0.0
var _slow_multiplier: float = 1.0


func start(delay_override: float = -1.0) -> void:
	_is_running = true
	_elapsed = 0.0
	_spawn_timer = delay_override if delay_override >= 0.0 else initial_spawn_delay


func stop() -> void:
	_is_running = false


func set_slow_multiplier(mult: float) -> void:
	_slow_multiplier = mult


func _process(delta: float) -> void:
	if not _is_running:
		return
	if ingredient_scene == null or ingredient_pool.is_empty() or target_container == null:
		return

	_elapsed += delta
	_spawn_timer -= delta * _slow_multiplier
	if _spawn_timer > 0.0:
		return

	if max_active_ingredients > 0 and _get_active_count() >= max_active_ingredients:
		_spawn_timer = retry_when_full_delay
		return

	_spawn_one()
	var t := clampf(_elapsed / maxf(ramp_duration, 1.0), 0.0, 1.0)
	_spawn_timer = lerpf(start_interval, min_interval, t)


func _spawn_one() -> void:
	var data := _pick_weighted()
	if data == null:
		return

	var t := clampf(_elapsed / maxf(ramp_duration, 1.0), 0.0, 1.0)
	var speed_scale := lerpf(1.0, max_speed_scale, t)

	var half_w := data.hitbox_size.x * 0.5
	var min_x := maxf(spawn_x_min, half_w)
	var max_x := minf(spawn_x_max, screen_width - half_w)
	if min_x > max_x:
		min_x = screen_width * 0.5
		max_x = screen_width * 0.5
	var pos := Vector2(randf_range(min_x, max_x), spawn_y)

	var item := ingredient_scene.instantiate() as Area2D
	item.screen_width = screen_width
	item.screen_height = screen_height
	item.play_x_min = spawn_x_min
	item.play_x_max = spawn_x_max
	target_container.add_child(item) # Add trước để @onready sẵn sàng rồi mới gọi setup
	item.setup(data, pos, speed_scale)
	item.set_slow_multiplier(_slow_multiplier)
	ingredient_spawned.emit(item)


func _get_active_count() -> int:
	var count := 0
	for child in target_container.get_children():
		if child.is_queued_for_deletion():
			continue
		if child.has_method("is_resolved") and child.is_resolved():
			continue
		count += 1
	return count


func _pick_weighted() -> IngredientData:
	var total_weight := 0.0
	for item in ingredient_pool:
		if item != null:
			total_weight += maxf(_get_rate_for_data(item), 0.0)
	if total_weight <= 0.0:
		return null

	var roll := randf() * total_weight
	var acc := 0.0
	for item in ingredient_pool:
		if item == null:
			continue
		acc += maxf(_get_rate_for_data(item), 0.0)
		if roll <= acc:
			return item
	return ingredient_pool[0]


func _get_rate_for_data(data: IngredientData) -> float:
	match data.kind:
		IngredientData.Kind.MEAT:
			return rate_meat
		IngredientData.Kind.CHEESE:
			return rate_cheese
		IngredientData.Kind.CHILLI:
			return rate_chilli
		IngredientData.Kind.WALNUT:
			return rate_walnut
		IngredientData.Kind.SHRIMP:
			return rate_shrimp
		IngredientData.Kind.SAUCE_SLOW:
			return rate_sauce_slow
		IngredientData.Kind.SAUCE_CLEAN:
			return rate_sauce_clean
	return 0.0
