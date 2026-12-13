@tool
class_name VNGraphNodeView
extends GraphNode
## Визуальная обёртка ноды: превью, цвета по роли, drop-зоны медиа, метки проблем.

const PORT_TYPE := 0
const PORT_COLOR := Color(0.65, 0.8, 1.0)

var data: VNNodeData
var bank: VNTextBank
var start_id: StringName = &""
var issue_count: int = 0

func setup(p_data: VNNodeData, p_bank: VNTextBank = null) -> void:
	if p_data == null:
		push_error(VNLocale.t("node_no_data"))
		return
	if data != null and data.changed.is_connected(refresh):
		data.changed.disconnect(refresh)
	data = p_data
	bank = p_bank
	name = String(data.id)
	if not data.changed.is_connected(refresh):
		data.changed.connect(refresh)
	if not position_offset_changed.is_connected(_on_moved):
		position_offset_changed.connect(_on_moved)
	refresh()

func refresh() -> void:
	if data == null:
		return
	var role := _role()
	title = "%s  ·  %s" % [data.get_display_name(), data.id]
	if issue_count > 0:
		title += "  ⚠%d" % issue_count
	_apply_title_color(role)
	position_offset = data.position
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var rows := data.get_rows(bank)
	if rows.is_empty():
		rows.append({"text": VNLocale.t("empty_row"), "input": true, "output": false})
	var slot := 0
	for row in rows:
		var label := Label.new()
		label.text = str(row.get("text", ""))
		add_child(label)
		set_slot(slot,
			bool(row.get("input", false)), PORT_TYPE, PORT_COLOR,
			bool(row.get("output", false)), PORT_TYPE, PORT_COLOR)
		slot += 1
	_add_drop_strip()

func _role() -> String:
	if data.id == start_id:
		return "start"
	if data is VNSceneData:
		var s := data as VNSceneData
		if s.is_ending:
			return "ending"
		if not s.choice_keys.is_empty():
			return "choice"
	return "linear"

func _apply_title_color(role: String) -> void:
	var bg := Color(0.16, 0.20, 0.30)
	match role:
		"start": bg = Color(0.13, 0.42, 0.24)
		"choice": bg = Color(0.52, 0.33, 0.10)
		"ending": bg = Color(0.48, 0.14, 0.16)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 8; sb.content_margin_right = 8
	sb.content_margin_top = 4; sb.content_margin_bottom = 4
	if issue_count > 0:
		sb.border_color = Color(1, 0.3, 0.3)
		sb.set_border_width_all(2)
	add_theme_stylebox_override("titlebar", sb)
	add_theme_stylebox_override("titlebar_selected", sb)

func _add_drop_strip() -> void:
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 6)
	for field in ["background", "music", "hero_sprite", "partner_sprite"]:
		var z := DropZone.new()
		z.field = field
		z.view = self
		z.text = _field_label(field)
		z.tooltip_text = VNLocale.t("drop_tip")
		z.mouse_filter = Control.MOUSE_FILTER_STOP
		z.add_theme_font_size_override("font_size", 11)
		z.modulate = Color(0.7, 1, 0.7) if _assigned(field) else Color(1, 1, 1, 0.45)
		strip.add_child(z)
	add_child(strip)

func _field_label(field: String) -> String:
	match field:
		"background": return VNLocale.t("drop_bg")
		"music": return VNLocale.t("drop_music")
		"hero_sprite": return VNLocale.t("drop_hero")
		"partner_sprite": return VNLocale.t("drop_partner")
	return field

func _assigned(field: String) -> bool:
	return data != null and data.get(field) != null

func accepts_drop(field: String, drag: Variant) -> bool:
	for r in _drag_resources(drag):
		if _type_ok(field, r):
			return true
	return false

func apply_drop(field: String, drag: Variant) -> void:
	for r in _drag_resources(drag):
		if _type_ok(field, r):
			data.set(field, r)
			data.emit_changed()
			return

func _type_ok(field: String, r: Resource) -> bool:
	if field == "music":
		return r is AudioStream
	return r is Texture2D

func _drag_resources(drag: Variant) -> Array:
	var out: Array = []
	if drag is Dictionary:
		if drag.has("files"):
			for p in drag["files"]:
				var r := ResourceLoader.load(String(p))
				if r != null:
					out.append(r)
		elif drag.has("resource") and drag["resource"] is Resource:
			out.append(drag["resource"])
	return out

func _on_moved() -> void:
	if data != null:
		data.position = position_offset

class DropZone extends Label:
	var field: String = ""
	var view: VNGraphNodeView = null
	func _can_drop_data(_pos: Vector2, drag: Variant) -> bool:
		return view != null and view.accepts_drop(field, drag)
	func _drop_data(_pos: Vector2, drag: Variant) -> void:
		if view != null:
			view.apply_drop(field, drag)
