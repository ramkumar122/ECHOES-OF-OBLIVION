extends SceneTree
# QA-4 area screenshots at 1080p. One scene per run:
#   godot --path . --windowed --resolution 1920x1080 -s res://tools/benchmarks/qa4_shots.gd -- scene=lab|gallery|surface|ui out=/abs/dir
# Saves go to user://qa4_saves. Positions are the player's feet; yaw 0 looks down -Z, +90 looks down -X.

const LAB := "res://scenes/chapters/ch01_lab/ch01_lab.tscn"
const GALLERY := "res://scenes/chapters/ch01_gallery/ch01_gallery.tscn"
const SURFACE := "res://scenes/chapters/ch01_surface/ch01_surface.tscn"
const FLAGS_BY_SCENE := {
	"lab": ["ch01_awake", "pk_ch01_cine_opening"],
	"gallery": ["ch01_awake", "pk_ch01_cine_opening", "ch01_ward_exited", "ch01_first_flicker", "ch01_duct_cleared", "ch01_drone_hall_cleared", "ch01_echo_vision_unlocked", "ch01_code_recovered"],
	"surface": ["ch01_awake", "pk_ch01_cine_opening", "ch01_ward_exited", "ch01_first_flicker", "ch01_duct_cleared", "ch01_drone_hall_cleared", "ch01_echo_vision_unlocked", "ch01_code_recovered", "ch01_power_restored", "ch01_lockdown_escaped"],
}
## [name, position, yaw degrees, pitch degrees, hook]
const LAB_SHOTS := [
	["ward_pods", Vector3(0, 0.1, 2), 0, -8, ""],
	["ward_door", Vector3(0, 0.1, -5), 180, -8, ""],
	["corridor", Vector3(0, 0.1, -11), 0, -6, ""],
	["corridor_flicker", Vector3(0, 0.1, -11), 0, -6, "flicker"],
	["crawlway", Vector3(0, 0.1, -17.5), 0, -10, "crouch"],
	["records_wing", Vector3(-6.5, 0.1, -23), 90, -8, ""],
	["records_office", Vector3(-12.5, 0.1, -21.5), 90, -8, ""],
	["hall_entry", Vector3(0, 0.1, -30), 0, -8, ""],
	["hall_mid", Vector3(0, 0.1, -43), 0, -8, ""],
	["hall_security_post", Vector3(-6, 0.1, -31.5), 90, -8, ""],
	["theatre", Vector3(0, 0.1, -61.5), 0, -8, ""],
	["theatre_chair", Vector3(1, 0.1, -64.5), 0, -10, ""],
	["vault_antechamber", Vector3(0, 0.1, -71.5), 0, -6, ""],
	["vault_residue", Vector3(0, 0.1, -74), 0, -8, "residue"],
	["vault_residue_theatre_door", Vector3(-1.1, 0.1, -73.5), 168, -4, "residue"],
	["vault_keypad", Vector3(1.4, 0.1, -76), -90, -10, "residue"],
	["vault_landing", Vector3(0, 0.1, -80), 0, -6, "vault_open"],
]
const GALLERY_SHOTS := [
	["entry_landing", Vector3(0, 0.1, 0), 0, -6, ""],
	["gallery_floor", Vector3(0, 0.1, -8), 0, -6, ""],
	["gallery_looking_back", Vector3(0, 0.1, -20), 180, -10, ""],
	["breaker1", Vector3(-15, 0.1, -24), 90, -8, ""],
	["west_catwalk", Vector3(-17, 4.6, -10), 0, -8, ""],
	["breaker2", Vector3(-16, 4.6, -36), 0, -8, ""],
	["east_catwalk_gap", Vector3(17, 4.6, -29), 180, -10, ""],
	["breaker3", Vector3(17, 4.6, -14), 180, -8, ""],
	["brenn_office", Vector3(20, 0.1, -23.5), -90, -8, ""],
	["service_passage", Vector3(0, 0.1, -46), 0, -6, ""],
	["lockdown_passage", Vector3(0, 0.1, -48), 0, -6, "lockdown"],
	["lockdown_gallery", Vector3(0, 0.1, -12), 0, -8, "lockdown"],
	["shaft_room", Vector3(0, 0.1, -72), 0, -6, ""],
	["lift_ride_start", Vector3(0, 3.7, -78.5), 0, -6, "ride:0.5"],
	["lift_ride_mid", Vector3(0, 3.7, -78.5), 0, -6, "ride:7"],
]
const SURFACE_SHOTS := [
	["alcove", Vector3(0, 0.1, 0), 0, -6, ""],
	["hangar_wide", Vector3(0, 0.1, -4), 0, -8, ""],
	["hangar_locker", Vector3(-12, 0.1, -6), 90, -8, ""],
	["hangar_dispenser", Vector3(11, 0.1, -17.5), -70, -8, ""],
	["guardian_closeup_dormant", Vector3(0, 0.1, -25), 0, -6, ""],
	["guardian_closeup_fight", Vector3(0, 0.1, -22), 0, -8, "fight_close"],
	["guardian_dormant", Vector3(0, 0.1, -6), 0, -6, ""],
	["guardian_fight", Vector3(0, 0.1, -7), 0, -8, "fight"],
	["guardian_fight_phase2", Vector3(2, 0.1, -9), 0, -8, "fight2"],
	["guardian_defeated", Vector3(0, 0.1, -9), 0, -8, "defeated"],
	["gate_open", Vector3(0, 0.1, -30), 0, -6, "gate_open"],
	["terrace", Vector3(0, 0.1, -48), 0, -4, "gate_open"],
	["terrace_city", Vector3(0, 0.1, -52), 0, 6, "gate_open"],
]
var _out := "/tmp"
var _only: PackedStringArray = []

func _initialize() -> void:
	var scene := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("only="):
			_only = a.substr(5).split(",")
		elif a.begins_with("scene="):
			scene = a.substr(6)
	var gs := root.get_node("GameState")
	gs.save_dir = "user://qa4_saves"
	gs.new_game()
	for f in FLAGS_BY_SCENE.get(scene, []):
		gs.set_flag(f)
	if scene in ["gallery", "surface"]:
		gs.add_item("energy_pistol")
		gs.add_item("energy_pistol_mag", 8)
		gs.add_item("energy_cell", 12)
		gs.unlock_ability("echo_vision")
	match scene:
		"lab":
			_run_level(LAB, LAB_SHOTS, "opening")
		"gallery":
			_run_level(GALLERY, GALLERY_SHOTS, "")
		"surface":
			_run_level(SURFACE, SURFACE_SHOTS, "ending")
		"ui":
			_run_ui()
		_:
			print("scene=lab|gallery|surface|ui")
			quit(1)

func _shot(name: String) -> void:
	for i in 12:
		await process_frame
	var img := root.get_texture().get_image()
	img.save_png(_out.path_join("qa4_%s.png" % name)) # full-res; tools/benchmarks/qa4/ keeps 1280 px JPEG copies (sips)
	print("SHOT ", name, " ", img.get_size())

func _run_ui() -> void:
	var menu := (load("res://scenes/ui/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await _shot("main_menu")
	menu.queue_free()
	var gs := root.get_node("GameState")
	for f in FLAGS_BY_SCENE["surface"]:
		gs.set_flag(f)
	gs.set_flag("ch01_complete")
	gs.set_flag("ch01_drones_disabled", 3)
	gs.set_flag("frag_ch01_drawing")
	var cc := (load("res://scenes/ui/chapter_complete.tscn") as PackedScene).instantiate()
	root.add_child(cc)
	await _shot("chapter_complete")
	quit()

func _run_level(path: String, shots: Array, cinematic: String) -> void:
	var gs := root.get_node("GameState")
	# Cinematic shots first (they need a fresh state for the opening); then the free-camera area shots.
	if cinematic == "opening":
		gs.new_game() # New Game: the opening plays
	var lv := (load(path) as PackedScene).instantiate()
	root.add_child(lv)
	for i in 30:
		await process_frame
	var pl := lv.get_node("Player")
	if cinematic == "opening":
		await _cine(lv.get_node("OpeningCinematic"), "opening", [1.0, 6.0, 11.0, 16.0, 22.0, 28.0, 34.0, 39.5])
		for f in FLAGS_BY_SCENE["lab"]:
			gs.set_flag(f)
	await _hide_enemies(false)
	for s in shots:
		if not _only.is_empty() and not s[0] in _only:
			continue
		pl.global_position = s[1]
		pl.velocity = Vector3.ZERO
		pl.get_node("CameraPivot").rotation.y = deg_to_rad(s[2])
		pl.get_node("CameraPivot").rotation.x = deg_to_rad(s[3])
		pl.health = pl.max_health
		await _hook(lv, pl, s[4])
		await _shot(s[0])
		await _unhook(lv, pl, s[4])
	if path == LAB:
		gs.set_flag("ch01_drone_hall_cleared")
		pl.global_position = Vector3(0, 0.1, -67)
		pl.velocity = Vector3.ZERO
		lv.get_node("CalibrationTerminal").interact(pl)
		await _cine(lv.get_node("TheatreCinematic"), "theatre", [1.0, 6.0, 12.0, 18.0, 24.0, 30.0, 33.5])
	if cinematic == "ending":
		pl.global_position = Vector3(0, 0.1, -48)
		gs.set_flag("ch01_guardian_defeated")
		await _cine_ending(lv)
	quit()

func _hide_enemies(on: bool) -> void:
	for e in get_nodes_in_group("enemy"):
		e.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT

func _hook(lv: Node, pl: Node, hook: String) -> void:
	var gs := root.get_node("GameState")
	match hook.split(":")[0]:
		"flicker":
			lv.get_node("FlickerGhosts").force_visible = true
		"residue":
			lv.get_node("BrennResidue").force_visible = true
		"crouch":
			pl.call("_toggle_crouch")
		"vault_open":
			gs.set_flag("ch01_code_recovered")
			for i in 90:
				await process_frame
		"lockdown":
			gs.set_flag("ch01_breakers_on", 3)
			gs.set_flag("ch01_power_restored")
			var a := lv.get_node_or_null("Env/Lockdown") as AnimationPlayer
			if a:
				a.play("lockdown")
		"fight":
			lv.start_fight()
			for i in 90:
				await process_frame
				pl.health = pl.max_health
		"fight_close":
			lv.start_fight()
			for i in 150:
				await process_frame
				pl.health = pl.max_health
		"fight2":
			lv.start_fight()
			lv.guardian.logic.health = lv.guardian.max_health * 0.4
			for i in 150:
				await process_frame
				pl.health = pl.max_health
		"defeated":
			lv.start_fight()
			lv.guardian.logic.hurt(1e9)
			for i in 90:
				await process_frame
		"gate_open":
			gs.set_flag("ch01_guardian_defeated")
			for i in 5:
				await process_frame
			lv.get_node("Gate").position.y = -6.1
		"ride":
			var t := float(hook.split(":")[1])
			var b := lv.get_node("Lift/BoardTrigger")
			pl.global_position = b.global_position
			gs.set_flag("ch01_lockdown_escaped")
			var sh := lv.get_node("Shaft")
			sh.change_scene = false
			Engine.time_scale = 8.0
			for i in 3000:
				await physics_frame
				if sh.t >= t:
					break
			Engine.time_scale = 1.0
			pl.velocity = Vector3.ZERO

func _unhook(lv: Node, pl: Node, hook: String) -> void:
	match hook.split(":")[0]:
		"flicker":
			lv.get_node("FlickerGhosts").force_visible = false
		"residue":
			lv.get_node("BrennResidue").force_visible = false
		"crouch":
			pl.call("_toggle_crouch")
		"fight", "fight_close", "fight2", "defeated":
			lv.guardian.reset()
			lv.fight_started = false
			root.get_node("Music").clear_override()

func _cine(cin: Node, name: String, times: Array) -> void:
	if not cin.playing:
		cin.play()
	var ap: AnimationPlayer = cin.get_node("AnimationPlayer")
	for t in times:
		ap.seek(t, true)
		await _shot("%s_cinematic_%02d" % [name, int(t)])
	cin.skip()
	await process_frame

func _cine_ending(lv: Node) -> void:
	var cin: Node = lv.get_node("EndingCinematic")
	lv.scene_change_enabled = false
	cin.play()
	var ap: AnimationPlayer = cin.get_node("AnimationPlayer")
	for t in [2.0, 7.0, 11.0, 17.0, 21.0, 27.0, 36.0, 43.5]:
		ap.seek(t, true)
		await _shot("ending_cinematic_%02d" % int(t))
	cin.skip()
