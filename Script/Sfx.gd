extends RefCounted

# 音效统一从 SfxLibrary 资源读取；资源槽位为空时不播放。

static var enabled := true
static var library: SfxLibrary
static var volume_scale := 1.0

static var _active: Array[AudioStreamPlayer] = []

static func play(kind: String) -> void:
	if not enabled or library == null:
		return
	play_stream(library.get_stream(kind))

static func play_random(kind: String) -> void:
	if not enabled or library == null:
		return
	play_stream(library.get_random_stream(kind))

static func play_stream(stream: AudioStream) -> void:
	if not enabled or stream == null:
		return
	var tree := Engine.get_main_loop()
	if tree == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = _current_db()
	player.finished.connect(_on_player_finished.bind(player))
	player.ready.connect(player.play)
	tree.root.add_child.call_deferred(player)
	_active.append(player)

static func set_volume_scale(value: float) -> void:
	volume_scale = clampf(value, 0.0, 1.0)
	if not enabled:
		return
	var db := _current_db()
	for player in _active:
		if is_instance_valid(player):
			player.volume_db = db

static func _current_db() -> float:
	return library.volume_db + linear_to_db(maxf(volume_scale, 0.0001))

static func stop_all() -> void:
	for player in _active:
		if is_instance_valid(player):
			player.stop()
			player.queue_free()
	_active.clear()

static func _on_player_finished(player: AudioStreamPlayer) -> void:
	_active.erase(player)
	if is_instance_valid(player):
		player.queue_free()
