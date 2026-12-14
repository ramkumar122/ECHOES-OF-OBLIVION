extends "res://tests/lib/test_case.gd"

const Pistol := preload("res://scripts/combat/pistol.gd")
const PLAYER := "res://scenes/player/player.tscn"

func _gs() -> Node:
	var gs: Node = tree.root.get_node("GameState")
	gs.new_game()
	return gs

func _pistol(gs: Node) -> RefCounted:
	return Pistol.new(load("res://resources/weapons/energy_pistol.tres"), gs)

func _player() -> CharacterBody3D:
	var p: CharacterBody3D = (load(PLAYER) as PackedScene).instantiate()
	tree.root.add_child(p)
	return p

func test_cannot_fire_without_weapon() -> void:
	var gs := _gs()
	gs.add_item("energy_pistol_mag", 6)
	var w := _pistol(gs)
	check(not w.fire(), "no pistol, no fire")
	check(gs.item_count("energy_pistol_mag") == 6, "mag untouched")
	check(not w.start_reload(), "cannot reload without pistol")

func test_fire_uses_mag_and_interval() -> void:
	var gs := _gs()
	gs.add_item("energy_pistol")
	gs.add_item("energy_pistol_mag", 2)
	var w := _pistol(gs)
	check(w.fire(), "fires")
	check(gs.item_count("energy_pistol_mag") == 1, "mag -1")
	check(not w.fire(), "fire interval blocks")
	w.tick(1.0)
	check(w.fire(), "fires after interval")
	w.tick(1.0)
	check(not w.fire(), "empty mag cannot fire")
	check(gs.item_count("energy_pistol_mag") == 0, "mag 0")

func test_reload_moves_from_reserve() -> void:
	var gs := _gs()
	gs.add_item("energy_pistol")
	gs.add_item("energy_pistol_mag", 2)
	gs.add_item("energy_cell", 3)
	var w := _pistol(gs)
	check(w.start_reload(), "reload starts")
	check(not w.fire(), "cannot fire while reloading")
	w.tick(0.5)
	check(gs.item_count("energy_cell") == 3, "not yet moved")
	w.tick(5.0)
	check(gs.item_count("energy_pistol_mag") == 5 and gs.item_count("energy_cell") == 0, "moved 3 only (reserve limited)")
	check(not w.start_reload(), "no reserve, no reload")
	gs.add_item("energy_cell", 20)
	check(w.start_reload(), "reload again")
	w.tick(5.0)
	check(gs.item_count("energy_pistol_mag") == 6 and gs.item_count("energy_cell") == 19, "mag capped at size")
	check(not w.start_reload(), "full mag no reload")

func test_damage_uses_formula_and_death_once() -> void:
	_gs()
	var p := _player()
	var deaths := [0]
	p.died.connect(func(): deaths[0] += 1)
	var armor: float = p.tuning.armor
	p.take_damage(30.0, null)
	check(is_equal_approx(p.health, p.max_health - Damage.compute(30.0, armor)), "formula applied")
	check(not p.is_dead(), "alive")
	p.take_damage(1000.0, null)
	p.take_damage(1000.0, null)
	check(p.is_dead() and p.health == 0.0, "dead at 0")
	check(deaths[0] == 1, "died emitted once")
	p.queue_free()
	await tree.process_frame

func test_kill_plane() -> void:
	_gs()
	var p := _player()
	p.global_position = Vector3(0, p.tuning.kill_y - 1.0, 0)
	await tree.physics_frame
	await tree.physics_frame
	check(p.is_dead(), "fell below kill plane")
	p.queue_free()
	await tree.process_frame

func test_dead_player_ignores_fire() -> void:
	var gs := _gs()
	gs.add_item("energy_pistol")
	gs.add_item("energy_pistol_mag", 3)
	var p := _player()
	p.take_damage(1000.0, null)
	Input.action_press("fire")
	await tree.physics_frame
	await tree.physics_frame
	Input.action_release("fire")
	check(gs.item_count("energy_pistol_mag") == 3, "no shot while dead")
	p.queue_free()
	await tree.process_frame

func test_shot_damages_enemy_and_makes_noise() -> void:
	var gs := _gs()
	gs.add_item("energy_pistol")
	gs.add_item("energy_pistol_mag", 3)
	var floor_body := StaticBody3D.new()
	var fs := CollisionShape3D.new()
	fs.shape = BoxShape3D.new()
	fs.shape.size = Vector3(20, 1, 20)
	floor_body.add_child(fs)
	floor_body.position.y = -0.5
	tree.root.add_child(floor_body)
	var p := _player()
	# dummy enemy straight ahead of the camera on layer 3
	var dummy := _Dummy.new()
	dummy.collision_layer = 4
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = Vector3(4, 4, 0.5)
	dummy.add_child(cs)
	dummy.add_to_group("enemy")
	tree.root.add_child(dummy)
	dummy.global_position = Vector3(0, 1.6, -8)
	await tree.physics_frame
	p._shoot()
	await tree.physics_frame
	check(dummy.hits == 25.0, "enemy took pistol damage (%f)" % dummy.hits)
	check(dummy.noise_radius == p.weapon_stats.noise_radius, "gunfire noise radius")
	check(gs.item_count("energy_pistol_mag") == 2, "round spent")
	dummy.queue_free()
	floor_body.queue_free()
	p.queue_free()
	await tree.process_frame

class _Dummy extends StaticBody3D:
	var hits := 0.0
	var noise_radius := 0.0
	func take_damage(base: float, _s: Node) -> void:
		hits += base
	func hear_noise(_pos: Vector3, r: float) -> void:
		noise_radius = r
	func can_take_down(_from: Vector3) -> bool:
		return false
