extends "res://tests/lib/test_case.gd"
# ART-6/ART-9: character/enemy/weapon scenes instantiate with the contract clips, markers and RightHand; Kael is 1.7-1.9 m, Brenn 1.6-1.76 m; human models stay under 40k triangles.

const CLIPS := {
	"res://assets/characters/kael/kael.tscn": ["idle", "walk", "run", "sprint", "crouch_idle", "crouch_walk", "jump", "fall", "land", "death", "hit", "takedown"],
	"res://assets/characters/staff/staff.tscn": ["idle", "walk", "run", "keypad"],
	"res://assets/characters/drone/drone_model.tscn": ["hover"],
	"res://assets/characters/guardian/guardian_model.tscn": ["dormant", "activate", "idle", "walk", "beam_charge", "beam", "charge", "stagger", "death"],
}
const MARKERS := {
	"res://assets/characters/kael/kael.tscn": ["RightHand", "Grip", "ImplantPort"], "res://assets/characters/drone/drone_model.tscn": ["Eye", "StateLight", "BeamOrigin"],
	"res://assets/characters/guardian/guardian_model.tscn": ["WeakPoint", "BeamOrigin"], "res://assets/weapons/sidearm/sidearm.tscn": ["Muzzle"],
}

func _height(n: Node3D) -> float:
	var lo := INF; var hi := -INF
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
		lo = minf(lo, b.position.y); hi = maxf(hi, b.end.y)
	return hi - lo

func test_scenes_clips_markers() -> void:
	for path in ["res://assets/characters/kael/kael.tscn", "res://assets/characters/staff/staff.tscn", "res://assets/characters/drone/drone_model.tscn",
			"res://assets/characters/guardian/guardian_model.tscn", "res://assets/weapons/sidearm/sidearm.tscn"]:
		var ps := load(path) as PackedScene
		check(ps != null, path + " loads")
		if ps == null: continue
		var n := ps.instantiate() as Node3D
		tree.root.add_child(n)
		for c in CLIPS.get(path, []):
			var ap := n.find_child("AnimationPlayer", true, false) as AnimationPlayer
			check(ap != null and ap.has_animation(c), path + " clip " + c)
		for mk in MARKERS.get(path, []):
			check(n.find_child(mk, true, false) != null, path + " marker " + mk)
		n.queue_free()

func test_kael_height_and_loops() -> void:
	var k := (load("res://assets/characters/kael/kael.tscn") as PackedScene).instantiate() as Node3D
	tree.root.add_child(k)
	var h := _height(k)
	check(h >= 1.7 and h <= 1.9, "Kael height %.2f in 1.7-1.9" % h)
	var ap := k.find_child("AnimationPlayer", true, false) as AnimationPlayer
	check(ap.get_animation("walk").loop_mode == Animation.LOOP_LINEAR and ap.get_animation("death").loop_mode == Animation.LOOP_NONE, "loop modes applied")
	check(k.find_child("RightHand", true, false) is BoneAttachment3D, "RightHand is a BoneAttachment3D")
	k.queue_free()

func test_ghost_shader() -> void:
	check(load("res://assets/shaders/residue_ghost.gdshader") is Shader, "residue_ghost shader loads")

func _tris(n: Node3D) -> int:
	var t := 0
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mesh := (m as MeshInstance3D).mesh
		for i in mesh.get_surface_count():
			var a := mesh.surface_get_arrays(i)
			t += (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return t

func test_art9_humans() -> void:
	for path in ["res://assets/characters/kael/kael.tscn", "res://assets/characters/staff/staff.tscn"]:
		var n := (load(path) as PackedScene).instantiate() as Node3D
		tree.root.add_child(n)
		var tri := _tris(n)
		check(tri > 15000 and tri < 40000, "%s %d triangles in 15k-40k (real human mesh, not segment boxes)" % [path, tri])
		var h := _height(n)
		if path.contains("staff"): check(h >= 1.6 and h <= 1.76, "Brenn height %.2f in 1.6-1.76" % h)
		var sk := n.find_child("Skeleton3D", true, false) as Skeleton3D
		check(sk != null and sk.find_bone("hand_r") >= 0 and sk.get_bone_count() >= 50, path + " has the full humanoid skeleton")
		n.queue_free()
	var k := (load("res://assets/characters/kael/kael.tscn") as PackedScene).instantiate() as Node3D
	tree.root.add_child(k)
	var port := k.find_child("ImplantPort", true, false) as MeshInstance3D
	var mat := port.get_active_material(0) as StandardMaterial3D
	check(mat != null and mat.resource_name == "kael_implant" and not mat.emission_enabled, "ImplantPort uses kael_implant with emission off")
	check(k.find_child("Grip", true, false).get_parent() is BoneAttachment3D, "Grip is under the RightHand attachment")
	var skin := (k.find_child("Body", true, false) as MeshInstance3D).get_active_material(0) as StandardMaterial3D
	check(skin.subsurf_scatter_enabled and skin.normal_texture != null, "Kael skin has SSS and a normal map")
	k.queue_free()
