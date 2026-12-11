@tool
class_name VNGraphNodeView
extends GraphNode
## Визуальная обёртка. Ничего не хранит — рисует data, ключи -> текст через bank.

const PORT_TYPE := 0
const PORT_COLOR := Color(0.65, 0.8, 1.0)

var data: VNNodeData
var bank: VNTextBank

func setup(p_data: VNNodeData, p_bank: VNTextBank = null) -> void:
	if p_data == null:
		push_error("VN: нода без данных")
		return
	if data != null and data.changed.is_connected(refresh):
		data.changed.disconnect(refresh)
	data = p_data
	bank = p_bank
	name = String(data.id)  # GraphEdit соединяет ноды по имени
	if not data.changed.is_connected(refresh):
		data.changed.connect(refresh)
	if not position_offset_changed.is_connected(_on_moved):
		position_offset_changed.connect(_on_moved)
	refresh()

func refresh() -> void:
	if data == null:
		return
	title = "%s  ·  %s" % [data.get_display_name(), data.id]
	position_offset = data.position
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var rows := data.get_rows(bank)
	if rows.is_empty():
		rows.append({"text": "(пусто)", "input": true, "output": false})
	var slot := 0
	for row in rows:
		var label := Label.new()
		label.text = str(row.get("text", ""))
		add_child(label)
		set_slot(slot,
			bool(row.get("input", false)), PORT_TYPE, PORT_COLOR,
			bool(row.get("output", false)), PORT_TYPE, PORT_COLOR)
		slot += 1

func _on_moved() -> void:
	if data != null:
		data.position = position_offset
