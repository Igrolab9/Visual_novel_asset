class_name VNSaveManager
extends RefCounted
## Слоты сохранений в user://. Слот 0 = автосейв, 1 = быстрый, 2–3 = ручные.

const SLOT_COUNT := 4

func slot_path(slot: int) -> String:
	return "user://vn_save_%d.json" % slot

func save_game(slot: int, scene_id: StringName, vars: Dictionary,
		locale: String, preview: String) -> bool:
	var data := {
		"version": 1,
		"scene_id": String(scene_id),
		"variables": vars,
		"locale": locale,
		"preview": preview,
		"time": Time.get_unix_time_from_system(),
	}
	var f := FileAccess.open(slot_path(slot), FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	return true

func load_game(slot: int) -> Dictionary:
	if not has_save(slot):
		return {}
	var f := FileAccess.open(slot_path(slot), FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	f.close()
	return d if d is Dictionary else {}

func has_save(slot: int) -> bool:
	return FileAccess.file_exists(slot_path(slot))

func has_any() -> bool:
	for s in SLOT_COUNT:
		if has_save(s):
			return true
	return false

func latest_slot() -> int:
	var best := -1
	var best_t := -1
	for s in SLOT_COUNT:
		if has_save(s):
			var t := FileAccess.get_modified_time(slot_path(s))
			if t > best_t:
				best_t = t
				best = s
	return best

func delete_save(slot: int) -> void:
	if has_save(slot):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot_path(slot)))
