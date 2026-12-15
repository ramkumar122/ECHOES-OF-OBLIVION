extends Node3D
## ch01_lab beat glue: opening on New Game only, first-flicker ghosts, Brenn bark, Echo hint after the theatre.

const OPENING_DONE := "pk_ch01_cine_opening"
const FLICKER_SECONDS := 4.2
const GHOST := preload("res://assets/shaders/residue_ghost.gdshader")

@onready var _opening: Node = $OpeningCinematic

func _ready() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = GHOST
	for g in [$FlickerGhosts, $BrennResidue]:
		for m in g.find_children("*", "MeshInstance3D", true, false):
			m.material_override = mat
		for ap in g.find_children("AnimationPlayer", "AnimationPlayer", true, false):
			if ap.has_animation("run"):
				ap.play("run")
	for c in get_children(): # interactables keep their collision; the real props are the visuals
		if c.has_method("interact") and c.has_node("Mesh"):
			c.get_node("Mesh").hide()
	for pod in get_tree().get_nodes_in_group("pods_open"):
		_open_pod(pod)
	GameState.flag_changed.connect(_on_flag)
	$BrennResidue.first_revealed.connect(func(): _hud("play_sequence", "residue_brenn"))
	$TheatreCinematic.finished.connect(func(): _hud("show_hint", "Echo Vision: [Q] / LB", 5.0))
	# New Game only: a loaded or retried save already has ch01_awake (set by the checkpoint after the opening).
	if not GameState.get_flag("ch01_awake") and not GameState.get_flag(OPENING_DONE):
		$StartCheckpoint.monitoring = false
		_opening.finished.connect(_after_opening, CONNECT_ONE_SHOT)
		_opening.play.call_deferred()
	else:
		_open_pod($KaelPod)

func _open_pod(pod: Node) -> void: # end state of the `open` clip: hatch open
	var ap := pod.get_node("AnimationPlayer") as AnimationPlayer
	ap.play("open")
	ap.seek(ap.current_animation_length, true)
	ap.pause()
	pod.get_node("PodHiss").stop()
	pod.get_node("Frost").emitting = false # a pod that is already open is not venting

func _after_opening() -> void:
	$StartCheckpoint._on_body(get_tree().get_first_node_in_group("player")) # saves ch01_awake at the end of the cinematic
	_hud("play_sequence", "thaw")
	_hud("show_hint", "Look: mouse / right stick.  Move: WASD / left stick.", 8.0)

func _on_flag(flag_name: String, value) -> void:
	if flag_name != "ch01_first_flicker" or not value:
		return
	$Sfx/Flicker.play()
	$FlickerGhosts.force_visible = true
	var t := create_tween() # tween dies with the scene, unlike an await
	t.tween_interval(FLICKER_SECONDS)
	t.tween_callback(func(): $FlickerGhosts.force_visible = false)

func _hud(method: String, a, b = null) -> void:
	if b == null:
		get_tree().call_group("hud", method, a)
	else:
		get_tree().call_group("hud", method, a, b)
