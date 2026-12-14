extends RefCounted
## Pure stamina rules (no nodes): drain while sprinting, lockout when empty, regen after a delay.

var max_value: float
var drain: float
var regen: float
var regen_delay: float
var resume_threshold: float
var value: float
var exhausted := false
var _delay_left := 0.0

func _init(tuning: Resource) -> void:
	max_value = tuning.stamina_max
	drain = tuning.stamina_drain
	regen = tuning.stamina_regen
	regen_delay = tuning.stamina_regen_delay
	resume_threshold = tuning.stamina_resume_threshold
	value = max_value

func fraction() -> float:
	return value / max_value

## Advance by delta. Returns true if the player is actually sprinting this tick.
func tick(delta: float, wants_sprint: bool) -> bool:
	var sprinting := wants_sprint and not exhausted and value > 0.0
	if sprinting:
		value = maxf(value - drain * delta, 0.0)
		_delay_left = regen_delay
		if value <= 0.0:
			exhausted = true
	else:
		if _delay_left > 0.0:
			_delay_left -= delta
		else:
			value = minf(value + regen * delta, max_value)
		if exhausted and value >= resume_threshold:
			exhausted = false
	return sprinting
