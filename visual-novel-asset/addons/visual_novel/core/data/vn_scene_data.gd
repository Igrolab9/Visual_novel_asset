@tool
class_name VNSceneData
extends VNNodeData
## Одна сцена. Медиа — файлы, тексты — КЛЮЧИ из dialogue/text_*.txt.
## Пусто = не показываем / не играем. Нет музыки = тишина. Ошибок нет.

@export var scene_name: String = ""        # "Сцена 1-1"
@export var background: Texture2D          # фоновая картинка
@export var music: AudioStream             # музыка сцены
@export var hero_sprite: Texture2D         # картинка главного героя
@export var partner_sprite: Texture2D      # собеседник (может не быть)
@export var speaker_key: String = ""       # ключ имени: char_anna
@export var text_key: String = ""          # ключ реплики: dialog_1_1
@export var choice_keys: Array[String] = []  # ключи вариантов; пусто = "Дальше"
@export var is_ending: bool = false        # финал — выходов нет

func get_type() -> StringName:
	return &"scene"

func get_display_name() -> String:
	return scene_name if scene_name.strip_edges() != "" else "Сцена"

func get_output_count() -> int:
	if is_ending:
		return 0
	return maxi(choice_keys.size(), 1)

func get_rows(bank: VNTextBank = null) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	rows.append({"text": _first_line(bank), "input": true, "output": false})
	# Показываем только назначенное. Не назначено — строки просто нет.
	if background != null:
		rows.append(_info("Фон: " + file_name(background)))
	if music != null:
		rows.append(_info("Музыка: " + file_name(music)))
	if hero_sprite != null:
		rows.append(_info("Герой: " + file_name(hero_sprite)))
	if partner_sprite != null:
		rows.append(_info("Собеседник: " + file_name(partner_sprite)))
	# Выходы всегда последние — индекс порта = номер варианта.
	if is_ending:
		rows.append(_info("★ Финал"))
	elif choice_keys.is_empty():
		rows.append({"text": "Дальше →", "input": false, "output": true})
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
		return "Говорит: " + who
	return "(пустая сцена)"

func _choice_label(bank: VNTextBank, index: int) -> String:
	var key := choice_keys[index].strip_edges()
	if key == "":
		return "Вариант %d" % (index + 1)
	return _preview(bank, key)

func _preview(bank: VNTextBank, key: String) -> String:
	if key == "":
		return ""
	var value := resolve_text(bank, key)
	if bank != null and not bank.has_key(key):
		return "⚠ " + value   # опечатка в ключе видна прямо в ноде
	return value

static func _info(text_value: String) -> Dictionary:
	return {"text": text_value, "input": false, "output": false}
