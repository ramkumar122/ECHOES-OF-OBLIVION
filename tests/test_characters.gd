extends "res://tests/lib/test_case.gd"
# ART-6: character/enemy/weapon scenes instantiate with the contract clips, markers and RightHand; Kael is 1.7-1.9 m.

const CLIPS := {
	"res://assets/characters/kael/kael.tscn": ["idle", "walk", "run", "sprint", "crouch_idle", "crouch_walk", "jump", "fall", "land", "death", "hit", "takedown"],
	"res://assets/characters/staff/staff.tscn": ["idle", "walk", "run", "keypad"],
	"res://assets/characters/drone/drone_model.tscn": ["hover"],
	"res://assets/characters/guardian/guardian_model.tscn": ["dormant", "activate", "idle", "walk", "beam_charge", "beam", "charge", "stagger", "death"],
}
const MARKERS := {
	"res://assets/characters/kael/kael.tscn": ["RightHand"], "res://assets/characters/drone/drone_model.tscn": ["Eye", "StateLight", "BeamOrigin"],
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
