extends CanvasLayer

signal pause_pressed
signal touch_move(direction: int, pressed: bool)
signal ultimate_pressed

@export_group("Preview")
@export var initial_hp := 3
@export var initial_energy := 1
@export var initial_stage_target := 200

@export_group("Icons")
@export var heart_full: Texture2D
@export var heart_empty: Texture2D
@export var energy_full: Texture2D
@export var energy_empty: Texture2D

@export_group("Feedback")
@export var float_text_scene: PackedScene
@export var float_text_offset := Vector2(110, 30)
@export var energy_ready_color := Color(0.6, 0.92, 1.0)
@export var energy_empty_color := Color(0.8, 0.82, 0.88)

@export_group("Stage Hint")
@export var stage_hint_text := "难度升级"
@export var hint_fade_in := 0.15
@export var hint_hold := 0.9
@export var hint_fade_out := 0.4

@export_group("Countdown")
@export var countdown_start_scale := 0.7
@export var countdown_fade_time := 0.12
@export var countdown_pop_time := 0.18

@onready var hp_bar: HBoxContainer = $Root/HPBar
@onready var hp_value: Label = $Root/HPValue
@onready var score_label: Label = $Root/ScoreLabel
@onready var aps_label: Label = $Root/APSLabel
@onready var progress_bar: ProgressBar = $Root/ProgressBar
@onready var pause_button: TextureButton = $Root/PauseButton
@onready var energy_bar: HBoxContainer = $Root/EnergyBar
@onready var energy_value: Label = $Root/EnergyValue
@onready var touch_left: Button = $Root/TouchLeft
@onready var touch_right: Button = $Root/TouchRight
@onready var touch_ultimate: Button = $Root/TouchUltimate
@onready var stage_hint_label: Label = $Root/StageHint
@onready var countdown_label: Label = $Root/CountdownLabel
@onready var float_layer: Control = $Root/FloatLayer
@onready var vignette_rect: TextureRect = $Root/Vignette
@onready var flash_rect: ColorRect = $Root/Flash

var _hp_icons: Array[TextureRect] = []
var _energy_icons: Array[TextureRect] = []
var _score_display := 0.0
var _score_target := 0
var _stage_target := 200
var _progress_ratio := 0.0
var _pulse_time := 0.0
var _hint_tween: Tween

func _ready() -> void:
	_hp_icons.assign(hp_bar.get_children())
	_energy_icons.assign(energy_bar.get_children())
	pause_button.pressed.connect(func(): pause_pressed.emit())
	touch_left.button_down.connect(func(): touch_move.emit(-1, true))
	touch_left.button_up.connect(func(): touch_move.emit(-1, false))
	touch_right.button_down.connect(func(): touch_move.emit(1, true))
	touch_right.button_up.connect(func(): touch_move.emit(1, false))
	touch_ultimate.pressed.connect(func(): ultimate_pressed.emit())
	stage_hint_label.visible = false
	set_hp(initial_hp)
	set_energy(initial_energy)
	set_score(0)
	set_stage(initial_stage_target)

func _process(delta: float) -> void:
	_pulse_time += delta
	if absf(_score_display - float(_score_target)) > 0.5:
		_score_display = lerpf(_score_display, float(_score_target), clampf(delta * 12.0, 0.0, 1.0))
		_update_score_text()
	elif _score_display != float(_score_target):
		_score_display = float(_score_target)
		_update_score_text()
	if _progress_ratio >= 0.8:
		var pulse := 0.72 + 0.28 * sin(_pulse_time * 7.0)
		progress_bar.modulate = Color(1.0, 0.9, 0.5, pulse)
	elif progress_bar.modulate != Color.WHITE:
		progress_bar.modulate = Color.WHITE

func set_hp(current: int) -> void:
	for i in range(_hp_icons.size()):
		_hp_icons[i].texture = heart_full if i < current else heart_empty
	hp_value.text = "%d/%d" % [current, _hp_icons.size()]

func set_energy(current: int) -> void:
	for i in range(_energy_icons.size()):
		var filled := i < current
		_energy_icons[i].texture = energy_full if filled else energy_empty
		_energy_icons[i].modulate = energy_ready_color if filled else energy_empty_color
	energy_value.text = "%d/%d" % [current, _energy_icons.size()]

func set_score(value: int) -> void:
	_score_target = value
	set_progress(value, _stage_target)

func _update_score_text() -> void:
	score_label.text = "%06d" % int(round(_score_display))

func set_aps(value: float) -> void:
	aps_label.text = "平均 %.1f/秒" % value

func set_stage(target: int) -> void:
	_stage_target = maxi(target, 1)
	set_progress(_score_target, _stage_target)

func set_progress(score: int, target: int) -> void:
	_stage_target = maxi(target, 1)
	_progress_ratio = clampf(float(score) / float(_stage_target), 0.0, 1.0)
	progress_bar.value = _progress_ratio

func show_stage_hint(text: String = "") -> void:
	stage_hint_label.text = stage_hint_text if text.is_empty() else text
	stage_hint_label.visible = true
	stage_hint_label.modulate.a = 0.0
	if _hint_tween != null and _hint_tween.is_valid():
		_hint_tween.kill()
	_hint_tween = create_tween()
	_hint_tween.tween_property(stage_hint_label, "modulate:a", 1.0, hint_fade_in)
	_hint_tween.tween_interval(hint_hold)
	_hint_tween.tween_property(stage_hint_label, "modulate:a", 0.0, hint_fade_out)
	_hint_tween.tween_callback(func(): stage_hint_label.visible = false)

func show_countdown(text: String) -> void:
	countdown_label.text = text
	countdown_label.visible = true
	countdown_label.modulate = Color(1, 1, 1, 0)
	var tween := create_tween()
	tween.tween_property(countdown_label, "modulate:a", 1.0, countdown_fade_time)
	tween.parallel().tween_property(countdown_label, "scale", Vector2.ONE, countdown_pop_time).from(Vector2.ONE * countdown_start_scale)

func hide_countdown() -> void:
	countdown_label.visible = false

func show_float(text: String, position: Vector2, color: Color) -> void:
	if float_text_scene == null:
		return
	var label := float_text_scene.instantiate()
	float_layer.add_child(label)
	label.setup_float(text, color, position - float_text_offset)
	label.play()

func flash(color: Color = Color.WHITE, strength: float = 0.55) -> void:
	flash_rect.color = Color(color.r, color.g, color.b, strength)
	var tween := create_tween()
	tween.tween_property(flash_rect, "color:a", 0.0, 0.35)

func vignette() -> void:
	vignette_rect.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(vignette_rect, "modulate:a", 0.9, 0.08)
	tween.tween_property(vignette_rect, "modulate:a", 0.0, 0.4)
