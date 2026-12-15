extends "res://tests/lib/test_case.gd"

const LAB := "res://scenes/chapters/ch01_lab/ch01_lab.tscn"

var lab: Node
var p: CharacterBody3D

func _setup() -> void:
	tree.root.get_node("GameState").new_game()
	tree.root.get_node("GameState").set_flag("ch01_awake") # not a New Game: skip the opening cinematic (it locks controls)
	lab = (load(LAB) as PackedScene).instantiate()
	tree.root.add_child(lab)
	p = lab.get_node("Player")
	await _frames(5) # settle on floor

func _teardown() -> void:
	for a in InputMap.get_actions():
		Input.action_release(a)
	lab.queue_free()
	await tree.process_frame

func _frames(n: int) -> void:
	for i in n:
		await tree.physics_frame

func test_move_forward() -> void:
	await _setup()
	var z0 := p.global_position.z
	Input.action_press("move_forward")
	await _frames(30)
	check(p.global_position.z < z0 - 0.5, "moved toward -Z (dz=%f)" % (p.global_position.z - z0))
	await _teardown()

func test_jump_and_land() -> void:
	await _setup()
	var y0 := p.global_position.y
	Input.action_press("jump")
	await _frames(2)
	Input.action_release("jump")
	var peak := y0
	for i in 90:
		await tree.physics_frame
		peak = maxf(peak, p.global_position.y)
	check(peak > y0 + 1.0, "rose (peak %f)" % peak)
	check(p.is_on_floor() and absf(p.global_position.y - y0) < 0.1, "landed")
	await _teardown()

func test_sprint_drains_stamina() -> void:
	await _setup()
	Input.action_press("move_forward")
	Input.action_press("sprint")
	await _frames(30)
	check(p.stamina.value < p.stamina.max_value - 5.0, "stamina drained (%f)" % p.stamina.value)
	await _teardown()

func test_cannot_stand_in_duct() -> void:
	await _setup()
	p.global_position = Vector3(0, 0.02, -14)
	var ev := InputEventAction.new() # crouch is handled in _unhandled_input
	ev.action = "crouch"
	ev.pressed = true
	Input.parse_input_event(ev)
	await tree.process_frame # input is flushed per idle frame, not per physics frame
	await tree.process_frame
	await _frames(2)
	check(p.crouching, "crouched")
	p.global_position = Vector3(0, 0.02, -18)
	await _frames(3)
	p._toggle_crouch()
	check(p.crouching, "still crouching under duct")
	p.global_position = Vector3(0, 0.02, -12)
	await _frames(3)
	p._toggle_crouch()
	check(not p.crouching, "can stand outside duct")
	await _teardown()
