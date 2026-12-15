extends "res://tests/lib/test_case.gd"
# Phase 3 gameplay components: trigger, interactable, door, keypad, echo_reveal, timed_sequence, lift, flow, chapter_complete.

const Flow := preload("res://scripts/ui/flow.gd")
var gs: Node

func _frames(n: int, physics := true) -> void:
	for i in n:
		await (tree.physics_frame if physics else tree.process_frame)

func _begin() -> void:
	gs = tree.root.get_node("GameState")
	gs.new_game()
	for f in DirAccess.get_files_at(gs.save_dir):
		DirAccess.remove_absolute(gs.save_dir + "/" + f)

func _end(n: Node = null) -> void:
	if n:
		n.queue_free()
	await tree.process_frame
	gs.new_game()
	for f in DirAccess.get_files_at(gs.save_dir):
		DirAccess.remove_absolute(gs.save_dir + "/" + f)

func _scene(path: String) -> Node:
	var n := (load(path) as PackedScene).instantiate()
	tree.root.add_child(n)
	return n

func _player_world() -> Node3D:
	var w := Node3D.new()
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = Vector3(30, 1, 30)
	cs.position.y = -0.5
	b.add_child(cs)
	w.add_child(b)
	tree.root.add_child(w)
	return w

func test_trigger_next_scene_saves_before_change() -> void:
	_begin()
	var t := Area3D.new()
	t.set_script(load("res://scripts/gameplay/story_trigger.gd"))
	t.next_scene = "res://scenes/ui/chapter_complete.tscn"
	t.next_checkpoint = "ch01_complete"
	t.once = true
	tree.root.add_child(t)
	var p := CharacterBody3D.new()
	p.add_to_group("player")
	t._on_body(p)
	check(gs.checkpoint_id == "ch01_complete" and gs.scene_path == t.next_scene, "next checkpoint recorded")
	check(gs.has_save() and gs.read_save().checkpoint == "ch01_complete", "save written before the scene changes")
	await _frames(4, false)
	check(tree.current_scene != null and tree.current_scene.scene_file_path == t.next_scene, "scene changed")
	p.free()
	await _end(tree.current_scene)
	t.queue_free()
	tree.current_scene = null

func test_checkpoint_load_restores_facing() -> void:
	_begin()
	var w := _player_world()
	var pl := (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	w.add_child(pl)
	gs.checkpoint_id = "cp"
	var t := Area3D.new()
	t.set_script(load("res://scripts/gameplay/story_trigger.gd"))
	t.checkpoint_id = "cp"
	t.rotation.y = 1.0
	t.position = Vector3(3, 0, 4)
	w.add_child(t)
	await _frames(2)
	check(pl.global_position.is_equal_approx(Vector3(3, 0, 4)) or pl.global_position.distance_to(Vector3(3, 0, 4)) < 0.2, "player moved to the trigger")
	check(is_equal_approx(pl.get_node("CameraPivot").rotation.y, 1.0), "camera yaw matches trigger facing")
	await _end(w)

func test_interactable_add_flag_and_hide() -> void:
	_begin()
	var i := (load("res://scenes/chapters/ch01_lab/interactable.tscn") as PackedScene).instantiate()
	i.add_flag = "ch01_breakers_on"
	tree.root.add_child(i)
	i.interact(null)
	i.interact(null)
	check(gs.get_flag("ch01_breakers_on") == 2, "counter +1 per use")
	var locker := (load("res://scenes/chapters/ch01_lab/interactable.tscn") as PackedScene).instantiate()
	locker.hide_if_has_item = "energy_pistol"
	tree.root.add_child(locker)
	check(locker.visible and locker.collision_layer != 0, "shown while the item is missing")
	gs.add_item("energy_pistol")
	check(not locker.visible and locker.collision_layer == 0, "removed once the item is owned")
	var locker2 := (load("res://scenes/chapters/ch01_lab/interactable.tscn") as PackedScene).instantiate()
	locker2.hide_if_has_item = "energy_pistol"
	tree.root.add_child(locker2)
	check(not locker2.visible, "hidden on load when already owned")
	i.queue_free()
	locker.queue_free()
	await _end(locker2)

func test_door_open_and_close() -> void:
	_begin()
	var d := StaticBody3D.new()
	d.set_script(load("res://scripts/gameplay/door.gd"))
	d.open_flag = "o"
	d.close_flag = "c"
	d.open_time = 0.1
	d.collision_layer = 1
	tree.root.add_child(d)
	gs.set_flag("o")
	check(d.is_open and d.collision_layer == 0, "open lets you through")
	await tree.create_timer(0.3).timeout # tween runs on real time; headless frames can be < 1 ms
	check(absf(d.position.y + 3.1) < 0.01, "slid down")
	d.close()
	check(not d.is_open and d.collision_layer == 1, "closed door blocks again")
	await tree.create_timer(0.3).timeout # tween runs on real time; headless frames can be < 1 ms
	check(absf(d.position.y) < 0.01, "slid back up")
	gs.set_flag("o", false)
	gs.set_flag("o")
	check(d.is_open, "reopens")
	gs.set_flag("c")
	check(not d.is_open and d.collision_layer == 1, "close_flag closes it")
	await _end(d)

func test_keypad_right_and_wrong_code() -> void:
	_begin()
	var k := StaticBody3D.new()
	k.set_script(load("res://scripts/gameplay/keypad.gd"))
	k.set_flag = "ch01_code_entered"
	k.collision_layer = 8
	tree.root.add_child(k)
	var seen: Array[String] = []
	k.key_pressed.connect(func(d): seen.append(d))
	check(not k.try_code("1234") and not gs.get_flag("ch01_code_entered"), "wrong code rejected")
	k.interact(null)
	await _frames(1, false)
	check(tree.paused and k.ui != null, "UI open pauses")
	for d in "2716":
		k.ui.press(d)
	check(seen == ["2", "7", "1", "6"], "key_pressed per digit")
	k.ui.enter()
	check(gs.get_flag("ch01_code_entered") and k.collision_layer == 0, "right code sets the flag, keypad inert")
	await _frames(2, false)
	check(not tree.paused, "UI closed and unpaused")
	await _end(k)

func test_echo_reveal_follows_echo_vision() -> void:
	_begin()
	var w := _player_world()
	var pl := (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	w.add_child(pl)
	var r := Node3D.new()
	r.set_script(load("res://scripts/gameplay/echo_reveal.gd"))
	r.seen_flag = "pk_seen"
	var first := [0]
	r.first_revealed.connect(func(): first[0] += 1)
	w.add_child(r)
	await _frames(2, false)
	check(not r.visible, "hidden by default")
	gs.unlock_ability("echo_vision")
	pl.echo_vision.toggle()
	await _frames(2, false)
	check(r.visible and first[0] == 1 and gs.get_flag("pk_seen"), "visible with Echo Vision, first_revealed once")
	pl.echo_vision.toggle()
	await _frames(2, false)
	check(not r.visible, "hidden again")
	pl.echo_vision.toggle()
	await _frames(2, false)
	check(first[0] == 1, "no second first_revealed")
	pl.echo_vision.toggle()
	r.force_visible = true
	await _frames(2, false)
	check(r.visible, "force_visible")
	await _end(w)

class FakeDoor extends Node:
	var closed := 0
	func close() -> void:
		closed += 1

func test_timed_sequence() -> void:
	_begin()
	var w := _player_world()
	var pl := (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	w.add_child(pl)
	var d1 := FakeDoor.new()
	d1.name = "D1"
	var d2 := FakeDoor.new()
	d2.name = "D2"
	w.add_child(d1)
	w.add_child(d2)
	var ts := Node.new()
	ts.set_script(load("res://scripts/gameplay/timed_sequence.gd"))
	ts.start_flag = "go"
	ts.end_flag = "done"
	ts.duration = 10.0
	var dl: Array[NodePath] = [NodePath("../D1"), NodePath("../D2")]
	ts.doors = dl
	ts.close_times = PackedFloat32Array([2.0, 6.0])
	w.add_child(ts)
	await _frames(2, false)
	check(not ts.is_active() and ts.time_left() == 0.0, "idle before start_flag")
	gs.set_flag("go")
	check(ts.is_active() and is_equal_approx(ts.time_left(), 10.0), "starts on flag")
	ts.tick(2.5)
	check(d1.closed == 1 and d2.closed == 0, "first door at 2 s")
	ts.tick(4.0)
	check(d2.closed == 1 and d1.closed == 1, "second door at 6 s, each once")
	check(is_equal_approx(ts.time_left(), 3.5), "time left")
	ts.tick(4.0)
	check(not ts.is_active() and pl.is_dead(), "timeout kills the player")
	# stops on end_flag
	var ts2 := Node.new()
	ts2.set_script(load("res://scripts/gameplay/timed_sequence.gd"))
	ts2.start_flag = "go"
	ts2.end_flag = "done"
	ts2.duration = 10.0
	w.add_child(ts2)
	check(ts2.is_active(), "starts on scene load when start_flag already set")
	gs.set_flag("done")
	check(not ts2.is_active(), "end_flag stops it")
	var ts3 := Node.new()
	ts3.set_script(load("res://scripts/gameplay/timed_sequence.gd"))
	ts3.start_flag = "go"
	ts3.end_flag = "done"
	w.add_child(ts3)
	check(not ts3.is_active(), "does not start when end_flag already set")
	await _end(w)

func test_lift_carries_player() -> void:
	_begin()
	var w := _player_world()
	var lift := AnimatableBody3D.new()
	lift.set_script(load("res://scripts/gameplay/lift.gd"))
	lift.travel = Vector3(0, 4, 0)
	lift.duration = 1.0
	lift.arrive_flag = "arrived"
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = Vector3(3, 0.4, 3)
	lift.add_child(cs)
	lift.position = Vector3(10, -0.2, 0)
	w.add_child(lift)
	var pl := (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	pl.position = Vector3(10, 0.1, 0)
	w.add_child(pl)
	var got := [false]
	lift.arrived.connect(func(): got[0] = true)
	await _frames(10)
	var y0: float = pl.global_position.y
	lift.start()
	await _frames(90)
	check(got[0] and gs.get_flag("arrived"), "arrived emitted and flag set")
	check(absf(lift.position.y - 3.8) < 0.01, "lift at the top")
	check(pl.global_position.y > y0 + 3.5 and absf(pl.global_position.x - 10.0) < 0.3, "player rode it up (dy=%f)" % (pl.global_position.y - y0))
	await _end(w)

func test_retry_without_save_resets_state() -> void:
	_begin()
	var lab := _scene("res://scenes/chapters/ch01_lab/ch01_lab.tscn")
	tree.current_scene = lab
	await _frames(3, false)
	for f in DirAccess.get_files_at(gs.save_dir): # the spawn checkpoint saved; remove it
		DirAccess.remove_absolute(gs.save_dir + "/" + f)
	gs.add_item("energy_pistol")
	gs.set_flag("ch01_weapon_found")
	check(not gs.has_save(), "no save")
	Flow.retry(tree)
	await _frames(4, false)
	check(not gs.has_item("energy_pistol") and not gs.get_flag("ch01_weapon_found"), "state reset, no stale items/flags")
	check(tree.current_scene != null and tree.current_scene != lab, "scene reloaded")
	await _end(tree.current_scene)
	tree.current_scene = null

func test_chapter_complete_stats() -> void:
	_begin()
	gs.set_flag("ch01_drones_disabled", 3)
	gs.set_flag("ch01_spotted")
	gs.set_flag("frag_ch01_drawing")
	var s := _scene("res://scenes/ui/chapter_complete.tscn")
	await _frames(2, false)
	var txt: String = s.get_node("%Stats").text
	check("Drones disabled: 3" in txt and "Spotted: yes" in txt and "1/2" in txt, "stats from flags: " + txt)
	check("AWAKENING" in s.get_node("%Title").text, "title shown")
	await _end(s)
