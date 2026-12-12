@tool
class_name VNSettings
extends Resource
## Конфиг новеллы. Дефолты можно переопределить в Project Settings (visual_novel/*).

@export var text_dir: String = "res://dialogue"
@export var default_locale: String = "ru"
@export var fallback_locale: String = "en"

static func from_project() -> VNSettings:
	var s := VNSettings.new()
	s.text_dir = ProjectSettings.get_setting("visual_novel/text_dir", s.text_dir)
	s.default_locale = ProjectSettings.get_setting("visual_novel/default_locale", s.default_locale)
	s.fallback_locale = ProjectSettings.get_setting("visual_novel/fallback_locale", s.fallback_locale)
	return s
