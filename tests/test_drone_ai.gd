extends "res://tests/lib/test_case.gd"

const Logic := preload("res://scripts/ai/drone_logic.gd")
const Tuning := preload("res://scripts/ai/drone_tuning.gd")
const S := Logic.S
const P := Vector3(5, 0, 0)

func _make():
	return Logic.new(Tuning.new())

func _run(l, secs: float, gain: float, at_target := false) -> void:
	for i in int(secs * 20.0):
		l.tick(0.05, gain, P, at_target)

func test_see_suspicious_then_alerted() -> void:
	var l = _make()
	_run(l, 0.4, 1.0)
	check(l.state == S.SUSPICIOUS, "suspicious after brief sighting")
	_run(l, 1.0, 1.0)
	check(l.state == S.ALERTED, "alerted at full suspicion")
	check(l.last_known == P, "remembers where seen")
	_run(l, 1.0, 1.0)
	check(l.state == S.ENGAGING, "engages after alert delay while seen")

func test_lose_sight_search_patrol() -> void:
	var l = _make()
	_run(l, 1.5, 1.0) # alerted
	_run(l, 1.0, 1.0) # engaging
	_run(l, 2.6, 0.0)
	check(l.state == S.SEARCHING, "searching after losing sight")
	_run(l, 8.1, 0.0)
	check(l.state == S.PATROL, "back to patrol after search timeout")
	check(l.suspicion == 0.0, "suspicion cleared")

func test_suspicious_unseen_investigates_then_searches() -> void:
	var l = _make()
	_run(l, 0.4, 1.0)
	_run(l, 1.6, 0.0)
	check(l.state == S.INVESTIGATING, "investigates last known position")
	_run(l, 0.1, 0.0, true)
	check(l.state == S.SEARCHING, "searches on arrival")

func test_noise_investigates() -> void:
	var l = _make()
	l.hear(P)
	check(l.state == S.INVESTIGATING and l.last_known == P, "noise -> investigating at the noise")
	l.alert(P)
	l.hear(Vector3(9, 0, 9))
	check(l.state == S.ALERTED and l.last_known == Vector3(9, 0, 9), "noise while alerted only updates position")

func test_never_sees_without_perception() -> void:
	var l = _make()
	_run(l, 30.0, 0.0)
	check(l.state == S.PATROL and not l.has_last_known, "no perception = no knowledge")

func test_sight_gain() -> void:
	var l = _make()
	check(l.sight_gain(5.0, 10.0, false, true) > 0.0, "visible in cone")
	check(l.sight_gain(5.0, 10.0, false, false) == 0.0, "blocked by wall")
	check(l.sight_gain(5.0, 80.0, false, true) == 0.0, "outside cone")
	check(l.sight_gain(20.0, 0.0, false, true) == 0.0, "out of range")
	check(l.sight_gain(10.0, 0.0, false, true) > 0.0 and l.sight_gain(10.0, 0.0, true, true) == 0.0, "crouch shortens range")
	check(l.sight_gain(3.0, 0.0, true, true) < l.sight_gain(3.0, 0.0, false, true), "crouch lowers gain")

func test_takedown_rules() -> void:
	var l = _make()
	var f := Vector3(0, 0, -1)
	check(l.can_take_down(f, Vector3(0, 0, 1.5)), "from behind")
	check(not l.can_take_down(f, Vector3(0, 0, -1.5)), "not from front")
	check(not l.can_take_down(f, Vector3(0, 0, 5)), "not out of range")
	l.alert(P)
	check(not l.can_take_down(f, Vector3(0, 0, 1.5)), "not while alerted")
	var m = _make()
	m.disable()
	check(not m.can_take_down(f, Vector3(0, 0, 1.5)), "not when disabled")

func test_disabled_is_final() -> void:
	var l = _make()
	l.disable()
	l.hear(P)
	check(not l.alert(P), "alert ignored")
	_run(l, 5.0, 1.0)
	check(l.state == S.DISABLED, "stays disabled")

func test_drone_scene() -> void:
	var d = (load("res://scenes/enemies/maintenance_drone.tscn") as PackedScene).instantiate()
	var other = (load("res://scenes/enemies/maintenance_drone.tscn") as PackedScene).instantiate()
	tree.root.add_child(d)
	tree.root.add_child(other)
	other.global_position = Vector3(5, 0, 0)
	check(d.is_in_group("enemy") and d.is_in_group("echo_visible"), "groups")
	d.take_damage(10.0, null)
	check(is_equal_approx(d.health, 60.0 - 7.0), "damage via Damage.compute with armor 0.3")
	check(d.logic.state == S.ALERTED and other.logic.state == S.ALERTED, "damage alerts, group alert reaches neighbour")
	other.take_damage(1000.0, null)
	check(other.is_disabled(), "health 0 -> disabled")
	d.hear_noise(Vector3(0, 0, 100), 3.0)
	check(d.logic.state == S.ALERTED, "far noise ignored")
	var fresh = (load("res://scenes/enemies/maintenance_drone.tscn") as PackedScene).instantiate()
	tree.root.add_child(fresh)
	fresh.hear_noise(Vector3(0, 0, 2), 3.0)
	check(fresh.logic.state == S.INVESTIGATING, "noise in radius heard")
	fresh.takedown_flag = "test_drone_takedown"
	fresh.take_down()
	check(fresh.is_disabled() and tree.root.get_node("GameState").get_flag("test_drone_takedown", 0) == 1, "takedown disables and counts")
	for n in [d, other, fresh]:
		n.queue_free()
	await tree.process_frame

func _drone(props := {}) -> Node:
	var d = (load("res://scenes/enemies/maintenance_drone.tscn") as PackedScene).instantiate()
	for k in props:
		d.set(k, props[k])
	tree.root.add_child(d)
	return d

func test_gunfire_kill_counts_once() -> void:
	var gs := tree.root.get_node("GameState")
	gs.new_game()
	var d := _drone({"takedown_flag": "t_kills"})
	d.take_damage(1000.0, null)
	d.take_damage(1000.0, null)
	check(d.is_disabled() and gs.get_flag("t_kills", 0) == 1, "gunfire kill counted exactly once")
	d.queue_free()
	await tree.process_frame

func test_disabled_drone_stays_down_after_reload() -> void:
	var gs := tree.root.get_node("GameState")
	gs.new_game()
	var d := _drone({"takedown_flag": "t_kills", "persist_flag": "pk_t_drone"})
	d.take_down()
	check(gs.get_flag("pk_t_drone"), "disable sets the persist flag")
	d.queue_free()
	var again := _drone({"takedown_flag": "t_kills", "persist_flag": "pk_t_drone"})
	check(again.is_disabled() and gs.get_flag("t_kills", 0) == 1, "reloaded drone is disabled and not recounted")
	again.queue_free()
	await tree.process_frame
	gs.new_game()
