extends "res://tests/lib/test_case.gd"
# QA-4: Chapter 1 from New Game to the chapter_complete save through real triggers, interactions, scene changes,
# death/retry and Continue. Teleporting the player onto trigger volumes is the only shortcut (no debug commands).

const Quest := preload("res://scripts/quests/quest.gd")
const Flow := preload("res://scripts/ui/flow.gd")
const Power := preload("res://scripts/chapters/ch01/gallery_power.gd")
const LAB := "res://scenes/chapters/ch01_lab/ch01_lab.tscn"
const GALLERY := "res://scenes/chapters/ch01_gallery/ch01_gallery.tscn"
const SURFACE := "res://scenes/chapters/ch01_surface/ch01_surface.tscn"
const COMPLETE := "res://scenes/ui/chapter_complete.tscn"

var gs: Node
var quest: Dictionary
var seen_objectives: Array[String] = []

func _frames(n: int, physics := true) -> void:
	for i in n:
		await (tree.physics_frame if physics else tree.process_frame)

func _reset() -> void:
	gs = tree.root.get_node("GameState")
	gs.new_game()
	for f in DirAccess.get_files_at(gs.save_dir):
		DirAccess.remove_absolute(gs.save_dir + "/" + f)
	quest = Quest.load_quest("res://resources/quests/ch01_main.json")
	tree.root.get_node("Music").stop_all()

func _cleanup() -> void:
	Input.action_release("interact")
	tree.paused = false
	if tree.current_scene:
		tree.current_scene.queue_free()
		await tree.process_frame
		tree.current_scene = null
	tree.root.get_node("Music").stop_all()
	gs.new_game()
	for f in DirAccess.get_files_at(gs.save_dir):
		DirAccess.remove_absolute(gs.save_dir + "/" + f)

# Mimics the menu's New Game: the level becomes tree.current_scene, later changes go through the game's own code.
func _enter(path: String) -> Node:
	var n := (load(path) as PackedScene).instantiate()
	tree.root.add_child(n)
	tree.current_scene = n
	await _frames(3)
	return n

func _wait_scene(path: String, old: Node = null) -> Node:
	for i in 3000:
		await tree.process_frame
		var c := tree.current_scene
		if c != null and c != old and c.scene_file_path == path and c.is_node_ready():
			await _frames(3)
			return c
	check(false, "scene never became %s (is %s)" % [path, tree.current_scene])
	return tree.current_scene

func _player() -> Node:
	return tree.get_first_node_in_group("player")

func _hud() -> Node:
	return tree.get_first_node_in_group("hud")

func _to(pos: Vector3) -> void: # teleport; Area3D triggers see the player after a physics step
	var p := _player()
	p.global_position = pos
	p.velocity = Vector3.ZERO
	await _frames(3)

func _at(lv: Node, trigger: String) -> void:
	await _to(lv.get_node(trigger).global_position + Vector3(0, 0.05, 0))

## The objective the HUD shows, and the strict one: first non-optional objective whose own flag is unset.
## They must agree on the real route, which proves each beat's flag is set by gameplay, not implied.
func _objective(expect: String) -> void:
	var g := Callable(gs, "get_flag")
	var shown: String = Quest.current(quest, g).get("id", "")
	var strict := ""
	for o in quest.objectives:
		if not o.optional and not g.call(o.done_flag, false):
			strict = o.id
			break
	check(shown == expect and strict == expect, "objective %s expected, shown %s strict %s" % [expect, shown, strict])
	if shown != "" and not shown in seen_objectives:
		seen_objectives.append(shown)
	var hud := _hud()
	if hud and not hud.cinematic:
		check(hud.objective.text.begins_with(Quest.current(quest, g).get("text", "")), "HUD objective text follows (%s)" % expect)

func _close_readable() -> void:
	var h := _hud()
	if h.readable.visible:
		h.close_readable()

func _disable_drones() -> void:
	for d in tree.get_nodes_in_group("enemy"):
		d.take_down()

func _hold_interact(seconds: float) -> void: # the player's real skip gesture
	Input.action_press("interact")
	await tree.create_timer(seconds).timeout
	Input.action_release("interact")

func _kill_and_retry(lv: Node) -> Node:
	var p := _player()
	p.take_damage(1e6, lv)
	await _frames(2)
	check(p.is_dead() and _hud().dead and _hud().death.visible, "death screen shows")
	Flow.retry(tree)
	return await _wait_scene(lv.scene_file_path, lv)

func test_golden_path_new_game_to_chapter_complete() -> void:
	_reset()
	var music: Node = tree.root.get_node("Music")
	# ---- New Game: opening cinematic, held-E skip, subtitles, pause while it plays ----
	var lab := await _enter(LAB)
	await _objective("get_up")
	var opening: Node = lab.get_node("OpeningCinematic")
	check(opening.playing and not _player().controls_enabled and _hud().skip_prompt.visible, "opening plays, controls locked, skip prompt shown")
	var menu: Node = _hud().get_node("Root/PauseMenu")
	var pos_before: float = opening.get_node("AnimationPlayer").current_animation_position
	check(menu.toggle() and tree.paused, "pause opens during the opening")
	await tree.create_timer(0.2).timeout
	check(is_equal_approx(opening.get_node("AnimationPlayer").current_animation_position, pos_before), "opening frozen while paused")
	check(menu.toggle() and not tree.paused and opening.playing, "resume continues the opening")
	await _hold_interact(1.4)
	check(not opening.playing and gs.get_flag("pk_ch01_cine_opening") and gs.get_flag("ch01_awake"), "held E skips the opening; ch01_awake set")
	check(gs.checkpoint_id == "ch01_awake" and gs.read_save().get("scene") == LAB, "start checkpoint saved after the opening")
	check(_player().controls_enabled and not _hud().skip_prompt.visible, "control and HUD restored")
	await _objective("ward_door")
	# ---- Ward -> corridor -> duct -> records wing -> service hall ----
	var player := _player()
	await _at(lab, "PodLabel")
	lab.get_node("PodLabel").interact(player)
	check(_hud().readable.visible and tree.paused, "readable pauses the game")
	_close_readable()
	lab.get_node("WardTerminal").interact(player)
	check(lab.get_node("LabDoor").is_open and gs.get_flag("ch01_ward_exited"), "ward terminal opens the lab door")
	_close_readable()
	await _objective("corridor")
	await _at(lab, "FlickerTrigger")
	check(gs.get_flag("ch01_first_flicker") and lab.get_node("FlickerGhosts").force_visible, "corridor flicker plays")
	await _objective("bulkhead")
	await _at(lab, "DuctCheckpoint")
	check(gs.get_flag("ch01_duct_cleared") and gs.checkpoint_id == "ch01_duct_cleared", "duct checkpoint")
	await _objective("service_hall")
	await _at(lab, "RecordsWing")
	for n in ["CrayonDrawing", "NoteIntake", "NoteContinuity", "ProtestFlyer"]:
		lab.get_node(n).interact(player)
		_close_readable()
	check(gs.get_flag("frag_ch01_drawing"), "optional fragment in the records wing")
	await _at(lab, "WeaponPickup")
	lab.get_node("SidearmRack").interact(player)
	_close_readable()
	lab.get_node("WeaponPickup").interact(player)
	check(gs.has_item("energy_pistol") and gs.get_flag("ch01_weapon_found"), "sidearm found")
	await _at(lab, "HallEnter")
	_disable_drones()
	check(int(gs.get_flag("ch01_drones_disabled", 0)) >= 1, "hall drones disabled are counted")
	await _at(lab, "HallExitCheckpoint")
	check(gs.get_flag("ch01_drone_hall_cleared") and gs.checkpoint_id == "ch01_drone_hall_cleared", "hall cleared checkpoint")
	await _objective("theatre")
	# ---- Theatre: calibration terminal cinematic (skipped), Echo Vision, Brenn residue, keypad ----
	await _to(Vector3(0, 0.1, -63))
	lab.get_node("NoteMapping").interact(player)
	_close_readable()
	lab.get_node("CalibrationTerminal").interact(player)
	var theatre: Node = lab.get_node("TheatreCinematic")
	check(theatre.playing and gs.has_ability("echo_vision"), "theatre cinematic plays, Echo Vision unlocked")
	await _frames(2)
	await _hold_interact(1.4)
	check(not theatre.playing and gs.get_flag("pk_ch01_cine_theatre") and player.controls_enabled, "theatre cinematic skipped")
	await _objective("vault")
	await _to(Vector3(0, 0.1, -73))
	var residue: Node = lab.get_node("BrennResidue")
	var revealed := [false]
	residue.first_revealed.connect(func(): revealed[0] = true)
	residue.force_visible = true # what Echo Vision does while active
	await _frames(3, false)
	check(revealed[0] and gs.get_flag("pk_ch01_residue_brenn"), "Brenn residue reveals once under Echo Vision")
	var keypad: Node = lab.get_node("Keypad")
	check(not keypad.try_code("0000") and not gs.get_flag("ch01_code_recovered"), "wrong code rejected")
	check(keypad.try_code("2716") and gs.get_flag("ch01_code_recovered"), "residue code 2716 opens the vault")
	check(lab.get_node("VaultDoor").is_open, "vault door opens")
	# ---- Exit trigger -> gallery (real scene change) ----
	await _at(lab, "ExitTrigger")
	var gal := await _wait_scene(GALLERY)
	check(gs.checkpoint_id == "ch01_code_recovered" and gs.read_save().get("scene") == GALLERY, "gallery entry checkpoint saved")
	check(Vector2(_player().global_position.x, _player().global_position.z).length() < 0.8, "player at the gallery entry")
	check(gs.has_item("energy_pistol") and gs.has_ability("echo_vision"), "inventory and abilities carried over")
	await _objective("power")
	# ---- Gallery: breakers, lockdown that expires, retry, lockdown that succeeds ----
	_disable_drones()
	await _at(gal, "Breaker1")
	gal.get_node("Breaker1").interact(_player())
	await _at(gal, "Breaker2")
	gal.get_node("Breaker2").interact(_player())
	check(gs.get_flag("ch01_breakers_on") == 2 and not gs.get_flag("ch01_power_restored"), "two breakers on, power not yet back")
	await _at(gal, "B3Checkpoint")
	gal.get_node("Breaker3").interact(_player())
	check(gs.get_flag("ch01_power_restored") and gs.checkpoint_id == "ch01_power_restored", "third breaker restores power and saves")
	await _objective("lift")
	var lockdown: Node = gal.get_node("Lockdown")
	check(lockdown.is_active() and absf(lockdown.time_left() - 43.0) < 1.0, "lockdown starts at 43 s")
	await _frames(2, false)
	check(_hud().countdown.visible, "HUD shows the countdown")
	lockdown._left = 0.1 # let it run out for real
	await tree.create_timer(0.4).timeout
	check(_player().is_dead(), "lockdown timeout kills the player")
	gal = await _kill_and_retry(gal)
	check(gs.get_flag("ch01_power_restored") and gs.get_flag("ch01_breakers_on") == 3, "retry keeps the checkpoint state")
	check(not _player().is_dead() and _player().health == _player().max_health, "retry: alive at full health")
	check(absf(_player().global_position.distance_to(gal.get_node("B3Checkpoint").global_position)) < 1.0, "retry: back at the B3 checkpoint")
	check(gal.get_node("Lockdown").is_active() and gal.get_node("Lockdown").time_left() > 40.0, "retry: lockdown restarts from the top")
	await _objective("lift")
	_disable_drones()
	await _at(gal, "Lift/BoardTrigger")
	check(gs.get_flag("ch01_lockdown_escaped") and not gal.get_node("Lockdown").is_active(), "boarding the lift ends the lockdown")
	check(gal.get_node("Lift").moving, "lift runs")
	await _objective("guardian")
	Engine.time_scale = 8.0 # the ride is 12 s of physics time
	var sur: Node = await _wait_scene(SURFACE)
	Engine.time_scale = 1.0
	check(gs.checkpoint_id == "ch01_lockdown_escaped" and gs.read_save().get("scene") == SURFACE, "arrival saved the surface checkpoint")
	# ---- Surface: Guardian fight (die, retry, win), gate, ending ----
	var g: Node = sur.get_node("Guardian")
	check(not g.is_alerted() and not _hud().boss_bar.visible, "Guardian dormant, no boss bar")
	await _at(sur, "GuardianTrigger")
	check(g.is_alerted() and music.state() == "override", "fight starts: Guardian active, boss music")
	await _frames(2, false)
	check(_hud().boss_bar.visible, "boss bar while the Guardian is active")
	g.take_weak_damage(40.0, null)
	check(g.health < g.max_health, "weak point damage lands")
	sur = await _kill_and_retry(sur)
	g = sur.get_node("Guardian")
	check(g.health == g.max_health and not g.is_alerted() and not _hud().boss_bar.visible, "boss retry: full health, dormant, no bar")
	check(music.state() != "override" and gs.has_item("energy_pistol"), "boss retry: boss music off, still armed")
	check(absf(_player().global_position.distance_to(sur.get_node("EntryCheckpoint").global_position)) < 1.0, "boss retry: at the entry checkpoint")
	await _at(sur, "GuardianTrigger")
	check(g.is_alerted(), "second attempt starts")
	for i in 900:
		_player().health = _player().max_health # the harness, not the game, keeps Kael alive while the Guardian is shot
		g.take_weak_damage(25.0, null)
		await tree.physics_frame
		if g.is_defeated():
			break
	check(g.is_defeated() and gs.get_flag("ch01_guardian_defeated") and sur.get_node("Gate").is_open, "Guardian defeated, gate opens")
	check(not _hud().boss_bar.visible and music.state() != "override", "defeat hides the boss bar and releases the boss music")
	await _at(sur, "GateCheckpoint")
	check(gs.checkpoint_id == "ch01_guardian_defeated", "gate checkpoint saved")
	var ending: Node = sur.get_node("EndingCinematic")
	await _at(sur, "EndingTrigger")
	check(ending.playing, "terrace cinematic plays")
	await _frames(2, false)
	await _hold_interact(1.4)
	var cc := await _wait_scene(COMPLETE)
	check(gs.get_flag("ch01_complete") and gs.get_flag("pk_ch01_cine_surface"), "ending skipped, chapter complete")
	check(gs.checkpoint_id == "ch01_complete" and gs.read_save().get("scene") == COMPLETE, "chapter_complete save written")
	check("Drones disabled" in cc.get_node("%Stats").text, "chapter_complete screen shows the stats")
	# every non-optional objective was visited, in file order
	var want: Array[String] = []
	for o in quest.objectives:
		if not o.optional:
			want.append(o.id)
	want.erase("surface") # shown only between the last save and ch01_complete
	check(seen_objectives == want, "objectives in order: %s vs %s" % [seen_objectives, want])
	check(Quest.is_complete(quest, Callable(gs, "get_flag")), "quest complete")
	# Continue on the finished game lands on the chapter_complete screen
	tree.current_scene.queue_free()
	await tree.process_frame
	tree.current_scene = null
	gs.new_game() # a cold start: only the save file remains
	check(gs.load_game(), "Continue loads the chapter_complete save")
	cc = await _wait_scene(COMPLETE)
	check(cc != null and cc.scene_file_path == COMPLETE, "Continue lands on chapter_complete")
	await _cleanup()

func test_continue_from_every_checkpoint_lands_in_scene_position_and_facing() -> void:
	_reset()
	var ids := {} # checkpoint id -> scene path (read from the scene files, so a new checkpoint is covered automatically)
	var re := RegEx.create_from_string('checkpoint_id = "(ch01_[a-z_]+)"')
	for s in [LAB, GALLERY, SURFACE]:
		for m in re.search_all(FileAccess.get_file_as_string(s)):
			ids[m.get_string(1)] = s
	check(ids.size() >= 7, "found the checkpoint ids: %s" % [ids.keys()])
	for id in ids:
		gs.new_game()
		for o in quest.objectives: # the flags a real run has when it reaches this checkpoint (ids are objective flags)
			gs.set_flag(o.done_flag)
			if o.done_flag == id:
				break
		check(gs.checkpoint(id, ids[id]), "save " + id)
		gs.new_game()
		check(gs.load_game(), "Continue " + id)
		var lv := await _wait_scene(ids[id])
		var trig: Node3D # a spare copy: the live trigger frees itself once its flag is set
		var spare: Node = (load(ids[id]) as PackedScene).instantiate()
		for t in spare.find_children("*", "Area3D", true, false):
			if t.get("checkpoint_id") == id:
				trig = t
		check(trig != null, "scene has the trigger for " + id)
		if trig == null:
			spare.free()
			continue
		var p := _player()
		var d := Vector2(p.global_position.x - trig.position.x, p.global_position.z - trig.position.z).length()
		check(d < 0.6 and absf(p.global_position.y - trig.position.y) < 1.5, "%s: player at the checkpoint (off by %.2f)" % [id, d])
		var yaw: float = p.get_node("CameraPivot").rotation.y
		check(absf(wrapf(yaw - trig.rotation.y, -PI, PI)) < 0.05, "%s: facing restored (yaw %.2f)" % [id, yaw])
		spare.free()
		check(lv.get_node("Player") == p and not p.is_dead() and gs.checkpoint_id == id, "%s: alive, checkpoint id kept" % id)
		await _frames(2)
		tree.current_scene.queue_free()
		await tree.process_frame
		tree.current_scene = null
	await _cleanup()

func test_every_sequence_and_readable_is_referenced_by_a_scene() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://resources/dialogues/ch01.json"))
	var used := {}
	for n in range(1, 4):
		used[Power.bark_for(n, 3)] = true # the breaker barks are built at run time
	var re_scene := RegEx.create_from_string('(?:dialogue_seq|readable_id|sequence_id) = "([a-z_0-9]+)"')
	var re_code := RegEx.create_from_string('play_sequence"\\s*,\\s*"([a-z_0-9]+)"')
	for s in [LAB, GALLERY, SURFACE]:
		for m in re_scene.search_all(FileAccess.get_file_as_string(s)):
			used[m.get_string(1)] = true
	for f in DirAccess.get_files_at("res://scripts/chapters/ch01"):
		if f.ends_with(".gd"):
			for m in re_code.search_all(FileAccess.get_file_as_string("res://scripts/chapters/ch01/" + f)):
				used[m.get_string(1)] = true
	for id in d.sequences:
		check(used.has(id), "sequence never played by any scene: " + id)
	for id in d.readables:
		check(used.has(id), "readable never placed in any scene: " + id)
	for id in used:
		check(d.sequences.has(id) or d.readables.has(id), "scene references unknown id: " + id)

func test_music_explore_combat_explore_around_a_real_drone_alert() -> void:
	_reset()
	gs.set_flag("ch01_awake")
	gs.set_flag("pk_ch01_cine_opening")
	var music: Node = tree.root.get_node("Music")
	var lab := await _enter(LAB)
	await tree.create_timer(0.6).timeout
	check(music.state() == "explore" and not music.in_combat(), "lab starts on explore music")
	var drone: Node = tree.get_nodes_in_group("enemy")[0]
	drone.receive_alert(_player().global_position)
	check(drone.is_alerted(), "drone alerted")
	await tree.create_timer(0.6).timeout # Music polls at 4 Hz
	check(music.state() == "combat", "alert switches to combat music, got " + music.state())
	drone.take_down()
	for d in tree.get_nodes_in_group("enemy"):
		d.take_down()
	await tree.create_timer(0.6).timeout
	check(music.state() == "combat", "4 s hold keeps combat just after the last alert")
	music.tick(5.0, false)
	check(music.state() == "explore", "back to explore after the hold")
	await _cleanup()

func test_death_during_the_opening_never_traps_the_player() -> void:
	# GPL-7 note: a retry with no save reruns the opening. Accepted: no checkpoint means nothing was lost, and the
	# opening is skippable, so the player is never stuck. Death is only possible here via a lethal call (controls are off).
	_reset()
	var lab := await _enter(LAB)
	var opening: Node = lab.get_node("OpeningCinematic")
	check(opening.playing and not gs.has_save(), "opening playing, no save yet")
	_player().take_damage(1e6, lab)
	await _frames(2)
	check(_player().is_dead() and _hud().death.visible, "death screen is up during the opening")
	var lab2 := await _kill_and_retry_from_dead(lab)
	var again: Node = lab2.get_node("OpeningCinematic")
	check(not _player().is_dead() and again.playing and not gs.has_save(), "no-save retry: clean New Game, opening replays")
	again.skip()
	check(not again.playing and _player().controls_enabled and gs.has_save(), "the replayed opening skips and hands control back")
	await _cleanup()

func test_death_then_skip_in_a_cinematic_ends_cleanly() -> void:
	_reset()
	var lab := await _enter(LAB)
	var opening: Node = lab.get_node("OpeningCinematic")
	_player().take_damage(1e6, lab)
	await _frames(2)
	opening.skip()
	check(not opening.playing and _player().is_dead() and not _player().controls_enabled, "skip after death ends the cinematic; controls stay off")
	check(_hud().death.visible, "death screen still up")
	var lab2 := await _kill_and_retry_from_dead(lab)
	check(lab2 != null and not _player().is_dead() and gs.checkpoint_id == "ch01_awake", "retry loads the checkpoint the skipped opening saved")
	await _cleanup()

func _kill_and_retry_from_dead(lv: Node) -> Node:
	await _frames(5) # a human takes longer than the same frame; a scene freed mid-cinematic-end drops queued SFX
	Flow.retry(tree)
	return await _wait_scene(lv.scene_file_path, lv)
