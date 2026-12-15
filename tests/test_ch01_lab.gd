extends "res://tests/lib/test_case.gd"
# GPL-7: ch01_lab layout (nav), opening on New Game only, theatre cinematic, flicker, Brenn residue, keypad, vault, exit.

const LAB := "res://scenes/chapters/ch01_lab/ch01_lab.tscn"
const GALLERY := "res://scenes/chapters/ch01_gallery/ch01_gallery.tscn"

var gs: Node

func _reset() -> void:
	gs = tree.root.get_node("GameState")
	gs.new_game()
	for f in DirAccess.get_files_at(gs.save_dir):
		DirAccess.remove_absolute(gs.save_dir + "/" + f)

func _add() -> Node:
	var lab: Node = (load(LAB) as PackedScene).instantiate()
	tree.root.add_child(lab)
	tree.current_scene = lab
	for i in 3:
		await tree.physics_frame
	return lab

func _free(n: Node) -> void:
	n.queue_free()
	await tree.process_frame
	tree.current_scene = null

func _ids(n: Node, out: Dictionary) -> void:
	for k in ["readable_id", "dialogue_seq", "sequence_id"]:
		var v = n.get(k)
		if v is String and v != "":
			out[v] = true
	for c in n.get_children():
		_ids(c, out)

func _reaches(map: RID, a: Vector3, b: Vector3) -> bool:
	var path := NavigationServer3D.map_get_path(map, a, b, true)
	return path.size() > 1 and path[path.size() - 1].distance_to(b) < 1.0

func test_nav_connects_the_route() -> void:
	_reset()
	var lab := await _add()
	for i in 12:
		await tree.physics_frame
	var m: RID = lab.get_node("Nav").get_navigation_map()
	check(_reaches(m, Vector3(0, 0.3, 4), Vector3(0, 0.3, -7)), "spawn -> ward door")
	check(_reaches(m, Vector3(0, 0.3, -9), Vector3(0, 0.3, -15)), "ward door -> duct entrance")
	check(not _reaches(m, Vector3(0, 0.3, -14), Vector3(0, 0.3, -21)), "duct is crouch-only, not on the navmesh")
	check(_reaches(m, Vector3(0, 0.3, -21.5), Vector3(-6.5, 0.3, -23)), "duct exit -> records room")
	check(_reaches(m, Vector3(-6.5, 0.3, -23), Vector3(0, 0.3, -30)), "records room -> hall")
	check(_reaches(m, Vector3(0, 0.3, -30), Vector3(0, 0.3, -58)), "hall -> theatre door")
	check(_reaches(m, Vector3(0, 0.3, -62), Vector3(2, 0.3, -76)), "theatre -> vault keypad")
	await _free(lab)

func test_every_id_used_exists_in_the_dialogue_data() -> void:
	_reset()
	var lab := await _add()
	var used := {"thaw": true, "residue_brenn": true, "keypad_wrong": true, "ward_door_open": true}
	_ids(lab, used)
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://resources/dialogues/ch01.json"))
	for id in used:
		check(d.sequences.has(id) or d.readables.has(id), "id in ch01.json: " + id)
	for id in ["note_intake", "note_continuity", "protest_flyer", "crayon_drawing", "sidearm_rack", "note_mapping", "records_wing", "crawlway_drone", "hall_enter"]:
		check(used.has(id), "lab uses " + id)
	await _free(lab)

func test_opening_plays_on_new_game_only() -> void:
	_reset()
	var lab := await _add()
	var cin: Node = lab.get_node("OpeningCinematic")
	check(cin.playing and not lab.get_node("Player").controls_enabled, "plays on New Game, locks the player")
	check(not gs.get_flag("ch01_awake"), "start checkpoint waits for the end")
	cin.skip()
	check(gs.get_flag("pk_ch01_cine_opening") and gs.get_flag("ch01_awake") and gs.checkpoint_id == "ch01_awake", "ends at the start checkpoint")
	check(lab.get_node("Player").controls_enabled and lab.get_node("Player/Model").visible, "control back, Kael visible")
	await _free(lab)
	lab = await _add() # Continue/Retry: the flags are kept
	check(not lab.get_node("OpeningCinematic").playing and lab.get_node("Player").controls_enabled, "no replay after Continue/Retry")
	await _free(lab)

func test_checkpoint_facings_are_minus_z() -> void:
	_reset()
	var lab := await _add()
	for n in ["StartCheckpoint", "DuctCheckpoint", "HallExitCheckpoint"]:
		check(absf(lab.get_node(n).global_rotation.y) < 0.001, n + " faces -Z")
	await _free(lab)

func test_theatre_terminal_unlocks_then_plays_once() -> void:
	_reset()
	gs.set_flag("ch01_awake")
	var lab := await _add()
	var t: Node = lab.get_node("CalibrationTerminal")
	check(t.dialogue_seq == "" and t.get_node(t.cinematic) == lab.get_node("TheatreCinematic"), "cinematic, no duplicate dialogue_seq")
	t.interact(lab.get_node("Player"))
	check(gs.has_ability("echo_vision") and gs.get_flag("ch01_echo_vision_unlocked"), "unlock + flag before the cinematic")
	var cin: Node = lab.get_node("TheatreCinematic")
	check(cin.playing, "theatre cinematic plays")
	cin.skip()
	var p: Node3D = lab.get_node("Player")
	check(gs.get_flag("pk_ch01_cine_theatre") and p.controls_enabled, "done flag set, control restored")
	check(absf(p.global_position.z + 66.2) < 0.2, "player at the chair side")
	check(lab.get_node("TerminalScreen").text == "WELCOME BACK.", "screen end state")
	await _free(lab)

func test_first_flicker_shows_ghosts() -> void:
	_reset()
	gs.set_flag("ch01_awake")
	var lab := await _add()
	var g: Node3D = lab.get_node("FlickerGhosts")
	check(not g.visible, "hidden before")
	lab.get_node("FlickerTrigger")._on_body(lab.get_node("Player"))
	await tree.process_frame
	await tree.process_frame
	check(g.force_visible and g.visible, "ghosts forced visible on the flicker")
	await _free(lab)

func test_brenn_residue_barks_once_and_keypad_flow() -> void:
	_reset()
	gs.set_flag("ch01_awake")
	var lab := await _add()
	var hud: Node = lab.get_node("HUD")
	var b: Node3D = lab.get_node("BrennResidue")
	check(not b.visible, "residue hidden without Echo Vision")
	b.force_visible = true # stands in for Echo Vision (echo_reveal tests cover the real toggle)
	await tree.process_frame
	await tree.process_frame
	check(gs.get_flag("pk_ch01_residue_brenn") and hud.subtitle.text.contains("Brenn"), "residue_brenn on first reveal")
	var kp: Node = lab.get_node("Keypad")
	var door: Node = lab.get_node("VaultDoor")
	check(kp.code == "2716" and door.collision_layer == 1 and not door.is_open, "vault closed")
	check(not kp.try_code("1234") and hud.subtitle.text.contains("Wrong"), "wrong code plays keypad_wrong")
	check(not gs.get_flag("ch01_code_recovered") and not door.is_open, "wrong code changes nothing")
	check(kp.try_code("2716") and gs.get_flag("ch01_code_recovered") and door.is_open, "2716 opens the vault door")
	await _free(lab)

func test_exit_goes_to_gallery_with_checkpoint() -> void:
	_reset()
	var lab := await _add()
	var x: Node = lab.get_node("ExitTrigger")
	check(x.next_scene == GALLERY and x.next_checkpoint == "ch01_code_recovered", "exit exports")
	check(ResourceLoader.exists(GALLERY), "gallery scene exists")
	await _free(lab)

func test_grille_drone_is_a_visual_only() -> void:
	_reset()
	var lab := await _add()
	var d: Node = lab.get_node("GrilleDrone")
	check(not d.is_in_group("enemy") and d.get_node("AnimationPlayer").has_animation("patrol"), "no AI, patrol path")
	await _free(lab)
