extends Node

const Sfx = preload("res://Script/Sfx.gd")
const SaveManager = preload("res://Script/SaveManager.gd")

@export var music_volume_db := -10.0
@export var crossfade_time := 2.0
@export var mute_db := -80.0

@onready var first: AudioStreamPlayer = $First
@onready var loop: AudioStreamPlayer = $Loop

var _started := false
var _switched := false
var _transitioning := false
var _fade_left := 0.0
var _fade_total := 0.0
var _loop_gain := 0.0
var _sfx_enabled := true
var _music_scale := 1.0
var _last_paused := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sfx_enabled = SaveManager.is_sfx_enabled()
	_music_scale = SaveManager.get_music_volume()
	_prepare_loop_stream()
	first.finished.connect(_on_first_finished)
	loop.finished.connect(_on_loop_finished)
	if first.stream != null:
		first.volume_db = music_volume_db
		loop.volume_db = mute_db
		first.play()
		_started = true
	elif loop.stream != null:
		loop.volume_db = music_volume_db
		loop.play()
		_started = true
		_switched = true
		_loop_gain = 1.0
	_apply_volumes()

func _prepare_loop_stream() -> void:
	if loop.stream is AudioStreamMP3:
		(loop.stream as AudioStreamMP3).loop = true
	elif loop.stream is AudioStreamOggVorbis:
		(loop.stream as AudioStreamOggVorbis).loop = true

func _process(delta: float) -> void:
	if Sfx.enabled != _sfx_enabled:
		_sfx_enabled = Sfx.enabled
		_apply_volumes()

	var music_scale := SaveManager.get_music_volume()
	if music_scale != _music_scale:
		_music_scale = music_scale
		_apply_volumes()

	var paused := get_tree() != null and get_tree().paused
	if paused != _last_paused:
		_last_paused = paused
		first.stream_paused = paused
		loop.stream_paused = paused
	if paused or not _started:
		return

	if _transitioning:
		_fade_left -= delta
		_loop_gain = 1.0 - clampf(_fade_left / maxf(_fade_total, 0.001), 0.0, 1.0)
		_apply_volumes()
		if _fade_left <= 0.0:
			_finish_crossfade()
		return

	if _switched or first.stream == null:
		return
	var length := first.stream.get_length()
	if length > 0.0 and first.get_playback_position() >= length - crossfade_time:
		_begin_crossfade()

func _begin_crossfade() -> void:
	if _switched or _transitioning or loop.stream == null:
		return
	_transitioning = true
	_fade_total = maxf(crossfade_time, 0.05)
	_fade_left = _fade_total
	_loop_gain = 0.0
	loop.play()
	_apply_volumes()

func _finish_crossfade() -> void:
	_transitioning = false
	_switched = true
	_loop_gain = 1.0
	first.stop()
	_apply_volumes()

func _on_first_finished() -> void:
	if not _switched and not _transitioning:
		_begin_crossfade()

func _on_loop_finished() -> void:
	if _switched and loop.stream != null:
		loop.play()

func _apply_volumes() -> void:
	if not _sfx_enabled:
		first.volume_db = mute_db
		loop.volume_db = mute_db
		return
	var first_gain := 1.0
	if _transitioning:
		first_gain = 1.0 - _loop_gain
	first.volume_db = _gain_to_db(first_gain)
	loop.volume_db = _gain_to_db(_loop_gain)

func _gain_to_db(gain: float) -> float:
	var scaled := clampf(gain * _music_scale, 0.0001, 1.0)
	return music_volume_db + linear_to_db(scaled)
