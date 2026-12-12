@tool
class_name VNTxtTextProvider
extends VNTextProvider
## Читает text_<locale>.txt с блоками [ключ]. Многострочность, # комментарии.

var _tables: Dictionary = {}   # locale -> {key -> text}

func load_all(settings: VNSettings) -> void:
	_tables.clear()
	var dir := DirAccess.open(settings.text_dir)
	if dir == null:
		push_warning("VN: нет папки текстов '%s'" % settings.text_dir)
		return
	for file in dir.get_files():
		if file.begins_with("text_") and file.ends_with(".txt"):
			var lang := file.trim_prefix("text_").trim_suffix(".txt")
			var f := FileAccess.open(settings.text_dir.path_join(file), FileAccess.READ)
			if f != null:
				_tables[lang] = _parse(f.get_as_text())

func get_locales() -> Array:
	return _tables.keys()

func get_table(locale: String) -> Dictionary:
	return _tables.get(locale, {})

func _parse(text: String) -> Dictionary:
	var clean := text.replace("\r", "").trim_prefix(String.chr(0xFEFF))  # CRLF и BOM
	var result: Dictionary = {}
	var key := ""
	var buffer: PackedStringArray = []
	for raw_line in clean.split("\n"):
		var line := raw_line.strip_edges()
		if line.begins_with("[") and line.ends_with("]") and line.length() > 2:
			_flush(result, key, buffer)
			key = line.substr(1, line.length() - 2).strip_edges()
			buffer = []
		elif line.begins_with("#"):
			continue
		elif key != "":
			buffer.append(raw_line.rstrip(" \t"))
	_flush(result, key, buffer)
	return result

func _flush(result: Dictionary, key: String, buffer: PackedStringArray) -> void:
	if key == "":
		return
	if result.has(key):
		push_warning("VN: ключ '%s' дважды — оставлен последний" % key)
	result[key] = "\n".join(buffer).strip_edges()
