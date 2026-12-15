extends RefCounted
## Guardian state machine. Pure: the scene feeds it events (hit, wall_hit) and reads state/attack.

enum S { DORMANT, ACTIVATING, PHASE1, PHASE2, STAGGER, DEFEATED }
enum A { NONE, BEAM_CHARGE, BEAM_SWEEP, RUSH_CHARGE, RUSH }
signal state_changed(old: int, new: int)
signal attack_started(attack: int)
signal defeated

var t ## guardian_tuning.gd
var state := S.DORMANT
var attack := A.NONE
var health := 0.0
var phase2 := false
var timer := 0.0 ## seconds in the current state
var attack_timer := 0.0
var _cooldown := 0.0
var _count := 0 ## attacks started, picks beam vs charge

func _init(tuning) -> void:
	t = tuning
	health = t.max_health

func is_alerted() -> bool:
	return state in [S.ACTIVATING, S.PHASE1, S.PHASE2, S.STAGGER]

func armor() -> float:
	return t.stagger_armor if state == S.STAGGER else t.armor

func speed() -> float:
	return t.walk_speed_p2 if phase2 else t.walk_speed

## Animation clip for the current state (clips come from guardian_model.tscn).
func clip(moving: bool) -> String:
	match state:
		S.DORMANT: return "dormant"
		S.ACTIVATING: return "activate"
		S.STAGGER: return "stagger"
		S.DEFEATED: return "death"
	match attack:
		A.BEAM_CHARGE, A.RUSH_CHARGE: return "beam_charge"
		A.BEAM_SWEEP: return "beam"
		A.RUSH: return "charge"
	return "walk" if moving else "idle"

## How long the logic stays in the current clip's phase; 0 = play at natural speed.
func clip_seconds() -> float:
	match state:
		S.ACTIVATING: return t.activate_time
		S.STAGGER: return t.stagger_time
	match attack:
		A.BEAM_CHARGE: return t.beam_charge
		A.BEAM_SWEEP: return t.beam_sweep
		A.RUSH_CHARGE: return t.rush_charge
	return 0.0

func activate() -> void:
	if state == S.DORMANT:
		_enter(S.ACTIVATING)

## Retry: full health, dormant again.
func reset() -> void:
	health = t.max_health
	phase2 = false
	attack = A.NONE
	_count = 0
	state = S.DORMANT
	timer = 0.0

## Already beaten on a previous load: silent, no signals.
func force_defeated() -> void:
	health = 0.0
	attack = A.NONE
	state = S.DEFEATED

## amount is already armor-adjusted. Ignored unless awake. Defeat fires once.
func hurt(amount: float) -> void:
	if state == S.DORMANT or state == S.DEFEATED:
		return
	health = maxf(0.0, health - amount)
	if health <= 0.0:
		attack = A.NONE
		_enter(S.DEFEATED)
		defeated.emit()
	elif not phase2 and health <= t.max_health * t.phase2_threshold:
		phase2 = true
		attack = A.NONE
		_cooldown = t.cooldown_p2
		if state == S.PHASE1:
			_enter(S.PHASE2)

## The charge struck a wall or pillar.
func wall_hit() -> void:
	if attack == A.RUSH:
		attack = A.NONE
		_enter(S.STAGGER)

func tick(dt: float) -> void:
	timer += dt
	match state:
		S.ACTIVATING:
			if timer >= t.activate_time:
				_cooldown = t.cooldown_p1
				_enter(S.PHASE1)
		S.STAGGER:
			if timer >= t.stagger_time:
				_cooldown = t.cooldown_p2
				_enter(S.PHASE2 if phase2 else S.PHASE1)
		S.PHASE1, S.PHASE2:
			_tick_attack(dt)

func _tick_attack(dt: float) -> void:
	if attack == A.NONE:
		_cooldown -= dt
		if _cooldown <= 0.0:
			_count += 1
			var rush: bool = state == S.PHASE2 and _count % t.rush_every == 0
			_start(A.RUSH_CHARGE if rush else A.BEAM_CHARGE)
		return
	attack_timer += dt
	match attack:
		A.BEAM_CHARGE:
			if attack_timer >= t.beam_charge:
				_start(A.BEAM_SWEEP)
		A.BEAM_SWEEP:
			if attack_timer >= t.beam_sweep:
				_end_attack()
		A.RUSH_CHARGE:
			if attack_timer >= t.rush_charge:
				_start(A.RUSH)
		A.RUSH:
			if attack_timer >= t.rush_max_time:
				_end_attack()

func _start(a: int) -> void:
	attack = a
	attack_timer = 0.0
	attack_started.emit(a)

func _end_attack() -> void:
	attack = A.NONE
	_cooldown = t.cooldown_p2 if phase2 else t.cooldown_p1

func _enter(s: int) -> void:
	if s == state:
		return
	var old := state
	state = s
	timer = 0.0
	state_changed.emit(old, s)
