extends RefCounted

const VERSION := 1

static func number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))

static func coordinates(value: Variant) -> bool:
	return value is Array and value.size() == 2 and number(value[0]) and number(value[1])

static func read(path: String, defaults: Dictionary, port_count: int) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"status": "missing"}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"status": "unreadable"}
	var parser := JSON.new()
	var error := parser.parse(file.get_as_text())
	file.close()
	if error != OK or not parser.data is Dictionary:
		return {"status": "invalid"}
	var raw: Dictionary = parser.data
	var version: Variant = raw.get("version", 0)
	if number(version) and float(version) > VERSION:
		return {"status": "future"}
	if not number(version) or (float(version) != 0.0 and float(version) != VERSION) or not raw.get("state") is Dictionary:
		return {"status": "invalid"}
	if raw.has("boat") and not coordinates(raw.boat):
		return {"status": "invalid"}
	if raw.has("heading") and not number(raw.heading):
		return {"status": "invalid"}
	var restored := defaults.duplicate(true)
	for key in defaults:
		if not raw.state.has(key):
			continue
		var value: Variant = raw.state[key]
		if not valid_field(key, value, defaults[key], port_count):
			return {"status": "invalid"}
		restored[key] = int(value) if defaults[key] is int else value
	restored.chapter = clampi(restored.chapter, 0, 4)
	if not raw.state.has("boarded"):
		restored.boarded = restored.intro or restored.chapter > 0
	return {"status": "ok", "state": restored, "boat": raw.get("boat", []), "heading": raw.get("heading", 0.0)}

static func valid_field(key: String, value: Variant, example: Variant, port_count: int) -> bool:
	match typeof(example):
		TYPE_INT:
			return number(value) and floor(float(value)) == float(value) and absf(float(value)) <= 2147483647.0
		TYPE_FLOAT:
			return number(value)
		TYPE_NIL:
			return value == null or number(value)
		TYPE_BOOL:
			return value is bool
		TYPE_STRING:
			if not value is String:
				return false
			if key == "target" and value.begins_with("port"):
				var index: String = value.trim_prefix("port")
				return index.is_valid_int() and int(index) >= 0 and int(index) < port_count
			return true
		TYPE_ARRAY:
			return value is Array and value.all(func(item): return item is String)
		TYPE_DICTIONARY:
			if not value is Dictionary:
				return false
			for item in value:
				if not item is String:
					return false
				if key == "sighting_places" and not coordinates(value[item]):
					return false
				if key == "sighted" and not number(value[item]):
					return false
			return true
	return false

static func preserve(path: String) -> Error:
	var destination := path + ".corrupt"
	var index := 1
	while FileAccess.file_exists(destination):
		destination = path + ".corrupt." + str(index)
		index += 1
	return DirAccess.rename_absolute(path, destination)

static func write(path: String, state: Dictionary, position: Vector3, heading: float) -> Error:
	var pending := path + ".next"
	var file := FileAccess.open(pending, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify({"version": VERSION, "state": state,
		"boat": [position.x, position.z], "heading": heading}))
	file.flush()
	var result := file.get_error()
	file.close()
	if result != OK:
		return result
	if FileAccess.file_exists(path):
		result = DirAccess.copy_absolute(path, path + ".bak.next")
		if result == OK:
			result = DirAccess.rename_absolute(path + ".bak.next", path + ".bak")
		if result != OK:
			return result
	return DirAccess.rename_absolute(pending, path)

static func new_voyage(path: String, defaults: Dictionary, start: Vector3) -> Error:
	var archive := path + ".anterior-" + str(int(Time.get_unix_time_from_system())) + "-" + str(Time.get_ticks_msec())
	for suffix in ["", ".bak", ".next"]:
		if FileAccess.file_exists(path + suffix):
			var result := DirAccess.copy_absolute(path + suffix, archive + suffix)
			if result != OK:
				return result
	var pending := path + ".new-game"
	var error := write(pending, defaults, start, 0.0)
	if error != OK:
		return error
	# Replace pending recovery data before the main save. Older files remain in the archive.
	error = DirAccess.copy_absolute(pending, path + ".restart-backup")
	if error == OK:
		error = DirAccess.rename_absolute(path + ".restart-backup", path + ".bak")
	if error != OK:
		return error
	error = DirAccess.rename_absolute(pending, path)
	if error == OK and FileAccess.file_exists(path + ".next"):
		DirAccess.remove_absolute(path + ".next")
	return error
