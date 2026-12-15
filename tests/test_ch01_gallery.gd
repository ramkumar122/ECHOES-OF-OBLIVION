extends "res://tests/lib/test_case.gd"
# GPL-8: ch01_gallery nav, jump, breakers, lockdown, lift, persistence.

const G := "res://scenes/chapters/ch01_gallery/ch01_gallery.tscn"
const SURFACE := "res://scenes/chapters/ch01_surface/ch01_surface.tscn"
const Power := preload("res://scripts/chapters/ch01/gallery_power.gd")
const Shaft := preload("res://scripts/chapters/ch01/gallery_shaft.gd")
const RUN := 4.5 ## first-timer pace m/s (run, no sprint)
const REACT := 10.0 ## s of PA/orientation after B3
const DROP := 8.0 ## m: B3 to the catwalk end
const LEDGES := 4.0 ## s to hop the three ledges and board
var gs: Node
var g: Node

func _begin() -> void:
	gs = tree.root.get_node("GameState")
	gs.new_game()
	for f in DirAccess.get_files_at(gs.save_dir):
		DirAccess.remove_absolute(gs.save_dir + "/" + f)
	await _load()

func _load() -> void:
	g = (load(G) as PackedScene).instantiate()
	tree.root.add_child(g)
	for i in 6:
		await tree.physics_frame

func _end() -> void:
	Input.action_release("move_forward")
	Input.action_release("sprint")
	Input.action_release("jump")
	g.queue_free()
	await tree.process_frame
	gs.new_game()
	for f in DirAccess.get_files_at(gs.save_dir):
		DirAccess.remove_absolute(gs.save_dir + "/" + f)

func _len(a: Vector3, b: Vector3) -> float:
	var path := NavigationServer3D.map_get_path(g.get_node("Nav").get_navigation_map(), a, b, true)
	if path.size() < 2 or path[path.size() - 1].distance_to(b) > 1.0:
		return -1.0
	var l := 0.0
	for i in range(1, path.size()):
		l += path[i - 1].distance_to(path[i])
	return l

func test_nav_entry_to_breakers_and_exit() -> void:
	await _begin()
	check(_len(Vector3(0, 0.1, 0), Vector3(-16.8, 0, -24)) > 0, "entry -> B1")
	check(_len(Vector3(0, 0.1, 0), Vector3(-17, 4.5, -37)) > 0, "entry -> stairs -> B2 catwalk")
	check(_len(Vector3(17, 0.1, -5), Vector3(0, 0.1, -69)) > 0, "gallery floor -> passage -> shaft room")
	await _end()

func test_b3_reachable_by_jump_across_gap() -> void:
	await _begin()
	var p: CharacterBody3D = g.get_node("Player")
	p.global_position = Vector3(17, 4.52, -29)
	p.set_facing(PI) # forward = +Z, toward the gap at z -22.5..-20
	for i in 4:
		await tree.physics_frame
	Input.action_press("move_forward")
	Input.action_press("sprint")
	var jumped := false
	for i in 240:
		await tree.physics_frame
		if not jumped and p.global_position.z > -23.4:
			Input.action_press("jump")
			jumped = true
		elif jumped:
			Input.action_release("jump")
		if p.global_position.z > -17.0:
			break
	check(jumped and p.global_position.z > -19.5 and p.global_position.y > 4.4, "landed past the gap (z %.1f y %.1f)" % [p.global_position.z, p.global_position.y])
	await _end()

func test_breakers_drive_counter_barks_and_power() -> void:
	await _begin()
	check(Power.bark_for(1, 3) == "breaker_1" and Power.bark_for(2, 3) == "breaker_2" and Power.bark_for(3, 3) == "power_restored", "barks by count")
	for n in 2:
		g.get_node("Breaker%d" % (n + 1)).interact(null)
	check(gs.get_flag("ch01_breakers_on") == 2 and not gs.get_flag("ch01_power_restored"), "two breakers: no power yet")
	check(g.get_node("Breaker1").collision_layer == 0, "used breaker inert")
	g.get_node("Breaker3").interact(null)
	check(gs.get_flag("ch01_power_restored") and gs.checkpoint_id == "ch01_power_restored" and gs.scene_path == G, "B3 restores power + checkpoint")
	check(g.get_node("Lockdown").running, "lockdown timer running")
	await _end()

func test_b3_first_still_needs_all_three() -> void:
	await _begin()
	g.get_node("Breaker3").interact(null)
	check(not gs.get_flag("ch01_power_restored"), "B3 alone does not restore power")
	await _end()

func test_lockdown_doors_timeout_retry_and_stop() -> void:
	await _begin()
	var doors := [g.get_node("BlastDoor1"), g.get_node("BlastDoor2"), g.get_node("BlastDoor3")]
	check(doors.all(func(d): return d.collision_layer == 0), "doors start open")
	for n in 3:
		g.get_node("Breaker%d" % (n + 1)).interact(null)
	var lock: Node = g.get_node("Lockdown")
	lock.tick(lock.close_times[0] + 0.1)
	check(doors[0].collision_layer == 1 and doors[1].collision_layer == 0, "door 1 closed on time, door 2 still open")
	lock.tick(lock.duration)
	check(g.get_node("Player").is_dead(), "timeout kills")
	# retry: reload the save taken at B3
	var d: Dictionary = gs.read_save()
	g.queue_free()
	await tree.process_frame
	gs.apply_save(d)
	await _load()
	lock = g.get_node("Lockdown")
	check(lock.running and lock.time_left() > lock.duration - 0.5, "retry restarts the timer at full")
	check(absf(g.get_node("Player").global_position.x - 17.0) < 0.1 and g.get_node("Player").global_position.y > 4.0, "respawn at B3")
	gs.set_flag("ch01_lockdown_escaped")
	check(not lock.running, "escape stops the timer")
	await _end()

func test_lockdown_margin_for_first_timer() -> void:
	await _begin()
	# first-timer after B3 (shortcut: walk to the catwalk end, drop, then run; REACT s of orientation, LEDGES s on the ledges)
	var lock: Node = g.get_node("Lockdown")
	var spare := INF
	for i in 3:
		var l := _len(Vector3(17, 0.1, -5), Vector3(0, 0.1, [-50.0, -58.0, -66.0][i]))
		spare = minf(spare, lock.close_times[i] - (REACT + (DROP + l) / RUN))
	var cage := REACT + (DROP + _len(Vector3(17, 0.1, -5), Vector3(0, 0.1, -69)) + 10.0) / RUN + LEDGES
	print("    first-timer spare: doors %.1f s, cage %.1f s (duration %.0f)" % [spare, lock.duration - cage, lock.duration])
	check(spare >= 5.0, "doors close after the first-timer passes (%.1f)" % spare)
	check(lock.duration - cage >= 8.0 and lock.duration - cage <= 13.0, "first-timer has about 10 s to spare at the cage (%.1f)" % (lock.duration - cage))
	await _end()

func test_lift_boarding_crushed_drone_and_arrival() -> void:
	await _begin()
	var lift: Node = g.get_node("Lift")
	var shaft: Node = g.get_node("Shaft")
	shaft.change_scene = false
	check(not shaft.running and g.get_node("Lift/Gate").collision_layer == 0, "idle before boarding")
	g.get_node("Lift/BoardTrigger")._on_body(g.get_node("Player"))
	check(gs.get_flag("ch01_lockdown_escaped") and lift.moving and shaft.running, "boarding sets the flag and starts the lift")
	check(g.get_node("Lift/Gate").collision_layer == 1, "gate closes")
	shaft._physics_process(shaft.crush_time - 0.5)
	check(not shaft.crushed and shaft._chaser.visible, "chaser alive before the counterweight")
	check(is_equal_approx(Shaft.counterweight_y(shaft.crush_time, shaft.cw_top, shaft._cw_hit, shaft.crush_time), shaft._cw_hit), "counterweight reaches the hit height at crush time")
	shaft._physics_process(1.0)
	check(shaft.crushed and not shaft._chaser.visible, "chaser crushed")
	check(gs.get_flag("ch01_drones_disabled", 0) == 0 and not shaft._chaser.is_in_group("enemy"), "crushed drone not counted")
	shaft._arrive()
	check(gs.checkpoint_id == "ch01_lockdown_escaped" and gs.scene_path == SURFACE and gs.read_save().scene == SURFACE, "arrival saves for ch01_surface")
	await _end()

func test_drones_persist_and_count_and_recorder() -> void:
	await _begin()
	var drones := 0
	for c in g.get_children():
		if c.is_in_group("enemy"):
			drones += 1
	check(drones == 4 and g.get_node("Sentry").stationary, "3 drones + sentry")
	g.get_node("Drone1").take_down()
	check(gs.get_flag("ch01_drones_disabled") == 1 and gs.get_flag("pk_ch01_gallery_drone_1"), "counted + persisted")
	g.get_node("Recorder").interact(null)
	check(gs.get_flag("frag_ch01_last_log"), "recorder sets the fragment")
	g.queue_free()
	await tree.process_frame
	await _load()
	check(g.get_node("Drone1").is_disabled() and not g.get_node("Drone2").is_disabled(), "disabled drone stays down after reload")
	var cells := g.get_node("CellPickup")
	cells.interact(null)
	check(gs.item_count("energy_cell") == 6, "scarce cells: one pack")
	await _end()

func test_sequences_exist() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://resources/dialogues/ch01.json"))
	for s in ["breaker_1", "breaker_2", "power_restored", "lockdown", "lift_ride", "brenn_log"]:
		check(d.sequences.has(s), "sequence " + s)

func test_breaker_panels_animate_and_props_have_no_moving_collision() -> void:
	await _begin()
	var ap: AnimationPlayer = g.get_node("Breaker1/Panel/AnimationPlayer")
	check(not ap.is_playing(), "panel idle before use")
	g.get_node("Breaker1").interact(null)
	check(ap.current_animation == "on", "panel plays `on` when the breaker is thrown")
	check(g.get_node("Lift/Model").find_children("*", "CollisionObject3D", true, false).is_empty(), "cage prop collision stripped (lift body owns it)")
	g.queue_free()
	await tree.process_frame
	await _load()
	check(g.get_node("Breaker1/Panel/Model/breaker_panel/LightOn").visible and not g.get_node("Breaker1/Panel/Model/breaker_panel/LightOff").visible, "panel stays on after reload")
	await _end()

func test_env_lockdown_animation_stops_on_escape() -> void:
	await _begin()
	var a := g.get_node_or_null("Env/Lockdown") as AnimationPlayer
	if a == null:
		await _end()
		return
	a.play("lockdown")
	gs.set_flag("ch01_lockdown_escaped")
	check(not a.is_playing(), "env lockdown animation stops on escape")
	g.queue_free()
	await tree.process_frame
	await _load() # loaded with the flag already set
	a = g.get_node("Env/Lockdown")
	check(not a.is_playing(), "not playing when loaded after the escape")
	await _end()
