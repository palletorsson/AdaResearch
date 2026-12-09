@tool
extends EditorExportPlugin
## Enforce the boundary also for future trial/evidence files not in the preset.
const POLICY := "res://addons/quest_game_export/runtime-trial-files.json"
var active := false
var runtime: Dictionary = {}
var kept := 0
var omitted := 0
var rooms_snapshot := PackedByteArray()
func _get_name() -> String: return "QuestGameContentBoundary"
func _export_begin(features: PackedStringArray, _debug: bool, _path: String, _flags: int) -> void:
	active = features.has("quest_game")
	kept = 0; omitted = 0; runtime.clear()
	rooms_snapshot.clear()
	if not active: return
	# The CLI exporter freezes the reviewed layout before the long Android build.
	# Other editor sessions can keep arranging floors without changing this APK.
	var frozen := OS.get_environment("ADA_QUEST_ROOMS_SNAPSHOT")
	if not frozen.is_empty():
		rooms_snapshot = FileAccess.get_file_as_bytes(frozen)
		assert(not rooms_snapshot.is_empty(), "Quest layout snapshot could not be read")
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(POLICY))
	for path in policy.get("runtime", []): runtime["res://"+str(path)] = true
	assert(not runtime.is_empty(), "Run python tools/configure_quest_content.py --apply before exporting Quest.")
func _export_file(path: String, _type: String, _features: PackedStringArray) -> void:
	if not active: return
	# The live voice builds phrases on-device. Keep the desktop listening takes
	# in the source project, outside the main game's package.
	if path.begins_with("res://audio/voice_cache/"):
		omitted += 1
		skip()
		return
	# The synthesizer reads these 17 tiny clips as PCM values. Carry the original
	# WAV bytes explicitly; editor imports may otherwise be QOA-compressed.
	if path.begins_with("res://audio/voice_samples/lj_consonants/") and path.ends_with(".wav"):
		add_file(path, FileAccess.get_file_as_bytes(path), false)
	if path == "res://commons/void/rooms.json" and not rooms_snapshot.is_empty():
		add_file(path, rooms_snapshot, false)
		skip()
		kept += 1
		return
	var authoring := path.begins_with("res://ada_run/") or path.begins_with("res://addons/quest_game_export/") or path.begins_with("res://formal/") or (path.begins_with("res://commons/maps/") and "/images/" in path) or "/evidence/" in path or "/screenshots/" in path
	if path.begins_with("res://commons/void/trials/") and not runtime.has(path): authoring = true
	if authoring:
		omitted += 1
		skip()
	else: kept += 1
func _export_end() -> void:
	if active: print("[Quest game export] Retained %d gameplay resources; omitted %d authoring files. Separate trials remain in Ada Encyclopedia." % [kept, omitted])
