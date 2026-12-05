extends RefCounted

const FORMAT_VERSION := 1

static func _inspect(path: String, slot_limit: int) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"error": ERR_FILE_NOT_FOUND}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"error": FileAccess.get_open_error()}
	var raw := file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(raw) != OK:
		return {"error": ERR_FILE_CORRUPT}
	var parsed: Variant = json.data
	if not parsed is Dictionary:
		return {"error": ERR_FILE_CORRUPT}
	var version: Variant = parsed.get("version", 0)
	if not (version is int or version is float):
		return {"error": ERR_FILE_CORRUPT}
	if version > FORMAT_VERSION:
		return {"error": ERR_FILE_UNRECOGNIZED}
	if version != 0 and version != FORMAT_VERSION:
		return {"error": ERR_FILE_CORRUPT}
	var slots: Variant = parsed.get("save_slots")
	if not slots is Array or slots.size() > slot_limit:
		return {"error": ERR_FILE_CORRUPT}
	for slot: Variant in slots:
		if not slot is Dictionary or not slot.get("occupied", false) is bool:
			return {"error": ERR_FILE_CORRUPT}
		if bool(slot.get("occupied", false)) and not slot.get("data") is Dictionary:
			return {"error": ERR_FILE_CORRUPT}
	return {"error": OK, "slots": slots, "raw": raw}

static func read(path: String, slot_limit: int) -> Dictionary:
	var main := _inspect(path, slot_limit)
	if int(main.error) == OK or int(main.error) == ERR_FILE_UNRECOGNIZED:
		return main
	var backup := _inspect(path + ".bak", slot_limit)
	if int(backup.error) == OK:
		backup["recovered"] = true
		return backup
	if int(main.error) == ERR_FILE_NOT_FOUND:
		return backup
	return main

static func _write_verified(path: String, raw: String, slot_limit: int) -> Error:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(raw)
	file.flush()
	var result := file.get_error()
	file.close()
	if result != OK:
		return result
	var check := _inspect(path, slot_limit)
	return OK if int(check.error) == OK and check.raw == raw else ERR_FILE_CORRUPT

static func _replace_file(staged: String, destination: String) -> Error:
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(staged), ProjectSettings.globalize_path(destination))

static func _remove_stage(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

static func commit(path: String, slots: Array, slot_limit: int) -> Error:
	var primary := _inspect(path, slot_limit)
	var prior_error: int = int(primary.error)
	# Do not overwrite a future format or an unexpectedly inaccessible file.
	if prior_error != OK and prior_error != ERR_FILE_NOT_FOUND and prior_error != ERR_FILE_CORRUPT:
		return prior_error as Error
	var marker := ".%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var staged := path + marker + ".tmp"
	var raw := JSON.stringify({"version": FORMAT_VERSION, "save_slots": slots}, "\t")
	var result := _write_verified(staged, raw, slot_limit)
	if result != OK:
		_remove_stage(staged)
		return result
	if prior_error == OK:
		# Keep the last good primary, and never let an invalid file replace the backup.
		var backup_stage := path + marker + ".bak.tmp"
		result = _write_verified(backup_stage, primary.raw, slot_limit)
		if result == OK:
			result = _replace_file(backup_stage, path + ".bak")
		_remove_stage(backup_stage)
	elif prior_error == ERR_FILE_CORRUPT:
		# Preserve unreadable content separately before any replacement.
		result = DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + marker + ".damaged"))
	if result == OK:
		result = _replace_file(staged, path)
	_remove_stage(staged)
	return result
