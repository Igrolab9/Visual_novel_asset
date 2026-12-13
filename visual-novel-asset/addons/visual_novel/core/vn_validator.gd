@tool
class_name VNValidator
extends RefCounted
## Проверка графа и ключей. Список проблем: {id, severity, message}.

static func validate(graph: VNGraphData, bank: VNTextBank) -> Array:
	var issues: Array = []
	if graph == null or graph.nodes.is_empty():
		issues.append(_issue(&"", "error", VNLocale.t("val_empty")))
		return issues
	if graph.start_id == &"" or not graph.nodes.has(graph.start_id):
		issues.append(_issue(&"", "error", VNLocale.t("val_no_start")))

	for c in graph.connections:
		var fid := StringName(c.from_id)
		var tid := StringName(c.to_id)
		var port := int(c.from_port)
		if not graph.nodes.has(fid):
			issues.append(_issue(tid, "error", VNLocale.t("val_from_removed")))
			continue
		if not graph.nodes.has(tid):
			issues.append(_issue(fid, "error", VNLocale.t("val_to_removed")))
			continue
		var fn := graph.get_node_data(fid)
		if fn == null or port < 0 or port >= fn.get_output_count():
			issues.append(_issue(fid, "error", VNLocale.t("val_dangling", [port])))

	var reachable := {}
	if graph.nodes.has(graph.start_id):
		var queue: Array = [graph.start_id]
		reachable[graph.start_id] = true
		while not queue.is_empty():
			var cur = queue.pop_front()
			for c in graph.connections:
				if StringName(c.from_id) == cur:
					var t := StringName(c.to_id)
					if graph.nodes.has(t) and not reachable.has(t):
						reachable[t] = true
						queue.append(t)
	for id in graph.nodes:
		if not reachable.has(id):
			issues.append(_issue(id, "warning", VNLocale.t("val_unreachable")))

	var has_ending := false
	for id in graph.nodes:
		var n := graph.get_node_data(id)
		if not (n is VNSceneData):
			continue
		var s := n as VNSceneData
		if s.is_ending:
			has_ending = true
		for key in _keys_of(s):
			if key == "":
				continue
			if bank == null or not bank.has_key(key):
				issues.append(_issue(id, "error", VNLocale.t("val_key_missing", [key])))
			elif bank.provider != null:
				for loc in bank.get_locales():
					if not bank.provider.get_table(loc).has(key):
						issues.append(_issue(id, "warning", VNLocale.t("val_no_translation", [key, loc])))
		if not s.is_ending:
			for p in s.get_output_count():
				if graph.get_next(id, p) == &"":
					issues.append(_issue(id, "warning", VNLocale.t("val_dead_end", [p + 1])))
		if s.choice_conditions.size() > s.choice_keys.size():
			issues.append(_issue(id, "warning", VNLocale.t("val_cond_longer")))
	if not has_ending:
		issues.append(_issue(&"", "warning", VNLocale.t("val_no_ending")))
	return issues

static func _keys_of(s: VNSceneData) -> Array:
	var a: Array = [s.speaker_key, s.text_key]
	a.append_array(s.choice_keys)
	return a

static func _issue(id: StringName, severity: String, message: String) -> Dictionary:
	return {"id": id, "severity": severity, "message": message}
