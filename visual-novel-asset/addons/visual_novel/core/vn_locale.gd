@tool
class_name VNLocale
extends RefCounted
## Локализация ИНТЕРФЕЙСА плагина/плеера (не текстов новеллы).
## Статический доступ: VNLocale.t("key", [args]). Переключается вместе с локалью превью.

static var locale: String = "ru"

const STRINGS := {
	"en": {
		"new": "New", "open": "Open…", "save": "Save", "delete": "Delete",
		"validate": "Check", "reload_texts": "⟳ Texts", "unsaved": "unsaved",
		"restore_text": "Found unsaved graph changes. Restore?",
		"report_title": "Graph check", "report_ok": "✔ No problems found", "close": "Close",
		"select_node_first": "VN: select a node, then Del or Delete",
		"select_to_duplicate": "VN: select a node for Ctrl+D",
		"open_failed": "VN: failed to open graph from '%s'",
		"save_failed": "VN: failed to save '%s' (code %d)",
		"graph_word": "graph",
		"scene": "Scene", "empty_scene": "(empty scene)", "next": "Next →",
		"ending": "★ Ending", "speaks": "Speaks: ", "variant": "Option %d",
		"cond": "  [cond.]", "vars": "Variables: %d",
		"bg": "Background: ", "music": "Music: ", "hero": "Hero: ", "partner": "Partner: ",
		"drop_bg": "BG", "drop_music": "Mus", "drop_hero": "Hero", "drop_partner": "Peer",
		"drop_tip": "Drag a file from FileSystem here", "empty_row": "(empty)",
		"node_no_data": "VN: node without data",
		"val_empty": "Graph is empty — add scenes", "val_no_start": "Start scene not set",
		"val_from_removed": "Arrow from a removed scene", "val_to_removed": "Arrow to a removed scene",
		"val_dangling": "Dangling arrow: port %d no longer exists",
		"val_unreachable": "Scene unreachable from start",
		"val_key_missing": "Key '%s' not found in txt",
		"val_no_translation": "No translation for '%s' (%s)",
		"val_dead_end": "Output %d leads nowhere",
		"val_cond_longer": "choice_conditions longer than choice_keys",
		"val_no_ending": "No endings (is_ending) in graph",
		"sound_on": "Sound: on", "sound_off": "Sound: off", "auto": "Auto",
		"save_btn": "Save", "load_btn": "Load", "continue": "Continue", "new_game": "New game",
		"the_end": "The End", "restart_btn": "Restart  (R)",
		"hint_choice": "Keys 1–9 — choose",
		"hint_next": "LMB / Space — next · R — restart · S/L — save/load",
		"toast_saved": "Saved", "toast_loaded": "Loaded", "toast_no_save": "No saves",
		"toast_cant_save": "Cannot save now", "toast_save_err": "Save error",
		"need_story": "Set story (.tres) in the Inspector", "default_title": "My novel",
	},
	"ru": {
		"new": "Новый", "open": "Открыть…", "save": "Сохранить", "delete": "Удалить",
		"validate": "Проверка", "reload_texts": "⟳ Тексты", "unsaved": "не сохранён",
		"restore_text": "Найдено несохранённое изменение графа. Восстановить?",
		"report_title": "Проверка графа", "report_ok": "✔ Проблем не найдено", "close": "Закрыть",
		"select_node_first": "VN: выдели ноду, затем Del или «Удалить»",
		"select_to_duplicate": "VN: выдели ноду для Ctrl+D",
		"open_failed": "VN: не удалось открыть граф из '%s'",
		"save_failed": "VN: не удалось сохранить '%s' (код %d)",
		"graph_word": "граф",
		"scene": "Сцена", "empty_scene": "(пустая сцена)", "next": "Дальше →",
		"ending": "★ Финал", "speaks": "Говорит: ", "variant": "Вариант %d",
		"cond": "  [усл.]", "vars": "Переменные: %d",
		"bg": "Фон: ", "music": "Музыка: ", "hero": "Герой: ", "partner": "Собеседник: ",
		"drop_bg": "Фон", "drop_music": "Муз", "drop_hero": "Герой", "drop_partner": "Собес",
		"drop_tip": "Перетащи файл из FileSystem сюда", "empty_row": "(пусто)",
		"node_no_data": "VN: нода без данных",
		"val_empty": "Граф пуст — добавь сцены", "val_no_start": "Не задана стартовая сцена",
		"val_from_removed": "Стрелка из удалённой сцены", "val_to_removed": "Стрелка в удалённую сцену",
		"val_dangling": "Висячая стрелка: порт %d не существует",
		"val_unreachable": "Сцена недостижима от старта",
		"val_key_missing": "Ключ '%s' не найден в txt",
		"val_no_translation": "Нет перевода '%s' (%s)",
		"val_dead_end": "Выход %d никуда не ведёт",
		"val_cond_longer": "choice_conditions длиннее choice_keys",
		"val_no_ending": "Нет ни одного финала (is_ending)",
		"sound_on": "Звук: вкл", "sound_off": "Звук: выкл", "auto": "Авто",
		"save_btn": "Сохранить", "load_btn": "Загрузить", "continue": "Продолжить", "new_game": "Новая игра",
		"the_end": "Конец истории", "restart_btn": "Начать заново  (R)",
		"hint_choice": "Клавиши 1–9 — выбор",
		"hint_next": "ЛКМ / Space — далее · R — заново · S/L — сейв/лоад",
		"toast_saved": "Сохранено", "toast_loaded": "Загружено", "toast_no_save": "Нет сохранений",
		"toast_cant_save": "Сейчас нельзя сохранить", "toast_save_err": "Ошибка сохранения",
		"need_story": "Укажите story (.tres) в Инспекторе", "default_title": "Моя новелла",
	},
}

static func t(key: String, args: Array = []) -> String:
	var table: Dictionary = STRINGS.get(locale, STRINGS["en"])
	var s: String = table.get(key, STRINGS["en"].get(key, key))
	return s if args.is_empty() else s % args

static func set_locale(l: String) -> void:
	if STRINGS.has(l):
		locale = l

static func locales() -> Array:
	return STRINGS.keys()
