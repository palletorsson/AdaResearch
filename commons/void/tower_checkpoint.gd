extends RefCounted
## A map identifier survives floor reordering. RC1 did not store this information.
const SAVE := "user://tower_checkpoint.json"

static func read_floor() -> int:
	if not FileAccess.file_exists(SAVE): return -1
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(SAVE)) != OK: return -1
	var data: Variant = parser.data
	if not data is Dictionary or data.get("version") != 1: return -1
	var map_id: Variant = data.get("map")
	if not map_id is String or map_id.is_empty(): return -1
	return preload("room_source.gd").spine_floor(map_id)

static func save_floor(map_id: String) -> void:
	if map_id.is_empty(): return
	var temp := SAVE + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		push_warning("Unable to open tower checkpoint for writing")
		return
	file.store_string(JSON.stringify({"version": 1, "map": map_id}))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(temp), ProjectSettings.globalize_path(SAVE)) != OK:
		push_warning("Unable to replace tower checkpoint")
