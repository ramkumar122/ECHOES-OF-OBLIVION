extends RefCounted
## Quest JSON loader (format: ARCHITECTURE.md "Narrative data") and objective tracker. Static, no state.

static func read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_warning("narrative: missing file " + path)
		return null
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(path)) != OK:
		push_warning("narrative: bad JSON in %s line %d" % [path, j.get_error_line()])
		return null
	return j.data

## Returns a normalized quest or {} (with a warning) when anything required is missing or mistyped.
static func load_quest(path: String) -> Dictionary:
	var d = read_json(path)
	if not (d is Dictionary and d.get("id") is String and d.get("objectives") is Array):
		if d != null:
			push_warning("quest %s: needs string id and objectives array" % path)
		return {}
	var out := {"id": d.id, "title": str(d.get("title", "")), "objectives": []}
	for o in d.objectives:
		var ok: bool = o is Dictionary and o.get("id") is String and o.get("text") is String and o.get("done_flag") is String
		var has_c: bool = ok and o.has("counter_flag")
		if ok and (has_c != o.has("target") or (has_c and not (o.counter_flag is String and (o.target is float or o.target is int) and o.target > 0))):
			ok = false
		if not ok:
			push_warning("quest %s: malformed objective %s" % [path, str(o)])
			return {}
		var n := {"id": o.id, "text": o.text, "done_flag": o.done_flag, "optional": o.get("optional", false) == true}
		if has_c:
			n["counter_flag"] = o.counter_flag
			n["target"] = int(o.target)
		out.objectives.append(n)
	return out

## First non-optional objective after the furthest done one; {} when none. get_flag(name, default).
## Progress is monotonic: a later flag implies the earlier beats (skipped, or a scene started without them).
static func current(quest: Dictionary, get_flag: Callable) -> Dictionary:
	var objectives: Array = quest.get("objectives", [])
	var start := 0
	for i in objectives.size():
		if not objectives[i].optional and get_flag.call(objectives[i].done_flag, false):
			start = i + 1
	for i in range(start, objectives.size()):
		if not objectives[i].optional:
			return objectives[i]
	return {}

static func is_complete(quest: Dictionary, get_flag: Callable) -> bool:
	return not quest.is_empty() and current(quest, get_flag).is_empty()

static func objective_text(o: Dictionary, get_flag: Callable) -> String:
	if o.is_empty():
		return ""
	if o.has("counter_flag"):
		return "%s (%d/%d)" % [o.text, int(get_flag.call(o.counter_flag, 0)), o.target]
	return o.text
