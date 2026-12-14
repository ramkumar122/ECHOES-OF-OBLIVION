extends RefCounted
## Pure Echo Vision rules: unlock gate, energy drain/regen, auto-off at 0 with cooldown.

var stats: Resource
var gs: Node
var active := false
var energy: float
var cooldown := 0.0

func _init(s: Resource, game_state: Node) -> void:
	stats = s
	gs = game_state
	energy = s.max_energy

func fraction() -> float:
	return energy / stats.max_energy

func toggle() -> bool:
	if active:
		active = false
		return true
	if not gs.has_ability("echo_vision") or cooldown > 0.0 or energy < stats.min_energy:
		return false
	active = true
	return true

func tick(delta: float) -> void:
	cooldown = maxf(cooldown - delta, 0.0)
	if active:
		energy = maxf(energy - stats.drain * delta, 0.0)
		if energy <= 0.0:
			active = false
			cooldown = stats.cooldown
	elif cooldown <= 0.0:
		energy = minf(energy + stats.regen * delta, stats.max_energy)
