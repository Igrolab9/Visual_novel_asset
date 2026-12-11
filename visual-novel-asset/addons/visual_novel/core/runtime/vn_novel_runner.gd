class_name VNNovelRunner
extends RefCounted
## Headless-интерпретатор графа. Не знает про UI (SRP) — только сигналы и команды.
## Все переходы безопасны: пустой граф, висячая стрелка, невалидный выбор = мягкий финал.

signal scene_entered(scene: VNSceneData)
signal line_shown(speaker: String, text: String)
signal choices_shown(options: Array)
signal novel_finished

var _graph: VNGraphData
var _bank: VNTextBank
var _current_id: StringName = &""
var _finished := false

func _init(graph: VNGraphData, bank: VNTextBank) -> void:
	_graph = graph
	_bank = bank

func start() -> void:
	_finished = false
	_current_id = _graph.start_id if _graph != null else &""
	_enter_current()

func restart() -> void:
	start()

func is_finished() -> bool:
	return _finished

func current_scene() -> VNSceneData:
	if _graph == null:
		return null
	return _graph.get_node_data(_current_id) as VNSceneData

## «Дальше»: если есть выборы — ждём choose(); финал или тупик — конец.
func advance() -> void:
	if _finished:
		return
	var scene := current_scene()
	if scene == null:
		_finish()
		return
	if not scene.choice_keys.is_empty():
		return
	if scene.is_ending:
		_finish()
		return
	_goto(_graph.get_next(_current_id, 0))

func choose(index: int) -> void:
	if _finished:
		return
	var scene := current_scene()
	if scene == null:
		_finish()
		return
	if index < 0 or index >= scene.choice_keys.size():
		return
	_goto(_graph.get_next(_current_id, index))

## Смена языка на лету: переизлучаем тексты БЕЗ повторного входа (музыка не рестартует).
func set_locale(locale: String) -> void:
	if _bank != null:
		_bank.locale = locale
	var scene := current_scene()
	if scene != null and not _finished:
		_emit_texts(scene)

func _goto(next_id: StringName) -> void:
	if next_id == &"":
		_finish()
		return
	_current_id = next_id
	_enter_current()

func _enter_current() -> void:
	var scene := current_scene()
	if scene == null:
		_finish()
		return
	scene_entered.emit(scene)
	_emit_texts(scene)

func _emit_texts(scene: VNSceneData) -> void:
	line_shown.emit(
		VNNodeData.resolve_text(_bank, scene.speaker_key),
		VNNodeData.resolve_text(_bank, scene.text_key))
	var options: Array = []
	if not scene.is_ending:
		for key in scene.choice_keys:
			options.append(VNNodeData.resolve_text(_bank, key))
	choices_shown.emit(options)

func _finish() -> void:
	if _finished:
		return
	_finished = true
	novel_finished.emit()
