@tool
extends EditorExportPlugin
## Сам добавляет dialogue/text_*.txt в экспортированную игру.

func _get_name() -> String:
	return "VisualNovelKit"

func _export_begin(features: PackedStringArray, is_debug: bool,
		path: String, flags: int) -> void:
	var settings := VNSettings.from_project()
	var dir := DirAccess.open(settings.text_dir)
	if dir == null:
		return
	for f in dir.get_files():
		if f.begins_with("text_") and f.ends_with(".txt"):
			var p := settings.text_dir.path_join(f)
			var fa := FileAccess.open(p, FileAccess.READ)
			if fa != null:
				add_file(p, fa.get_buffer(fa.get_length()), false)
				fa.close()
