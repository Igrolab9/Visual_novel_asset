class_name VNNovelRunner
extends RefCounted
## Headless-интерпретатор графа. choices_shown: Array {index, text, enabled}.

signal scene_entered(scene: VNSceneData)
signal line_shown(speaker: String, text: String)
signal choices_shown(options: Array)
signal novel_finished

var _graph: VNGraphData
var _bank: VNTextBank
var _current_id: StringName = &""
var _finished := false
var _vars := VNVariableStore.new()
var _active: Array = []

func _init(graph: VNGraphData, bank: VNTextBank) -> void:
	_graph = graph
	_bank = bank

func variables() -> VNVariableStore:
	return _vars

func current_id() -> StringName:
	return _current_id

func start() -> void:
	_finished = false
	_vars.reset()
	_current_id = _graph.start_id if _graph != null else &""
	_enter_current()

## Восстановление из сейва: переменные подставляем, set_variables НЕ применяем повторно.
func resume(scene_id: StringName, vars: Dictionary) -> void:
	_finished = false
	_vars.load_dict(vars)
	_current_id = scene_id
	_enter_current(false)

func restart() -> void:
	start()

func is_finished() -> bool:
	return _finished

func current_scene() -> VNSceneData:
	if _graph == null:
		return null
	return _graph.get_node_data(_current_id) as VNSceneData

func advance() -> void:
	if _finished:
		return
	var scene := current_scene()
	if scene == null:
		_finish()
		return
	if not _active.is_empty():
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
	if not _active.has(index):
		return
	_goto(_graph.get_next(_current_id, index))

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

func _enter_current(apply_vars: bool = true) -> void:
	var scene := current_scene()
	if scene == null:
		_finish()
		return
	if apply_vars:
		for line in scene.set_variables:
			_vars.apply(line)
	scene_entered.emit(scene)
	_emit_texts(scene)

func _emit_texts(scene: VNSceneData) -> void:
	line_shown.emit(
		VNNodeData.resolve_text(_bank, scene.speaker_key),
		VNNodeData.resolve_text(_bank, scene.text_key))
	_active.clear()
	var options: Array = []
	if not scene.is_ending:
		for i in scene.choice_keys.size():
			var cond := ""
			if i < scene.choice_conditions.size():
				cond = scene.choice_conditions[i]
			var enabled := cond.strip_edges() == "" or _vars.check(cond)
			if enabled:
				_active.append(i)
			options.append({
				"index": i,
				"text": VNNodeData.resolve_text(_bank, scene.choice_keys[i]),
				"enabled": enabled,
			})
	choices_shown.emit(options)

func _finish() -> void:
	if _finished:
		return
	_finished = true
	novel_finished.emit()
