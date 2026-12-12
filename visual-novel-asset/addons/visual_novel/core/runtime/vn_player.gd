class_name VNPlayer
extends Control
## Drop-in плеер: добавь ноду VNPlayer в сцену, укажи story (.tres) — и F5.
## Диалоговое окно по центру (уже), спрайты — маленькие портреты слева/справа от него.
## Пусто = скрыто/тишина. ЛКМ/Space — далее, 1–9 — выбор, R — заново, M — звук, A — авто.

signal scene_entered(scene: VNSceneData)
signal line_shown(speaker: String, text: String)
signal choices_shown(options: Array)
signal novel_finished

@export var story: VNGraphData
@export var settings: VNSettings
@export var autostart: bool = true
@export var chars_per_second: float = 45.0
@export var auto_mode: bool = false
@export var auto_delay: float = 1.8

# --- Крутилки компоновки (доли экрана) ---
@export var panel_left: float = 0.18      # левая граница диалогового окна
@export var panel_right: float = 0.82     # правая граница (уже = сузить окно)
@export var portrait_height: float = 0.40 # высота портретов (доля экрана)
@export var portrait_width: float = 0.145 # ширина портретов (доля экрана)

var _bank: VNTextBank
var _runner: VNNovelRunner
var _locales: Array = []
var _typing := false
var _has_choices := false
var _type_tween: Tween
var _auto_token := 0
var _last_bg: Texture2D

var _bg: TextureRect
var _hero: TextureRect
var _partner: TextureRect
var _music: AudioStreamPlayer
var _speaker: Label
var _text: Label
var _choices: VBoxContainer
var _hint: Label
var _locale_box: OptionButton
var _mute_btn: Button
var _auto_btn: CheckButton
var _finish_box: PanelContainer
var _finish_label: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if settings == null:
		settings = VNSettings.from_project()
	_bank = VNTextBank.new(VNTxtTextProvider.new())
	_bank.setup(settings)
	_runner = VNNovelRunner.new(story, _bank)
	_runner.scene_entered.connect(_on_scene_entered)
	_runner.line_shown.connect(_on_line_shown)
	_runner.choices_shown.connect(_on_choices_shown)
	_runner.novel_finished.connect(_on_novel_finished)
	_build_ui()
	if autostart:
		start()

# --- Публичный API ---

func start() -> void:
	if story == null:
		_finish_label.text = "Укажите story (.tres) в Инспекторе"
		_finish_box.visible = true
		return
	_runner.start()

func advance() -> void:
	_runner.advance()

func choose(index: int) -> void:
	_runner.choose(index)

func restart() -> void:
	if story == null:
		return
	_finish_box.visible = false
	_runner.restart()

func set_locale(locale: String) -> void:
	_runner.set_locale(locale)

# --- UI ---

func _build_ui() -> void:
	_bg = TextureRect.new()
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)

	# Портреты по бокам от диалогового окна, у нижнего края
	_hero = _make_sprite(0.02, 0.02 + portrait_width)
	_partner = _make_sprite(1.0 - 0.02 - portrait_width, 1.0 - 0.02)

	_music = AudioStreamPlayer.new()
	add_child(_music)

	var top := HBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	top.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	top.offset_left = -340; top.offset_right = -12
	top.offset_top = 12; top.offset_bottom = 48
	_mute_btn = Button.new()
	_mute_btn.toggle_mode = true
	_mute_btn.text = "Звук: вкл"
	_mute_btn.toggled.connect(_set_muted)
	top.add_child(_mute_btn)
	_auto_btn = CheckButton.new()
	_auto_btn.text = "Авто"
	_auto_btn.button_pressed = auto_mode
	_auto_btn.toggled.connect(func(on): auto_mode = on; _schedule_auto())
	top.add_child(_auto_btn)
	_locale_box = OptionButton.new()
	_locales = _bank.get_locales()
	for lang in _locales:
		_locale_box.add_item(String(lang))
	var idx := _locales.find(_bank.locale)
	if idx >= 0:
		_locale_box.select(idx)
	_locale_box.item_selected.connect(
		func(i): set_locale(String(_locales[i])))
	top.add_child(_locale_box)
	add_child(top)

	# Диалоговое окно: уже, по центру, растёт вверх от нижнего края
	var panel := PanelContainer.new()
	panel.anchor_left = panel_left
	panel.anchor_right = panel_right
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 0; panel.offset_right = 0
	panel.offset_top = 0; panel.offset_bottom = -16
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.15, 0.93)
	sb.border_color = Color(0.35, 0.62, 1.0, 0.85)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 18; sb.content_margin_right = 18
	sb.content_margin_top = 12; sb.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", sb)
	panel.gui_input.connect(_on_panel_input)
	add_child(panel)

	var vbox := VBoxContainer.new()
	panel.add_child(vbox)
	_speaker = Label.new()
	_speaker.add_theme_color_override("font_color", Color(1.0, 0.78, 0.3))
	_speaker.add_theme_font_size_override("font_size", 22)
	vbox.add_child(_speaker)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_text.custom_minimum_size = Vector2(0, 96)
	_text.add_theme_font_size_override("font_size", 19)
	vbox.add_child(_text)
	_choices = VBoxContainer.new()
	vbox.add_child(_choices)
	_hint = Label.new()
	_hint.modulate = Color(1, 1, 1, 0.55)
	vbox.add_child(_hint)

	_finish_box = PanelContainer.new()
	_finish_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_finish_box.visible = false
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0.02, 0.03, 0.07, 0.88)
	_finish_box.add_theme_stylebox_override("panel", fsb)
	var center := CenterContainer.new()
	_finish_box.add_child(center)
	var fv := VBoxContainer.new()
	fv.add_theme_constant_override("separation", 18)
	center.add_child(fv)
	_finish_label = Label.new()
	_finish_label.text = "Конец истории"
	_finish_label.add_theme_font_size_override("font_size", 36)
	_finish_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fv.add_child(_finish_label)
	var again := Button.new()
	again.text = "Начать заново  (R)"
	again.pressed.connect(restart)
	fv.add_child(again)
	add_child(_finish_box)

## Маленький портрет у нижнего края, слева или справа от окна.
func _make_sprite(l: float, r: float) -> TextureRect:
	var t := TextureRect.new()
	t.anchor_left = l; t.anchor_right = r
	t.anchor_top = 1.0 - portrait_height
	t.anchor_bottom = 1.0
	t.offset_left = 0; t.offset_right = 0
	t.offset_top = 0; t.offset_bottom = -16
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)
	return t

# --- Сигналы раннера ---

func _on_scene_entered(scene: VNSceneData) -> void:
	scene_entered.emit(scene)
	if scene.background != _last_bg:
		_last_bg = scene.background
		_bg.texture = scene.background
		_bg.modulate = Color(1, 1, 1, 0)
		create_tween().tween_property(_bg, "modulate", Color.WHITE, 0.3)
	_hero.texture = scene.hero_sprite
	_hero.visible = scene.hero_sprite != null
	_partner.texture = scene.partner_sprite
	_partner.visible = scene.partner_sprite != null
	if scene.music == null:
		_music.stop()                      # зловещая тишина
	elif _music.stream != scene.music:
		_music.stream = scene.music
		_music.play()

func _on_line_shown(speaker: String, text: String) -> void:
	line_shown.emit(speaker, text)
	_speaker.text = speaker
	_speaker.visible = speaker != ""
	_text.text = text
	_text.visible = text != ""
	if _type_tween != null:
		_type_tween.kill()
	var total := _text.get_total_character_count()
	if total > 0 and chars_per_second > 0.0:
		_typing = true
		_text.visible_characters = 0
		_type_tween = create_tween()
		_type_tween.tween_property(_text, "visible_characters", total,
			float(total) / chars_per_second)
		_type_tween.finished.connect(func(): _typing = false; _schedule_auto())
	else:
		_text.visible_characters = -1
		_typing = false
		_schedule_auto()

func _on_choices_shown(options: Array) -> void:
	choices_shown.emit(options)
	_auto_token += 1                      # выборы ждут игрока, авто-режим молчит
	_has_choices = not options.is_empty()
	for c in _choices.get_children():
		_choices.remove_child(c)
		c.queue_free()
	for i in options.size():
		var b := Button.new()
		b.text = "%d. %s" % [i + 1, String(options[i])]
		b.pressed.connect(_on_choice.bind(i))
		_choices.add_child(b)
	_hint.text = "Клавиши 1–9 — выбор" if _has_choices \
		else "ЛКМ / Space — далее · R — заново · M — звук"

func _on_novel_finished() -> void:
	_auto_token += 1
	_finish_label.text = "Конец истории"
	_finish_box.visible = true
	novel_finished.emit()

func _on_choice(index: int) -> void:
	_runner.choose(index)

# --- Ввод ---

func _on_panel_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		_try_advance()

func _try_advance() -> void:
	if _typing:
		if _type_tween != null:
			_type_tween.kill()
		_text.visible_characters = -1
		_typing = false
		_schedule_auto()
	elif not _has_choices and not _runner.is_finished():
		_runner.advance()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo:
		return
	if event.keycode >= KEY_1 and event.keycode <= KEY_9:
		choose(event.keycode - KEY_1)
		return
	match event.keycode:
		KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
			_try_advance()
		KEY_R:
			restart()
		KEY_M:
			_set_muted(not _mute_btn.button_pressed)
		KEY_A:
			_auto_btn.button_pressed = not auto_mode
			auto_mode = _auto_btn.button_pressed
			_schedule_auto()

func _set_muted(muted: bool) -> void:
	_mute_btn.button_pressed = muted
	_mute_btn.text = "Звук: выкл" if muted else "Звук: вкл"
	_music.stream_paused = muted

func _schedule_auto() -> void:
	_auto_token += 1
	var token := _auto_token
	get_tree().create_timer(auto_delay).timeout.connect(func():
		if token == _auto_token and auto_mode and not _typing \
				and not _has_choices and not _runner.is_finished():
			_runner.advance())
