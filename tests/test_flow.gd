extends "res://tests/lib/test_case.gd"
# new game -> pickups -> checkpoint -> more progress -> die -> retry -> Continue, on a real lab scene and an isolated save dir.

const LAB := "res://scenes/chapters/ch01_lab/ch01_lab.tscn"
const Flow := preload("res://scripts/ui/flow.gd")

var gs: Node

func _start() -> Node:
	gs = tree.root.get_node("GameState")
	check(gs.save_dir != "user://saves", "tests must not use the real save dir")
	gs.new_game()
	for f in DirAccess.get_files_at(gs.save_dir):
		DirAccess.remove_absolute(gs.save_dir + "/" + f)
	var lab := await _enter()
	_checkpoint(lab, "StartCheckpoint") # the player spawns inside it; fire it explicitly so headless frames don't matter
	return lab

# Mimics the scene change Flow/Continue perform: the running level becomes tree.current_scene.
func _enter() -> Node:
	var lab := (load(LAB) as PackedScene).instantiate()
	tree.root.add_child(lab)
	tree.current_scene = lab
	await _frames(3)
	return lab

func _frames(n: int) -> void:
	for i in n:
		await tree.process_frame

func _finish() -> void:
	tree.current_scene.queue_free()
	await _frames(2)
	tree.current_scene = null
	gs.new_game()
	for f in DirAccess.get_files_at(gs.save_dir):
		DirAccess.remove_absolute(gs.save_dir + "/" + f)

func _checkpoint(lab: Node, node: String) -> void:
	lab.get_node(node)._on_body(lab.get_node("Player"))

func test_death_retry_restores_checkpoint() -> void:
	var lab := await _start()
	var player: Node = lab.get_node("Player")
	lab.get_node("WeaponPickup").interact(player)
	lab.get_node("CellPickup1").interact(player)
	lab.get_node("Drone1").take_down()
	_checkpoint(lab, "HallExitCheckpoint")
	check(gs.has_save() and gs.checkpoint_id == "ch01_drone_hall_cleared", "checkpoint saved")
	# progress after the checkpoint is lost on death
	lab.get_node("CellPickup2").interact(player)
	lab.get_node("Drone2").take_damage(1000.0, null)
	gs.add_item("energy_pistol_mag", -1)
	check(gs.get_flag("ch01_drones_disabled") == 2, "both drones counted before death")
	player.take_damage(1000.0, null)
	check(player.is_dead() and lab.get_node("HUD").dead, "player died, death screen up")
	Flow.retry(tree)
	await _frames(4)
	var lab2 := tree.current_scene
	check(lab2 != null and lab2 != lab and lab2.scene_file_path == LAB, "scene reloaded")
	check(gs.get_flag("ch01_weapon_found") and gs.has_item("energy_pistol"), "weapon kept")
	check(gs.item_count("energy_cell") == 6 and not gs.get_flag("pk_ch01_cell_2"), "post-checkpoint cell pickup reverted")
	check(gs.get_flag("ch01_drones_disabled") == 1, "post-checkpoint kill reverted")
	check(lab2.get_node("Drone1").is_disabled() and not lab2.get_node("Drone2").is_disabled(), "drone 1 stays down, drone 2 is back")
	check(not lab2.has_node("WeaponPickup") or lab2.get_node("WeaponPickup").is_queued_for_deletion(), "weapon pickup gone")
	check(lab2.has_node("CellPickup2"), "cell pickup 2 back")
	var p2: Node = lab2.get_node("Player")
	check(not p2.is_dead() and p2.health == p2.max_health, "player alive at full health")
	check(absf(p2.global_position.z + 57.0) < 0.1, "player at checkpoint (z -57)")
	await _finish()

func test_retry_before_weapon_pickup() -> void:
	var lab := await _start()
	var player: Node = lab.get_node("Player")
	_checkpoint(lab, "DuctCheckpoint")
	lab.get_node("WeaponPickup").interact(player)
	check(gs.has_item("energy_pistol"), "picked up after the checkpoint")
	player.take_damage(1000.0, null)
	Flow.retry(tree)
	await _frames(4)
	check(not gs.has_item("energy_pistol") and not gs.get_flag("ch01_weapon_found"), "weapon lost with the unsaved progress")
	check(tree.current_scene.has_node("WeaponPickup") and not tree.current_scene.get_node("WeaponPickup").is_queued_for_deletion(), "weapon lies there again")
	await _finish()

func test_continue_restores_abilities_and_position() -> void:
	var lab := await _start()
	var player: Node = lab.get_node("Player")
	lab.get_node("CalibrationTerminal").interact(player)
	_checkpoint(lab, "HallExitCheckpoint")
	await _frames(1)
	var saved := {"flags": gs.flags.duplicate(), "inv": gs.inventory.duplicate()}
	# quit to menu and Continue from a cold state
	lab.queue_free()
	await _frames(2)
	tree.current_scene = null
	gs.new_game()
	check(not gs.has_ability("echo_vision"), "cold state is empty")
	check(gs.has_save() and gs.load_game(), "Continue loads the slot")
	await _frames(4)
	var lab2 := tree.current_scene
	check(gs.checkpoint_id == "ch01_drone_hall_cleared", "checkpoint id unchanged by loading: " + gs.checkpoint_id)
	check(gs.has_ability("echo_vision") and gs.get_flag("ch01_echo_vision_unlocked"), "ability and flag restored")
	check(gs.flags == saved.flags and gs.inventory == saved.inv, "flags and inventory identical %s vs %s" % [gs.flags, saved.flags])
	check(absf(lab2.get_node("Player").global_position.z + 57.0) < 0.1, "at checkpoint (z -57)")
	await _finish()
