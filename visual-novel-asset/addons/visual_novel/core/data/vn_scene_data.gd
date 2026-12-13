@tool
class_name VNSceneData
extends VNNodeData
## Одна сцена. Медиа — файлы, тексты — КЛЮЧИ из dialogue/text_*.txt.
## Пусто = не показываем / не играем. Нет музыки = тишина.

@export var scene_name: String = ""
@export var background: Texture2D
@export var music: AudioStream
@export var hero_sprite: Texture2D
@export var partner_sprite: Texture2D
@export var speaker_key: String = ""
@export var text_key: String = ""
@export var choice_keys: Array[String] = []
@export var is_ending: bool = false
@export var set_variables: Array[String] = []
@export var choice_conditions: Array[String] = []

func get_type() -> StringName:
	return &"scene"

func get_display_name() -> String:
	return scene_name if scene_name.strip_edges() != "" else VNLocale.t("scene")

func get_output_count() -> int:
	if is_ending:
		return 0
	return maxi(choice_keys.size(), 1)

func get_rows(bank: VNTextBank = null) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	rows.append({"text": _first_line(bank), "input": true, "output": false})
	if background != null:
		rows.append(_info(VNLocale.t("bg") + file_name(background)))
	if music != null:
		rows.append(_info(VNLocale.t("music") + file_name(music)))
	if hero_sprite != null:
		rows.append(_info(VNLocale.t("hero") + file_name(hero_sprite)))
	if partner_sprite != null:
		rows.append(_info(VNLocale.t("partner") + file_name(partner_sprite)))
	if not set_variables.is_empty():
		rows.append(_info(VNLocale.t("vars", [set_variables.size()])))
	if is_ending:
		rows.append(_info(VNLocale.t("ending")))
	elif choice_keys.is_empty():
		rows.append({"text": VNLocale.t("next"), "input": false, "output": true})
	else:
		for i in choice_keys.size():
			rows.append({"text": "%d. %s" % [i + 1, _choice_label(bank, i)],
				"input": false, "output": true})
	return rows

func _first_line(bank: VNTextBank) -> String:
	var body := short_text(_preview(bank, text_key))
	var who := _preview(bank, speaker_key)
	if body != "":
		return (who + ": " + body) if who != "" else body
	if who != "":
		return VNLocale.t("speaks") + who
	return VNLocale.t("empty_scene")

func _choice_label(bank: VNTextBank, index: int) -> String:
	var key := choice_keys[index].strip_edges()
	var label := VNLocale.t("variant", [index + 1]) if key == "" else _preview(bank, key)
	if index < choice_conditions.size() and choice_conditions[index].strip_edges() != "":
		label += VNLocale.t("cond")
	return label

func _preview(bank: VNTextBank, key: String) -> String:
	if key == "":
		return ""
	var value := resolve_text(bank, key)
	if bank != null and not bank.has_key(key):
		return "⚠ " + value
	return value

static func _info(text_value: String) -> Dictionary:
	return {"text": text_value, "input": false, "output": false}
