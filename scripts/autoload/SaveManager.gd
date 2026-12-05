extends Node
## Versioned local save system for StoneShot 2D with backup and monotonic star/score protection.

signal save_loaded

const SAVE_PATH := "user://stoneshot2d_save.json"
const BACKUP_PATH := "user://stoneshot2d_save.bak"

var _data: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_save()

func _default_save() -> Dictionary:
	return {
		"schema_version": 1,
		"highest_unlocked_level": 1,
		"best_stars": {},
		"best_shots": {},
		"settings": {
			"sfx_enabled": true,
			"sfx_volume": 1.0,
			"music_enabled": true,
			"music_volume": 0.7,
			"aim_assist": true,
			"nav_controls": false,
			"vibration": true,
			"seen_tutorial": false,
		},
	}

func load_save() -> void:
	var loaded := _read_json(SAVE_PATH)
	if loaded.is_empty():
		loaded = _read_json(BACKUP_PATH)
	if loaded.is_empty():
		_data = _default_save()
	else:
		_data = _default_save()
		_data["highest_unlocked_level"] = maxi(1, int(loaded.get("highest_unlocked_level", 1)))
		if loaded.get("best_stars") is Dictionary:
			_data["best_stars"] = loaded["best_stars"].duplicate(true)
		if loaded.get("best_shots") is Dictionary:
			_data["best_shots"] = loaded["best_shots"].duplicate(true)
		if loaded.get("settings") is Dictionary:
			for k in _data["settings"].keys():
				if loaded["settings"].has(k):
					_data["settings"][k] = loaded["settings"][k]
	save_loaded.emit()

func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var txt := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(txt)
	return parsed if parsed is Dictionary else {}

func save_now() -> void:
	var txt := JSON.stringify(_data)
	for p in [SAVE_PATH, BACKUP_PATH]:
		var f := FileAccess.open(p, FileAccess.WRITE)
		if f:
			f.store_string(txt)
			f.flush()
			f.close()

func record_level_win(level_id: String, level_index: int, stars: int, shots: int) -> void:
	var prev_stars := int(_data["best_stars"].get(level_id, 0))
	if stars > prev_stars:
		_data["best_stars"][level_id] = stars
	var prev_shots := int(_data["best_shots"].get(level_id, 999))
	if shots < prev_shots:
		_data["best_shots"][level_id] = shots
	if level_index + 1 > int(_data["highest_unlocked_level"]):
		_data["highest_unlocked_level"] = level_index + 1
	save_now()

func get_highest_unlocked_level() -> int:
	return int(_data.get("highest_unlocked_level", 1))

func get_best_stars(level_id: String) -> int:
	return int(_data.get("best_stars", {}).get(level_id, 0))

func get_setting(key: String, default_val: Variant = true) -> Variant:
	return _data.get("settings", {}).get(key, default_val)

func set_setting(key: String, val: Variant) -> void:
	_data["settings"][key] = val
	save_now()

func reset_progress() -> void:
	var s: Dictionary = _data.get("settings", {}).duplicate(true)
	_data = _default_save()
	_data["settings"] = s
	save_now()
	save_loaded.emit()
