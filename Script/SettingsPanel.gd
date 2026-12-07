extends CanvasLayer

const Sfx = preload("res://Script/Sfx.gd")
const SaveManager = preload("res://Script/SaveManager.gd")

@onready var music_slider: HSlider = $Root/Panel/MusicSlider
@onready var music_value: Label = $Root/Panel/MusicValue
@onready var sfx_slider: HSlider = $Root/Panel/SfxSlider
@onready var sfx_value: Label = $Root/Panel/SfxValue
@onready var back_button: Button = $Root/Panel/BackButton

var _syncing := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	music_slider.min_value = 0.0
	music_slider.max_value = 1.0
	music_slider.step = 0.01
	sfx_slider.min_value = 0.0
	sfx_slider.max_value = 1.0
	sfx_slider.step = 0.01
	music_slider.value_changed.connect(_on_music_changed)
	sfx_slider.value_changed.connect(_on_sfx_changed)
	sfx_slider.drag_ended.connect(_on_sfx_drag_ended)
	back_button.pressed.connect(_on_back_pressed)

func open() -> void:
	_syncing = true
	music_slider.value = SaveManager.get_music_volume()
	sfx_slider.value = SaveManager.get_sfx_volume()
	_syncing = false
	_update_values()
	visible = true
	back_button.grab_focus()

func close(play_sound := true) -> void:
	visible = false
	if play_sound:
		Sfx.play("ui")

func _on_music_changed(value: float) -> void:
	_update_values()
	if _syncing:
		return
	SaveManager.set_music_volume(value)

func _on_sfx_changed(value: float) -> void:
	_update_values()
	if _syncing:
		return
	SaveManager.set_sfx_volume(value)
	Sfx.set_volume_scale(value)

func _on_sfx_drag_ended(_value_changed: bool) -> void:
	Sfx.play("ui")

func _on_back_pressed() -> void:
	close()

func _update_values() -> void:
	music_value.text = "%d%%" % roundi(music_slider.value * 100.0)
	sfx_value.text = "%d%%" % roundi(sfx_slider.value * 100.0)

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
