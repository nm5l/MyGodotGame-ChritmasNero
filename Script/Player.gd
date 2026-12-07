extends Node2D

@export_group("Movement")
@export var speed := 560.0
@export var acceleration := 3400.0
@export var friction := 3000.0
@export var min_x := 84.0
@export var max_x := 564.0

@export_group("Ultimate")
@export var ultimate_duration := 6.0
@export var protect_duration := 0.5
@export var hit_invincible := 1.2

@export_group("Catch")
@export var catch_normal_size := Vector2(120, 70)
@export var catch_ultimate_size := Vector2(260, 100)
@export var catch_normal_offset := Vector2(0, -78)
@export var catch_ultimate_offset := Vector2(0, -92)

@export_group("Visual")
@export var bob_amplitude := 2.0
@export var bob_speed := 3.0
@export var tilt_angle := 0.087
@export var tilt_speed := 12.0
@export var ultimate_tint := Color(1.18, 1.12, 0.84)
@export var blink_interval := 0.16
@export var blink_alpha := 0.35
@export var aura_pulse_speed := 7.0
@export var aura_pulse_amount := 0.07

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var catch_area: Area2D = $CatchArea
@onready var catch_shape: CollisionShape2D = $CatchArea/CatchShape
@onready var aura: Sprite2D = $Aura

var velocity_x := 0.0
var ultimate_time := 0.0
var protect_time := 0.0
var invincible_time := 0.0
var touch_left := false
var touch_right := false

var _face := 0
var _last_dir := 0
var _bob_time := 0.0
var _sprite_base_y := -85.0
var _aura_base_scale := Vector2.ONE
var _catch_shape_ult := true

func _ready() -> void:
	_sprite_base_y = sprite.position.y
	_aura_base_scale = aura.scale
	_update_catch_shape()
	reset()

func _physics_process(delta: float) -> void:
	_tick_timers(delta)
	_move(delta)
	_update_visuals(delta)

func _tick_timers(delta: float) -> void:
	if ultimate_time > 0.0:
		ultimate_time = maxf(0.0, ultimate_time - delta)
		if ultimate_time <= 0.0:
			protect_time = protect_duration
			if aura != null:
				aura.visible = false
	if protect_time > 0.0:
		protect_time = maxf(0.0, protect_time - delta)
	if invincible_time > 0.0:
		invincible_time = maxf(0.0, invincible_time - delta)

func _move(delta: float) -> void:
	var dir := _read_direction()
	if dir != 0:
		velocity_x = move_toward(velocity_x, float(dir) * speed, acceleration * delta)
	else:
		velocity_x = move_toward(velocity_x, 0.0, friction * delta)
	position.x = clampf(position.x + velocity_x * delta, min_x, max_x)
	if (position.x <= min_x and velocity_x < 0.0) or (position.x >= max_x and velocity_x > 0.0):
		velocity_x = 0.0

func _read_direction() -> int:
	var left := Input.is_action_pressed("move_left") or touch_left
	var right := Input.is_action_pressed("move_right") or touch_right
	if Input.is_action_just_pressed("move_left"):
		_last_dir = -1
	if Input.is_action_just_pressed("move_right"):
		_last_dir = 1
	if left and right:
		return _last_dir
	if left:
		return -1
	if right:
		return 1
	return 0

func _update_visuals(delta: float) -> void:
	_bob_time += delta
	sprite.position.y = _sprite_base_y + sin(_bob_time * bob_speed) * bob_amplitude

	var target_face := 0
	var target_rotation := 0.0
	if velocity_x < -20.0:
		target_face = -1
		target_rotation = -tilt_angle
	elif velocity_x > 20.0:
		target_face = 1
		target_rotation = tilt_angle
	if target_face != _face:
		_face = target_face
		match _face:
			-1:
				sprite.play(&"left")
			1:
				sprite.play(&"right")
			_:
				sprite.play(&"forward")
	sprite.rotation = lerp_angle(sprite.rotation, target_rotation, clampf(delta * tilt_speed, 0.0, 1.0))

	var tint := Color(1, 1, 1)
	if ultimate_time > 0.0:
		tint = ultimate_tint
	if invincible_time > 0.0 and fmod(invincible_time, blink_interval * 2.0) < blink_interval:
		tint.a = blink_alpha
	sprite.modulate = tint

	_update_catch_shape()
	if aura != null:
		aura.visible = ultimate_time > 0.0
		if aura.visible:
			var pulse := 1.0 + sin(_bob_time * aura_pulse_speed) * aura_pulse_amount
			aura.scale = _aura_base_scale * pulse

func _update_catch_shape() -> void:
	var ult := ultimate_time > 0.0
	if ult == _catch_shape_ult:
		return
	var shape := catch_shape.shape as RectangleShape2D
	if shape == null:
		return
	_catch_shape_ult = ult
	shape.size = catch_ultimate_size if ult else catch_normal_size
	catch_shape.position = catch_ultimate_offset if ult else catch_normal_offset

func set_touch_input(direction: int, pressed: bool) -> void:
	if direction < 0:
		touch_left = pressed
	elif direction > 0:
		touch_right = pressed
	if pressed:
		_last_dir = direction

func reset() -> void:
	velocity_x = 0.0
	ultimate_time = 0.0
	protect_time = 0.0
	invincible_time = 0.0
	touch_left = false
	touch_right = false
	_face = 0
	_bob_time = 0.0
	sprite.play(&"forward")
	sprite.rotation = 0.0
	sprite.modulate = Color.WHITE
	if aura != null:
		aura.visible = false
	_update_catch_shape()

func start_ultimate() -> bool:
	if ultimate_time > 0.0:
		return false
	ultimate_time = ultimate_duration
	if aura != null:
		aura.visible = true
	return true

func take_hit() -> void:
	invincible_time = hit_invincible

func is_immune() -> bool:
	return ultimate_time > 0.0 or protect_time > 0.0 or invincible_time > 0.0

func get_catch_center() -> Vector2:
	return catch_shape.global_position
