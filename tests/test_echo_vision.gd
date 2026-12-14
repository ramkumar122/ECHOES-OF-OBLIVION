extends "res://tests/lib/test_case.gd"

const EchoVision := preload("res://scripts/abilities/echo_vision.gd")

func _ev(unlocked: bool) -> RefCounted:
	var gs: Node = tree.root.get_node("GameState")
	gs.new_game()
	if unlocked:
		gs.unlock_ability("echo_vision")
	return EchoVision.new(load("res://resources/abilities/echo_vision.tres"), gs)

func test_locked_until_ability_unlocked() -> void:
	var e := _ev(false)
	check(not e.toggle() and not e.active, "locked")
	tree.root.get_node("GameState").unlock_ability("echo_vision")
	check(e.toggle() and e.active, "unlocked works")

func test_drain_and_manual_off() -> void:
	var e := _ev(true)
	e.toggle()
	e.tick(2.0)
	check(is_equal_approx(e.energy, e.stats.max_energy - 2.0 * e.stats.drain), "drains")
	check(e.toggle() and not e.active, "manual off")
	check(e.cooldown == 0.0, "no cooldown on manual off")

func test_auto_off_cooldown_then_regen() -> void:
	var e := _ev(true)
	e.toggle()
	e.tick(100.0)
	check(not e.active and e.energy == 0.0, "auto off at 0")
	check(e.cooldown == e.stats.cooldown, "cooldown set")
	check(not e.toggle(), "cannot reactivate on cooldown")
	e.tick(e.stats.cooldown - 0.1)
	check(e.energy == 0.0, "no regen during cooldown")
	e.tick(0.2)
	e.tick(1.0)
	check(e.energy > e.stats.regen, "regen after cooldown")
	check(not e.toggle(), "below min energy")
	e.tick(10.0)
	check(e.toggle(), "activates once above min energy")
	check(is_equal_approx(e.fraction(), e.energy / e.stats.max_energy), "fraction")

func test_overlay_applied_and_removed() -> void:
	var gs: Node = tree.root.get_node("GameState")
	gs.new_game()
	gs.unlock_ability("echo_vision")
	var p: CharacterBody3D = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	tree.root.add_child(p)
	var target := Node3D.new()
	var mesh := MeshInstance3D.new()
	target.add_child(mesh)
	target.add_to_group("echo_visible")
	tree.root.add_child(target)
	p._toggle_echo()
	check(mesh.material_overlay != null, "highlight on")
	check(mesh.material_overlay.shader.resource_path.ends_with("echo_highlight.gdshader"), "highlight shader")
	check(p._screen.visible, "screen fx on")
	p._toggle_echo()
	check(mesh.material_overlay == null and not p._screen.visible, "off clears")
	target.queue_free()
	p.queue_free()
	await tree.process_frame
