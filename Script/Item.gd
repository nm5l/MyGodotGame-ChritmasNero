extends Area2D

signal missed(item)

@export_group("Bounds")
@export var min_x := 80.0
@export var max_x := 568.0
@export var miss_y := 1200.0

@export_group("Bomb Visual")
@export var bomb_pulse_speed := 8.0
@export var bomb_pulse_amount := 0.06

var data: ItemData
var score := 0
var is_bomb := false
var rarity := "common"
var fall_speed := 170.0
var drift_x := 0.0
var spin_speed := 0.0
var resolved := false
var display_size := Vector2(48, 48)

var _base_scale := Vector2.ONE
var _time := 0.0
var _missed_sent := false

@onready var sprite: Sprite2D = $Sprite
@onready var shape_node: CollisionShape2D = $Shape

func setup(item_data: ItemData, speed: float, drift: float, spin: float = 0.0) -> void:
	data = item_data
	if data == null:
		return
	score = data.score
	is_bomb = data.is_bomb
	rarity = data.rarity
	fall_speed = speed
	drift_x = drift
	spin_speed = spin

	var texture := data.texture
	if texture != null:
		var tex_size := texture.get_size()
		if tex_size.x > 0.0 and tex_size.y > 0.0:
			var fit := minf(data.target_size.x / tex_size.x, data.target_size.y / tex_size.y)
			_base_scale = Vector2(fit, fit)
			display_size = tex_size * fit
		sprite.texture = texture
	sprite.scale = _base_scale
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var shape := shape_node.shape as RectangleShape2D
	if shape != null:
		shape.size = display_size * 0.85

	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true

func _physics_process(delta: float) -> void:
	if resolved:
		return
	_time += delta
	position.y += fall_speed * delta
	position.x = clampf(position.x + drift_x * delta, min_x, max_x)
	# 仅旋转视觉节点，Area2D 与碰撞形状保持轴对齐，接取判定不受影响。
	sprite.rotation += spin_speed * delta
	if position.y > miss_y:
		if not _missed_sent:
			_missed_sent = true
			missed.emit(self)
		vanish(false)
		return
	if is_bomb:
		var pulse := 1.0 + sin(_time * bomb_pulse_speed) * bomb_pulse_amount
		sprite.scale = _base_scale * pulse

func resolve() -> void:
	if resolved:
		return
	resolved = true
	set_deferred("monitorable", false)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "scale", _base_scale * 1.35, 0.12)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.18)
	tween.chain().tween_callback(queue_free)

func vanish(with_puff: bool = true) -> void:
	if resolved:
		return
	resolved = true
	set_deferred("monitorable", false)
	if with_puff:
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(sprite, "scale", _base_scale * 0.6, 0.18)
		tween.tween_property(sprite, "modulate:a", 0.0, 0.2)
		tween.chain().tween_callback(queue_free)
	else:
		queue_free()
