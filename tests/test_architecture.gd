extends "res://tests/lib/test_case.gd"
# ART-3: the three Ch1 architecture GLBs match the frozen footprints (TASKS.md "Phase 3 footprints").

const DIR := "res://assets/environments/ch01/architecture/"
const TOL := 0.05
# room -> [x0, x1, z0, z1, floor y, height]; the Floor/Ceiling meshes of each room must match exactly
const ROOMS := {
	"lab": {
		"Ward": [-8, 8, -8, 8, 0, 4], "Corridor": [-2, 2, -28, -8, 0, 3.5], "GrilleBay": [3, 8, -21, -15, 0, 3.5],
		"RecordsWing": [-16, -3, -27, -19, 0, 3.5], "Hall": [-10, 10, -60, -28, 0, 6], "Theatre": [-5, 5, -70, -60, 0, 4],
		"VaultAnte": [-3, 3, -78, -70, 0, 3.5], "Landing": [-1.5, 1.5, -84, -78, 0, 3],
	},
	"gallery": {
		"EntryLanding": [-2, 2, -4, 2, 0, 3], "Gallery": [-18, 18, -44, -4, 0, 12], "BrennOffice": [18, 24, -28, -20, 0, 3],
		"ServicePassage": [-1.5, 1.5, -70, -44, 0, 3.5],
	},
	"surface": {
		"LiftAlcove": [-2, 2, -2, 2, 0, 3.5], "Hangar": [-16, 16, -36, -2, 0, 10], "Terrace": [-12, 12, -56, -36, 0, 1.1],
	},
}
# ray from (x, y, z) along dir must hit a wall/floor/ceiling at the given coordinate on the dir axis
const RAYS := {
	"lab": [
		["Ward +x", [0, 1.5, 0], [1, 0, 0], 8.0], ["Ward -x", [0, 1.5, 0], [-1, 0, 0], -8.0], ["Ward +z", [0, 1.5, 0], [0, 0, 1], 8.0],
		["Corridor +x", [0, 1.5, -10], [1, 0, 0], 2.0], ["Corridor -x", [0, 1.5, -10], [-1, 0, 0], -2.0],
		["Hall +x", [0, 1.5, -44], [1, 0, 0], 10.0], ["Hall -x", [0, 1.5, -44], [-1, 0, 0], -10.0],
		["Theatre +x", [0, 1.5, -65], [1, 0, 0], 5.0], ["Ante -x", [0, 1.5, -74], [-1, 0, 0], -3.0],
		["Landing -x", [0, 1.5, -81], [-1, 0, 0], -1.5], ["Landing end", [0, 1.5, -81], [0, 0, -1], -84.0],
		["Ward ceiling", [0, 1.5, 0], [0, 1, 0], 4.0], ["Hall ceiling", [0, 1.5, -44], [0, 1, 0], 6.0],
		["Ward floor", [0, 1.5, 0], [0, -1, 0], 0.0],
		# every doorway aligned and open: ward -> corridor -> hall -> theatre -> antechamber -> vault -> landing end wall
		["lab spine", [0, 0.6, 0], [0, 0, -1], -84.0],
		["crawlway ceiling", [0, 0.6, -18], [0, 1, 0], 1.2], ["grille", [0, 0.6, -18], [1, 0, 0], 1.9],
	],
	"gallery": [
		["Gallery +x", [0, 1.5, -10], [1, 0, 0], 18.0], ["Gallery -x", [0, 1.5, -36], [-1, 0, 0], -18.0],
		["Gallery ceiling", [0, 1.5, -10], [0, 1, 0], 12.0], ["Catwalk deck", [-17, 9, -10], [0, -1, 0], 4.5],
		["East gap is open", [17, 9, -21], [0, -1, 0], 0.0], ["Cross catwalk", [0, 9, -30], [0, -1, 0], 4.5],
		["Stair top", [-14.5, 9, -13.5], [0, -1, 0], 4.5], ["Stair mid", [-14.5, 9, -10], [0, -1, 0], 2.5],
		["Landing +x", [0, 1.5, 0], [1, 0, 0], 2.0],
		["Pit floor", [3, 1, -75], [0, -1, 0], -25.0], ["Ledge 1", [-3.5, 5, -74.2], [0, -1, 0], 0.8],
		["Ledge 2", [-0.3, 5, -75.5], [0, -1, 0], 1.6], ["Ledge 3", [2.9, 5, -77.2], [0, -1, 0], 2.4],
		["Shaft roof", [0, 20, -75], [0, 1, 0], 30.0], ["Shaft +x", [0, 5, -75], [1, 0, 0], 5.0],
		["gallery spine", [0, 2.5, 1], [0, 0, -1], -80.0],
	],
	"surface": [
		["Hangar +x", [0, 1.5, -20], [1, 0, 0], 16.0], ["Hangar -x", [0, 1.5, -20], [-1, 0, 0], -16.0],
		["Hangar ceiling", [0, 1.5, -20], [0, 1, 0], 10.0], ["Pillar", [8, 1.5, -5], [0, 0, -1], -11.25],
		["Terrace +x", [0, 0.5, -45], [1, 0, 0], 12.0], ["Terrace parapet", [0, 0.5, -45], [0, 0, -1], -56.0],
		["Alcove -x", [0, 1.5, 0], [-1, 0, 0], -2.0],
		["surface spine", [0, 0.6, 1], [0, 0, -1], -56.0],
	],
}
const PROBE_AXIS := {"x": 0, "y": 1, "z": 2}

func _load(name: String) -> Node3D:
	var scn := load(DIR + "ch01_%s_arch.glb" % name) as PackedScene
	check(scn != null, "%s arch loads" % name)
	var n := scn.instantiate() as Node3D
	tree.root.add_child(n)
	return n

func _aabb(m: MeshInstance3D) -> AABB:
	return m.global_transform * m.get_aabb()

func _near(a: float, b: float) -> bool:
	return absf(a - b) <= TOL

func test_room_floor_and_ceiling_match_footprints() -> void:
	for name in ROOMS:
		var arch := _load(name)
		for room in ROOMS[name]:
			var r: Array = ROOMS[name][room]
			var f := arch.find_child(room + "_Floor", true, false) as MeshInstance3D
			check(f != null, "%s has a floor" % room)
			if f == null:
				continue
			var a := _aabb(f)
			check(_near(a.position.x, r[0]) and _near(a.end.x, r[1]) and _near(a.position.z, r[2]) and _near(a.end.z, r[3]),
				"%s floor %s != footprint %s" % [room, a, r])
			check(_near(a.end.y, r[4]), "%s floor top y %f" % [room, a.end.y])
			var c := arch.find_child(room + "_Ceiling", true, false) as MeshInstance3D
			if room != "Terrace":
				check(c != null and _near(_aabb(c).position.y, r[4] + r[5]), "%s ceiling at %f" % [room, r[4] + r[5]])
		arch.queue_free()
	await tree.process_frame

func test_collision_rays_hit_walls_where_the_footprints_say() -> void:
	for name in RAYS:
		var arch := _load(name)
		await tree.physics_frame
		await tree.physics_frame
		var space := tree.root.world_3d.direct_space_state
		for r in RAYS[name]:
			var p: Array = r[1]
			var d: Array = r[2]
			var from := Vector3(p[0], p[1], p[2])
			var dir := Vector3(d[0], d[1], d[2])
			var q := PhysicsRayQueryParameters3D.create(from, from + dir * 200.0, 1)
			var hit := space.intersect_ray(q)
			var ok: bool = not hit.is_empty() and _near(hit.position[PROBE_AXIS["x" if d[0] != 0 else ("y" if d[1] != 0 else "z")]], r[3])
			check(ok, "%s: %s ray %s expected %s hit %s" % [name, r[0], from, r[3], hit.get("position", "none")])
		arch.queue_free()
		await tree.process_frame

func test_collision_is_layer_1_and_present() -> void:
	for name in ROOMS:
		var arch := _load(name)
		var bodies := arch.find_children("*", "StaticBody3D", true, false)
		check(bodies.size() >= ROOMS[name].size(), "%s: one collision body per room (%d)" % [name, bodies.size()])
		for b in bodies:
			check((b as StaticBody3D).collision_layer == 1, "%s collision on layer 1" % b.get_parent().name)
			check((b as StaticBody3D).get_child_count() > 0 and (b.get_child(0) as CollisionShape3D).shape != null, "shape present")
		arch.queue_free()
	await tree.process_frame

func test_meshes_have_uvs_and_ch01_materials() -> void:
	for name in ROOMS:
		var arch := _load(name)
		var meshes := arch.find_children("*", "MeshInstance3D", true, false)
		var visible_count := 0
		for m in meshes:
			var mi := m as MeshInstance3D
			if mi.mesh == null:
				continue # '-col' placeholder: collision only
			visible_count += 1
			for s in mi.mesh.get_surface_count():
				var arrays := mi.mesh.surface_get_arrays(s)
				check(arrays[Mesh.ARRAY_TEX_UV] != null and arrays[Mesh.ARRAY_TEX_UV].size() > 0, "%s has UVs" % mi.name)
				var mat := mi.mesh.surface_get_material(s)
				check(mat != null and mat.resource_path.begins_with("res://assets/materials/ch01/"), "%s uses a ch01 material (%s)" % [mi.name, mat])
		check(visible_count > 20, "%s has visible geometry" % name)
		arch.queue_free()
	await tree.process_frame

func test_lods_are_generated_on_import() -> void:
	for name in ROOMS:
		var imp := FileAccess.get_file_as_string(DIR + "ch01_%s_arch.glb.import" % name)
		check(imp.contains("meshes/generate_lods=true"), "%s import keeps LOD generation on" % name)
		check(imp.contains("import_script/path=\"res://tools/asset_generation/godot/post_import.gd\""), "%s uses post_import.gd" % name)
	var arch := _load("gallery")
	var lods := 0
	for m in arch.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			lods += int(RenderingServer.mesh_get_surface(mi.mesh.get_rid(), s).get("lods", {}).size() > 0)
	check(lods > 0, "gallery has at least one surface with LODs")
	arch.queue_free()
	await tree.process_frame

func test_pbr_materials_load_with_cc0_textures() -> void:
	for n in ["floor_tile", "wall_panel", "ceiling_panel", "metal_dark", "metal_painted", "concrete", "concrete_wet", "grate"]:
		var m := load("res://assets/materials/ch01/%s.tres" % n) as StandardMaterial3D
		check(m != null and m.albedo_texture != null and m.normal_texture != null and m.roughness_texture != null, "%s has albedo+normal+roughness" % n)

func test_stub_env_scenes_instantiate() -> void:
	for p in ["res://scenes/chapters/ch01_gallery/ch01_gallery_env.tscn", "res://scenes/chapters/ch01_surface/ch01_surface_env.tscn"]:
		var n := (load(p) as PackedScene).instantiate()
		tree.root.add_child(n)
		check(n.find_children("*", "WorldEnvironment", true, false).size() == 1, p + " has a WorldEnvironment")
		check(n.find_children("*", "DirectionalLight3D", true, false).size() >= 1, p + " has a key light")
		n.queue_free()
	await tree.process_frame
