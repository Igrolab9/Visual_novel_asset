@tool
class_name VNGraphData
extends Resource
## Весь граф: сцены + стрелки. Один .tres = одна история. Тексты тут не живут!

@export var nodes: Dictionary = {}      # id -> VNNodeData
@export var connections: Array = []     # {from_id, from_port, to_id}
@export var start_id: StringName = &""
@export var next_id: int = 1

func add_node(data: VNNodeData) -> void:
	if data == null:
		push_error("VN: попытка добавить пустую ноду")
		return
	if data.id == &"":
		data.id = StringName("n%d" % next_id)
		next_id += 1
	nodes[data.id] = data
	if start_id == &"":
		start_id = data.id

func remove_node(id: StringName) -> void:
	nodes.erase(id)
	connections = connections.filter(
		func(c): return c.from_id != id and c.to_id != id)
	if start_id == id:
		start_id = &""

func get_node_data(id: StringName) -> VNNodeData:
	return nodes.get(id)

func can_connect(from_id: StringName, from_port: int, to_id: StringName) -> bool:
	if from_id == to_id or from_port < 0:
		return false
	var from_node := get_node_data(from_id)
	var to_node := get_node_data(to_id)
	if from_node == null or to_node == null:
		return false
	return from_port < from_node.get_output_count()

func connect_nodes(from_id: StringName, from_port: int, to_id: StringName) -> bool:
	if not can_connect(from_id, from_port, to_id):
		return false
	disconnect_output(from_id, from_port)  # у одного выхода — одна стрелка
	connections.append({"from_id": from_id, "from_port": from_port, "to_id": to_id})
	return true

func disconnect_output(from_id: StringName, from_port: int) -> void:
	connections = connections.filter(
		func(c): return not (c.from_id == from_id and c.from_port == from_port))

func get_next(id: StringName, port: int = 0) -> StringName:
	for c in connections:
		if c.from_id == id and c.from_port == port:
			return c.to_id
	return &""
