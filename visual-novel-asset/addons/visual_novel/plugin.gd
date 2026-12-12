@tool
extends EditorPlugin
## Visual Novel Kit: панель "Novel Graph".
## Тексты из res://dialogue/text_*.txt (путь настраивается в visual_novel/*).

var _panel: VBoxContainer
var _panel_btn: Button
var _graph_edit: GraphEdit
var _dialog: EditorFileDialog
var _dialog_saving := false
var _locale_box: OptionButton
var _locales: Array = []

var _settings: VNSettings
var _bank: VNTextBank
var _graph: VNGraphData
var _path := ""
var _views: Dictionary = {}  # id -> VNGraphNodeView

func _enter_tree() -> void:
	_register_settings()
	_settings = VNSettings.from_project()
	_bank = VNTextBank.new(VNTxtTextProvider.new())
	_bank.setup(_settings)

	_panel = VBoxContainer.new()
	var toolbar := HBoxContainer.new()
	_panel.add_child(toolbar)

	_graph_edit = GraphEdit.new()
	_graph_edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_graph_edit.right_disconnects = true
	_panel.add_child(_graph_edit)
	_panel_btn = add_control_to_bottom_panel(_panel, "Novel Graph")

	_add_button(toolbar, "Новый", _on_new)
	_add_button(toolbar, "Открыть…", func(): _show_dialog(false))
	_add_button(toolbar, "Сохранить", _on_save)
	toolbar.add_child(VSeparator.new())
	for type in VNNodeRegistry.get_types():
		_add_type_button(toolbar, type)
	_add_button(toolbar, "Удалить", _delete_selected)
	toolbar.add_child(VSeparator.new())
	_locale_box = OptionButton.new()
	_locale_box.item_selected.connect(_on_locale_selected)
	toolbar.add_child(_locale_box)
	_add_button(toolbar, "⟳ Тексты", _on_reload_texts)

	_dialog = EditorFileDialog.new()
	_dialog.access = EditorFileDialog.ACCESS_RESOURCES
	_dialog.filters = PackedStringArray(["*.tres ; Граф новеллы"])
	_dialog.file_selected.connect(_on_file_selected)
	_panel.add_child(_dialog)

	_graph_edit.connection_request.connect(_on_connection_request)
	_graph_edit.disconnection_request.connect(_on_disconnection_request)
	_graph_edit.node_selected.connect(_on_node_selected)
	_graph_edit.delete_nodes_request.connect(_on_delete_nodes_request)
	_graph_edit.gui_input.connect(_on_graph_gui_input)

	_refresh_locale_box()
	_on_new()

func _exit_tree() -> void:
	remove_control_from_bottom_panel(_panel)
	_panel.queue_free()

# --- Настройки проекта ---

func _register_settings() -> void:
	_add_setting("visual_novel/text_dir", "res://dialogue")
	_add_setting("visual_novel/default_locale", "ru")
	_add_setting("visual_novel/fallback_locale", "en")

func _add_setting(name: String, value: Variant) -> void:
	if not ProjectSettings.has_setting(name):
		ProjectSettings.set_setting(name, value)
	ProjectSettings.set_initial_value(name, value)
	ProjectSettings.add_property_info({"name": name, "type": typeof(value)})

# --- Тексты ---

func _refresh_locale_box() -> void:
	_locales = _bank.get_locales()
	_locale_box.clear()
	for lang in _locales:
		_locale_box.add_item(String(lang))
	var idx := _locales.find(_bank.locale)
	if idx >= 0:
		_locale_box.select(idx)

func _on_locale_selected(index: int) -> void:
	_bank.locale = String(_locales[index])
	_refresh_views()

func _on_reload_texts() -> void:
	var current := _bank.locale
	_settings = VNSettings.from_project()
	_bank.setup(_settings)
	if _bank.get_locales().has(current):
		_bank.locale = current
	_refresh_locale_box()
	_refresh_views()

func _refresh_views() -> void:
	for view in _views.values():
		view.refresh()

# --- Граф ---

func _add_button(toolbar: HBoxContainer, text: String, handler: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.pressed.connect(handler)
	toolbar.add_child(button)

func _add_type_button(toolbar: HBoxContainer, type: StringName) -> void:
	_add_button(toolbar, "+ " + VNNodeRegistry.get_title(type), func(): _add_node(type))

func _on_new() -> void:
	_graph = VNGraphData.new()
	_path = ""
	_rebuild()
	_add_node(&"scene")
	_update_title()

func _add_node(type: StringName) -> void:
	var data := VNNodeRegistry.create(type)
	if data == null:
		return
	data.position = (_graph_edit.scroll_offset + Vector2(120, 80)
		+ Vector2(_graph.nodes.size() % 5, _graph.nodes.size() % 5) * 40.0) / _graph_edit.zoom
	_graph.add_node(data)
	_create_view(data)

func _create_view(data: VNNodeData) -> void:
	if data == null:
		return
	var view := VNGraphNodeView.new()
	_graph_edit.add_child(view)
	view.setup(data, _bank)
	_views[data.id] = view

func _rebuild() -> void:
	_graph_edit.clear_connections()
	for view in _views.values():
		_graph_edit.remove_child(view)
		view.queue_free()
	_views.clear()
	for id in _graph.nodes:
		_create_view(_graph.nodes[id])
	for c in _graph.connections:
		_try_draw_connection(StringName(c.from_id), int(c.from_port), StringName(c.to_id))

func _try_draw_connection(from_id: StringName, from_port: int, to_id: StringName) -> void:
	if not _graph.can_connect(from_id, from_port, to_id):
		return
	var from_view: VNGraphNodeView = _views.get(from_id)
	var to_view: VNGraphNodeView = _views.get(to_id)
	if from_view == null or to_view == null:
		return
	if from_port >= from_view.get_output_port_count() or to_view.get_input_port_count() == 0:
		return
	_graph_edit.connect_node(from_id, from_port, to_id, 0)

func _on_connection_request(from_node: StringName, from_port: int,
		to_node: StringName, _to_port: int) -> void:
	if _graph.connect_nodes(from_node, from_port, to_node):
		_graph_edit.connect_node(from_node, from_port, to_node, 0)

func _on_disconnection_request(from_node: StringName, from_port: int,
		to_node: StringName, to_port: int) -> void:
	_graph.disconnect_output(from_node, from_port)
	_graph_edit.disconnect_node(from_node, from_port, to_node, to_port)

func _on_node_selected(node: Node) -> void:
	var view := node as VNGraphNodeView
	if view != null and view.data != null:
		view.refresh()
		EditorInterface.edit_resource(view.data)

# --- Удаление нод ---

func _on_delete_nodes_request(nodes: Array = []) -> void:
	if nodes.is_empty():
		_delete_selected()
	else:
		_delete_ids(nodes)

func _on_graph_gui_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_DELETE or event.keycode == KEY_BACKSPACE:
			_delete_selected()
			_graph_edit.accept_event()

func _delete_selected() -> void:
	var ids: Array = []
	for id in _views:
		var view: VNGraphNodeView = _views[id]
		if view != null and view.selected:
			ids.append(id)
	if ids.is_empty():
		push_warning("VN: сначала выдели ноду (клик по её заголовку), потом Del или «Удалить»")
		return
	_delete_ids(ids)

func _delete_ids(ids: Array) -> void:
	for id in ids:
		_graph.remove_node(StringName(id))   # связи ноды удаляются вместе с ней
	if _graph.start_id == &"" and not _graph.nodes.is_empty():
		_graph.start_id = StringName(_graph.nodes.keys()[0])
	_rebuild()
	_update_title()

# --- Файлы ---

func _on_save() -> void:
	if _path == "":
		_show_dialog(true)
	else:
		_save_to(_path)

func _show_dialog(saving: bool) -> void:
	_dialog_saving = saving
	_dialog.file_mode = (EditorFileDialog.FILE_MODE_SAVE_FILE if saving
		else EditorFileDialog.FILE_MODE_OPEN_FILE)
	_dialog.popup_centered_ratio(0.5)

func _on_file_selected(path: String) -> void:
	if _dialog_saving:
		_save_to(path)
		return
	var res := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	if res is VNGraphData:
		_graph = res as VNGraphData
		_path = path
		_rebuild()
		_update_title()
	else:
		push_error("VN: не удалось открыть граф из '%s'" % path)

func _save_to(path: String) -> void:
	_path = path
	var err := ResourceSaver.save(_graph, _path)
	if err == OK:
		EditorInterface.get_resource_filesystem().scan()
		_update_title()
	else:
		push_error("VN: не удалось сохранить '%s' (код %d)" % [_path, err])

func _update_title() -> void:
	if _panel_btn != null:
		_panel_btn.text = "Novel Graph — " + (_path.get_file() if _path != "" else "не сохранён")
