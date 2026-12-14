extends RefCounted
## Pure pistol rules. Mag/reserve live in GameState inventory (energy_pistol_mag / energy_cell).

var stats: Resource
var gs: Node
var reloading := false
var _cooldown := 0.0
var _reload_left := 0.0

func _init(s: Resource, game_state: Node) -> void:
	stats = s
	gs = game_state

func mag() -> int:
	return gs.item_count("energy_pistol_mag")

func reserve() -> int:
	return gs.item_count("energy_cell")

func can_fire() -> bool:
	return gs.has_item("energy_pistol") and not reloading and _cooldown <= 0.0 and mag() > 0

## Consumes one round. Caller does the raycast.
func fire() -> bool:
	if not can_fire():
		return false
	gs.add_item("energy_pistol_mag", -1)
	_cooldown = stats.fire_interval
	return true

func start_reload() -> bool:
	if not gs.has_item("energy_pistol") or reloading or mag() >= stats.mag_size or reserve() <= 0:
		return false
	reloading = true
	_reload_left = stats.reload_time
	return true

func tick(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if reloading:
		_reload_left -= delta
		if _reload_left <= 0.0:
			reloading = false
			var n := mini(stats.mag_size - mag(), reserve())
			gs.add_item("energy_cell", -n)
			gs.add_item("energy_pistol_mag", n)
