extends "res://tests/lib/test_case.gd"

const Quest := preload("res://scripts/quests/quest.gd")
const ChapterText := preload("res://scripts/dialogue/chapter_text.gd")
const FX := "res://tests/fixtures/gpl4_"

func _flags(d: Dictionary) -> Callable:
	return func(n, default = false): return d.get(n, default)

func test_current_objective_order_and_optional() -> void:
	var q := Quest.load_quest(FX + "quest.json")
	check(q.id == "fx" and q.objectives.size() == 4, "fixture loads")
	check(Quest.current(q, _flags({})).id == "a", "first undone")
	check(Quest.current(q, _flags({"fx_a": true})).id == "c", "optional skipped")
	check(Quest.current(q, _flags({"fx_a": true, "fx_c": true})).id == "d", "advances")

func test_counter_text_and_complete() -> void:
	var q := Quest.load_quest(FX + "quest.json")
	var f := _flags({"fx_a": true, "fx_count": 2})
	check(Quest.objective_text(Quest.current(q, f), f) == "Count (2/3)", "counter shown")
	f = _flags({"fx_a": true, "fx_c": true, "fx_d": 1})
	check(Quest.is_complete(q, f), "complete without optional")
	check(Quest.objective_text(Quest.current(q, f), f) == "", "no text when complete")
	check(not Quest.is_complete({}, f), "empty quest is not complete")

func test_loader_rejects_malformed() -> void:
	check(Quest.load_quest(FX + "quest_bad.json").is_empty(), "missing done_flag rejected")
	check(Quest.load_quest(FX + "quest_bad_counter.json").is_empty(), "counter without target rejected")
	check(Quest.load_quest(FX + "broken.json").is_empty(), "unparsable rejected")
	check(Quest.load_quest(FX + "missing.json").is_empty(), "missing file rejected")
	check(Quest.current({}, _flags({})).is_empty(), "tracker survives empty quest")

func test_chapter_text() -> void:
	var t := ChapterText.load_text(FX + "text.json")
	check(t.sequences.two.size() == 2 and t.sequences.two[0].speaker == "Kael" and t.sequences.two[1].duration == 2.0, "lines and defaults")
	check(t.sequences.mixed.size() == 1 and not t.sequences.has("empty"), "bad lines dropped")
	check(t.readables.note.flag == "fx_read" and t.readables.noflag.flag == "", "readable flag optional")
	check(not t.readables.has("bad"), "bad readable dropped")
	var m := ChapterText.load_text(FX + "broken.json")
	check(m.sequences.is_empty() and m.readables.is_empty(), "broken file gives empty text")
