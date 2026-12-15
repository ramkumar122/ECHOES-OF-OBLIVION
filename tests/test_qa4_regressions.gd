extends "res://tests/lib/test_case.gd"
# QA-4 regressions: each test failed before its fix.

const SCENES := [
	"res://scenes/ui/main_menu.tscn", "res://scenes/chapters/ch01_lab/ch01_lab.tscn",
	"res://scenes/chapters/ch01_gallery/ch01_gallery.tscn", "res://scenes/chapters/ch01_surface/ch01_surface.tscn",
	"res://scenes/ui/chapter_complete.tscn"]

# A real engine process per scene: only a fresh process shows startup-order errors (main scene _ready).
# Exit-time leak lines are ignored: a bare project that plays one ogg prints them too (engine audio shutdown).
func test_scenes_run_with_no_errors_or_leaks() -> void:
	var save_dir := ProjectSettings.globalize_path("res://")
	for s in SCENES:
		var out := []
		OS.execute(OS.get_executable_path(), ["--headless", "--path", save_dir, s, "--quit-after", "120", "--", "--save-dir=user://qa4_child_saves"], out, true)
		var bad: Array = []
		for line in String(out[0]).split("\n"):
			if (line.begins_with("ERROR") or line.begins_with("WARNING") or line.begins_with("SCRIPT ERROR")) and not line.contains(" at exit"):
				bad.append(line)
		check(bad.is_empty(), "%s printed: %s" % [s, bad])

func _frames(n: int) -> void:
	for i in n:
		await tree.process_frame

func test_boss_bar_only_while_guardian_is_active() -> void:
	var gs := tree.root.get_node("GameState")
	gs.new_game()
	var player := (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	tree.root.add_child(player)
	var hud := (load("res://scenes/ui/hud.tscn") as PackedScene).instantiate()
	tree.root.add_child(hud)
	var g := (load("res://scenes/bosses/guardian.tscn") as PackedScene).instantiate()
	tree.root.add_child(g)
	await _frames(3)
	check(not hud.boss_bar.visible, "dormant Guardian: no boss bar")
	g.activate()
	await _frames(3)
	check(hud.boss_bar.visible, "alerted Guardian: boss bar")
	g.logic.hurt(1e6)
	await _frames(3)
	check(not hud.boss_bar.visible, "defeated Guardian: boss bar gone")
	for n in [g, hud, player]:
		n.queue_free()
	await _frames(2)
	gs.new_game()

# Objectives follow the furthest completed one: a save or scene entered without the earlier flags (direct launch,
# skipped beat) must not show "Get up." in the gallery.
func test_objective_follows_furthest_progress() -> void:
	var Quest := preload("res://scripts/quests/quest.gd")
	var q := Quest.load_quest("res://resources/quests/ch01_main.json")
	var flags := {"ch01_code_recovered": true}
	var g := func(n, d = null): return flags.get(n, d)
	check(Quest.current(q, g).id == "power", "after the vault code the objective is power, got %s" % Quest.current(q, g).get("id"))
	flags.clear()
	flags["ch01_awake"] = true
	check(Quest.current(q, g).id == "ward_door", "normal order unchanged")
	flags.clear()
	flags["ch01_complete"] = true
	check(Quest.current(q, g).is_empty(), "finished chapter: no objective")
