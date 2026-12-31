extends Node2D

@export var start_delay: float = 2.0
@export var go_flash_duration: float = 0.5
@export var match_duration: float = 60.0
@export var max_trash: int = 10
@export var chilli_penalty: int = 20
@export var chilli_stun_duration: float = 1.0
@export var walnut_bounce_duration: float = 0.22
@export var sauce_slow_duration: float = 4.0
@export var sauce_slow_factor: float = 0.45
@export var sauce_clean_amount: int = 2

@onready var ingredients_container: Node2D = %Ingredients
@onready var player: Node2D = %BreadPlayer
@onready var spawner: Node = %Spawner
@onready var hud: Control = %HUD
@onready var end_game_panel: Control = %EndGamePanel

var _score: int = 0
var _combo: int = 0
var _trash: int = 0
var _time_left: float = 60.0
var _prep_timer: float = 0.0
var _go_timer: float = 0.0
var _slow_timer: float = 0.0
var _is_game_over: bool = false


func _ready() -> void:
	_time_left = match_duration
	_prep_timer = maxf(start_delay, 0.0)
	end_game_panel.hide()
	player.slam_impacted.connect(_on_player_slam_impacted)
	spawner.ingredient_spawned.connect(_on_ingredient_spawned)
	_update_hud()

	if _prep_timer > 0.0:
		hud.set_ready_text("READY... %d" % ceili(_prep_timer))
	else:
		hud.set_ready_text("")
		spawner.start(0.0)


func _process(delta: float) -> void:
	if _is_game_over:
		return

	# Giai đoạn chuẩn bị đầu trận: chưa trừ thời gian & chưa rơi nguyên liệu
	if _prep_timer > 0.0:
		_prep_timer = maxf(_prep_timer - delta, 0.0)
		if _prep_timer > 0.0:
			hud.set_ready_text("READY... %d" % ceili(_prep_timer))
		else:
			_go_timer = maxf(go_flash_duration, 0.0)
			hud.set_ready_text("GO!" if _go_timer > 0.0 else "")
			# Truyền 0.0 để vừa hết delay chuẩn bị là rơi món đầu tiên ngay (tránh delay 2 lần)
			spawner.start(0.0)
		return

	if _go_timer > 0.0:
		_go_timer = maxf(_go_timer - delta, 0.0)
		if _go_timer <= 0.0:
			hud.set_ready_text("")

	_time_left = maxf(_time_left - delta, 0.0)
	if _slow_timer > 0.0:
		_slow_timer = maxf(_slow_timer - delta, 0.0)
		if _slow_timer <= 0.0:
			_apply_slow_multiplier(1.0)

	_update_hud()
	if _time_left <= 0.0:
		_finish_game(true)


func _on_ingredient_spawned(ingredient: Area2D) -> void:
	ingredient.missed.connect(_on_ingredient_missed)
	ingredient.set_slow_multiplier(sauce_slow_factor if _slow_timer > 0.0 else 1.0)


func _on_ingredient_missed(ingredient: Area2D) -> void:
	if _is_game_over:
		return
	if ingredient.data != null and ingredient.data.trash_on_miss > 0:
		_trash = mini(_trash + ingredient.data.trash_on_miss, max_trash)
		_update_hud()
		if _trash >= max_trash:
			_finish_game(false)


func _on_player_slam_impacted(areas: Array[Area2D], is_charged: bool) -> void:
	if _is_game_over:
		return

	var squished_count := 0
	var base_score := 0
	var walnut_bounced := false
	var chilli_hit := false

	for area in areas:
		if not area.has_method("is_resolved") or area.is_resolved():
			continue
		var data: IngredientData = area.data
		if data == null:
			continue

		match data.kind:
			IngredientData.Kind.CHILLI:
				chilli_hit = true
				area.resolve_squish()
			IngredientData.Kind.WALNUT:
				if is_charged or not data.requires_charge:
					base_score += data.score_value
					squished_count += 1
					area.resolve_squish()
				else:
					walnut_bounced = true
			IngredientData.Kind.SAUCE_SLOW:
				base_score += data.score_value
				squished_count += 1
				_slow_timer = sauce_slow_duration
				_apply_slow_multiplier(sauce_slow_factor)
				area.resolve_squish()
			IngredientData.Kind.SAUCE_CLEAN:
				base_score += data.score_value
				squished_count += 1
				_trash = maxi(0, _trash - sauce_clean_amount)
				area.resolve_squish()
			_:
				base_score += data.score_value
				squished_count += 1
				area.resolve_squish()

	if squished_count > 0:
		_combo += squished_count
		var mult := _get_multiplier()
		var multi_bonus := (squished_count - 1) * 5
		_score += base_score * mult + multi_bonus

	if chilli_hit:
		_score = maxi(0, _score - chilli_penalty)
		_combo = 0
		player.trigger_stun(chilli_stun_duration, Color(1.0, 0.45, 0.45))
	elif walnut_bounced:
		player.trigger_stun(walnut_bounce_duration, Color(0.85, 0.85, 0.95))

	_update_hud()


func _apply_slow_multiplier(mult: float) -> void:
	spawner.set_slow_multiplier(mult)
	for child in ingredients_container.get_children():
		if child.has_method("set_slow_multiplier"):
			child.set_slow_multiplier(mult)


func _get_multiplier() -> int:
	return 1 + mini(_combo / 3, 3)


func _update_hud() -> void:
	hud.update_hud(_score, _combo, _get_multiplier(), _time_left, _trash, max_trash, _slow_timer)


func _finish_game(is_win: bool) -> void:
	if _is_game_over:
		return
	_is_game_over = true
	spawner.stop()
	player.set_active(false)
	hud.set_ready_text("")
	for child in ingredients_container.get_children():
		child.queue_free()
	end_game_panel.show_result(is_win, _score)
