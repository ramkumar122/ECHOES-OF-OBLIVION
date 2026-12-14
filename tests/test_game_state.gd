extends "res://tests/lib/test_case.gd"

const GS := "res://scripts/core/game_state.gd"

func _gs() -> Node:
	# Fresh instance (not the autoload) so tests never touch real state; own dir under test_saves.
	var g: Node = load(GS).new()
	g.save_dir = "user://test_saves/gs"
	DirAccess.make_dir_recursive_absolute(g.save_dir)
	for f in DirAccess.get_files_at(g.save_dir):
		DirAccess.remove_absolute(g.save_dir + "/" + f)
	return g

func test_autoload_registered() -> void:
	check(ProjectSettings.has_setting("autoload/GameState"), "GameState autoload missing")
	check(tree.root.get_node_or_null("GameState") != null, "GameState not in tree under -s")
	check(tree.root.get_node("GameState").save_dir == "user://test_saves", "runner must isolate save_dir")

func test_flags() -> void:
	var g := _gs()
	check(g.get_flag("x") == false and g.get_flag("n", 5) == 5, "defaults")
	var seen := []
	g.flag_changed.connect(func(n, v): seen.append([n, v]))
	g.set_flag("ch01_awake")
	g.set_flag("ch01_awake")
	check(g.get_flag("ch01_awake") == true and seen.size() == 1, "set once emits once")
	check(g.add_flag("c") == 1 and g.add_flag("c", 2) == 3 and g.get_flag("c") == 3, "add_flag")
	g.new_game()
	check(g.flags.is_empty(), "new_game clears")
	g.free()

func test_inventory_and_abilities() -> void:
	var g := _gs()
	g.add_item("energy_cell", 3)
	check(g.item_count("energy_cell") == 3 and g.has_item("energy_cell"), "add")
	g.add_item("energy_cell", -10)
	check(g.item_count("energy_cell") == 0 and not g.has_item("energy_cell"), "clamps at 0")
	var n := []
	g.ability_unlocked.connect(func(id): n.append(id))
	g.unlock_ability("echo_vision")
	g.unlock_ability("echo_vision")
	check(g.has_ability("echo_vision") and n.size() == 1 and g.abilities.size() == 1, "unlock once")
	g.free()

func test_save_roundtrip_and_atomic() -> void:
	var g := _gs()
	check(not g.has_save(), "no save when missing")
	check(not g.load_game(), "load missing false")
	g.set_flag("ch01_awake")
	g.add_flag("ch01_drones_disabled", 2)
	g.add_item("energy_pistol")
	g.unlock_ability("echo_vision")
	check(g.checkpoint("start", ""), "checkpoint saves")
	check(not FileAccess.file_exists(g.save_dir + "/slot_0.json.tmp"), "no .tmp left")
	check(g.has_save(), "has_save")
	var d: Dictionary = g.read_save()
	check(d["version"] == 1 and d["checkpoint"] == "start", "version/checkpoint")
	check(d["flags"]["ch01_drones_disabled"] is int and d["flags"]["ch01_drones_disabled"] == 2, "int stays int")
	check(d["flags"]["ch01_awake"] is bool, "bool stays bool")
	check(d["inventory"]["energy_pistol"] is int, "inventory int")
	g.new_game()
	check(g.load_game(), "load ok (empty scene path stays put)")
	check(g.get_flag("ch01_awake") == true and g.get_flag("ch01_drones_disabled") == 2 and g.has_item("energy_pistol")
		and g.has_ability("echo_vision") and g.checkpoint_id == "start", "state restored")
	g.free()

func _write(g: Node, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(g.save_dir)
	var f := FileAccess.open(g.save_dir + "/slot_0.json", FileAccess.WRITE)
	f.store_string(text)
	f.close()

func test_corrupt_and_newer_rejected_state_untouched() -> void:
	var g := _gs()
	g.set_flag("keep")
	var bad := ["not json{", "[1,2]", '{"version":99,"scene":"","checkpoint":"","flags":{},"inventory":{},"abilities":[]}',
		'{"version":1,"scene":"","checkpoint":"","flags":{"a":"str"},"inventory":{},"abilities":[]}',
		'{"version":1,"scene":"","checkpoint":"","flags":{},"inventory":{},"abilities":[1]}', '{"version":1}']
	for b in bad:
		_write(g, b)
		check(not g.has_save() and not g.load_game(), "rejected: " + b)
		check(g.get_flag("keep") == true and g.flags.size() == 1, "state untouched: " + b)
	g.free()

func test_damage_formula() -> void:
	var D = load("res://scripts/combat/damage.gd")
	check(is_equal_approx(D.compute(10.0, 0.0), 10.0), "no armor")
	check(is_equal_approx(D.compute(10.0, 0.5), 5.0), "half")
	check(is_equal_approx(D.compute(10.0, 2.0), 1.0), "armor clamps at 0.9")
	check(is_equal_approx(D.compute(10.0, -1.0), 10.0), "negative armor clamps at 0")

func test_new_input_actions() -> void:
	for a in ["fire", "reload", "interact", "echo_vision"]:
		check(InputMap.has_action(a), "missing " + a)
		var kinds := {}
		for e in InputMap.action_get_events(a):
			kinds[e.get_class()] = true
		check(kinds.size() >= 2, a + " needs keyboard/mouse and controller")
