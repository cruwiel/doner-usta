extends Node
## Versioned JSON save/load with atomic temporary file writes.

const SAVE_DIR: String = "user://saves"


func get_save_path(slot: int = 0) -> String:
	return "%s/slot_%d.json" % [SAVE_DIR, slot]


func save_game(slot: int = 0) -> bool:
	var abs_save_dir: String = ProjectSettings.globalize_path(SAVE_DIR)
	var dir_err: Error = DirAccess.make_dir_recursive_absolute(abs_save_dir)
	if dir_err != OK and dir_err != ERR_ALREADY_EXISTS:
		EventBus.game_saved.emit(slot, false)
		return false

	var target_path: String = get_save_path(slot)
	var temp_path: String = target_path + ".tmp"
	var payload: Dictionary = GameState.to_dict()
	payload["saved_phase"] = DayCycleManager.get_phase_name()

	var json_text: String = JSON.stringify(payload, "\t")
	var file: FileAccess = FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		EventBus.game_saved.emit(slot, false)
		return false

	file.store_string(json_text)
	file.flush()
	file.close()

	var abs_temp: String = ProjectSettings.globalize_path(temp_path)
	var abs_target: String = ProjectSettings.globalize_path(target_path)
	var rename_err: Error = DirAccess.rename_absolute(abs_temp, abs_target)
	if rename_err != OK:
		EventBus.game_saved.emit(slot, false)
		return false

	EventBus.game_saved.emit(slot, true)
	return true


func load_game(slot: int = 0) -> bool:
	var target_path: String = get_save_path(slot)
	if not FileAccess.file_exists(target_path):
		EventBus.game_loaded.emit(slot, false)
		return false

	var file: FileAccess = FileAccess.open(target_path, FileAccess.READ)
	if file == null:
		EventBus.game_loaded.emit(slot, false)
		return false

	var raw_text: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		EventBus.game_loaded.emit(slot, false)
		return false

	GameState.from_dict(parsed)

	var saved_phase: String = str(parsed.get("saved_phase", "MORNING"))
	match saved_phase:
		"SERVICE":
			DayCycleManager.current_phase = DayCycleManager.Phase.SERVICE
		"CLOSING":
			DayCycleManager.current_phase = DayCycleManager.Phase.CLOSING
		_:
			DayCycleManager.current_phase = DayCycleManager.Phase.MORNING

	EventBus.phase_changed.emit(DayCycleManager.get_phase_name())
	EventBus.game_loaded.emit(slot, true)
	return true


func has_save(slot: int = 0) -> bool:
	return FileAccess.file_exists(get_save_path(slot))
