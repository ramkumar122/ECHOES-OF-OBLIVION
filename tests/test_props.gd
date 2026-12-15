extends "res://tests/lib/test_case.gd"
# ART-5: every contract prop loads, has UVs + ch01/ch01_props materials, solid ones collide, named anims/children exist.

const DIR := "res://assets/environments/ch01/props/"
const ALL := ["stasis_pod", "wall_terminal", "desk_terminal", "crate_small", "crate_large", "cart", "locker_row", "desk", "office_chair",
	"file_drawers_wall", "sign_panel", "security_rack", "keypad", "vault_door", "lab_door", "blast_door", "surface_gate", "mapping_chair",
	"emitter_ring", "generator", "breaker_panel", "catwalk_rail_2m", "pipe_run_4m", "cable_run_4m", "lift_cage", "counterweight",
	"desk_recorder", "cell_dispenser", "weapon_locker", "barrier_low", "debris_pile_a", "debris_pile_b", "debris_pile_c", "cell_pack",
	"wall_clock", "coffee_cup", "clinical_cart", "headrest_tray", "barrier_steel", "cover_slab"]
const NO_COL := ["pipe_run_4m", "cable_run_4m", "coffee_cup", "desk_recorder", "cell_pack", "headrest_tray", "desk_terminal"]
# name -> [x, y, z] expected size (+-5 cm) where the contract fixes it
const SIZES := {"crate_small": [0.8, 0.8, 0.8], "vault_door": [3, 3, 0.5], "lab_door": [3, 3, 0.18], "blast_door": [3, 3.5, 0.6],
	"barrier_low": [3, 1.1, 1.1], "generator": [4.2, 6, 4.1], "lift_cage": [3, 3.3, 3.08]}

func _inst(n: String) -> Node3D:
	var p := DIR + n + (".tscn" if ResourceLoader.exists(DIR + n + ".tscn") else ".glb")
	var scn := load(p) as PackedScene
	check(scn != null, "%s loads" % p)
	return scn.instantiate() as Node3D if scn else null

func _aabb(n: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var a := mi.global_transform * mi.get_aabb() if mi.is_inside_tree() else mi.get_aabb()
		box = a if first else box.merge(a)
		first = false
	return box

func test_all_props_load_with_uvs_and_materials() -> void:
	for n in ALL:
		check(FileAccess.file_exists(DIR + n + ".glb"), n + ".glb exists")
		var node := _inst(n)
		if node == null:
			continue
		tree.root.add_child(node)
		var vis := 0
		for m in node.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			if mi.mesh == null:
				continue
			vis += 1
			for s in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(s)
				check(arr[Mesh.ARRAY_TEX_UV] != null and arr[Mesh.ARRAY_TEX_UV].size() > 0, "%s/%s has UVs" % [n, mi.name])
				var mat := mi.mesh.surface_get_material(s)
				check(mat != null and (mat.resource_path.begins_with("res://assets/materials/ch01/") or mat.resource_path.begins_with("res://assets/materials/ch01_props/")),
					"%s/%s material %s" % [n, mi.name, mat])
		check(vis >= 2, n + " has visible meshes")
		node.queue_free()
	await tree.process_frame

func test_solid_props_have_collision_on_layer_1() -> void:
	for n in ALL:
		var node := _inst(n)
		if node == null:
			continue
		var bodies := node.find_children("*", "StaticBody3D", true, false)
		if n in NO_COL:
			check(bodies.is_empty(), n + " is not solid")
		else:
			check(not bodies.is_empty(), n + " has -col collision")
		for b in bodies:
			check((b as StaticBody3D).collision_layer == 1 and (b.get_child(0) as CollisionShape3D).shape != null, n + " collision layer 1 + shape")
		node.free()

func test_sizes_origin_and_orientation() -> void:
	for n in SIZES:
		var node := _inst(n)
		tree.root.add_child(node)
		var a := _aabb(node)
		var s: Array = SIZES[n]
		check(absf(a.size.x - s[0]) < 0.1 and absf(a.size.y - s[1]) < 0.1 and a.size.z < s[2] + 0.3 and a.size.z > 0.05, "%s size %s vs %s" % [n, a.size, s])
		check(absf(a.get_center().x) < 0.1 and a.position.y > -0.5, n + " centred on x, floor origin")
		node.queue_free()
	await tree.process_frame

func test_named_children_and_animations() -> void:
	var kp := _inst("keypad")
	for k in ["Key0", "Key1", "Key2", "Key3", "Key4", "Key5", "Key6", "Key7", "Key8", "Key9", "KeyEnter", "KeyClear"]:
		check(kp.find_child(k, true, false) is MeshInstance3D, "keypad " + k)
	kp.free()
	var bp := _inst("breaker_panel")
	check(bp.find_child("LightOff", true, false) != null and bp.find_child("LightOn", true, false) != null, "breaker LightOff/LightOn")
	check((bp.find_child("LightOn", true, false) as Node3D).visible == false, "LightOn starts hidden")
	var ap := bp.get_node("AnimationPlayer") as AnimationPlayer
	check(ap.has_animation("on"), "breaker anim on")
	tree.root.add_child(bp)
	ap.play("on")
	ap.seek(ap.get_animation("on").length, true)
	check((bp.find_child("LightOn", true, false) as Node3D).visible and not (bp.find_child("LightOff", true, false) as Node3D).visible, "on swaps the lights")
	bp.queue_free()
	var er := _inst("emitter_ring")
	check((er.get_node("AnimationPlayer") as AnimationPlayer).has_animation("wake"), "emitter wake")
	check(er.get_node("AnimationPlayer").get_animation("wake").length > 3.0, "wake ~3.5 s")
	er.free()
	var sp := _inst("stasis_pod")
	var sap := sp.get_node("AnimationPlayer") as AnimationPlayer
	check(sap.has_animation("open") and sp.get_node("Frost") is GPUParticles3D and sp.get_node("PodHiss") is AudioStreamPlayer3D, "pod open + frost + hiss")
	check(sp.find_child("Lid", true, false) != null, "pod Lid node")
	tree.root.add_child(sp)
	var lid := sp.find_child("Lid", true, false) as Node3D
	sap.play("open")
	sap.seek(3.0, true)
	check(lid.position.z < -1.0, "lid slid off")
	sp.queue_free()
	await tree.process_frame

func test_props_materials_and_clock() -> void:
	var f := load("res://assets/materials/ch01_props/pod_glass_frost.tres") as StandardMaterial3D
	check(f != null and f.albedo_color.a < 1.0 and f.roughness > 0.5, "pod glass frost material translucent + rough")
	var c := _inst("wall_clock")
	check(c.find_child("Hands", true, false) != null, "clock hands")
	c.free()
