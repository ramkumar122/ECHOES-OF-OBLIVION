extends "res://tests/lib/test_case.gd"

const Logic := preload("res://scripts/ai/guardian_logic.gd")
const Tuning := preload("res://scripts/ai/guardian_tuning.gd")
const Dmg := preload("res://scripts/combat/damage.gd")
const S := Logic.S
const A := Logic.A
const SCENE := "res://scenes/bosses/guardian.tscn"
const TUNING := "res://resources/enemies/guardian.tres"

func _awake():
	var l = Logic.new(load(TUNING))
	l.activate()
	_run(l, l.t.activate_time + 0.1)
	return l

func _run(l, secs: float) -> void:
	for i in int(secs * 20.0):
		l.tick(0.05)

func _until(l, attack: int, limit := 20.0) -> bool:
	for i in int(limit * 20.0):
		if l.attack == attack:
			return true
		l.tick(0.05)
	return false

func test_dormant_activate_phase1() -> void:
	var l = Logic.new(load(TUNING))
	check(l.state == S.DORMANT and not l.is_alerted(), "starts dormant")
	l.hurt(100.0)
	check(l.health == l.t.max_health, "dormant ignores damage")
	l.activate()
	check(l.state == S.ACTIVATING and l.is_alerted(), "activating")
	_run(l, l.t.activate_time + 0.1)
	check(l.state == S.PHASE1, "phase 1 after activation")

func test_phase2_threshold() -> void:
	var l = _awake()
	l.hurt(l.t.max_health * 0.5 - 1.0)
	check(l.state == S.PHASE1, "still phase 1 above 50%")
	l.hurt(1.0)
	check(l.state == S.PHASE2 and l.phase2, "phase 2 at 50%")

func test_beam_telegraph_at_least_one_second() -> void:
	var l = _awake()
	check(_until(l, A.BEAM_CHARGE), "phase 1 starts with a beam charge")
	check(l.t.beam_charge >= 1.0, "telegraph >= 1 s")
	var c := 0.0
	while l.attack == A.BEAM_CHARGE:
		l.tick(0.05)
		c += 0.05
	check(l.attack == A.BEAM_SWEEP and c >= 1.0, "sweep only after the charge")
	check(not _until(l, A.RUSH_CHARGE, 15.0), "no charge attack in phase 1")

func test_charge_into_wall_staggers() -> void:
	var l = _awake()
	l.hurt(l.t.max_health * 0.5)
	check(_until(l, A.RUSH_CHARGE), "phase 2 adds a charge")
	l.wall_hit()
	check(l.state == S.PHASE2 and l.attack == A.RUSH_CHARGE, "wall hit during the telegraph does nothing")
	check(_until(l, A.RUSH), "charge follows the telegraph")
	l.wall_hit()
	check(l.state == S.STAGGER and l.attack == A.NONE, "stagger after charging into a wall")
	check(is_equal_approx(l.armor(), l.t.stagger_armor), "armor drops while staggered")
	_run(l, l.t.stagger_time + 0.1)
	check(l.state == S.PHASE2 and is_equal_approx(l.armor(), l.t.armor), "recovers into phase 2")

func test_defeat_once() -> void:
	var l = _awake()
	var n := [0]
	l.defeated.connect(func(): n[0] += 1)
	l.hurt(99999.0)
	l.hurt(99999.0)
	check(l.state == S.DEFEATED and l.health == 0.0 and n[0] == 1, "defeated exactly once")
	l.activate()
	_run(l, 5.0)
	check(l.state == S.DEFEATED, "defeat is final")

func test_reset_restores_full_health() -> void:
	var l = _awake()
	l.hurt(l.t.max_health * 0.6)
	l.reset()
	check(l.state == S.DORMANT and l.health == l.t.max_health and not l.phase2, "retry resets to full health, dormant")

func test_weak_point_vs_armor() -> void:
	var t = load(TUNING)
	var front: float = Dmg.compute(25.0, t.armor)
	var weak: float = Dmg.compute(25.0 * t.weak_mult, 0.0)
	check(weak > front * 10.0, "weak point hits far harder than armor")
	check(t.armor >= 0.8 - 0.001 and t.weak_mult > 1.0, "front armor high, weak mult > 1")
	# pistol rounds to kill, weak-only vs front-only, and the beam never one-shots from full health
	check(ceil(t.max_health / weak) <= 15.0, "weak-point kill is a few magazines")
	check(ceil(t.max_health / front) > 100.0, "front-only is not a viable plan")
	check(t.beam_damage < 100.0 / 3.0 + 1.0 and t.rush_damage < 100.0 / 3.0, "player survives 3 hits from full health")

func test_scene_hits_and_flag() -> void:
	var gs := tree.root.get_node("GameState")
	gs.new_game()
	var g = (load(SCENE) as PackedScene).instantiate()
	g.defeated_flag = "t_guardian_down"
	tree.root.add_child(g)
	check(g.is_in_group("boss") and g.is_in_group("echo_visible") and g.collision_layer == 4, "groups and layer 3")
	check(g.get_node("Model") != null and g.get_node("WeakPoint").collision_layer == 4, "Model swap point and weak point on layer 3")
	check(not g.is_alerted() and g.display_name != "" and g.max_health == g.health, "dormant, named, full health")
	g.activate()
	check(g.is_alerted(), "activate wakes it")
	g.logic.state = S.PHASE1
	g.take_damage(25.0, null)
	check(is_equal_approx(g.health, g.max_health - 25.0 * 0.2), "body hit through Damage.compute with armor 0.8")
	var before: float = g.health
	g.get_node("WeakPoint").take_damage(25.0, null)
	check(is_equal_approx(before - g.health, 25.0 * g.tuning.weak_mult), "weak point forwards damage x weak_mult, armor 0")
	var done := [0]
	g.defeated.connect(func(): done[0] += 1)
	g.get_node("WeakPoint").take_damage(99999.0, null)
	g.take_damage(99999.0, null)
	check(g.is_defeated() and done[0] == 1 and gs.get_flag("t_guardian_down"), "defeat sets the flag once")
	g.queue_free()
	var again = (load(SCENE) as PackedScene).instantiate()
	again.defeated_flag = "t_guardian_down"
	tree.root.add_child(again)
	check(again.is_defeated() and again.collision_layer == 0 and not again.is_alerted(), "reload with flag spawns collapsed and inert")
	again.activate()
	again.take_damage(10.0, null)
	check(again.is_defeated() and again.health == 0.0, "collapsed guardian ignores everything")
	again.queue_free()
	var retry = (load(SCENE) as PackedScene).instantiate()
	tree.root.add_child(retry)
	retry.activate()
	retry.logic.state = S.PHASE1
	retry.take_damage(1000.0, null)
	retry.reset()
	check(retry.health == retry.max_health and not retry.is_alerted(), "scene reset restores full health")
	retry.queue_free()
	await tree.process_frame
	gs.new_game()

func test_clip_follows_state() -> void:
	var l = Logic.new(load(TUNING))
	check(l.clip(false) == "dormant", "dormant clip")
	l.activate()
	check(l.clip(false) == "activate" and is_equal_approx(l.clip_seconds(), l.t.activate_time), "activate clip stretched to activate_time")
	_run(l, l.t.activate_time + 0.1)
	check(l.clip(false) == "idle" and l.clip(true) == "walk", "idle / walk when free")
	check(_until(l, A.BEAM_CHARGE) and l.clip(true) == "beam_charge" and is_equal_approx(l.clip_seconds(), l.t.beam_charge), "telegraph clip lasts the charge time")
	check(_until(l, A.BEAM_SWEEP) and l.clip(true) == "beam", "beam clip during the sweep")
	l.hurt(l.t.max_health * 0.5)
	check(_until(l, A.RUSH_CHARGE) and _until(l, A.RUSH) and l.clip(true) == "charge", "charge clip during the rush")
	l.wall_hit()
	check(l.clip(false) == "stagger" and is_equal_approx(l.clip_seconds(), l.t.stagger_time), "stagger clip")
	l.hurt(99999.0)
	check(l.clip(false) == "death", "death clip")

func test_fight_length_estimate() -> void:
	# Assumed player: sustained pistol rate (6 shots / (6*0.35 + 1.6) s), firing 40 % of the time, hits the body;
	# every phase-2 stagger window lands a weak-point volley. Playtest still decides; this guards the numbers.
	var t = load(TUNING)
	var w = load("res://resources/weapons/energy_pistol.tres")
	var rate: float = w.mag_size / (w.mag_size * w.fire_interval + w.reload_time) * 0.4
	var half: float = t.max_health * t.phase2_threshold
	var p1: float = half / (Dmg.compute(w.damage, t.armor) * rate)
	var cycle: float = 2.0 * t.cooldown_p2 + t.beam_charge + t.beam_sweep + t.rush_charge + t.rush_max_time * 0.5 + t.stagger_time
	var per_cycle: float = Dmg.compute(w.damage * t.weak_mult, 0.0) * minf(w.mag_size, t.stagger_time / w.fire_interval) * 0.5 \
		+ Dmg.compute(w.damage, t.stagger_armor) * rate * (cycle - t.stagger_time)
	var best: float = p1 + half / per_cycle * cycle
	var worst: float = p1 + half / (Dmg.compute(w.damage, t.armor) * rate) # no stagger exploited
	check(best >= 150.0 and worst <= 330.0, "fight about 3-5 min (best %.0f s, worst %.0f s)" % [best, worst])
	check(t.beam_charge >= 1.0 and t.rush_charge >= 1.0, "every attack telegraphed >= 1 s")

func test_model_clips_markers_and_weak_collider() -> void:
	var g = (load(SCENE) as PackedScene).instantiate()
	tree.root.add_child(g)
	for i in 3:
		await tree.physics_frame
	var ap: AnimationPlayer = g.get_node("Model").find_child("AnimationPlayer", true, false)
	for c in ["dormant", "activate", "idle", "walk", "beam_charge", "beam", "charge", "stagger", "death"]:
		check(ap.has_animation(c), "model clip " + c)
	check(ap.current_animation == "dormant", "plays dormant at start")
	var marker: Node3D = g.get_node("Model").find_child("WeakPoint", true, false)
	check(marker != null and g.get_node("Model").find_child("BeamOrigin", true, false) != null, "markers exist")
	check(g.get_node("WeakPoint").global_position.distance_to(marker.global_position) < 0.01, "weak collider sits on the animated marker")
	g.activate()
	await tree.physics_frame
	check(ap.current_animation == "activate", "activate clip plays on activation")
	g.queue_free()
	await tree.process_frame
