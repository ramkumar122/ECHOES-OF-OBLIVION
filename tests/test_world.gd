extends "res://tests/lib/test_case.gd"

const LAB := "res://scenes/chapters/ch01_lab/ch01_lab.tscn"
const FX := "res://tests/fixtures/gpl4_"

var gs: Node

func _reset() -> void:
	gs = tree.root.get_node("GameState")
	gs.new_game()
	for f in DirAccess.get_files_at(gs.save_dir):
		DirAccess.remove_absolute(gs.save_dir + "/" + f)

func _add(scene: String, props := {}) -> Node:
	var n: Node = (load(scene) as PackedScene).instantiate()
	for k in props:
		n.set(k, props[k])
	tree.root.add_child(n)
	await tree.process_frame
	return n

func _free(n: Node) -> void:
	n.queue_free()
	await tree.process_frame

func test_door_opens_on_flag_and_on_load() -> void:
	_reset()
	var lab := await _add(LAB)
	var door: Node = lab.get_node("LabDoor")
	check(not door.is_open and door.collision_layer == 1, "closed at start")
	gs.set_flag("ch01_ward_exited")
	check(door.is_open and door.collision_layer == 0, "opens on flag")
	await _free(lab)
	lab = await _add(LAB)
	check(lab.get_node("LabDoor").is_open, "open on load")
	await _free(lab)

func test_pickup_gives_item_sets_flag_and_is_gone_after_reload() -> void:
	_reset()
	var lab := await _add(LAB)
	lab.get_node("WeaponPickup").interact(null)
	check(gs.has_item("energy_pistol") and gs.get_flag("ch01_weapon_found"), "item and flag")
	await tree.process_frame
	check(lab.get_node_or_null("WeaponPickup") == null, "pickup consumed")
	lab.get_node("CellPickup1").interact(null)
	check(gs.item_count("energy_cell") == 6, "cells added")
	await _free(lab)
	lab = await _add(LAB)
	check(lab.get_node_or_null("WeaponPickup") == null and lab.get_node_or_null("CellPickup1") == null, "still gone after reload")
	check(lab.get_node_or_null("CellPickup2") != null, "other pickup still there")
	await _free(lab)

func test_terminal_unlocks_ability_and_goes_inert() -> void:
	_reset()
	var lab := await _add(LAB)
	var t: Node = lab.get_node("CalibrationTerminal")
	t.interact(null)
	check(gs.has_ability("echo_vision") and gs.get_flag("ch01_echo_vision_unlocked"), "ability unlocked")
	check(t.collision_layer == 0, "inert, not removed")
	await _free(lab)

func test_checkpoint_saves_and_places_player_on_load() -> void:
	_reset()
	var lab := await _add(LAB)
	lab.get_node("Player").global_position = Vector3(0, 0.02, -22)
	for i in 4:
		await tree.physics_frame
	check(gs.checkpoint_id == "ch01_duct_cleared" and gs.get_flag("ch01_duct_cleared"), "checkpoint recorded")
	var d: Dictionary = gs.read_save()
	check(d.get("checkpoint") == "ch01_duct_cleared" and d.scene == LAB and d.flags.get("ch01_duct_cleared"), "saved to disk")
	await _free(lab)
	lab = await _add(LAB)
	check(absf(lab.get_node("Player").global_position.z + 22.0) < 0.1, "player placed at checkpoint")
	await _free(lab)

func test_hud_objective_subtitles_readable() -> void:
	_reset()
	var hud := await _add("res://scenes/ui/hud.tscn", {"quest_path": FX + "quest.json", "text_path": FX + "text.json"})
	check(hud.get_node("%Objective").text == "First", "objective shown")
	gs.set_flag("fx_a")
	gs.set_flag("fx_count", 1)
	check(hud.get_node("%Objective").text == "Count (1/3)", "objective updates with counter")
	hud.play_sequence("two")
	check(hud.get_node("%Subtitle").text == "Kael: Hello.", "speaker line")
	hud._line_t = 0.01
	hud._process(0.1)
	check(hud.get_node("%Subtitle").text == "Bare line.", "next line without speaker")
	hud.play_sequence("nope") # warns, must not crash
	hud.show_readable("note")
	check(hud.get_node("%Readable").visible and tree.paused and gs.get_flag("fx_read"), "readable pauses and sets flag")
	hud.close_readable()
	check(not hud.get_node("%Readable").visible and not tree.paused, "readable closes")
	hud.set_prompt("Take")
	check(hud.get_node("%Prompt").text == "[E] Take", "prompt")
	await _free(hud)

func test_pause_menu() -> void:
	_reset()
	var hud := await _add("res://scenes/ui/hud.tscn", {"quest_path": FX + "quest.json", "text_path": FX + "text.json"})
	var pm: Control = hud.get_node("Root/PauseMenu")
	check(not pm.visible and not tree.paused, "starts hidden")
	check(pm.toggle() and pm.visible and tree.paused, "opens and pauses")
	check(pm.toggle() and not pm.visible and not tree.paused, "resumes")
	hud.dead = true
	check(not pm.toggle() and not tree.paused, "ignored while dead")
	await _free(hud)

func test_main_menu_continue() -> void:
	_reset()
	var m := await _add("res://scenes/ui/main_menu.tscn")
	check(m.get_node("%Continue").disabled, "Continue disabled without save")
	await _free(m)
	gs.checkpoint("test", LAB.replace("ch01_lab.tscn", "none.tscn")) # saves; scene not loaded by the menu here
	m = await _add("res://scenes/ui/main_menu.tscn")
	check(not m.get_node("%Continue").disabled, "Continue enabled with save")
	await _free(m)
	_reset()

func test_navmesh_connects_hall_to_end_room() -> void:
	_reset()
	var lab := await _add(LAB)
	for i in 15:
		await tree.physics_frame
	var map: RID = lab.get_node("Nav").get_navigation_map()
	var path := NavigationServer3D.map_get_path(map, Vector3(0, 0.5, -30), Vector3(0, 0.5, -65), true)
	check(path.size() > 1 and path[path.size() - 1].distance_to(Vector3(0, 0.5, -65)) < 1.0, "path hall -> end room")
	await _free(lab)
