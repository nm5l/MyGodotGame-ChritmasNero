extends Node2D

const SaveManager = preload("res://Script/SaveManager.gd")
const Sfx = preload("res://Script/Sfx.gd")

@export var game_scene: PackedScene
@export var sfx_library: SfxLibrary
@export var nero_bob_height := 6.0
@export var nero_bob_half_time := 1.7

@onready var menu_background: Node2D = $MenuBackground
@onready var game_root: Node2D = $GameRoot
@onready var menu_layer: CanvasLayer = $MenuLayer
@onready var menu_root: Control = $MenuLayer/MenuRoot
@onready var menu_buttons: VBoxContainer = $MenuLayer/MenuRoot/Buttons
@onready var high_score_label: Label = $MenuLayer/MenuRoot/HighScore
@onready var help_overlay: CanvasLayer = $HelpOverlay
@onready var tutorial_overlay: CanvasLayer = $TutorialOverlay
@onready var nero: AnimatedSprite2D = $Nero
@onready var nero_button: Button = $MenuLayer/MenuRoot/NeroButton
@onready var settings_panel: CanvasLayer = $SettingsPanel

var _game: Node
var _nero_base_y := 0.0

func _ready() -> void:
	_setup_input()
	Sfx.library = sfx_library
	Sfx.enabled = SaveManager.is_sfx_enabled()
	Sfx.volume_scale = SaveManager.get_sfx_volume()
	menu_buttons.get_child(0).pressed.connect(_on_start_pressed)
	menu_buttons.get_child(1).pressed.connect(_on_help_pressed)
	menu_buttons.get_child(2).pressed.connect(_on_settings_pressed)
	menu_buttons.get_child(3).pressed.connect(_on_quit_pressed)
	nero_button.pressed.connect(_on_nero_pressed)
	$HelpOverlay/Root/Panel/BackButton.pressed.connect(_close_help)
	_nero_base_y = nero.position.y
	var bob := create_tween().set_loops()
	bob.tween_property(nero, "position:y", _nero_base_y - nero_bob_height, nero_bob_half_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob.tween_property(nero, "position:y", _nero_base_y, nero_bob_half_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_show_menu()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _setup_input() -> void:
	_ensure_action("move_left", [KEY_LEFT, KEY_A])
	_ensure_action("move_right", [KEY_RIGHT, KEY_D])
	_ensure_action("ultimate", [KEY_SPACE])
	_ensure_action("pause", [KEY_ESCAPE, KEY_P])

func _ensure_action(action: StringName, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for key in keys:
		var found := false
		for event in InputMap.action_get_events(action):
			if event is InputEventKey and (event.physical_keycode == key or event.keycode == key):
				found = true
				break
		if not found:
			var input_event := InputEventKey.new()
			input_event.physical_keycode = key
			InputMap.action_add_event(action, input_event)

func _show_menu() -> void:
	Sfx.stop_all()
	settings_panel.close(false)
	_close_game()
	get_tree().paused = false
	Engine.time_scale = 1.0
	menu_layer.visible = true
	nero.visible = true
	menu_background.visible = true
	help_overlay.visible = false
	tutorial_overlay.visible = false
	_update_high_score()
	menu_buttons.get_child(0).grab_focus()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	menu_root.modulate = Color(1, 1, 1, 0)
	var tween := create_tween()
	tween.tween_property(menu_root, "modulate:a", 1.0, 0.5)

func _update_high_score() -> void:
	high_score_label.text = "最高分  %d" % SaveManager.get_high_score()

func _on_nero_pressed() -> void:
	Sfx.play("mumu")

func _on_start_pressed() -> void:
	Sfx.play("ui")
	if not SaveManager.has_seen_tutorial():
		tutorial_overlay.visible = true
		return
	_start_game()

func _close_tutorial() -> void:
	tutorial_overlay.visible = false
	SaveManager.mark_tutorial_seen()
	_start_game()

func _on_help_pressed() -> void:
	Sfx.play("ui")
	help_overlay.visible = true

func _on_settings_pressed() -> void:
	Sfx.play("ui")
	settings_panel.open()

func _close_help() -> void:
	Sfx.play("ui")
	help_overlay.visible = false
	menu_buttons.get_child(0).grab_focus()

func _on_quit_pressed() -> void:
	Sfx.play("ui")
	SaveManager.save()
	get_tree().quit()

func _start_game() -> void:
	tutorial_overlay.visible = false
	help_overlay.visible = false
	settings_panel.close(false)
	get_tree().paused = false
	Engine.time_scale = 1.0
	_close_game()
	menu_layer.visible = false
	nero.visible = false
	menu_background.visible = false
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)

	if game_scene == null:
		push_error("未配置游戏场景 game_scene")
		return
	_game = game_scene.instantiate()
	game_root.add_child(_game)
	_game.restart_requested.connect(_start_game)
	_game.exit_to_menu.connect(_show_menu)

func _close_game() -> void:
	if is_instance_valid(_game):
		# 立即移出场景树，避免旧局在释放前继续更新一帧，也避免新旧节点重名。
		game_root.remove_child(_game)
		_game.queue_free()
	_game = null

func _input(event: InputEvent) -> void:
	if tutorial_overlay != null and tutorial_overlay.visible:
		if (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed):
			_close_tutorial()
			get_viewport().set_input_as_handled()
		return
	if help_overlay != null and help_overlay.visible:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
			_close_help()
			get_viewport().set_input_as_handled()
