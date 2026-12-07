extends RefCounted

const SAVE_PATH := "user://save.cfg"

static var _data: Dictionary = {}

static func _ensure_loaded() -> void:
	if not _data.is_empty():
		return
	_data = {
		"high_score": 0,
		"tutorial_seen": false,
		"sfx_enabled": true,
		"music_volume": 1.0,
		"sfx_volume": 1.0,
	}
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		for key in _data.keys():
			if cfg.has_section_key("save", key):
				_data[key] = cfg.get_value("save", key)

static func get_high_score() -> int:
	_ensure_loaded()
	return int(_data.get("high_score", 0))

static func submit_high_score(value: int) -> bool:
	_ensure_loaded()
	if value > int(_data.get("high_score", 0)):
		_data["high_score"] = value
		save()
		return true
	return false

static func has_seen_tutorial() -> bool:
	_ensure_loaded()
	return bool(_data.get("tutorial_seen", false))

static func mark_tutorial_seen() -> void:
	_ensure_loaded()
	_data["tutorial_seen"] = true
	save()

static func is_sfx_enabled() -> bool:
	_ensure_loaded()
	return bool(_data.get("sfx_enabled", true))

static func set_sfx_enabled(value: bool) -> void:
	_ensure_loaded()
	_data["sfx_enabled"] = value
	save()

static func get_music_volume() -> float:
	_ensure_loaded()
	return clampf(float(_data.get("music_volume", 1.0)), 0.0, 1.0)

static func set_music_volume(value: float) -> void:
	_ensure_loaded()
	_data["music_volume"] = clampf(value, 0.0, 1.0)
	save()

static func get_sfx_volume() -> float:
	_ensure_loaded()
	return clampf(float(_data.get("sfx_volume", 1.0)), 0.0, 1.0)

static func set_sfx_volume(value: float) -> void:
	_ensure_loaded()
	_data["sfx_volume"] = clampf(value, 0.0, 1.0)
	save()

static func save() -> void:
	_ensure_loaded()
	var cfg := ConfigFile.new()
	for key in _data.keys():
		cfg.set_value("save", key, _data[key])
	cfg.save(SAVE_PATH)
