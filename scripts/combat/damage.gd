class_name Damage
extends RefCounted
# The one damage formula. Receivers call compute() with their own armor (0..0.9 fraction).

static func compute(base: float, armor: float) -> float:
	return base * (1.0 - clampf(armor, 0.0, 0.9))
