extends "res://tests/lib/test_case.gd"
# GPL-10: Kael's AnimationTree follows idle / run / crouch / air / dead; weapon hidden until owned.

const PlayerAnim := preload("res://scripts/movement/player_anim.gd")

func test_pick_rules() -> void:
	check(PlayerAnim.pick(false, 0, false, false, &"") == &"loco", "grounded = loco")
	check(PlayerAnim.pick(false, 0, true, false, &"") == &"crouch", "crouch")
	check(PlayerAnim.pick(true, 3, false, false, &"hit") == &"jump", "air beats one-shot, rising = jump")
	check(PlayerAnim.pick(true, -3, false, false, &"") == &"fall", "falling = fall")
	check(PlayerAnim.pick(false, 0, false, false, &"land") == &"land", "one-shot holds")
	check(PlayerAnim.pick(true, 0, true, true, &"hit") == &"death", "dead wins")

func test_tree_follows_player() -> void:
	var gs := tree.root.get_node("GameState")
	gs.new_game()
	var world := Node3D.new()
	var floor_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = Vector3(40, 1, 40)
	floor_body.add_child(cs)
	floor_body.position.y = -0.5
	world.add_child(floor_body)
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as CharacterBody3D
	world.add_child(p)
	tree.root.add_child(world)
	for i in 10: await tree.physics_frame
	var pb: AnimationNodeStateMachinePlayback = p.anim.tree.get("parameters/playback")
	await _settle()
	check(pb.get_current_node() == &"loco", "idle = loco, got %s" % pb.get_current_node())
	var weapon := p.find_child("Sidearm", true, false) as Node3D
	check(weapon != null and not weapon.visible, "sidearm hidden without the weapon")
	gs.add_item("energy_pistol", 1)
	await tree.physics_frame
	check(weapon.visible, "sidearm shown once owned")
	Input.action_press("move_forward")
	Input.action_press("sprint")
	for i in 40: await tree.physics_frame
	check(float(p.anim.tree.get("parameters/loco/blend_position")) > 4.0, "locomotion blend follows speed")
	Input.action_release("move_forward")
	Input.action_release("sprint")
	p.crouching = true
	for i in 20: await tree.physics_frame
	await _settle()
	check(pb.get_current_node() == &"crouch", "crouch state, got %s" % pb.get_current_node())
	p.crouching = false
	p.velocity.y = 8.0
	p.global_position.y += 0.3
	for i in 10: await tree.physics_frame
	for i in 8: await tree.process_frame
	check(pb.get_current_node() == &"jump" or pb.get_current_node() == &"fall", "airborne state, got %s" % pb.get_current_node())
	for i in 90: await tree.physics_frame
	p.take_damage(1e6)
	for i in 4: await tree.physics_frame
	await _settle()
	check(pb.get_current_node() == &"death", "dead state, got %s" % pb.get_current_node())
	world.queue_free()
	await tree.process_frame

func _settle() -> void:
	for i in 12: await tree.process_frame
	for i in 3: await tree.physics_frame
