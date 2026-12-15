extends CharacterBody3D
## Maintenance drone. Perception + movement + visuals; decisions live in drone_logic.gd.

const Logic := preload("res://scripts/ai/drone_logic.gd")
const Dmg := preload("res://scripts/combat/damage.gd")
const S := Logic.S

signal state_changed(old: int, new: int)
signal disabled

@export var tuning: Resource = preload("res://resources/enemies/maintenance_drone.tres")
@export var patrol_path: NodePath ## Node3D whose Marker3D children form a loop
@export var takedown_flag := "" ## GameState counter +1 per takedown
@export var persist_flag := "" ## GameState flag (pk_ prefix) set when disabled; a reloaded scene spawns the drone already down
@export var spotted_flag := "" ## GameState flag set when this drone first becomes Alerted
@export var stationary := false ## sentry: hovers in place, sweeps its cone, alerts others, shoots
@export var sweep_degrees := 120.0
@export var sweep_period := 6.0 ## seconds per full back-and-forth

const COLORS := {
	S.PATROL: Color(0.2, 0.5, 1.0), S.SUSPICIOUS: Color(1.0, 0.7, 0.1), S.INVESTIGATING: Color(1.0, 0.7, 0.1),
	S.SEARCHING: Color(1.0, 0.7, 0.1), S.ALERTED: Color(1.0, 0.1, 0.1), S.ENGAGING: Color(1.0, 0.1, 0.1),
}

var logic
var health := 0.0
var _points: Array[Vector3] = []
var _point := 0
var _wait := 0.0
var _gain := 0.0 ## sight gain from the last perception update
var _seen_pos := Vector3.ZERO
var _perc_timer := 0.0
var _charge := -1.0 ## >= 0 while telegraphing a shot
var _cooldown := 0.0
var _relaying := false
var _target := Vector3.INF
var _mat: StandardMaterial3D
var _beam_time := 0.0
var _base_yaw := 0.0
var _clock := 0.0
var _hum: AudioStreamPlayer3D
var _sfx: AudioStreamPlayer3D

@onready var _agent: NavigationAgent3D = $NavigationAgent3D
@onready var _light: OmniLight3D = $StateLight
@onready var _beam: MeshInstance3D = $Beam
@onready var _beam_origin: Node3D = $Model.find_child("BeamOrigin", true, false)

func _ready() -> void:
	logic = Logic.new(tuning)
	_base_yaw = rotation.y
	logic.state_changed.connect(_on_state_changed)
	health = tuning.max_health
	_mat = StandardMaterial3D.new()
	_mat.emission_enabled = true
	$Model.find_child("Eye", true, false).material_override = _mat
	$Model.find_child("StateLight", true, false).material_override = _mat
	_hum = _player3d("drone_hum_loop")
	_sfx = _player3d("")
	var path := get_node_or_null(patrol_path)
	if path:
		for c in path.get_children():
			if c is Node3D:
				_points.append(c.global_position)
	_perc_timer = fposmod(global_position.x * 0.37 + global_position.z * 0.53, tuning.perception_interval) # staggers drones, deterministic
	if persist_flag != "" and GameState.get_flag(persist_flag):
		logic.disable() # already counted before the checkpoint save
	if not is_disabled():
		_hum.play()
	_apply_light()

func _player3d(sfx: String) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = "SFX"
	if sfx != "":
		p.stream = load("res://assets/audio/sfx/%s.wav" % sfx)
	add_child(p)
	return p

func _play(sfx: String) -> void:
	_sfx.stream = load("res://assets/audio/sfx/%s.wav" % sfx)
	_sfx.play()

func is_disabled() -> bool:
	return logic.state == S.DISABLED

func is_alerted() -> bool:
	return logic.is_aware()

func enter_search(pos: Vector3) -> void:
	logic.enter_search(pos)

func hear_noise(pos: Vector3, radius: float) -> void:
	if not is_disabled() and global_position.distance_to(pos) <= radius * tuning.hearing_scale:
		logic.hear(pos)

func can_take_down(from: Vector3) -> bool:
	return logic.can_take_down(-global_basis.z, from - global_position)

func take_down() -> void:
	if is_disabled():
		return
	_disable()
	get_tree().call_group("enemy", "hear_noise", global_position, tuning.takedown_noise)

func take_damage(base: float, source: Node) -> void:
	if is_disabled():
		return
	health -= Dmg.compute(base, tuning.armor)
	if health <= 0.0:
		_disable()
	else:
		logic.alert(source.global_position if source is Node3D else global_position)

func _disable() -> void:
	logic.disable()
	if takedown_flag != "":
		GameState.add_flag(takedown_flag)
	if persist_flag != "":
		GameState.set_flag(persist_flag)

func receive_alert(pos: Vector3) -> void:
	_relaying = true # alerts do not chain from drone to drone
	logic.alert(pos)
	_relaying = false

func _physics_process(dt: float) -> void:
	var player := _player()
	_perc_timer -= dt
	if _perc_timer <= 0.0 and player:
		var far: bool = global_position.distance_to(player.global_position) > tuning.far_distance
		_perc_timer = tuning.perception_interval * (tuning.far_interval_mult if far else 1.0)
		_perceive(player)
	var dest := _destination()
	logic.tick(dt, _gain, _seen_pos, global_position.distance_to(dest) <= tuning.arrive_distance if dest != Vector3.INF else false)
	if is_disabled():
		return
	_cooldown = maxf(0.0, _cooldown - dt)
	_beam_time = maxf(0.0, _beam_time - dt)
	_beam.visible = _beam_time > 0.0
	_act(dt, player, dest)

func _perceive(player: Node3D) -> void:
	_gain = 0.0
	if player.has_method("is_dead") and player.is_dead():
		return
	var crouching: bool = player.get("crouching") == true
	var eye: Vector3 = global_position + Vector3.UP * tuning.hover_height
	var chest: Vector3 = player.global_position + Vector3.UP * (0.6 if crouching else 1.0)
	var to := chest - eye
	var flat := Vector3(to.x, 0, to.z).normalized()
	var angle := rad_to_deg((-global_basis.z).angle_to(flat))
	var dist := to.length()
	if dist > tuning.sight_range or angle > tuning.fov_deg * 0.5:
		return # cheap rejects before the raycast
	var q := PhysicsRayQueryParameters3D.create(eye, chest, 1)
	var los := get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	_gain = logic.sight_gain(dist, angle, crouching, los)
	if _gain > 0.0:
		_seen_pos = player.global_position

func _destination() -> Vector3:
	match logic.state:
		S.PATROL:
			return _points[_point] if not _points.is_empty() else Vector3.INF
		S.INVESTIGATING, S.SEARCHING, S.ALERTED:
			return logic.last_known if logic.has_last_known else Vector3.INF
		S.ENGAGING:
			return logic.last_known if global_position.distance_to(logic.last_known) > tuning.engage_range * 0.7 else Vector3.INF
	return Vector3.INF

func _act(dt: float, player: Node3D, dest: Vector3) -> void:
	var speed := 0.0
	_clock += dt
	match logic.state:
		S.PATROL when stationary:
			_face_yaw(_base_yaw + sin(_clock * TAU / sweep_period) * deg_to_rad(sweep_degrees) * 0.5, dt)
		S.PATROL:
			speed = tuning.patrol_speed
			if dest != Vector3.INF and _flat_dist(dest) <= tuning.arrive_distance:
				_wait += dt
				speed = 0.0
				if _wait >= tuning.patrol_wait:
					_wait = 0.0
					_point = (_point + 1) % _points.size()
		S.INVESTIGATING:
			speed = tuning.investigate_speed
		S.SEARCHING, S.ALERTED:
			speed = tuning.chase_speed if logic.state == S.ALERTED else tuning.investigate_speed
			if dest != Vector3.INF and _flat_dist(dest) <= tuning.arrive_distance:
				rotation.y += tuning.search_turn_rate * dt
				speed = 0.0
		S.SUSPICIOUS:
			_face(logic.last_known, dt)
		S.ENGAGING:
			speed = tuning.chase_speed
			_face(logic.last_known, dt)
			_engage(dt, player)
	if speed > 0.0 and dest != Vector3.INF and _flat_dist(dest) > tuning.arrive_distance:
		if dest.distance_to(_target) > 0.5:
			_target = dest
			_agent.target_position = dest
		var next := _agent.get_next_path_position()
		if _flat_dist(next) < 0.05:
			next = dest # no navmesh: steer straight (shortcut: ignores obstacles, GPL-4 bakes the navmesh)
		var dir := Vector3(next.x - global_position.x, 0, next.z - global_position.z).normalized()
		velocity = dir * speed
		if logic.state != S.ENGAGING:
			_face(global_position + dir, dt)
	else:
		velocity = Vector3.ZERO
	if stationary:
		velocity = Vector3.ZERO
		if logic.state in [S.INVESTIGATING, S.SEARCHING, S.ALERTED] and logic.has_last_known:
			_face(logic.last_known, dt)
	move_and_slide()

func _engage(dt: float, player: Node3D) -> void:
	if player == null or _gain <= 0.0 or global_position.distance_to(player.global_position) > tuning.engage_range:
		_charge = -1.0
		return
	if _charge < 0.0:
		if _cooldown <= 0.0:
			_charge = 0.0
			_play("drone_beam_charge")
		return
	_charge += dt
	_light.light_energy = 1.0 + 3.0 * absf(sin(_charge * 20.0)) # flicker = telegraph
	if _charge >= tuning.telegraph_time:
		_charge = -1.0
		_cooldown = tuning.fire_cooldown
		_fire(player)

func _fire(player: Node3D) -> void:
	var eye: Vector3 = global_position + Vector3.UP * tuning.hover_height
	var chest: Vector3 = player.global_position + Vector3.UP * (0.6 if player.get("crouching") == true else 1.0)
	_play("drone_beam_fire")
	var q := PhysicsRayQueryParameters3D.create(eye, chest, 1)
	if get_world_3d().direct_space_state.intersect_ray(q).is_empty() and player.has_method("take_damage"):
		player.take_damage(tuning.beam_damage, self)
	var from := _beam_origin.global_position # visual starts at the emitter, damage ray stays eye->chest
	_beam.global_transform = Transform3D(Basis.looking_at(chest - from, Vector3.UP), from.lerp(chest, 0.5))
	_beam.scale = Vector3(1, 1, from.distance_to(chest))
	_beam_time = 0.1

func _face(pos: Vector3, dt: float) -> void:
	var d := pos - global_position
	if Vector2(d.x, d.z).length() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), minf(1.0, tuning.turn_speed * dt))

func _face_yaw(yaw: float, dt: float) -> void:
	rotation.y = lerp_angle(rotation.y, yaw, minf(1.0, tuning.turn_speed * dt))

func _flat_dist(p: Vector3) -> float:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length()

func _player() -> Node3D:
	return get_tree().get_first_node_in_group("player") as Node3D

func _on_state_changed(old: int, new: int) -> void:
	_charge = -1.0
	_apply_light()
	if new == S.ALERTED:
		_play("drone_alert")
		if spotted_flag != "":
			GameState.set_flag(spotted_flag)
		if not _relaying:
			for d in get_tree().get_nodes_in_group("enemy"):
				if d != self and d.has_method("receive_alert") and d.global_position.distance_to(global_position) <= tuning.alert_radius:
					d.receive_alert(logic.last_known)
	elif new == S.DISABLED:
		velocity = Vector3.ZERO
		if _hum.playing: # a drone that spawns already down stays silent
			_play("drone_destroyed")
		_hum.stop()
		disabled.emit()
	state_changed.emit(old, new)

func _apply_light() -> void:
	var on: bool = logic.state != S.DISABLED
	_light.visible = on
	_light.light_energy = 1.0
	var c: Color = COLORS.get(logic.state, Color.BLACK)
	_light.light_color = c
	_mat.albedo_color = c if on else Color(0.05, 0.05, 0.05)
	_mat.emission = c if on else Color.BLACK
