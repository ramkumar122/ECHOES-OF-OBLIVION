extends CharacterBody3D
## Third-person player: camera-relative move, sprint/stamina, coyote+buffered jump, crouch toggle.

const Stamina := preload("res://scripts/movement/stamina.gd")
const PlayerAnim := preload("res://scripts/movement/player_anim.gd")
const SIDEARM := preload("res://assets/weapons/sidearm/sidearm.tscn")
const Pistol := preload("res://scripts/combat/pistol.gd")
const EchoVision := preload("res://scripts/abilities/echo_vision.gd")
const HIGHLIGHT := preload("res://assets/shaders/echo_highlight.gdshader")
const SCREEN_FX := preload("res://assets/shaders/echo_vision_screen.gdshader")

signal died
signal health_changed(health: float, max_health: float)
signal interact_prompt_changed(text: String)

@export var tuning: Resource
@export var weapon_stats: Resource
@export var echo_stats: Resource

@onready var pivot: Node3D = $CameraPivot
@onready var model: Node3D = $Model
@onready var shape: CollisionShape3D = $CollisionShape3D
@onready var ceiling: RayCast3D = $CeilingCheck

var stamina
var crouching := false
var health := 0.0
var max_health := 0.0
var pistol
var echo_vision
var controls_enabled := true
var _dead := false
var _target: Node ## current interact/takedown target
var _prompt := ""
var _poll := 0.0
var _step := 0.0
var _was_on_floor := true
var _fall_speed := 0.0
var _highlight_mat: ShaderMaterial
var _screen: ColorRect
var _coyote := 0.0
var _buffer := 0.0
var anim ## PlayerAnim (AnimationTree wrapper)
var _weapon: Node3D
var _flash: Node3D
var _flash_t := 0.0
var _implant: StandardMaterial3D
var _stride := 0.0
var _step_idx := 0
var _air_time := 0.0
var _sfx_players := {}

func _ready() -> void:
	stamina = Stamina.new(tuning)
	shape.shape = shape.shape.duplicate()
	$CameraPivot/SpringArm3D.spring_length = tuning.arm_length
	$CameraPivot/SpringArm3D.position.x = tuning.shoulder_offset
	max_health = tuning.max_health
	health = max_health
	pistol = Pistol.new(weapon_stats, GameState)
	echo_vision = EchoVision.new(echo_stats, GameState)
	_highlight_mat = ShaderMaterial.new()
	_highlight_mat.shader = HIGHLIGHT
	var layer := CanvasLayer.new()
	layer.layer = -1 # under the HUD
	_screen = ColorRect.new()
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.material = ShaderMaterial.new()
	_screen.material.shader = SCREEN_FX
	_screen.visible = false
	layer.add_child(_screen)
	add_child(layer)
	_apply_crouch()
	_build_presentation()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_presentation() -> void:
	var kael: Node = model.get_node("Kael")
	anim = PlayerAnim.new(kael, kael.find_child("AnimationPlayer", true, false), tuning)
	_weapon = SIDEARM.instantiate()
	_weapon.visible = false
	kael.find_child("Grip", true, false).add_child(_weapon)
	_flash = Node3D.new()
	var light := OmniLight3D.new()
	light.light_color = Color(0.4, 0.9, 1.0)
	light.omni_range = 3.0
	_flash.add_child(light)
	var m := MeshInstance3D.new()
	m.mesh = SphereMesh.new()
	m.mesh.radius = 0.04
	m.mesh.height = 0.08
	m.material_override = StandardMaterial3D.new()
	m.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override.albedo_color = Color(0.6, 1.0, 1.0)
	_flash.add_child(m)
	_flash.visible = false
	_weapon.find_child("Muzzle", true, false).add_child(_flash)
	_implant = (kael.find_child("ImplantPort", true, false) as MeshInstance3D).get_active_material(0).duplicate()
	(kael.find_child("ImplantPort", true, false) as MeshInstance3D).material_override = _implant

func _sfx(n: String, db := 0.0) -> void:
	var p: AudioStreamPlayer = _sfx_players.get(n)
	if p == null:
		p = AudioStreamPlayer.new()
		p.stream = load("res://assets/audio/sfx/%s.wav" % n)
		p.bus = "SFX"
		add_child(p)
		_sfx_players[n] = p
	p.volume_db = db
	p.play()

## Animation, weapon visibility, flash and footsteps; reads last frame's motion.
func _present(delta: float) -> void:
	_weapon.visible = has_weapon()
	_flash_t = maxf(_flash_t - delta, 0.0)
	_flash.visible = _flash_t > 0.0
	var speed := Vector2(velocity.x, velocity.z).length()
	_air_time = 0.0 if is_on_floor() else _air_time + delta
	anim.update(delta, _air_time > tuning.coyote_time, velocity.y, crouching, _dead, speed)
	if is_on_floor() and speed > 1.0 and not _dead:
		_stride += speed * delta
		if _stride >= tuning.footstep_stride:
			_stride = 0.0
			_step_idx = (_step_idx + 1) % 4
			_sfx("footstep_%02d" % (_step_idx + 1), tuning.crouch_step_db if crouching else 0.0)

## Cinematics/menus lock input; gravity still applies.
func set_controls_enabled(on: bool) -> void:
	controls_enabled = on
	if not on:
		_set_prompt("")

## Yaw in radians; the camera pivot is a child, so the camera follows. Safe before _ready.
func set_facing(yaw: float) -> void:
	get_node("CameraPivot").rotation.y = yaw
	get_node("Model").rotation.y = yaw

func is_dead() -> bool:
	return _dead

func has_weapon() -> bool:
	return GameState.has_item("energy_pistol")

func take_damage(base: float, _source: Node = null) -> void:
	if _dead:
		return
	health = maxf(health - Damage.compute(base, tuning.armor), 0.0)
	health_changed.emit(health, max_health)
	if health <= 0.0:
		_die()
	else:
		_sfx("player_hurt")
		anim.trigger(&"hit", tuning.hit_anim_time)

func _die() -> void:
	if _dead:
		return
	_dead = true
	health = 0.0
	velocity.x = 0.0
	velocity.z = 0.0
	if echo_vision.active:
		_toggle_echo()
	_set_prompt("")
	_sfx("player_death")
	died.emit()

func _noise(radius: float) -> void:
	get_tree().call_group("enemy", "hear_noise", global_position, radius)

func _set_prompt(text: String) -> void:
	if text != _prompt:
		_prompt = text
		interact_prompt_changed.emit(text)

## Takedown-able enemy first, else nearest interactable in front within range.
func _scan_target() -> void:
	_target = null
	var best: float = tuning.interact_range * tuning.interact_range
	for e in get_tree().get_nodes_in_group("enemy"):
		var d := global_position.distance_squared_to(e.global_position)
		if d < best and e.can_take_down(global_position):
			best = d
			_target = e
	if _target == null:
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = SphereShape3D.new()
		q.shape.radius = tuning.interact_range
		q.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP)
		q.collision_mask = 8 # layer 4
		q.collide_with_areas = true
		var fwd := -pivot.global_basis.z
		fwd.y = 0.0
		fwd = fwd.normalized()
		for hit in get_world_3d().direct_space_state.intersect_shape(q, 8):
			var c: Node = hit.collider
			if not c.has_method("interact"):
				continue
			var off: Vector3 = c.global_position - global_position
			off.y = 0.0
			var d := off.length_squared()
			if d < best and (d < 0.01 or off.normalized().dot(fwd) >= tuning.interact_min_dot):
				best = d
				_target = c
	if _target == null:
		_set_prompt("")
	elif _target.is_in_group("enemy"):
		_set_prompt("Takedown")
	else:
		_set_prompt(_target.get_prompt())

func _interact() -> void:
	if _target == null or not is_instance_valid(_target):
		return
	if _target.is_in_group("enemy"):
		anim.trigger(&"takedown", 99.0)
		_sfx("takedown")
		_target.take_down()
	else:
		_target.interact(self)
	_scan_target()

func _shoot() -> void:
	if not pistol.fire():
		if has_weapon() and not pistol.reloading and pistol.mag() <= 0:
			_sfx("pistol_empty")
		return
	_sfx("pistol_fire")
	_flash_t = tuning.muzzle_flash_time
	var cam: Camera3D = $CameraPivot/SpringArm3D/Camera3D
	var from := cam.global_position
	var q := PhysicsRayQueryParameters3D.create(from, from - cam.global_basis.z * weapon_stats.weapon_range, weapon_stats.hit_mask, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit and hit.collider.has_method("take_damage"):
		hit.collider.take_damage(weapon_stats.damage, self)
		_sfx("hit_confirm")
	_noise(weapon_stats.noise_radius)

func _toggle_echo() -> void:
	if not echo_vision.toggle():
		return
	_apply_echo(echo_vision.active)

func _apply_echo(on: bool) -> void:
	_sfx("echo_on" if on else "echo_off")
	_implant.emission_enabled = on
	_implant.emission = tuning.implant_glow_color
	_implant.emission_energy_multiplier = tuning.implant_glow_energy
	_screen.visible = on
	for n in get_tree().get_nodes_in_group("echo_visible"):
		for m in n.find_children("*", "MeshInstance3D", true, false):
			m.material_overlay = _highlight_mat if on else null
		if n is MeshInstance3D:
			n.material_overlay = _highlight_mat if on else null

func _unhandled_input(event: InputEvent) -> void:
	if _dead or not controls_enabled:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(event.relative * tuning.mouse_sensitivity)
	elif event.is_action_pressed("crouch"):
		_toggle_crouch()

func _look(d: Vector2) -> void:
	pivot.rotation.y -= d.x
	pivot.rotation.x = clampf(pivot.rotation.x - d.y, deg_to_rad(tuning.pitch_min_deg), deg_to_rad(tuning.pitch_max_deg))

func _toggle_crouch() -> void:
	if crouching:
		ceiling.force_raycast_update()
		if ceiling.is_colliding():
			return
	crouching = not crouching
	_apply_crouch()

func _apply_crouch() -> void:
	var h: float = tuning.crouch_height if crouching else tuning.stand_height
	shape.shape.height = h
	shape.shape.radius = tuning.radius
	shape.position.y = h * 0.5
	pivot.position.y = tuning.crouch_eye_height if crouching else tuning.eye_height

func _physics_process(delta: float) -> void:
	_present(delta)
	if _dead:
		velocity.x = 0.0
		velocity.z = 0.0
		velocity.y -= tuning.gravity * delta
		move_and_slide()
		return
	if global_position.y < tuning.kill_y:
		_die()
		return
	if not controls_enabled:
		velocity.x = 0.0
		velocity.z = 0.0
		if not is_on_floor():
			velocity.y -= tuning.gravity * delta
		move_and_slide()
		return
	pistol.tick(delta)
	var was_active: bool = echo_vision.active
	echo_vision.tick(delta)
	if was_active and not echo_vision.active:
		_apply_echo(false)
	if Input.is_action_just_pressed("echo_vision"):
		_toggle_echo()
	if Input.is_action_just_pressed("reload"):
		if pistol.start_reload():
			_sfx("pistol_reload")
	if Input.is_action_just_pressed("fire") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_shoot()
	_poll -= delta
	if _poll <= 0.0:
		_poll = tuning.interact_poll
		_scan_target()
	if Input.is_action_just_pressed("interact"):
		_interact()

	_look(Vector2(Input.get_axis("look_left", "look_right"), Input.get_axis("look_up", "look_down")) * tuning.stick_sensitivity * delta)

	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := (pivot.global_basis * Vector3(input.x, 0.0, input.y))
	dir.y = 0.0
	dir = dir.normalized()
	var moving := input.length() > 0.0

	var sprinting: bool = stamina.tick(delta, Input.is_action_pressed("sprint") and moving and not crouching)
	var speed: float = tuning.run_speed
	if crouching:
		speed = tuning.crouch_speed
	elif sprinting:
		speed = tuning.sprint_speed
	elif Input.is_action_pressed("walk") or input.length() < tuning.walk_tilt_threshold:
		speed = tuning.walk_speed

	var accel: float = tuning.acceleration * (1.0 if is_on_floor() else tuning.air_control)
	var horiz := Vector3(velocity.x, 0.0, velocity.z).move_toward(dir * speed, accel * delta)
	velocity.x = horiz.x
	velocity.z = horiz.z
	if moving:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(-dir.x, -dir.z), minf(tuning.turn_speed * delta, 1.0))

	if is_on_floor():
		_coyote = tuning.coyote_time
	else:
		_coyote -= delta
		velocity.y -= tuning.gravity * delta
	_buffer = tuning.jump_buffer if Input.is_action_just_pressed("jump") else _buffer - delta
	if _buffer > 0.0 and _coyote > 0.0 and not crouching:
		velocity.y = tuning.jump_velocity
		_buffer = 0.0
		_coyote = 0.0
	_fall_speed = -velocity.y
	move_and_slide()
	if is_on_floor() and not _was_on_floor and _fall_speed > tuning.land_noise_speed:
		_noise(tuning.land_noise_radius)
		_sfx("land")
		anim.trigger(&"land", tuning.land_anim_time)
	_was_on_floor = is_on_floor()
	_step -= delta
	if sprinting and is_on_floor() and _step <= 0.0:
		_step = tuning.sprint_step_interval
		_noise(tuning.sprint_noise_radius)
