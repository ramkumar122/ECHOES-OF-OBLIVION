extends "res://tests/lib/test_case.gd"
# CRE-2's real chapter 1 data through GPL-4's loaders, cross-checked against STORY_BIBLE §8 and the lab scene.

const Quest := preload("res://scripts/quests/quest.gd")
const ChapterText := preload("res://scripts/dialogue/chapter_text.gd")
const QUEST := "res://resources/quests/ch01_main.json"
const TEXT := "res://resources/dialogues/ch01.json"
const LAB := "res://scenes/chapters/ch01_lab/ch01_lab.tscn"
const FLAG_KEYS := ["set_flag", "open_flag", "takedown_flag", "spotted_flag", "persist_flag"]

func _bible_flags() -> Dictionary:
	var out := {}
	var s := FileAccess.get_file_as_string("res://STORY_BIBLE.md")
	var sec := s.substr(s.find("## 8. Story flags"))
	sec = sec.substr(0, sec.find("## 9."))
	var re := RegEx.create_from_string("`([a-z][a-z0-9_]*)`")
	for m in re.search_all(sec):
		out[m.get_string(1)] = true
	return out

func _known(flag: String, bible: Dictionary) -> bool:
	return bible.has(flag) or flag.begins_with("pk_") # pk_ = scene-local pickup/drone persistence, not story

func _scene_props(keys: Array) -> Dictionary: # key -> Array of string values in the lab's node exports
	var out := {}
	var re := RegEx.create_from_string('(?m)^(' + "|".join(keys) + ') = "([^"]+)"')
	for m in re.search_all(FileAccess.get_file_as_string(LAB)):
		out[m.get_string(1)] = out.get(m.get_string(1), []) + [m.get_string(2)]
	return out

func test_real_data_loads_without_drops() -> void:
	var q := Quest.load_quest(QUEST)
	check(q.id == "ch01_main" and q.objectives.size() == 13, "quest loads whole (13 objectives)")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TEXT))
	var t := ChapterText.load_text(TEXT)
	check(t.sequences.size() == raw.sequences.size() and t.readables.size() == raw.readables.size(), "no sequence or readable dropped")
	for id in raw.sequences:
		check(t.sequences.get(id, []).size() == raw.sequences[id].size(), "sequence %s keeps every line" % id)

func test_every_flag_is_in_story_bible() -> void:
	var bible := _bible_flags()
	check(bible.has("ch01_awake") and bible.has("ch01_drones_disabled"), "bible flag list parsed")
	var q := Quest.load_quest(QUEST)
	for o in q.objectives:
		check(_known(o.done_flag, bible), "quest done_flag in bible: " + o.done_flag)
		if o.has("counter_flag"):
			check(_known(o.counter_flag, bible), "quest counter_flag in bible: " + o.counter_flag)
	for id in ChapterText.load_text(TEXT).readables:
		var f: String = ChapterText.load_text(TEXT).readables[id].flag
		check(f == "" or _known(f, bible), "readable flag in bible: " + f)
	var props := _scene_props(FLAG_KEYS)
	check(props.get("set_flag", []).size() > 5, "scene flags parsed")
	for k in props:
		for v in props[k]:
			check(_known(v, bible), "lab %s in bible: %s" % [k, v])

func test_level_ids_exist_in_data() -> void:
	var t := ChapterText.load_text(TEXT)
	var props := _scene_props(["dialogue_seq", "readable_id"])
	check(props.get("dialogue_seq", []).size() >= 3 and props.get("readable_id", []).size() >= 3, "scene ids parsed")
	for id in props.get("dialogue_seq", []):
		check(t.sequences.has(id), "lab sequence exists: " + id)
	for id in props.get("readable_id", []):
		check(t.readables.has(id), "lab readable exists: " + id)
	var lab := (load(LAB) as PackedScene).instantiate()
	var q := Quest.load_quest(QUEST)
	check(lab.get_node("HUD").quest_path == QUEST and lab.get_node("HUD").text_path == TEXT, "HUD points at the real files")
	var ids := {}
	for o in q.objectives:
		ids[o.done_flag] = true
	for n in ["StartCheckpoint", "DuctCheckpoint", "HallExitCheckpoint", "WeaponPickup", "CalibrationTerminal", "WardTerminal"]:
		var f: String = lab.get_node(n).set_flag
		check(ids.has(f), "%s flag %s drives a quest objective" % [n, f])
	lab.free()

func test_missing_narrative_files_degrade() -> void:
	check(Quest.load_quest("res://resources/quests/none.json").is_empty(), "missing quest -> empty, no crash")
	check(ChapterText.load_text("res://resources/dialogues/none.json").sequences.is_empty(), "missing text -> empty")
