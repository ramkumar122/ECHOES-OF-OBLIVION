extends RefCounted
## Chapter text JSON loader: sequences (subtitle lines) and readables. Bad entries are dropped with a warning.

const Quest := preload("res://scripts/quests/quest.gd")

static func load_text(path: String) -> Dictionary:
	var out := {"sequences": {}, "readables": {}}
	var d = Quest.read_json(path)
	if not d is Dictionary:
		return out
	var seqs = d.get("sequences", {})
	for id in (seqs if seqs is Dictionary else {}):
		var lines := []
		for l in (seqs[id] if seqs[id] is Array else []):
			if l is Dictionary and l.get("text") is String:
				var dur = l.get("duration", 2.0)
				lines.append({"speaker": str(l.get("speaker", "")), "text": l.text, "duration": float(dur) if (dur is float or dur is int) and dur > 0 else 2.0})
			else:
				push_warning("%s: bad line in sequence %s" % [path, id])
		if not lines.is_empty():
			out.sequences[id] = lines
	var rd = d.get("readables", {})
	for id in (rd if rd is Dictionary else {}):
		var r = rd[id]
		if r is Dictionary and r.get("title") is String and r.get("body") is String:
			out.readables[id] = {"title": r.title, "body": r.body, "flag": str(r.get("flag", ""))}
		else:
			push_warning("%s: bad readable %s" % [path, id])
	return out
