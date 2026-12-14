extends "res://tests/lib/test_case.gd"
## PerceptionMath (native) must match the GDScript drone cone rule. Skips if the library is not built.

const FOV := 100.0
const RANGE := 14.0

func _built() -> bool:
	if ClassDB.class_exists("PerceptionMath"):
		return true
	print("SKIP test_native: native library not built (cd native && scons arch=universal target=template_debug)")
	return false

## The rule as maintenance_drone.gd applies it (range, then angle to the flat bearing).
func _ref(origin: Vector3, fwd: Vector3, p: Vector3) -> bool:
	var to := p - origin
	var flat := Vector3(to.x, 0, to.z).normalized()
	return not (to.length() > RANGE or rad_to_deg(fwd.angle_to(flat)) > FOV * 0.5)

# Called by name so this file still parses when the library is not built.
func _cone(o: Vector3, f: Vector3, cos_half: float, p: Vector3) -> bool:
	return ClassDB.class_call_static("PerceptionMath", "cone_contains", o, f, cos_half, RANGE, p)

func _batch(o: Vector3, cos_half: float, pts: PackedVector3Array) -> PackedInt32Array:
	return ClassDB.class_call_static("PerceptionMath", "points_in_cone", o, Vector3.FORWARD, cos_half, RANGE, pts)

func _cases() -> Array:
	var o := Vector3(1, 1.5, -2)
	var f := Vector3.FORWARD
	var half := deg_to_rad(FOV * 0.5)
	var on_edge := Vector3(-sin(half - 0.001), 0, -cos(half - 0.001)) * 5.0 # just inside the cone
	var off_edge := Vector3(-sin(half + 0.001), 0, -cos(half + 0.001)) * 5.0 # just outside
	return [
		o + Vector3(0, 0, -5), o + Vector3(0, 0, 5), o + Vector3(5, 0, 0), o + Vector3(-5, 0, 0),
		o + on_edge, o + off_edge, o + Vector3(0, 0, -RANGE + 0.01), o + Vector3(0, 0, -RANGE - 0.01),
		o + Vector3(0, 3, 0), o, o + Vector3(0, -1.2, -4), o + Vector3(3, 0.5, -3),
		o + Vector3(-9, 0, -9), o + Vector3(0, 20, -1),
	]

func test_class_exists() -> void:
	if not _built():
		return
	check(ClassDB.class_exists("PerceptionMath"), "PerceptionMath registered")

func test_cone_contains_matches_gdscript() -> void:
	if not _built():
		return
	var o := Vector3(1, 1.5, -2)
	var cos_half := cos(deg_to_rad(FOV * 0.5))
	var n := 0
	for f in [Vector3.FORWARD, Vector3(1, 0, -1).normalized()]:
		for p in _cases():
			var got: bool = _cone(o, f, cos_half, p)
			check(got == _ref(o, f, p), "cone_contains %s fwd %s -> %s" % [p, f, got])
			n += 1
	check(n >= 10, "ran >= 10 cases")
	check(_cone(o, Vector3.FORWARD, cos_half, o + Vector3(0, 0, -5)), "dead ahead inside")
	check(not _cone(o, Vector3.FORWARD, cos_half, o + Vector3(0, 0, 5)), "behind outside")

func test_points_in_cone_batch() -> void:
	if not _built():
		return
	var o := Vector3(1, 1.5, -2)
	var cos_half := cos(deg_to_rad(FOV * 0.5))
	var pts := PackedVector3Array(_cases())
	var want := PackedInt32Array()
	for i in pts.size():
		if _ref(o, Vector3.FORWARD, pts[i]):
			want.append(i)
	var got := _batch(o, cos_half, pts)
	check(got == want, "batch %s == %s" % [got, want])
	check(want.size() > 0 and want.size() < pts.size(), "batch mixes in and out")
	check(_batch(o, cos_half, PackedVector3Array()).is_empty(), "empty in, empty out")
