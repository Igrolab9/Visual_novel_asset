@tool
class_name VNNodeData
extends Resource
## Базовые данные ноды. Только данные (SRP). Все поля наследников опциональны.

@export var id: StringName = &""
@export var position: Vector2 = Vector2.ZERO

func get_type() -> StringName:
	return &"base"

func get_display_name() -> String:
	return "Нода"

func get_output_count() -> int:
	return 1

## Строки для превью: {text, input, output}. bank=null -> показываем ключи.
## Первая строка всегда есть (входной порт), выходы — последние строки.
func get_rows(bank: VNTextBank = null) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	rows.append({"text": get_display_name(), "input": true, "output": true})
	return rows

static func resolve_text(bank: VNTextBank, key: String) -> String:
	if key == "":
		return ""
	return bank.get_text(key) if bank != null else key

static func file_name(res: Resource) -> String:
	if res == null:
		return ""
	if res.resource_path != "":
		return res.resource_path.get_file()
	return res.get_class()

static func short_text(value: String, limit: int = 28) -> String:
	var line := value.strip_edges().replace("\n", " ")
	if line.length() <= limit:
		return line
	return line.substr(0, limit) + "…"
