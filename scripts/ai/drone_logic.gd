extends RefCounted
## Drone state machine. No scene dependencies: the drone feeds it perception, it returns the state.

enum S { PATROL, SUSPICIOUS, INVESTIGATING, SEARCHING, ALERTED, ENGAGING, DISABLED }
signal state_changed(old: int, new: int)

var t ## drone_tuning.gd
var state := S.PATROL
var suspicion := 0.0
var last_known := Vector3.ZERO
var has_last_known := false
var timer := 0.0 ## seconds in the current state
var unseen := 0.0 ## seconds since the player was last seen

func _init(tuning) -> void:
	t = tuning

func is_aware() -> bool:
	return state == S.ALERTED or state == S.ENGAGING

## Suspicion per second for one sighting, 0 if not visible.
func sight_gain(dist: float, angle_deg: float, crouching: bool, los: bool) -> float:
	var rng: float = t.sight_range * (t.crouch_sight_mult if crouching else 1.0)
	if not los or dist > rng or angle_deg > t.fov_deg * 0.5:
		return 0.0
	return t.suspicion_rate * (2.0 - dist / rng) * (t.crouch_gain_mult if crouching else 1.0)

## gain: result of sight_gain (0 = not seen); seen_pos: where the player was seen.
func tick(dt: float, gain: float, seen_pos: Vector3, at_target: bool) -> void:
	if state == S.DISABLED:
		return
	timer += dt
	var seen := gain > 0.0
	if seen:
		unseen = 0.0
		last_known = seen_pos
		has_last_known = true
		if not is_aware():
			suspicion = minf(1.0, suspicion + gain * dt)
	else:
		unseen += dt
		if state == S.PATROL or state == S.SEARCHING:
			suspicion = maxf(0.0, suspicion - t.suspicion_decay * dt)
	match state:
		S.PATROL, S.INVESTIGATING, S.SEARCHING:
			if suspicion >= 1.0:
				alert(last_known)
			elif seen and suspicion >= t.suspicious_threshold:
				_enter(S.SUSPICIOUS)
			elif state == S.INVESTIGATING and at_target:
				_enter(S.SEARCHING)
			elif state == S.SEARCHING and timer >= t.search_time:
				suspicion = 0.0
				_enter(S.PATROL)
		S.SUSPICIOUS:
			if suspicion >= 1.0:
				alert(last_known)
			elif unseen >= t.suspicious_time:
				_enter(S.INVESTIGATING)
		S.ALERTED:
			if seen and timer >= t.alert_delay:
				_enter(S.ENGAGING)
			elif unseen >= t.lose_sight_time:
				_enter(S.SEARCHING)
		S.ENGAGING:
			if unseen >= t.lose_sight_time:
				_enter(S.SEARCHING)

func hear(pos: Vector3) -> void:
	if state == S.DISABLED:
		return
	last_known = pos
	has_last_known = true
	if not is_aware():
		_enter(S.INVESTIGATING)

## Group alert, or damage taken from pos. Returns true if this changed the state.
func alert(pos: Vector3) -> bool:
	if state == S.DISABLED:
		return false
	last_known = pos
	has_last_known = true
	if is_aware():
		return false
	suspicion = 1.0
	unseen = 0.0
	_enter(S.ALERTED)
	return true

## Go and search at pos (another system suspects the player there). Ignored when disabled.
func enter_search(pos: Vector3) -> void:
	if state == S.DISABLED:
		return
	last_known = pos
	has_last_known = true
	suspicion = 0.0
	unseen = 0.0
	_enter(S.SEARCHING)
	timer = 0.0

func disable() -> void:
	_enter(S.DISABLED)

## facing and to_player are flattened to XZ; true only from behind, in range, while unaware.
func can_take_down(facing: Vector3, to_player: Vector3) -> bool:
	if state == S.DISABLED or is_aware():
		return false
	var f := Vector3(facing.x, 0, facing.z).normalized()
	var d := Vector3(to_player.x, 0, to_player.z)
	return d.length() <= t.takedown_range and f.dot(d.normalized()) <= t.takedown_back_dot

func _enter(s: int) -> void:
	if s == state:
		return
	var old := state
	state = s
	timer = 0.0
	state_changed.emit(old, s)
