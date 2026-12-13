@tool
extends EditorPlugin
## Visual Novel Kit: панель "Novel Graph". Интерфейс локализуется через VNLocale.

const AUTOSAVE_RES := "user://vn_autosave.tres"
const AUTOSAVE_META := "user://vn_autosave.json"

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
var _views: Dictionary = {}

var _undo: Array = []
var _redo: Array = []
var _dirty := false
var _issues: Array = []
var _autosave_timer: Timer
var _restore_dialog: ConfirmationDialog
var _report: Window
var _report_list: ItemList
var _export_plugin: EditorExportPlugin
var _ui_buttons: Dictionary = {}
var _type_buttons: Array = []
var _close_btn: Button

func _enter_tree() -> void:
	_register_settings()
	_settings = VNSettings.from_project()
	VNLocale.set_locale(_settings.default_locale)
	_bank = VNTextBank.new(VNTxtTextProvider.new())
	_bank.setup(_settings)

	_export_plugin = preload("editor/vn_export_plugin.gd").new()
	add_export_plugin(_export_plugin)

	_panel = VBoxContainer.new()
	var toolbar := HBoxContainer.new()
	_panel.add_child(toolbar)

	_graph_edit = GraphEdit.new()
	_graph_edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_graph_edit.right_disconnects = true
	_panel.add_child(_graph_edit)
	_panel_btn = add_control_to_bottom_panel(_panel, "Novel Graph")

	_add_button(toolbar, "new", _on_new)
	_add_button(toolbar, "open", func(): _show_dialog(false))
	_add_button(toolbar, "save", _on_save)
	toolbar.add_child(VSeparator.new())
	for type in VNNodeRegistry.get_types():
		_add_type_button(toolbar, type)
	_add_button(toolbar, "delete", _delete_selected)
	_add_button(toolbar, "validate", _run_validation)
	toolbar.add_child(VSeparator.new())
	_locale_box = OptionButton.new()
	_locale_box.item_selected.connect(_on_locale_selected)
	toolbar.add_child(_locale_box)
	_add_button(toolbar, "reload_texts", _on_reload_texts)

	_dialog = EditorFileDialog.new()
	_dialog.access = EditorFileDialog.ACCESS_RESOURCES
	_dialog.filters = PackedStringArray(["*.tres ; Graph"])
	_dialog.file_selected.connect(_on_file_selected)
	_panel.add_child(_dialog)

	_autosave_timer = Timer.new()
	_autosave_timer.wait_time = 2.0
	_autosave_timer.one_shot = true
	_autosave_timer.timeout.connect(_write_autosave)
	add_child(_autosave_timer)

	_restore_dialog = ConfirmationDialog.new()
	_restore_dialog.title = "Visual Novel Kit"
	_restore_dialog.confirmed.connect(_restore_autosave)
	_restore_dialog.canceled.connect(_discard_autosave)
	_panel.add_child(_restore_dialog)

	_report = Window.new()
	_report.size = Vector2i(620, 420)
	_report.visible = false
	_report.transient = true
	_report.exclusive = false
	_report.close_requested.connect(func(): _report.hide())
	var rv := VBoxContainer.new()
	rv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_report.add_child(rv)
	_report_list = ItemList.new()
	_report_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_report_list.item_activated.connect(_on_issue_activated)
	rv.add_child(_report_list)
	_close_btn = Button.new()
	_close_btn.pressed.connect(func(): _report.hide())
	rv.add_child(_close_btn)
	_panel.add_child(_report)
	_report.hide()

	_graph_edit.connection_request.connect(_on_connection_request)
	_graph_edit.disconnection_request.connect(_on_disconnection_request)
	_graph_edit.node_selected.connect(_on_node_selected)
	_graph_edit.delete_nodes_request.connect(_on_delete_nodes_request)
	_graph_edit.gui_input.connect(_on_graph_gui_input)

	_refresh_locale_box()
	_refresh_ui_texts()
	_on_new()
	_check_autosave()

func _exit_tree() -> void:
	if _export_plugin != null:
		remove_export_plugin(_export_plugin)
	if _dirty:
		_write_autosave()
	remove_control_from_bottom_panel(_panel)
	_panel.queue_free()

# --- Локализация интерфейса ---

func _refresh_ui_texts() -> void:
	for key in _ui_buttons:
		_ui_buttons[key].text = VNLocale.t(key)
	for tb in _type_buttons:
		tb.btn.text = "+ " + VNNodeRegistry.get_title(tb.type)
	_restore_dialog.dialog_text = VNLocale.t("restore_text")
	_report.title = VNLocale.t("report_title")
	_close_btn.text = VNLocale.t("close")
	_update_title()

# --- Настройки / тексты ---

func _register_settings() -> void:
	_add_setting("visual_novel/text_dir", "res://dialogue")
	_add_setting("visual_novel/default_locale", "ru")
	_add_setting("visual_novel/fallback_locale", "en")

func _add_setting(name: String, value: Variant) -> void:
	if not ProjectSettings.has_setting(name):
		ProjectSettings.set_setting(name, value)
	ProjectSettings.set_initial_value(name, value)
	ProjectSettings.add_property_info({"name": name, "type": typeof(value)})

func _refresh_locale_box() -> void:
	_locales = _bank.get_locales()
	_locale_box.clear()
	for lang in _locales:
		_locale_box.add_item(String(lang))
	var idx := _locales.find(_bank.locale)
	if idx >= 0:
		_locale_box.select(idx)

func _on_locale_selected(index: int) -> void:
	var l := String(_locales[index])
	_bank.locale = l
	VNLocale.set_locale(l)
	_refresh_ui_texts()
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
		view.start_id = _graph.start_id
		view.refresh()

# --- Кнопки / граф ---

func _add_button(toolbar: HBoxContainer, key: String, handler: Callable) -> void:
	var button := Button.new()
	button.text = VNLocale.t(key)
	button.pressed.connect(handler)
	toolbar.add_child(button)
	_ui_buttons[key] = button

func _add_type_button(toolbar: HBoxContainer, type: StringName) -> void:
	var button := Button.new()
	button.text = "+ " + VNNodeRegistry.get_title(type)
	button.pressed.connect(func(): _add_node(type))
	toolbar.add_child(button)
	_type_buttons.append({"btn": button, "type": type})

func _on_new() -> void:
	_graph = VNGraphData.new()
	_path = ""
	_undo.clear(); _redo.clear()
	_rebuild()
	_add_node(&"scene")
	_dirty = false
	_update_title()

func _add_node(type: StringName) -> void:
	var data := VNNodeRegistry.create(type)
	if data == null:
		return
	_push_undo()
	data.position = (_graph_edit.scroll_offset + Vector2(120, 80)
		+ Vector2(_graph.nodes.size() % 5, _graph.nodes.size() % 5) * 40.0) / _graph_edit.zoom
	_graph.add_node(data)
	_create_view(data)
	_mark_dirty()

func _create_view(data: VNNodeData) -> void:
	if data == null:
		return
	var view := VNGraphNodeView.new()
	_graph_edit.add_child(view)
	view.start_id = _graph.start_id
	view.setup(data, _bank)
	if not data.changed.is_connected(_mark_dirty):
		data.changed.connect(_mark_dirty)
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
	_apply_issue_marks()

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
		_push_undo()
		_graph_edit.connect_node(from_node, from_port, to_node, 0)
		_mark_dirty()

func _on_disconnection_request(from_node: StringName, from_port: int,
		to_node: StringName, to_port: int) -> void:
	_push_undo()
	_graph.disconnect_output(from_node, from_port)
	_graph_edit.disconnect_node(from_node, from_port, to_node, to_port)
	_mark_dirty()

func _on_node_selected(node: Node) -> void:
	var view := node as VNGraphNodeView
	if view != null and view.data != null:
		_push_undo()
		view.refresh()
		EditorInterface.edit_resource(view.data)

# --- Выделение / удаление / дублирование ---

func _selected_ids() -> Array:
	var ids: Array = []
	for id in _views:
		var view: VNGraphNodeView = _views[id]
		if view != null and view.selected:
			ids.append(id)
	return ids

func _on_delete_nodes_request(nodes: Array = []) -> void:
	if nodes.is_empty():
		_delete_selected()
	else:
		_delete_ids(nodes)

func _on_graph_gui_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.ctrl_pressed:
		match event.keycode:
			KEY_Z:
				if event.shift_pressed: _do_redo()
				else: _do_undo()
				_graph_edit.accept_event(); return
			KEY_Y:
				_do_redo(); _graph_edit.accept_event(); return
			KEY_D:
				_duplicate_selected(); _graph_edit.accept_event(); return
	if event.keycode == KEY_DELETE or event.keycode == KEY_BACKSPACE:
		_delete_selected()
		_graph_edit.accept_event()

func _delete_selected() -> void:
	var ids := _selected_ids()
	if ids.is_empty():
		push_warning(VNLocale.t("select_node_first"))
		return
	_delete_ids(ids)

func _delete_ids(ids: Array) -> void:
	_push_undo()
	for id in ids:
		_graph.remove_node(StringName(id))
	if _graph.start_id == &"" and not _graph.nodes.is_empty():
		_graph.start_id = StringName(_graph.nodes.keys()[0])
	_rebuild()
	_mark_dirty()

func _duplicate_selected() -> void:
	var ids := _selected_ids()
	if ids.is_empty():
		push_warning(VNLocale.t("select_to_duplicate"))
		return
	_push_undo()
	for id in ids:
		var src := _graph.get_node_data(StringName(id))
		if src == null:
			continue
		var copy := _copy_data(src, false)
		copy.position = src.position + Vector2(48, 48)
		_graph.add_node(copy)
	_rebuild()
	_mark_dirty()

func _copy_data(src: VNNodeData, keep_id: bool = true) -> VNNodeData:
	var c := src.duplicate() as VNNodeData
	if not keep_id:
		c.id = &""
	if c is VNSceneData and src is VNSceneData:
		var cs := c as VNSceneData
		var ss := src as VNSceneData
		cs.choice_keys = ss.choice_keys.duplicate()
		cs.set_variables = ss.set_variables.duplicate()
		cs.choice_conditions = ss.choice_conditions.duplicate()
	return c

# --- Undo / Redo ---

func _snapshot() -> Dictionary:
	var nodes := {}
	for id in _graph.nodes:
		nodes[id] = _copy_data(_graph.nodes[id], true)
	return {
		"nodes": nodes,
		"connections": _graph.connections.duplicate(true),
		"start_id": _graph.start_id,
		"next_id": _graph.next_id,
	}

func _restore_snapshot(snap: Dictionary) -> void:
	_graph = VNGraphData.new()
	_graph.nodes = snap.nodes
	_graph.connections = snap.connections
	_graph.start_id = snap.start_id
	_graph.next_id = snap.next_id
	_rebuild()
	_mark_dirty()

func _push_undo() -> void:
	_undo.append(_snapshot())
	if _undo.size() > 60:
		_undo.pop_front()
	_redo.clear()

func _do_undo() -> void:
	if _undo.is_empty():
		return
	_redo.append(_snapshot())
	_restore_snapshot(_undo.pop_back())

func _do_redo() -> void:
	if _redo.is_empty():
		return
	_undo.append(_snapshot())
	_restore_snapshot(_redo.pop_back())

# --- Валидатор ---

func _run_validation() -> void:
	_issues = VNValidator.validate(_graph, _bank)
	_report_list.clear()
	if _issues.is_empty():
		_report_list.add_item(VNLocale.t("report_ok"))
	else:
		for it in _issues:
			var prefix := "⛔ " if it.severity == "error" else "⚠ "
			var where := String(it.id) if it.id != &"" else VNLocale.t("graph_word")
			_report_list.add_item(prefix + where + ": " + it.message)
	_apply_issue_marks()
	_report.popup_centered()

func _apply_issue_marks() -> void:
	for view in _views.values():
		view.issue_count = 0
	for it in _issues:
		var view: VNGraphNodeView = _views.get(it.id)
		if view != null:
			view.issue_count += 1
	for view in _views.values():
		view.refresh()

func _on_issue_activated(index: int) -> void:
	if index < 0 or index >= _issues.size():
		return
	_select_node(StringName(_issues[index].id))

func _select_node(id: StringName) -> void:
	var view: VNGraphNodeView = _views.get(id)
	if view == null:
		return
	for v in _views.values():
		v.selected = false
	view.selected = true
	_graph_edit.scroll_offset = view.position_offset - Vector2(120, 80)
	if view.data != null:
		EditorInterface.edit_resource(view.data)

# --- Автосохранение ---

func _mark_dirty() -> void:
	_dirty = true
	_update_title()
	if _autosave_timer != null:
		_autosave_timer.start()

func _write_autosave() -> void:
	if not _dirty or _graph == null:
		return
	if ResourceSaver.save(_graph, AUTOSAVE_RES) != OK:
		return
	var f := FileAccess.open(AUTOSAVE_META, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"path": _path}))
		f.close()

func _check_autosave() -> void:
	if not FileAccess.file_exists(AUTOSAVE_RES) or not FileAccess.file_exists(AUTOSAVE_META):
		return
	var f := FileAccess.open(AUTOSAVE_META, FileAccess.READ)
	if f == null:
		return
	var meta = JSON.parse_string(f.get_as_text())
	f.close()
	if not (meta is Dictionary):
		return
	var orig := String(meta.get("path", ""))
	var auto_t := FileAccess.get_modified_time(AUTOSAVE_RES)
	var orig_t := 0
	if orig != "" and FileAccess.file_exists(orig):
		orig_t = FileAccess.get_modified_time(orig)
	if auto_t > orig_t:
		_restore_dialog.popup_centered()

func _restore_autosave() -> void:
	var res := ResourceLoader.load(AUTOSAVE_RES, "", ResourceLoader.CACHE_MODE_IGNORE)
	if res is VNGraphData:
		_graph = res
		var f := FileAccess.open(AUTOSAVE_META, FileAccess.READ)
		if f != null:
			var meta = JSON.parse_string(f.get_as_text())
			f.close()
			if meta is Dictionary:
				_path = String(meta.get("path", ""))
		_rebuild()
		_dirty = true
		_update_title()

func _discard_autosave() -> void:
	_delete_autosave()

func _delete_autosave() -> void:
	for p in [AUTOSAVE_RES, AUTOSAVE_META]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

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
		_undo.clear(); _redo.clear()
		_rebuild()
		_dirty = false
		_delete_autosave()
		_update_title()
	else:
		push_error(VNLocale.t("open_failed", [path]))

func _save_to(path: String) -> void:
	_path = path
	var err := ResourceSaver.save(_graph, _path)
	if err == OK:
		EditorInterface.get_resource_filesystem().scan()
		_dirty = false
		_delete_autosave()
		_update_title()
	else:
		push_error(VNLocale.t("save_failed", [path, err]))

func _update_title() -> void:
	if _panel_btn != null:
		var star := "*" if _dirty else ""
		_panel_btn.text = "Novel Graph — " + (_path.get_file() if _path != "" else VNLocale.t("unsaved")) + star
