class_name VNNodeRegistry
extends RefCounted
## Реестр типов нод (OCP): новый тип = новый Resource + строка в TYPES.

const TYPES: Dictionary = {
	&"scene": VNSceneData,
}

static func create(type: StringName) -> VNNodeData:
	var node_script: GDScript = TYPES.get(type)
	if node_script == null:
		push_error("VN: неизвестный тип ноды '%s'" % type)
		return null
	return node_script.new()

static func get_types() -> Array:
	return TYPES.keys()

static func get_title(type: StringName) -> String:
	var sample := create(type)
	return sample.get_display_name() if sample != null else String(type)
