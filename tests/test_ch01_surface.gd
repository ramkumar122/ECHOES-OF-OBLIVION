extends "res://tests/lib/test_case.gd"

const SCENE := "res://scenes/chapters/ch01_surface/ch01_surface.tscn"
const CC := "res://scenes/ui/chapter_complete.tscn"

var gs: Node

func _setup_level() -> Node:
	gs = tree.root.get_node("GameState")
	gs.new_game()
	for f in DirAccess.get_files_at(gs.save_dir):
		DirAccess.remove_absolute(gs.save_dir + "/" + f)
	var lv: Node = (load(SCENE) as PackedScene).instantiate()
	tree.root.add_child(lv)
	lv.scene_change_enabled = false
	await tree.process_frame
	return lv

func _free(n: Node) -> void:
	tree.root.get_node("Music").clear_override()
	n.queue_free()
	await tree.process_frame
	gs.new_game()

func test_nav_paths_alcove_to_terrace() -> void:
	var lv := await _setup_level()
	for i in 15:
		await tree.physics_frame
	var map: RID = lv.get_node("Nav").get_navigation_map()
	for pair in [[Vector3(0, 0.5, 0), Vector3(0, 0.5, -28)], [Vector3(-12, 0.5, -30), Vector3(10, 0.5, -10)], [Vector3(0, 0.5, -30), Vector3(0, 0.5, -50)]]:
		var path := NavigationServer3D.map_get_path(map, pair[0], pair[1], true)
		check(path.size() > 1 and path[path.size() - 1].distance_to(pair[1]) < 1.0, "path %s -> %s" % [pair[0], pair[1]])
	await _free(lv)

func test_locker_hidden_with_pistol_shown_without() -> void:
	var lv := await _setup_level()
	var l: Node = lv.get_node("Locker")
	check(l.visible and l.collision_layer != 0, "shown without pistol")
	l.interact(null)
	check(gs.has_item("energy_pistol") and not gs.get_flag("ch01_weapon_found"), "gives pistol, not the story flag")
	check(not l.visible and l.collision_layer == 0, "hidden after")
	await _free(lv)
	gs.add_item("energy_pistol")
	lv = await _setup_level_keep_state()
	check(not lv.get_node("Locker").visible, "hidden on load with pistol")
	await _free(lv)

func _setup_level_keep_state() -> Node:
	var lv: Node = (load(SCENE) as PackedScene).instantiate()
	tree.root.add_child(lv)
	lv.scene_change_enabled = false
	await tree.process_frame
	return lv

func test_dispenser_is_endless() -> void:
	var lv := await _setup_level()
	for i in 3:
		lv.get_node("CellDispenser").interact(null)
	check(gs.item_count("energy_cell") == 18 and lv.get_node("CellDispenser").collision_layer != 0, "reusable")
	await _free(lv)

func test_intro_starts_fight_and_boss_music() -> void:
	var lv := await _setup_level()
	var music: Node = tree.root.get_node("Music")
	lv.start_fight()
	check(lv.guardian.is_alerted() and music.state() == "override", "guardian active, boss music")
	lv.guardian.logic.health = lv.guardian.max_health * 0.4
	for i in 2:
		await tree.physics_frame
	check(lv.phase2_seen, "phase 2 detected once")
	await _free(lv)

func test_defeat_opens_gate_and_saves() -> void:
	var lv := await _setup_level()
	var gate: Node = lv.get_node("Gate")
	check(not gate.is_open and gate.collision_layer == 1, "gate closed")
	lv.start_fight()
	lv.guardian.logic.hurt(1e9)
	check(gs.get_flag("ch01_guardian_defeated") and gate.is_open, "flag set, gate open")
	check(tree.root.get_node("Music").state() != "override", "boss music cleared")
	lv.get_node("Player").global_position = Vector3(0, 0.02, -33)
	for i in 4:
		await tree.physics_frame
	var d: Dictionary = gs.read_save()
	check(d.get("checkpoint") == "ch01_guardian_defeated" and d.scene == SCENE, "checkpoint saved")
	await _free(lv)

func test_death_resets_guardian() -> void:
	var lv := await _setup_level()
	lv.start_fight()
	lv.guardian.logic.hurt(100.0)
	check(lv.guardian.health < lv.guardian.max_health, "damaged")
	lv.get_node("Player").died.emit()
	check(lv.guardian.health == lv.guardian.max_health and not lv.guardian.is_alerted(), "reset to full and dormant")
	check(tree.root.get_node("Music").state() != "override" and not lv.fight_started, "music cleared, fight can restart")
	await _free(lv)

func test_ending_completes_once() -> void:
	var lv := await _setup_level()
	lv.finish_chapter()
	lv.finish_chapter()
	check(gs.get_flag("ch01_complete") and gs.get_flag("rel_aether") == 1, "complete, rel_aether exactly once")
	var d: Dictionary = gs.read_save()
	check(d.get("scene") == CC and d.get("checkpoint") == "ch01_complete", "save points at chapter_complete")
	await _free(lv)
	lv = await _setup_level()
	gs.set_flag("ch01_drones_disabled", 2)
	lv.finish_chapter()
	check(gs.get_flag("rel_aether", 0) == 0, "no rel_aether when drones were disabled")
	await _free(lv)

func test_ending_cinematic_skip_completes() -> void:
	var lv := await _setup_level()
	var c: Node = lv.get_node("EndingCinematic")
	var anim: Animation = c.get_node("AnimationPlayer").get_animation("play")
	check(is_equal_approx(anim.length, 45.0), "45 s long")
	c.play()
	check(c.playing, "plays")
	c.skip()
	check(gs.get_flag("pk_ch01_cine_surface") and gs.get_flag("ch01_complete"), "skip sets done flag and completes chapter")
	check(lv.get_node("Player").controls_enabled, "controls restored")
	await _free(lv)

func test_props_in_place_and_gate_blocks_full_width() -> void:
	var lv := await _setup_level()
	for n in ["BarrierLow1", "BarrierLow2", "CoverSlab", "BarrierSteel1", "LockerProp", "DispenserProp", "LiftCage", "DebrisA"]:
		check(lv.get_node("Nav/Props").has_node(n), "prop " + n)
	for i in 3:
		await tree.physics_frame
	var space: PhysicsDirectSpaceState3D = lv.get_world_3d().direct_space_state
	for x in [-2.5, 0.0, 2.5]:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 1, -30), Vector3(x, 1, -40), 1))
		check(not hit.is_empty() and hit.position.z > -36.2, "closed gate blocks x=%s" % x)
	lv.guardian.logic.hurt(0.0)
	gs.set_flag("ch01_guardian_defeated")
	for i in 3:
		await tree.physics_frame
	var open := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0, 1, -30), Vector3(0, 1, -40), 1))
	check(open.is_empty(), "open gate lets the player through")
	await _free(lv)

func test_guardian_paths_around_cover() -> void:
	var lv := await _setup_level()
	for i in 15:
		await tree.physics_frame
	var map: RID = lv.get_node("Nav").get_navigation_map()
	var path := NavigationServer3D.map_get_path(map, Vector3(0, 0.1, -8), Vector3(0, 0.1, -13), true)
	check(path.size() > 2 and path[path.size() - 1].distance_to(Vector3(0, 0.1, -13)) < 1.0, "path bends round the low barrier at (0,-10)")
	for pt in path:
		check(not (absf(pt.x) < 1.5 and absf(pt.z + 10.0) < 0.5), "waypoint not inside the barrier")
	await _free(lv)
