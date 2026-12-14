extends CharacterBody3D
## Third-person player: camera-relative move, sprint/stamina, coyote+buffered jump, crouch toggle.

const Stamina := preload("res://scripts/movement/stamina.gd")

@export var tuning: Resource

@onready var pivot: Node3D = $CameraPivot
@onready var model: Node3D = $Model
@onready var shape: CollisionShape3D = $CollisionShape3D
@onready var ceiling: RayCast3D = $CeilingCheck

var stamina
var crouching := false
var _coyote := 0.0
var _buffer := 0.0

func _ready() -> void:
	stamina = Stamina.new(tuning)
	shape.shape = shape.shape.duplicate()
	$CameraPivot/SpringArm3D.spring_length = tuning.arm_length
	$CameraPivot/SpringArm3D.position.x = tuning.shoulder_offset
	_apply_crouch()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(event.relative * tuning.mouse_sensitivity)
	elif event.is_action_pressed("pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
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
	model.scale.y = h / tuning.stand_height
	pivot.position.y = tuning.crouch_eye_height if crouching else tuning.eye_height

func _physics_process(delta: float) -> void:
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
	move_and_slide()
