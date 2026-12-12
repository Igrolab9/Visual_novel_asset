@tool
class_name VNVariableStore
extends RefCounted
## Blackboard переменных новеллы. apply("x+=1") / check("x>=2").
## Безопасно: неизвестные переменные и битые выражения не роняют игру.

var _vars: Dictionary = {}

func reset() -> void:
	_vars.clear()

func as_dict() -> Dictionary:
	return _vars.duplicate(true)

func load_dict(d: Dictionary) -> void:
	_vars = d.duplicate(true)

func get_var(name: String, default: Variant = null) -> Variant:
	return _vars.get(name, default)

func set_var(name: String, value: Variant) -> void:
	_vars[name] = value

## "name=value", "name+=value", "name-=value". Значение: число, true/false, строка.
func apply(line: String) -> void:
	var s := line.strip_edges()
	if s == "" or s.begins_with("#"):
		return
	var op := ""
	var pos := -1
	for candidate in ["+=", "-=", "="]:
		pos = s.find(candidate)
		if pos > 0:
			op = candidate
			break
	if pos <= 0:
		return
	var name := s.substr(0, pos).strip_edges()
	var rhs := s.substr(pos + op.length()).strip_edges()
	var value := _parse_value(rhs)
	match op:
		"=":
			_vars[name] = value
		"+=":
			_vars[name] = _numeric(_vars.get(name, 0)) + _numeric(value)
		"-=":
			_vars[name] = _numeric(_vars.get(name, 0)) - _numeric(value)

## Условие: "has_key", "friendship>=2", "score==3", "name!=Аня".
func check(expr: String) -> bool:
	var s := s_strip(expr)
	if s == "":
		return true
	# одиночный флаг: "has_key" / "!has_key"
	if not _has_operator(s):
		var negate := s.begins_with("!")
		var name := s.substr(1) if negate else s
		var truth := bool(_vars.get(name, false))
		return (not truth) if negate else truth
	var names := PackedStringArray()
	var values: Array = []
	for key in _vars.keys():
		names.append(String(key))
		values.append(_vars[key])
	var e := Expression.new()
	if e.parse(s, names) != OK:
		return false
	var result = e.execute(values, null, false)
	if e.has_execute_failed():
		return false
	return bool(result)

func s_strip(v: String) -> String:
	return v.strip_edges()

func _has_operator(s: String) -> bool:
	for op in [">=", "<=", "==", "!=", ">", "<", " and ", " or ", "+", "-", "*", "/"]:
		if s.find(op) >= 0:
			return true
	return false

func _parse_value(rhs: String) -> Variant:
	if rhs == "true":
		return true
	if rhs == "false":
		return false
	if rhs.is_valid_int():
		return rhs.to_int()
	if rhs.is_valid_float():
		return rhs.to_float()
	if rhs.begins_with("\"") and rhs.ends_with("\"") and rhs.length() >= 2:
		return rhs.substr(1, rhs.length() - 2)
	# иначе — выражение над текущими переменными
	var names := PackedStringArray()
	var values: Array = []
	for key in _vars.keys():
		names.append(String(key))
		values.append(_vars[key])
	var e := Expression.new()
	if e.parse(rhs, names) == OK:
		var r = e.execute(values, null, false)
		if not e.has_execute_failed():
			return r
	return rhs

func _numeric(v: Variant) -> float:
	if v is int or v is float:
		return float(v)
	if v is bool:
		return 1.0 if v else 0.0
	if v is String and v.is_valid_float():
		return v.to_float()
	return 0.0
