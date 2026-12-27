class_name LocalSaveRepository
extends RefCounted

const SCHEMA_VERSION := 1
var save_path: String


func _init(path: String = "user://prototype_profile.json") -> void:
	save_path = path


func load_profile() -> Dictionary:
	var result := _read(save_path)
	if result.error == OK or result.error == ERR_UNAVAILABLE:
		return result
	var backup := _read(save_path + ".bak")
	if backup.error != ERR_FILE_NOT_FOUND:
		return backup
	return result


func commit_transaction(profile: Dictionary, expected_revision: int) -> Error:
	var current := load_profile()
	if current.error != OK and current.error != ERR_FILE_NOT_FOUND:
		return current.error
	var revision := 0
	if current.error == OK:
		revision = int(current.profile.save_revision)
	if revision != expected_revision:
		return ERR_BUSY

	var snapshot := profile.duplicate(true)
	snapshot["schema_version"] = SCHEMA_VERSION
	snapshot["save_revision"] = revision + 1
	var pending_path := save_path + ".pending"
	var file := FileAccess.open(pending_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(snapshot))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		return write_error
	var verified := _read(pending_path)
	if verified.error != OK:
		return verified.error

	# This repository has one writer. The backup covers interruption between renames.
	if _read(save_path).error == OK:
		var backup_error := DirAccess.rename_absolute(save_path, save_path + ".bak")
		if backup_error != OK:
			return backup_error
	return DirAccess.rename_absolute(pending_path, save_path)


func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"error": ERR_FILE_NOT_FOUND}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"error": FileAccess.get_open_error()}
	var parser := JSON.new()
	var error := parser.parse(file.get_as_text())
	file.close()
	if error != OK or not parser.data is Dictionary:
		return {"error": ERR_FILE_CORRUPT}
	var profile: Dictionary = parser.data
	var version: Variant = profile.get("schema_version")
	var revision: Variant = profile.get("save_revision")
	if not _is_whole_number(version, 1) or not _is_whole_number(revision, 1):
		return {"error": ERR_FILE_CORRUPT}
	if version != SCHEMA_VERSION:
		return {"error": ERR_UNAVAILABLE}
	return {"error": OK, "profile": profile}


func _is_whole_number(value: Variant, minimum: int) -> bool:
	if not (value is int or value is float):
		return false
	return is_finite(float(value)) and value >= minimum and value == floor(value)
