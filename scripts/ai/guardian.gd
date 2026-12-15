extends CharacterBody3D
## Guardian mini-boss. Scene glue; decisions live in guardian_logic.gd, numbers in guardian.tres.

const Logic := preload("res://scripts/ai/guardian_logic.gd")
const Dmg := preload("res://scripts/combat/damage.gd")
const Sfx := preload("res://scripts/gameplay/sfx.gd")
const S := Logic.S
const A := Logic.A

const SND := "res://assets/audio/sfx/"
const STEP_EVERY := 0.7

signal defeated

@export var tuning: Resource = preload("res://resources/enemies/guardian.tres")
@export var defeated_flag := "" ## GameState flag set on defeat; if set at load the guardian spawns collapsed and inert

var logic
var display_name := ""
var health: float:
	get: return logic.health
var max_health: float:
	get: return tuning.max_health
var _beam_yaw := 0.0
var _beam_hit := false
var _rush_dir := Vector3.ZERO
var _rush_hit := false
var _clip := ""
var _step_t := 0.0
var _weak_marker: Node3D
var _beam_origin: Node3D
var _anim: AnimationPlayer

@onready var _agent: NavigationAgent3D = $NavigationAgent3D
@onready var _light: OmniLight3D = $StateLight
@onready var _beam: MeshInstance3D = $Beam
@onready var _model: Node3D = $Model
@onready var _glow: OmniLight3D = $WeakPoint/CoreGlow

func _ready() -> void:
	display_name = tuning.display_name
	logic = Logic.new(tuning)
	logic.state_changed.connect(_on_state_changed)
	logic.attack_started.connect(_on_attack_started)
	logic.defeated.connect(_on_defeated)
	$WeakPoint.boss = self
	_anim = _model.find_child("AnimationPlayer", true, false)
	_weak_marker = _model.find_child("WeakPoint", true, false)
	_beam_origin = _model.find_child("BeamOrigin", true, false)
	if defeated_flag != "" and GameState.get_flag(defeated_flag):
		logic.force_defeated()
		_collapse()
		_play(true)
	_apply_light()
	_play()

func activate() -> void:
	logic.activate()

func is_alerted() -> bool:
	return logic.is_alerted()

func is_defeated() -> bool:
	return logic.state == S.DEFEATED

## Retry: back to full health and dormant.
func reset() -> void:
	logic.reset()
	collision_layer = 4
	$WeakPoint.collision_layer = 4
	_apply_light()
	_clip = ""
	_play()

func take_damage(base: float, _source: Node = null) -> void:
	logic.hurt(Dmg.compute(base, logic.armor()))

func take_weak_damage(base: float, _source: Node = null) -> void:
	logic.hurt(Dmg.compute(base * tuning.weak_mult, 0.0))

func _physics_process(dt: float) -> void:
	logic.tick(dt)
	_beam.visible = false
	_play()
	if _weak_marker: # the collider follows the animated core
		$WeakPoint.global_position = _weak_marker.global_position
	_step_t -= dt
	if _clip == "walk" and _step_t <= 0.0:
		_step_t = STEP_EVERY
		_sfx("guardian_step")
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	match logic.state:
		S.PHASE1, S.PHASE2:
			_act(dt, player)
		S.ACTIVATING:
			_face(player.global_position, dt)

## Clip follows state (guardian_logic.clip); the clip is stretched to the logic's timing.
func _play(snap_to_end := false) -> void:
	if _anim == null:
		return
	var c: String = logic.clip(velocity.length() > 0.1)
	if c == _clip and not snap_to_end:
		return
	_clip = c
	var secs: float = logic.clip_seconds()
	_anim.speed_scale = _anim.get_animation(c).length / secs if secs > 0.0 else 1.0
	_anim.play(c)
	if snap_to_end:
		_anim.seek(_anim.get_animation(c).length, true)

func _sfx(sound: String) -> void:
	Sfx.play_at(self, load(SND + sound + ".wav"))

func _act(dt: float, player: Node3D) -> void:
	velocity = Vector3.ZERO
	match logic.attack:
		A.NONE:
			_face(player.global_position, dt)
			var d := player.global_position - global_position
			if Vector2(d.x, d.z).length() > tuning.stop_distance:
				_agent.target_position = player.global_position
				var next := _agent.get_next_path_position()
				if Vector2(next.x - global_position.x, next.z - global_position.z).length() < 0.05:
					next = player.global_position # no navmesh: steer straight
				velocity = Vector3(next.x - global_position.x, 0, next.z - global_position.z).normalized() * logic.speed()
		A.BEAM_CHARGE, A.RUSH_CHARGE:
			_face(player.global_position, dt)
			_light.light_energy = 1.0 + 3.0 * absf(sin(logic.attack_timer * 20.0)) # flicker = telegraph
			_beam_hit = false
			_rush_hit = false
			_beam_yaw = rotation.y + deg_to_rad(tuning.beam_arc_deg) * 0.5
			_rush_dir = Vector3(-sin(rotation.y), 0, -cos(rotation.y))
		A.BEAM_SWEEP:
			_sweep(player)
		A.RUSH:
			velocity = _rush_dir * tuning.rush_speed
			if not _rush_hit and global_position.distance_to(player.global_position) < 1.6 and player.has_method("take_damage"):
				_rush_hit = true
				player.take_damage(tuning.rush_damage, self)
	move_and_slide()
	if logic.attack == A.RUSH:
		for i in get_slide_collision_count():
			var n := get_slide_collision(i).get_normal()
			if absf(n.y) < 0.5: # wall or pillar, not floor
				logic.wall_hit()
				return

func _sweep(player: Node3D) -> void:
	var f: float = logic.attack_timer / tuning.beam_sweep
	var yaw := lerpf(rotation.y + deg_to_rad(tuning.beam_arc_deg) * 0.5, rotation.y - deg_to_rad(tuning.beam_arc_deg) * 0.5, f)
	var dir := Vector3(-sin(yaw), 0, -cos(yaw))
	var from: Vector3 = global_position + Vector3.UP * tuning.beam_height
	var to: Vector3 = from + dir * float(tuning.beam_range)
	var q := PhysicsRayQueryParameters3D.create(from, to, 1) # world only: cover blocks the beam
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		to = hit.position
	var muzzle: Vector3 = _beam_origin.global_position if _beam_origin else from # visual only; damage stays waist height
	_beam.global_transform = Transform3D(Basis.looking_at(to - muzzle, Vector3.UP), muzzle.lerp(to, 0.5))
	_beam.scale = Vector3(1, 1, muzzle.distance_to(to))
	_beam.visible = true
	if _beam_hit or not player.has_method("take_damage"):
		return
	var chest: Vector3 = player.global_position + Vector3.UP * (0.6 if player.get("crouching") == true else 1.0)
	var rel: Vector3 = chest - from
	var ang := rad_to_deg(dir.angle_to(Vector3(rel.x, 0, rel.z)))
	var blocked := not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, chest, 1)).is_empty()
	if ang <= tuning.beam_hit_deg and rel.length() <= tuning.beam_range and not blocked:
		_beam_hit = true
		player.take_damage(tuning.beam_damage, self)

func _face(pos: Vector3, dt: float) -> void:
	var d := pos - global_position
	if Vector2(d.x, d.z).length() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), minf(1.0, tuning.turn_speed * dt))

func _on_attack_started(a: int) -> void:
	_sfx({A.BEAM_CHARGE: "guardian_beam_charge", A.RUSH_CHARGE: "guardian_beam_charge", A.BEAM_SWEEP: "guardian_beam", A.RUSH: "guardian_charge"}[a])
	if a == A.RUSH_CHARGE:
		_light.light_color = Color(1, 0.4, 0.1)

func _on_state_changed(_old: int, _new: int) -> void:
	_apply_light()
	if _new == S.STAGGER:
		velocity = Vector3.ZERO
		_sfx("guardian_hurt")

func _on_defeated() -> void:
	if defeated_flag != "":
		GameState.set_flag(defeated_flag)
	_collapse()
	_sfx("guardian_destroyed")
	defeated.emit()

func _collapse() -> void:
	velocity = Vector3.ZERO
	collision_layer = 0 # inert: not targetable, not an enemy hit
	$WeakPoint.collision_layer = 0
	_apply_light()

func _apply_light() -> void:
	_light.visible = logic.state != S.DEFEATED
	_glow.visible = logic.state != S.DEFEATED
	_glow.light_energy = 3.5 if logic.state == S.STAGGER else 1.2 # brighter while exposed
	_light.light_energy = 1.0
	_light.light_color = {S.DORMANT: Color(0.2, 0.5, 1.0), S.STAGGER: Color(1, 1, 0.3)}.get(logic.state, Color(1, 0.1, 0.1))
