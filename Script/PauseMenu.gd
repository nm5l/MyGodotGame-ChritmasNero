extends CanvasLayer

const Sfx = preload("res://Script/Sfx.gd")

signal continue_pressed
signal restart_pressed
signal menu_pressed

@onready var continue_button: Button = $Root/Panel/ContinueButton
@onready var restart_button: Button = $Root/Panel/RestartButton
@onready var settings_panel: CanvasLayer = $SettingsPanel

var _restart_armed := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	continue_button.pressed.connect(_on_continue)
	restart_button.pressed.connect(_on_restart)
	$Root/Panel/MenuButton.pressed.connect(_on_menu)
	$Root/Panel/SettingsButton.pressed.connect(_on_settings)

func open() -> void:
	visible = true
	_restart_armed = false
	restart_button.text = "重新开始"
	settings_panel.close(false)
	continue_button.grab_focus()

func close() -> void:
	visible = false
	_restart_armed = false
	settings_panel.close(false)
	if restart_button != null:
		restart_button.text = "重新开始"

func _on_continue() -> void:
	Sfx.play("ui")
	continue_pressed.emit()

func _on_restart() -> void:
	Sfx.play("ui")
	if not _restart_armed:
		_restart_armed = true
		restart_button.text = "再点一次确认"
		return
	_restart_armed = false
	restart_pressed.emit()

func _on_menu() -> void:
	Sfx.play("ui")
	menu_pressed.emit()

func _on_settings() -> void:
	Sfx.play("ui")
	settings_panel.open()

func _unhandled_input(event: InputEvent) -> void:
	if not visible or settings_panel.visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		Sfx.play("ui")
		continue_pressed.emit()
		get_viewport().set_input_as_handled()
