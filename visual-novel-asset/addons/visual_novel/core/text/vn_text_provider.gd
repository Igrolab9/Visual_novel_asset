@tool
class_name VNTextProvider
extends RefCounted
## Интерфейс источника текстов. Наследуйся для своего формата.

func load_all(settings: VNSettings) -> void:
	pass

func get_locales() -> Array:
	return []

func get_table(locale: String) -> Dictionary:
	return {}
