extends CanvasLayer

const UITheme = preload("res://Script/UITheme.gd")
const Sfx = preload("res://Script/Sfx.gd")

signal restart_pressed
signal menu_pressed

@export var star_texture: Texture2D
@export var empty_star_texture: Texture2D

@onready var score_value: Label = $Root/Panel/ScoreValue
@onready var time_value: Label = $Root/Panel/TimeValue
@onready var aps_value: Label = $Root/Panel/ApsValue
@onready var high_value: Label = $Root/Panel/HighValue
@onready var rating_label: Label = $Root/Panel/Rating
@onready var new_record: Label = $Root/Panel/NewRecord
@onready var slot1: TextureRect = $Root/Panel/StarSlot1
@onready var slot2: TextureRect = $Root/Panel/StarSlot2
@onready var slot3: TextureRect = $Root/Panel/StarSlot3
@onready var restart_button: Button = $Root/Panel/RestartButton
@onready var nero: AnimatedSprite2D = $Root/Panel/Nero

var _slots: Array[TextureRect] = []
var _reveal_serial := 0
var _score_tween: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_slots = [slot1, slot2, slot3]
	restart_button.pressed.connect(_on_restart)
	$Root/Panel/MenuButton.pressed.connect(_on_menu)
	$Root/Panel/NeroButton.pressed.connect(_on_nero_pressed)

func show_result(score: int, time_seconds: float, aps: float, stars: int, high_score: int, is_new_record: bool) -> void:
	_reveal_serial += 1
	var serial := _reveal_serial
	visible = true
	nero.play(&"turn")
	Sfx.play_random("result")
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	new_record.visible = is_new_record
	rating_label.text = ""
	for i in range(_slots.size()):
		_set_slot_lit(i, false)

	if _score_tween != null and _score_tween.is_valid():
		_score_tween.kill()
	score_value.text = "0"
	_score_tween = create_tween()
	_score_tween.tween_method(func(value: float): score_value.text = "%d" % int(value), 0.0, float(score), 0.7)
	time_value.text = _format_time(time_seconds)
	aps_value.text = "%.1f / 秒" % aps
	high_value.text = "%d" % high_score
	restart_button.grab_focus()

	_reveal_stars(serial, stars)

func _reveal_stars(serial: int, stars: int) -> void:
	await get_tree().create_timer(0.5).timeout
	if serial != _reveal_serial or not is_inside_tree():
		return
	for i in range(_slots.size()):
		if i >= stars:
			break
		if serial != _reveal_serial or not is_inside_tree():
			return
		_set_slot_lit(i, true)
		_animate_slot(i)
		Sfx.play("star")
		await get_tree().create_timer(0.35).timeout
	if serial != _reveal_serial or not is_inside_tree():
		return
	rating_label.text = _rating_text(stars)
	rating_label.add_theme_color_override("font_color", UITheme.GOLD if stars >= 3 else UITheme.SNOW)

func _set_slot_lit(index: int, lit: bool) -> void:
	var slot := _slots[index]
	slot.texture = star_texture if lit else empty_star_texture
	slot.modulate = Color.WHITE
	slot.scale = Vector2.ONE

func _animate_slot(index: int) -> void:
	var slot := _slots[index]
	slot.scale = Vector2(0.2, 0.2)
	var tween := create_tween()
	tween.tween_property(slot, "scale", Vector2(1.25, 1.25), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(slot, "scale", Vector2.ONE, 0.14)

func _rating_text(stars: int) -> String:
	match stars:
		1:
			return "典位圣诞老人！"
		2:
			return "色位圣诞老人！"
		3:
			return "冠位圣诞老人！"
	return "祭位圣诞老人！"

func _format_time(seconds: float) -> String:
	var total := int(seconds)
	return "%02d:%02d" % [int(total / 60.0), total % 60]

func close() -> void:
	_reveal_serial += 1
	visible = false
	Sfx.stop_all()
	nero.stop()
	nero.frame = 0
	if _score_tween != null and _score_tween.is_valid():
		_score_tween.kill()

func _on_nero_pressed() -> void:
	Sfx.play("mumu")

func _on_restart() -> void:
	Sfx.play("ui")
	restart_pressed.emit()

func _on_menu() -> void:
	Sfx.play("ui")
	menu_pressed.emit()
