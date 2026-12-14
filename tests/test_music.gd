extends "res://tests/lib/test_case.gd"

class Fake extends Node:
	var alert := false
	func is_alerted() -> bool: return alert

func _stream() -> AudioStream:
	return AudioStreamGenerator.new()

func _music() -> Node:
	var m: Node = load("res://scripts/core/music.gd").new()
	tree.root.add_child(m)
	m.set_process(false)
	return m

func test_buses() -> void:
	var want := ["Master", "Music", "Dialogue", "Ambience", "SFX"]
	check(AudioServer.bus_count == 5, "5 buses, got %d" % AudioServer.bus_count)
	for i in want.size():
		check(AudioServer.get_bus_name(i) == want[i], "bus %d is %s" % [i, want[i]])

func test_autoload() -> void:
	check(ProjectSettings.has_setting("autoload/Music"), "Music autoload missing")
	check(tree.root.get_node_or_null("Music") != null, "Music not in tree")

func test_pure_detection() -> void:
	var a := Fake.new()
	var b := Fake.new()
	var M = load("res://scripts/core/music.gd")
	check(not M.any_alerted([a, b]), "none alerted")
	b.alert = true
	check(M.any_alerted([a, b]), "one alerted")
	check(not M.any_alerted([Node.new()]), "no is_alerted method")
	check(M.step_hold(0.0, true, 0.1) == 4.0, "alert sets hold 4 s")
	check(is_equal_approx(M.step_hold(4.0, false, 1.0), 3.0), "hold decays")
	check(M.step_hold(0.5, false, 1.0) == 0.0, "hold floors at 0")
	a.free()
	b.free()

func test_hold_and_override() -> void:
	var m := _music()
	var ex := _stream()
	var co := _stream()
	m.play_zone(ex, co, _stream())
	m.tick(0.1, false)
	check(m.state() == "explore", "starts explore")
	m.tick(0.1, true)
	check(m.state() == "combat", "alert -> combat")
	m.tick(3.9, false)
	check(m.state() == "combat", "still combat at 3.9 s")
	m.tick(0.2, false)
	check(m.state() == "explore", "explore after 4 s hold")
	m.tick(2.0, false) # fade completes (1.5 s)
	check(m.target_gain("explore") == 1.0 and m._players["explore"].playing, "explore playing")
	check(m._players["combat"].stream == co and not m._players["combat"].playing, "combat silent")
	var boss := _stream()
	m.override(boss)
	m.tick(2.0, true)
	check(m.state() == "override" and m._players["override"].stream == boss and m._players["override"].playing, "override plays")
	check(not m._players["explore"].playing and not m._players["combat"].playing, "zone silent under override")
	m.clear_override()
	m.tick(5.0, false) # past the 4 s hold
	check(m.state() == "explore" and m._players["explore"].stream == ex and m._players["explore"].playing, "clear restores zone")
	m.stop_all()
	check(not m._players["explore"].playing, "stop_all")
	m.free()
