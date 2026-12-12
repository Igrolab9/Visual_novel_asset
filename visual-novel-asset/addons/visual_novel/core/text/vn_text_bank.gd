@tool
class_name VNTextBank
extends RefCounted
## Выдаёт текст по ключу с учётом локали и фолбэка. Источник — провайдер.

var provider: VNTextProvider
var locale: String = "ru"
var fallback: String = "en"

func _init(p_provider: VNTextProvider = null) -> void:
	provider = p_provider

func setup(settings: VNSettings) -> void:
	locale = settings.default_locale
	fallback = settings.fallback_locale
	if provider != null:
		provider.load_all(settings)

func get_locales() -> Array:
	return provider.get_locales() if provider != null else []

func has_key(key: String) -> bool:
	if key == "" or provider == null:
		return false
	for loc in get_locales():
		if provider.get_table(loc).has(key):
			return true
	return false

func get_text(key: String) -> String:
	if key == "":
		return ""
	if provider == null:
		return key
	var t := provider.get_table(locale)
	if t.has(key):
		return t[key]
	var fb := provider.get_table(fallback)
	if fb.has(key):
		return fb[key]
	for loc in get_locales():
		var tb := provider.get_table(loc)
		if tb.has(key):
			return tb[key]
	return key   # ключ не найден — вернём сам ключ, проблему сразу видно
