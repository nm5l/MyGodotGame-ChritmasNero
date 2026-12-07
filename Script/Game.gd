extends Node2D

const ItemDataClass = preload("res://Script/Data/ItemData.gd")
const SaveManager = preload("res://Script/SaveManager.gd")
const Sfx = preload("res://Script/Sfx.gd")
const ITEM_SCENE := preload("res://Scene/Item.tscn")
const BURST_SCENE := preload("res://Scene/Fx/Burst.tscn")
const EXPLOSION_SCENE := preload("res://Scene/Fx/Explosion.tscn")

signal restart_requested
signal exit_to_menu

enum State { COUNTDOWN, PLAYING, PAUSED, DYING, GAME_OVER, RESULT }

@export var config: GameplayConfig
@export var item_table: ItemTable
@export var stage_table: StageTable
@export var sfx_library: SfxLibrary

@onready var world: Node2D = $World
@onready var background: Node2D = $World/Background
@onready var item_layer: Node2D = $World/ItemLayer
@onready var vfx_layer: Node2D = $World/FxLayer
@onready var player: Node2D = $World/Player
@onready var hud: CanvasLayer = $HUD
@onready var pause_menu: CanvasLayer = $PauseMenu
@onready var result_panel: CanvasLayer = $ResultPanel
@onready var ultimate_music: AudioStreamPlayer = $UltimateMusic

var state: int = State.COUNTDOWN
var score := 0
var hp := 3
var energy := 1
var stage_index := 0
var elapsed := 0.0

var _spawn_timer := 0.0
var _special_timer := 0.0
var _consecutive_bombs := 0
var _last_spawn_x := -1000.0
var _aps_update := 0.0
var _shake_time := 0.0
var _shake_mag := 0.0
var _round_token := 0
var _rng := RandomNumberGenerator.new()
var _stage_cache: StageData
var _stage_cache_index := -1

func _ready() -> void:
	_rng.randomize()
	Sfx.library = sfx_library
	Sfx.enabled = SaveManager.is_sfx_enabled()
	Sfx.volume_scale = SaveManager.get_sfx_volume()
	hud.pause_pressed.connect(_open_pause)
	hud.touch_move.connect(player.set_touch_input)
	hud.ultimate_pressed.connect(_try_ultimate)
	pause_menu.continue_pressed.connect(_resume)
	pause_menu.restart_pressed.connect(_request_restart)
	pause_menu.menu_pressed.connect(_request_menu)
	result_panel.restart_pressed.connect(_request_restart)
	result_panel.menu_pressed.connect(_request_menu)
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	_start_round()

func _start_round() -> void:
	_release_ui_focus()
	state = State.COUNTDOWN
	_round_token += 1
	score = 0
	hp = config.start_hp
	energy = config.start_energy
	stage_index = 0
	elapsed = 0.0
	_spawn_timer = 0.4
	_special_timer = config.special_drop_first_delay
	_consecutive_bombs = 0
	_last_spawn_x = -1000.0
	_aps_update = 0.0
	_shake_time = 0.0
	_shake_mag = 0.0
	_stage_cache = null
	_stage_cache_index = -1
	world.position = Vector2.ZERO
	_stop_ultimate_music()

	player.reset()
	player.position = Vector2(config.spawn_center_x, config.player_y)
	player.set_physics_process(true)

	for child in item_layer.get_children():
		child.queue_free()

	background.set_stage(0)
	result_panel.close()
	pause_menu.close()
	hud.hide_countdown()
	hud.set_hp(hp)
	hud.set_energy(energy)
	hud.set_score(0)
	hud.set_aps(0.0)
	var stage := _current_stage()
	hud.set_stage(stage.target_score)
	_run_countdown(_round_token)

func _run_countdown(token: int) -> void:
	var count := mini(config.countdown_labels.size(), config.countdown_times.size())
	for i in range(count):
		if token != _round_token or not is_inside_tree():
			return
		hud.show_countdown(config.countdown_labels[i])
		Sfx.play("ui")
		await get_tree().create_timer(config.countdown_times[i]).timeout
	if token != _round_token or not is_inside_tree():
		return
	hud.hide_countdown()
	state = State.PLAYING
	elapsed = 0.0
	_spawn_timer = 0.4

func _process(delta: float) -> void:
	if state == State.PLAYING:
		elapsed += delta
		_update_spawn(delta)
		_update_aps(delta)
	_update_shake(delta)

func _physics_process(_delta: float) -> void:
	if state != State.PLAYING:
		return
	_resolve_catches()

func _update_aps(delta: float) -> void:
	_aps_update += delta
	if _aps_update >= 0.1:
		_aps_update = 0.0
		hud.set_aps(float(score) / maxf(elapsed, 0.1))

func _current_stage() -> StageData:
	# 无尽阶段会动态构造 StageData，缓存后避免每帧重复分配资源。
	if _stage_cache == null or _stage_cache_index != stage_index:
		_stage_cache = stage_table.get_stage(stage_index)
		_stage_cache_index = stage_index
	return _stage_cache

func _update_spawn(delta: float) -> void:
	var stage := _current_stage()
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = stage.spawn_interval * _rng.randf_range(0.9, 1.1)
		_spawn_item(stage)

	_special_timer -= delta
	if _special_timer <= 0.0:
		_special_timer = _rng.randf_range(config.special_drop_interval_min, config.special_drop_interval_max)
		_spawn_special(stage)

func _spawn_special(stage: StageData) -> void:
	if item_table.special_drops.is_empty():
		return
	var cfg: ItemData = item_table.special_drops[_rng.randi_range(0, item_table.special_drops.size() - 1)]
	if cfg == null:
		return
	var item := ITEM_SCENE.instantiate()
	item_layer.add_child(item)
	item.position = Vector2(_pick_spawn_x(), config.spawn_y)
	item.setup(cfg, stage.fall_speed * config.special_drop_speed_scale * _speed_jitter(), 0.0, _spin_speed())
	item.missed.connect(_on_item_missed)
	_last_spawn_x = item.position.x

func _spawn_item(stage: StageData) -> void:
	var force_gift := elapsed < config.force_gift_time or _consecutive_bombs >= config.max_consecutive_bombs
	var spawn_bomb := not force_gift and item_table.bomb != null and _rng.randf() < stage.bomb_chance
	var cfg: ItemData = item_table.bomb if spawn_bomb else item_table.roll_gift(_rng, stage.rare_multiplier)
	if cfg == null:
		return

	var speed := stage.fall_speed * _speed_jitter()
	if not spawn_bomb and cfg.rarity != ItemDataClass.RARITY_COMMON:
		speed *= 0.9

	var item := ITEM_SCENE.instantiate()
	item_layer.add_child(item)
	item.position = Vector2(_pick_spawn_x(), config.spawn_y)
	item.setup(cfg, speed, 0.0, _spin_speed())
	item.missed.connect(_on_item_missed)
	_last_spawn_x = item.position.x
	if spawn_bomb:
		_consecutive_bombs += 1
	else:
		_consecutive_bombs = 0

func _speed_jitter() -> float:
	return _rng.randf_range(config.fall_speed_jitter_min, config.fall_speed_jitter_max)

func _spin_speed() -> float:
	var speed := deg_to_rad(_rng.randf_range(config.spin_speed_min_deg, config.spin_speed_max_deg))
	if config.spin_random_direction and _rng.randf() < 0.5:
		speed = -speed
	return speed

func _pick_spawn_x() -> float:
	var x := _rng.randf_range(config.spawn_x_min, config.spawn_x_max)
	if absf(x - _last_spawn_x) < config.min_spawn_distance:
		x += config.min_spawn_distance if x < config.spawn_center_x else -config.min_spawn_distance
		x = clampf(x, config.spawn_x_min, config.spawn_x_max)
	return x

func _on_item_missed(item: Node) -> void:
	if state != State.PLAYING:
		return
	Sfx.play("miss")
	if not item.is_bomb:
		_spawn_burst(Vector2(item.position.x, config.miss_vfx_y), Color(1, 1, 1, 0.7), 6, 0.5, 0.6)

func _resolve_catches() -> void:
	if item_layer.get_child_count() == 0:
		return
	var areas: Array[Area2D] = player.catch_area.get_overlapping_areas()
	if areas.is_empty():
		return
	# 同帧内先结算炸弹，再结算礼物；分两轮遍历避免每帧创建排序用的闭包。
	for area in areas:
		if not is_instance_valid(area) or area.resolved:
			continue
		if area.is_bomb:
			_hit_bomb(area)
			if state != State.PLAYING:
				return
	for area in areas:
		if not is_instance_valid(area) or area.resolved:
			continue
		if not area.is_bomb:
			_catch_gift(area)

func _catch_gift(item: Node) -> void:
	if item.data.heal_hp > 0:
		_apply_item_heal(item)
		return
	if item.data.grant_energy > 0:
		_apply_item_energy(item)
		return
	score += item.score
	Sfx.play("add_score")
	var float_text := "+%d" % item.score
	if item.rarity != ItemDataClass.RARITY_COMMON:
		float_text = "%s  +%d" % [item.data.display_name, item.score]
	hud.show_float(float_text, _float_position(), item.data.color)
	hud.set_score(score)
	_spawn_catch_vfx(item.position, item.data.color, item.rarity)
	item.resolve()
	_check_stage()

func _apply_item_heal(item: Node) -> void:
	Sfx.play_random("item")
	if hp >= config.max_hp:
		hud.show_float("生命已满", _float_position(), item.data.color)
	else:
		hp = mini(hp + item.data.heal_hp, config.max_hp)
		hud.set_hp(hp)
		hud.show_float("生命 +%d" % item.data.heal_hp, _float_position(), item.data.color)
	_spawn_catch_vfx(item.position, item.data.color, item.rarity)
	item.resolve()

func _apply_item_energy(item: Node) -> void:
	Sfx.play_random("item")
	if energy >= config.max_energy:
		hud.show_float("能量已满", _float_position(), item.data.color)
	else:
		energy = mini(energy + item.data.grant_energy, config.max_energy)
		hud.set_energy(energy)
		hud.show_float("能量 +%d" % item.data.grant_energy, _float_position(), item.data.color)
	_spawn_catch_vfx(item.position, item.data.color, item.rarity)
	item.resolve()

func _hit_bomb(item: Node) -> void:
	if player.is_immune():
		Sfx.play("shield")
		hud.show_float("免疫", _float_position(), Color(0.31, 0.76, 0.97))
		_spawn_burst(item.position, Color(0.31, 0.76, 0.97), 12, 1.0, 0.8)
		item.resolve()
		return
	hp -= 1
	player.take_hit()
	hud.set_hp(hp)
	Sfx.play("bomb")
	Sfx.play_random("hit")
	_spawn_explosion(item.position)
	_shake(0.35, 8.0)
	hud.vignette()
	item.resolve()
	if hp <= 0:
		_game_over()

func _check_stage() -> void:
	if state != State.PLAYING:
		return
	while score >= _current_stage().target_score:
		_advance_stage()
		if stage_index > 500:
			break

func _advance_stage() -> void:
	stage_index += 1
	var stage := _current_stage()
	hud.set_stage(stage.target_score)
	hud.set_progress(score, stage.target_score)
	hud.show_stage_hint("难度升级")
	background.set_stage(stage_index)
	Sfx.play_random("stage_up")

func _unhandled_input(event: InputEvent) -> void:
	if state == State.PLAYING and event.is_action_pressed("pause"):
		_open_pause()
		get_viewport().set_input_as_handled()
	elif state == State.PLAYING and event.is_action_pressed("ultimate"):
		_try_ultimate()
		get_viewport().set_input_as_handled()

func _try_ultimate() -> void:
	if state != State.PLAYING:
		return
	if player.ultimate_time > 0.0:
		return
	if energy <= 0:
		Sfx.play("energy_empty")
		hud.show_float("能量不足", _float_position(), Color(0.898, 0.224, 0.208))
		return
	energy -= 1
	player.start_ultimate()
	hud.set_energy(energy)
	hud.flash(Color(1, 0.788, 0.235), 0.45)
	hud.show_float("无敌 6 秒", _float_position() + Vector2(0, 30), Color(1, 0.788, 0.235))
	Sfx.play("ultimate")
	_play_ultimate_music()

func _play_ultimate_music() -> void:
	if not Sfx.enabled:
		return
	ultimate_music.stop()
	ultimate_music.play()

func _stop_ultimate_music() -> void:
	ultimate_music.stop()

func _open_pause() -> void:
	if state != State.PLAYING:
		return
	_stop_ultimate_music()
	Sfx.stop_all()
	state = State.PAUSED
	get_tree().paused = true
	pause_menu.open()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _resume() -> void:
	_release_ui_focus()
	get_tree().paused = false
	pause_menu.close()
	state = State.PLAYING
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)

func _release_ui_focus() -> void:
	# 按钮保持焦点时会吞掉 SPACE（ui_accept），导致宝具快捷键失效；开局与继续时主动释放。
	var viewport := get_viewport()
	if viewport == null:
		return
	var focus_owner := viewport.gui_get_focus_owner()
	if focus_owner != null:
		focus_owner.release_focus()

func _request_restart() -> void:
	_stop_ultimate_music()
	Sfx.stop_all()
	get_tree().paused = false
	Engine.time_scale = 1.0
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	restart_requested.emit()

func _request_menu() -> void:
	_stop_ultimate_music()
	Sfx.stop_all()
	get_tree().paused = false
	Engine.time_scale = 1.0
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	exit_to_menu.emit()

func _game_over() -> void:
	if state == State.DYING or state == State.GAME_OVER or state == State.RESULT:
		return
	_stop_ultimate_music()
	Sfx.stop_all()
	state = State.DYING
	player.set_physics_process(false)
	var final_score := score
	var final_time := maxf(elapsed, 0.01)
	var aps := float(final_score) / final_time
	hud.set_hp(0)
	Sfx.play("game_over")
	_spawn_explosion(player.position + Vector2(0, -60))
	_shake(0.6, 10.0)
	hud.vignette()
	Engine.time_scale = config.death_slow_scale
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	# 死亡停顿期间不再生成物品、停止接取判定，场上物品随时间减速；停顿为真实时间，不受慢动作影响。
	await get_tree().create_timer(config.death_hold_time, true, false, true).timeout
	Engine.time_scale = 1.0
	if not is_inside_tree():
		return
	state = State.RESULT
	var stars := _calc_stars(aps)
	var is_new_record := SaveManager.submit_high_score(final_score)
	var high_score := SaveManager.get_high_score()
	result_panel.show_result(final_score, final_time, aps, stars, high_score, is_new_record)

func _calc_stars(aps: float) -> int:
	var thresholds := config.star_aps_thresholds
	for i in range(thresholds.size() - 1, -1, -1):
		if aps >= thresholds[i]:
			return i + 1
	return 0

func _float_position() -> Vector2:
	return player.get_catch_center() - world.position + Vector2(0, -20)

func _shake(duration: float, magnitude: float) -> void:
	_shake_time = maxf(_shake_time, duration)
	_shake_mag = maxf(_shake_mag, magnitude)

func _update_shake(delta: float) -> void:
	if _shake_time > 0.0:
		_shake_time -= delta
		var strength := _shake_mag * clampf(_shake_time / 0.35, 0.0, 1.0)
		world.position = Vector2(_rng.randf_range(-strength, strength), _rng.randf_range(-strength, strength))
	else:
		if world.position != Vector2.ZERO:
			world.position = Vector2.ZERO
		_shake_time = 0.0
		_shake_mag = 0.0

func _spawn_catch_vfx(spawn_position: Vector2, color: Color, rarity: String) -> void:
	var amount := 8
	var speed_scale := 1.0
	match rarity:
		ItemDataClass.RARITY_UNCOMMON:
			amount = 10
			speed_scale = 1.1
		ItemDataClass.RARITY_RARE:
			amount = 14
			speed_scale = 1.25
		ItemDataClass.RARITY_EPIC:
			amount = 20
			speed_scale = 1.5
			hud.flash(Color(1.0, 0.92, 0.55), 0.22)
	_spawn_burst(spawn_position, color, amount, speed_scale, 1.0)

func _spawn_burst(spawn_position: Vector2, color: Color, amount: int, speed_scale: float, size_scale: float) -> void:
	var burst := BURST_SCENE.instantiate()
	burst.position = spawn_position
	vfx_layer.add_child(burst)
	burst.setup(color, amount, speed_scale, size_scale)

func _spawn_explosion(spawn_position: Vector2) -> void:
	var explosion := EXPLOSION_SCENE.instantiate()
	explosion.position = spawn_position
	vfx_layer.add_child(explosion)

# 退出游戏场景时恢复暂停与时间缩放，避免影响主菜单。
func _exit_tree() -> void:
	_stop_ultimate_music()
	Sfx.stop_all()
	if get_tree() != null:
		get_tree().paused = false
	Engine.time_scale = 1.0
