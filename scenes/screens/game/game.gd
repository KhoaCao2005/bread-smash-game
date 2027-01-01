extends Node2D

const POPUP_FONT_SIZE: int = 16 # Đổi thành 8 nếu dùng Press Start 2P

@export var score_popup_scene: PackedScene
@export var squish_particles_scene: PackedScene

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
@onready var effects_container: Node2D = %Effects
@onready var player: Node2D = %BreadPlayer
@onready var spawner: Node = %Spawner
@onready var camera: Camera2D = %Camera2D
@onready var hud: Control = %HUD
@onready var end_game_panel: Control = %EndGamePanel
@onready var bg_fallback: CanvasItem = get_node_or_null("BgFallback")

var _score: int = 0
var _combo: int = 0
var _trash: int = 0
var _time_left: float = 60.0
var _prep_timer: float = 0.0
var _go_timer: float = 0.0
var _slow_timer: float = 0.0
var _is_game_over: bool = false

var _shake_strength: float = 0.0
var _shake_decay: float = 24.0
var _hitstop_token: int = 0
var _bg_base_modulate: Color = Color.WHITE


func _ready() -> void:
	Engine.time_scale = 1.0
	_time_left = match_duration
	_prep_timer = maxf(start_delay, 0.0)
	if bg_fallback != null:
		_bg_base_modulate = bg_fallback.modulate

	AudioManager.set_bgm_duck(0.0)
	AudioManager.set_bgm_pitch(1.0, 0.1)

	end_game_panel.hide()
	player.slam_impacted.connect(_on_player_slam_impacted)
	spawner.ingredient_spawned.connect(_on_ingredient_spawned)
	_update_hud()

	if _prep_timer > 0.0:
		hud.set_ready_text("READY... %d" % ceili(_prep_timer))
	else:
		hud.set_ready_text("")
		spawner.start(0.0)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _process(delta: float) -> void:
	_update_camera_shake(delta)

	if _is_game_over:
		return

	if _prep_timer > 0.0:
		_prep_timer = maxf(_prep_timer - delta, 0.0)
		if _prep_timer > 0.0:
			hud.set_ready_text("READY... %d" % ceili(_prep_timer))
		else:
			_go_timer = maxf(go_flash_duration, 0.0)
			hud.set_ready_text("GO!" if _go_timer > 0.0 else "")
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

	_update_bgm_pitch()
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
		AudioManager.play_sfx_id(&"trash_drop", 0.90, 1.06)
		_spawn_popup(Vector2(ingredient.global_position.x, 246.0), "+%d TRASH" % ingredient.data.trash_on_miss, Color(1.0, 0.55, 0.45), POPUP_FONT_SIZE)
		_spawn_particles(Vector2(ingredient.global_position.x, 264.0), ingredient.data.fallback_color, 7)
		_add_shake(1.8)
		_update_hud()
		if _trash >= max_trash:
			_finish_game(false)


func _on_player_slam_impacted(areas: Array[Area2D], is_charged: bool) -> void:
	if _is_game_over:
		return

	var squished_count := 0
	var base_score := 0
	var walnut_bounced := false
	var walnut_cracked := false
	var chilli_hit := false
	var got_sauce_slow := false
	var got_sauce_clean := false

	for area in areas:
		if not area.has_method("is_resolved") or area.is_resolved():
			continue
		var data: IngredientData = area.data
		if data == null:
			continue

		match data.kind:
			IngredientData.Kind.CHILLI:
				chilli_hit = true
				_spawn_particles(area.global_position, data.fallback_color, 14)
				area.resolve_squish()
			IngredientData.Kind.WALNUT:
				if is_charged or not data.requires_charge:
					walnut_cracked = true
					base_score += data.score_value
					squished_count += 1
					_spawn_particles(area.global_position, data.fallback_color, 14)
					area.resolve_squish()
				else:
					walnut_bounced = true
					_spawn_particles(area.global_position, Color(0.95, 0.90, 0.78), 5)
			IngredientData.Kind.SAUCE_SLOW:
				got_sauce_slow = true
				base_score += data.score_value
				squished_count += 1
				_slow_timer = sauce_slow_duration
				_apply_slow_multiplier(sauce_slow_factor)
				_spawn_particles(area.global_position, data.fallback_color, 14)
				area.resolve_squish()
			IngredientData.Kind.SAUCE_CLEAN:
				got_sauce_clean = true
				base_score += data.score_value
				squished_count += 1
				_trash = maxi(0, _trash - sauce_clean_amount)
				_spawn_particles(area.global_position, data.fallback_color, 14)
				area.resolve_squish()
			_:
				base_score += data.score_value
				squished_count += 1
				_spawn_particles(area.global_position, data.fallback_color, 10)
				area.resolve_squish()

	if squished_count > 0:
		_combo += squished_count
		var mult := _get_multiplier()
		var multi_bonus := (squished_count - 1) * 5
		var gained := base_score * mult + multi_bonus
		_score += gained

		var popup_color := Color(1.0, 0.94, 0.54) if squished_count >= 2 or walnut_cracked else Color.WHITE
		var popup_text := "+%d x%d!" % [gained, mult] if (squished_count >= 2 or mult >= 2) else "+%d" % gained
		_spawn_popup(player.global_position + Vector2(0.0, -30.0), popup_text, popup_color, POPUP_FONT_SIZE)

		if got_sauce_slow:
			_spawn_popup(player.global_position + Vector2(0.0, -44.0), "SLOW!", Color(0.66, 0.94, 1.0), POPUP_FONT_SIZE)
		elif got_sauce_clean:
			_spawn_popup(player.global_position + Vector2(0.0, -44.0), "-%d TRASH" % sauce_clean_amount, Color(0.72, 1.0, 0.62), POPUP_FONT_SIZE)

	if chilli_hit:
		_score = maxi(0, _score - chilli_penalty)
		_combo = 0
		player.trigger_stun(chilli_stun_duration, Color(1.0, 0.45, 0.45))
		AudioManager.play_sfx_id(&"chilli_stun", 0.95, 1.05)
		_spawn_popup(player.global_position + Vector2(0.0, -44.0), "-%d SPICY!" % chilli_penalty, Color(1.0, 0.40, 0.35), POPUP_FONT_SIZE)
		_add_shake(6.5)
		_trigger_hitstop(0.05, 0.085)
	elif walnut_bounced:
		player.trigger_stun(walnut_bounce_duration, Color(0.85, 0.85, 0.95))
		AudioManager.play_sfx_id(&"walnut_bounce", 0.94, 1.06)
		_spawn_popup(player.global_position + Vector2(0.0, -36.0), "CHARGE!", Color(1.0, 0.90, 0.60), POPUP_FONT_SIZE)
		_add_shake(3.0)
		_trigger_hitstop(0.2, 0.04)
	elif squished_count > 0:
		if walnut_cracked:
			AudioManager.play_sfx_id(&"walnut_crack", 0.95, 1.05)
			_add_shake(4.5)
			_trigger_hitstop(0.1, 0.055)
		elif got_sauce_slow:
			AudioManager.play_sfx_id(&"sauce_slow", 0.95, 1.05)
			_add_shake(3.0)
		elif got_sauce_clean:
			AudioManager.play_sfx_id(&"sauce_clean", 0.95, 1.05)
			_add_shake(3.0)
		else:
			AudioManager.play_sfx_id(&"squish", 0.92, 1.08)
			_add_shake(3.5 if is_charged else 2.2)
			_trigger_hitstop(0.15, 0.035 if is_charged else 0.02)

		if squished_count >= 2:
			var combo_pitch := clampf(1.0 + (_combo - 1) * 0.06, 1.0, 1.6)
			AudioManager.play_sfx_id(&"combo_ping", combo_pitch, combo_pitch, -2.0)

	_update_hud()


func _apply_slow_multiplier(mult: float) -> void:
	spawner.set_slow_multiplier(mult)
	for child in ingredients_container.get_children():
		if child.has_method("set_slow_multiplier"):
			child.set_slow_multiplier(mult)
	if bg_fallback != null:
		if mult < 0.99:
			bg_fallback.modulate = _bg_base_modulate * Color(0.84, 0.94, 1.08)
		else:
			bg_fallback.modulate = _bg_base_modulate


func _update_bgm_pitch() -> void:
	if _slow_timer > 0.0:
		AudioManager.set_bgm_pitch(0.78, 0.15)
	elif _time_left <= 10.0:
		AudioManager.set_bgm_pitch(1.12, 0.35)
	else:
		AudioManager.set_bgm_pitch(1.0, 0.25)


func _spawn_popup(pos: Vector2, text: String, color: Color = Color.WHITE, font_size: int = POPUP_FONT_SIZE) -> void:
	if score_popup_scene == null or effects_container == null:
		return
	var popup := score_popup_scene.instantiate() as Node2D
	effects_container.add_child(popup)
	popup.global_position = Vector2(clampf(pos.x, 42.0, 438.0), clampf(pos.y, 24.0, 250.0))
	popup.setup(text, color, font_size)


func _spawn_particles(pos: Vector2, burst_color: Color, burst_amount: int = 10) -> void:
	if squish_particles_scene == null or effects_container == null:
		return
	var particles := squish_particles_scene.instantiate() as CPUParticles2D
	effects_container.add_child(particles)
	particles.global_position = pos
	particles.setup(burst_color, burst_amount)


func _add_shake(strength: float) -> void:
	_shake_strength = maxf(_shake_strength, strength)


func _update_camera_shake(delta: float) -> void:
	if camera == null:
		return
	if _shake_strength > 0.05:
		camera.offset = Vector2(
			randf_range(-_shake_strength, _shake_strength),
			randf_range(-_shake_strength, _shake_strength)
		)
		_shake_strength = maxf(_shake_strength - _shake_decay * delta, 0.0)
	else:
		_shake_strength = 0.0
		camera.offset = Vector2.ZERO


func _trigger_hitstop(time_scale: float, duration: float) -> void:
	_hitstop_token += 1
	var token := _hitstop_token
	Engine.time_scale = time_scale
	await get_tree().create_timer(duration, true, false, true).timeout
	if token == _hitstop_token and is_inside_tree():
		Engine.time_scale = 1.0


func _get_multiplier() -> int:
	return 1 + mini(floori(_combo / 3.0), 3)


func _update_hud() -> void:
	hud.update_hud(_score, _combo, _get_multiplier(), _time_left, _trash, max_trash, _slow_timer)


func _finish_game(is_win: bool) -> void:
	if _is_game_over:
		return
	_is_game_over = true
	_hitstop_token += 1
	Engine.time_scale = 1.0
	spawner.stop()
	player.set_active(false)
	hud.set_ready_text("")
	AudioManager.set_bgm_duck(-6.0)
	AudioManager.set_bgm_pitch(1.0, 0.2)
	AudioManager.play_sfx_id(&"win" if is_win else &"lose", 1.0, 1.0)
	for child in ingredients_container.get_children():
		child.queue_free()
	end_game_panel.show_result(is_win, _score)
