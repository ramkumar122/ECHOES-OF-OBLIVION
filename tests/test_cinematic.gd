extends "res://tests/lib/test_case.gd"
# Cinematic: locks the player, skip/end restores control + camera + done_flag, never replays; pause works.

const Cinematic := preload("res://scripts/gameplay/cinematic.gd")

var root3: Node3D
var player: Node
var hud: Node
var cin: Node3D
var gs: Node

func _frames(n: int) -> void:
	for i in n:
		await tree.physics_frame

func _setup(length := 1.0) -> void:
	gs = tree.root.get_node("GameState")
	gs.new_game()
	root3 = Node3D.new()
	var floor_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = Vector3(20, 1, 20)
	cs.position.y = -0.5
	floor_body.add_child(cs)
	root3.add_child(floor_body)
	player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	root3.add_child(player)
	hud = (load("res://scenes/ui/hud.tscn") as PackedScene).instantiate()
	root3.add_child(hud)
	cin = Node3D.new()
	cin.set_script(Cinematic)
	cin.done_flag = "pk_test_cin"
	var cam := Camera3D.new()
	cam.name = "Camera3D"
	cin.add_child(cam)
	var ap := AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	var a := Animation.new()
	a.length = length
	var t := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(t, NodePath("Marker:position:x"))
	a.track_insert_key(t, 0.0, 0.0)
	a.track_insert_key(t, length, 5.0)
	var lib := AnimationLibrary.new()
	lib.add_animation("play", a)
	ap.add_animation_library("", lib)
	cin.add_child(ap)
	var marker := Node3D.new()
	marker.name = "Marker"
	cin.add_child(marker)
	root3.add_child(cin)
	tree.root.add_child(root3)
	await _frames(3)

func _teardown() -> void:
	tree.paused = false
	root3.queue_free()
	await tree.process_frame
	gs.new_game()

func test_play_locks_and_end_restores() -> void:
	await _setup(0.3)
	var pcam: Camera3D = player.get_node("CameraPivot/SpringArm3D/Camera3D")
	cin.play()
	check(cin.playing and not player.controls_enabled, "controls locked while playing")
	check(cin.get_node("Camera3D").current and not pcam.current, "cinematic camera current")
	check(hud.cinematic and hud.skip_prompt.visible, "hud in cinematic mode with skip prompt")
	await _frames(40)
	check(not cin.playing and player.controls_enabled, "controls restored at the end")
	check(pcam.current and not cin.get_node("Camera3D").current, "player camera restored")
	check(gs.get_flag("pk_test_cin"), "done_flag set")
	check(is_equal_approx(cin.get_node("Marker").position.x, 5.0), "end state applied")
	check(not hud.skip_prompt.visible, "skip prompt hidden")
	await _teardown()

func test_skip_by_hold_and_never_replays() -> void:
	await _setup(30.0)
	cin.play()
	check(not cin.tick_skip(0.5, true) and cin.playing, "half a second is not enough")
	check(not cin.tick_skip(0.4, false) and cin.playing, "releasing resets the hold")
	check(not cin.tick_skip(0.9, true) and cin.playing, "0.9 s still playing")
	check(cin.tick_skip(0.2, true), "1.1 s skips")
	check(not cin.playing and player.controls_enabled and gs.get_flag("pk_test_cin"), "skip restored control and set the flag")
	check(is_equal_approx(cin.get_node("Marker").position.x, 5.0), "skip applied the end state")
	cin.play()
	check(not cin.playing and player.controls_enabled, "does not replay once done_flag is set")
	await _teardown()

func test_pause_during_cinematic() -> void:
	await _setup(30.0)
	cin.play()
	await _frames(2)
	var menu = hud.get_node("Root/PauseMenu")
	check(menu.toggle() and tree.paused and menu.visible, "pause menu opens during a cinematic")
	var x: float = cin.get_node("Marker").position.x
	await _frames(5)
	check(cin.get_node("Marker").position.x == x, "animation frozen while paused")
	check(menu.toggle() and not tree.paused, "and resumes")
	await _teardown()
