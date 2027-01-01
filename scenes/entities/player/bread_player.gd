extends Node2D

signal slam_impacted(areas: Array[Area2D], is_charged: bool)

enum State {IDLE, CHARGING, SLAMMING, RECOVERING, STUNNED}

@export var bread_texture: Texture2D
@export var move_speed: float = 210.0
@export var charge_speed_factor: float = 0.55
@export var open_half_gap: float = 24.0
@export var charge_pullback: float = 6.0
@export var charge_threshold: float = 0.25
@export var slam_duration: float = 0.055
@export var recover_duration: float = 0.10
@export var clamp_min: Vector2 = Vector2(52.0, 48.0)
@export var clamp_max: Vector2 = Vector2(428.0, 236.0)

@onready var left_slice: Sprite2D = %LeftSlice
@onready var right_slice: Sprite2D = %RightSlice
@onready var left_fallback: ColorRect = %LeftFallback
@onready var right_fallback: ColorRect = %RightFallback
@onready var squish_zone: Area2D = %SquishZone

var state: State = State.IDLE
var is_active: bool = true

var _charge_time: float = 0.0
var _is_charge_ready: bool = false
var _stun_timer: float = 0.0
var _tween: Tween


func _ready() -> void:
	_apply_bread_visual()
	left_slice.position = Vector2(-open_half_gap, 0.0)
	right_slice.position = Vector2(open_half_gap, 0.0)


func set_active(enabled: bool) -> void:
	is_active = enabled
	if not enabled:
		_kill_tween()
		state = State.IDLE
		_charge_time = 0.0
		_is_charge_ready = false
		modulate = Color.WHITE
		left_slice.position = Vector2(-open_half_gap, 0.0)
		right_slice.position = Vector2(open_half_gap, 0.0)
		left_slice.scale = Vector2.ONE
		right_slice.scale = Vector2.ONE
		left_slice.rotation = 0.0
		right_slice.rotation = 0.0


func trigger_stun(duration: float, flash_color: Color = Color(1.0, 0.45, 0.45)) -> void:
	_kill_tween()
	state = State.STUNNED
	_stun_timer = duration
	modulate = flash_color

	_tween = create_tween().set_parallel(true)
	_tween.tween_property(left_slice, "position", Vector2(-open_half_gap - 6.0, 0.0), 0.08)
	_tween.tween_property(right_slice, "position", Vector2(open_half_gap + 6.0, 0.0), 0.08)
	_tween.tween_property(left_slice, "scale", Vector2.ONE, 0.10)
	_tween.tween_property(right_slice, "scale", Vector2.ONE, 0.10)
	_tween.tween_property(left_slice, "rotation", 0.0, 0.08)
	_tween.tween_property(right_slice, "rotation", 0.0, 0.08)


func _unhandled_input(event: InputEvent) -> void:
	if not is_active:
		return

	if event is InputEventKey and not event.echo and event.physical_keycode == KEY_SPACE:
		if event.pressed and state == State.IDLE:
			_begin_charge()
		elif not event.pressed and state == State.CHARGING:
			_release_slam()


func _process(delta: float) -> void:
	if not is_active:
		return

	if state == State.STUNNED:
		_stun_timer -= delta
		if _stun_timer <= 0.0:
			_recover()
		return

	var dir := _get_move_input()
	var speed := move_speed * (charge_speed_factor if state == State.CHARGING else 1.0)
	position += dir * speed * delta
	position.x = clampf(position.x, clamp_min.x, clamp_max.x)
	position.y = clampf(position.y, clamp_min.y, clamp_max.y)
	var target_tilt := dir.x * deg_to_rad(5.0)
	left_slice.rotation = lerpf(left_slice.rotation, target_tilt, minf(delta * 14.0, 1.0))
	right_slice.rotation = lerpf(right_slice.rotation, target_tilt, minf(delta * 14.0, 1.0))

	if state == State.CHARGING:
		if not _is_action_held():
			_release_slam()
			return

		_charge_time += delta
		var ratio := clampf(_charge_time / maxf(charge_threshold, 0.01), 0.0, 1.0)
		var gap := open_half_gap + ratio * charge_pullback
		var shake_y := 0.0

		if _charge_time >= charge_threshold:
			if not _is_charge_ready:
				_is_charge_ready = true
				AudioManager.play_sfx_id(&"charge_ready", 1.0, 1.0)
			modulate = Color(1.2, 1.15, 0.85)
			shake_y = randf_range(-1.0, 1.0)
		else:
			modulate = Color.WHITE.lerp(Color(1.12, 1.08, 0.92), ratio)

		left_slice.position = Vector2(-gap, shake_y)
		right_slice.position = Vector2(gap, -shake_y)


func _begin_charge() -> void:
	_kill_tween()
	state = State.CHARGING
	_charge_time = 0.0
	_is_charge_ready = false


func _release_slam() -> void:
	_kill_tween()
	var charged := _is_charge_ready
	_charge_time = 0.0
	_is_charge_ready = false
	modulate = Color.WHITE
	state = State.SLAMMING

	_tween = create_tween().set_parallel(true)
	_tween.tween_property(left_slice, "position", Vector2.ZERO, slam_duration)
	_tween.tween_property(right_slice, "position", Vector2.ZERO, slam_duration)
	_tween.chain().tween_callback(func() -> void:
		AudioManager.play_sfx_id(&"slam_charge" if charged else &"slam_normal")
		left_slice.scale = Vector2(0.85, 1.15)
		right_slice.scale = Vector2(0.85, 1.15)
		slam_impacted.emit(squish_zone.get_overlapping_areas(), charged)
		# Nếu game.gd không chuyển sang STUNNED (hoặc khi test riêng scene này), tự mở bánh ra lại
		if state == State.SLAMMING:
			_recover()
	)


func _recover() -> void:
	_kill_tween()
	state = State.RECOVERING
	modulate = Color.WHITE

	_tween = create_tween().set_parallel(true)
	_tween.tween_property(left_slice, "position", Vector2(-open_half_gap, 0.0), recover_duration)
	_tween.tween_property(right_slice, "position", Vector2(open_half_gap, 0.0), recover_duration)
	_tween.tween_property(left_slice, "scale", Vector2.ONE, recover_duration)
	_tween.tween_property(right_slice, "scale", Vector2.ONE, recover_duration)
	_tween.chain().tween_callback(func() -> void:
		state = State.IDLE
	)


func _get_move_input() -> Vector2:
	var dir := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		dir.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		dir.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		dir.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		dir.y += 1.0
	return dir.normalized()


func _is_action_held() -> bool:
	return Input.is_physical_key_pressed(KEY_SPACE)


func _apply_bread_visual() -> void:
	if bread_texture != null:
		left_slice.texture = bread_texture
		right_slice.texture = bread_texture
		left_fallback.hide()
		right_fallback.hide()
	else:
		left_fallback.show()
		right_fallback.show()


func _kill_tween() -> void:
	if _tween != null and _tween.is_running():
		_tween.kill()
