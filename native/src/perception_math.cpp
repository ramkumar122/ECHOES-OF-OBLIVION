#include "perception_math.h"
#include <godot_cpp/core/class_db.hpp>
#include <cmath>

using namespace godot;

void PerceptionMath::_bind_methods() {
	ClassDB::bind_static_method("PerceptionMath", D_METHOD("cone_contains", "origin", "forward", "cos_half_angle", "range", "point"), &PerceptionMath::cone_contains);
	ClassDB::bind_static_method("PerceptionMath", D_METHOD("points_in_cone", "origin", "forward", "cos_half_angle", "range", "points"), &PerceptionMath::points_in_cone);
}

// In the cone when 3D distance <= range AND the horizontal (y dropped) bearing to the point is within
// the half angle of `forward`: dot(forward, flat) >= cos_half. A point straight above/below (flat length 0)
// has angle 0 in GDScript (Vector3.angle_to with a zero vector) so it counts as inside.
static bool in_cone(const Vector3 &origin, const Vector3 &fwd_n, double cos_half, double range, const Vector3 &point) {
	Vector3 to = point - origin;
	if ((double)to.length() > range) {
		return false;
	}
	Vector3 flat(to.x, 0, to.z);
	if (flat.length_squared() == 0) {
		return true;
	}
	return (double)fwd_n.dot(flat.normalized()) >= cos_half;
}

bool PerceptionMath::cone_contains(const Vector3 &origin, const Vector3 &forward, double cos_half_angle, double range, const Vector3 &point) {
	return in_cone(origin, forward.normalized(), cos_half_angle, range, point);
}

PackedInt32Array PerceptionMath::points_in_cone(const Vector3 &origin, const Vector3 &forward, double cos_half_angle, double range, const PackedVector3Array &points) {
	PackedInt32Array out;
	Vector3 f = forward.normalized();
	for (int64_t i = 0; i < points.size(); i++) {
		if (in_cone(origin, f, cos_half_angle, range, points[i])) {
			out.push_back((int32_t)i);
		}
	}
	return out;
}
