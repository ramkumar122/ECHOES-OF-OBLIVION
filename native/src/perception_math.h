#pragma once
#include <godot_cpp/classes/object.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include <godot_cpp/variant/vector3.hpp>

namespace godot {
// Mirrors the drone cone rule in scripts/ai/maintenance_drone.gd (_look_for_player cheap rejects).
class PerceptionMath : public Object {
	GDCLASS(PerceptionMath, Object)
protected:
	static void _bind_methods();

public:
	static bool cone_contains(const Vector3 &origin, const Vector3 &forward, double cos_half_angle, double range, const Vector3 &point);
	static PackedInt32Array points_in_cone(const Vector3 &origin, const Vector3 &forward, double cos_half_angle, double range, const PackedVector3Array &points);
};
} // namespace godot
