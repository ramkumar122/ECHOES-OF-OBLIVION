extends "res://tests/lib/test_case.gd"

const MENU := "res://scenes/ui/main_menu.tscn"
const LAB := "res://scenes/chapters/ch01_lab/ch01_lab.tscn"

func _spawn(path: String) -> Node:
	var n: Node = (load(path) as PackedScene).instantiate()
	tree.root.add_child(n)
	await tree.process_frame
	return n

func test_main_menu() -> void:
	var m := await _spawn(MENU)
	check(m != null, "menu instantiates")
	var saves := DirAccess.get_files_at("user://saves/") if DirAccess.dir_exists_absolute("user://saves/") else PackedStringArray()
	if saves.is_empty():
		check(m.get_node("%Continue").disabled, "Continue disabled with no saves")
	m.queue_free()
	await tree.process_frame

func test_lab() -> void:
	var lab := await _spawn(LAB)
	var p: CharacterBody3D = lab.get_node("Player")
	check(p.collision_layer == 2, "player on layer 2 only")
	var arm: SpringArm3D = p.get_node("CameraPivot/SpringArm3D")
	check(arm.collision_mask == 1, "SpringArm mask is layer 1 only")
	check(lab.get_node_or_null("Env") != null and lab.get_node("Env").get_node_or_null("WorldEnvironment") != null, "env scene instanced with WorldEnvironment")
	lab.queue_free()
	await tree.process_frame
