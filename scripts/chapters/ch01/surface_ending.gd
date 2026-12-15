extends "res://scripts/gameplay/cinematic.gd"
## Terrace ending (docs/cinematics/ch01_surface.md Part B). The "play" animation is built from SHOTS at load.

const ENDING_MUSIC := preload("res://assets/audio/music/ch01_ending.ogg")
const STINGER := preload("res://assets/audio/music/m_tune.ogg")
const LENGTH := 45.0
const KAEL := Vector3(0, 0, -54.6)
## [start, end, pos_from, pos_to, target_from, target_to, fov_from, fov_to]
const SHOTS := [
	[0.0, 5.0, Vector3(-2, 1.2, -48), Vector3(-2, 1.2, -48), Vector3(0, 9, -62), Vector3(0, 9, -62), 60.0, 60.0],
	[5.0, 9.0, Vector3(0.9, 1.9, -52.6), Vector3(0.9, 1.9, -52.6), Vector3(0, 0, -160), Vector3(0, 0, -160), 50.0, 50.0],
	[9.0, 14.0, Vector3(3, 3, -58), Vector3(10, 9, -78), Vector3(0, -30, -260), Vector3(-20, -10, -400), 50.0, 50.0],
	[14.0, 23.0, Vector3(1.5, 2.2, -55.5), Vector3(1.5, 2.2, -55.5), Vector3(150, 200, -900), Vector3(150, 200, -900), 12.0, 9.0],
	[23.0, 31.0, Vector3(0.25, 1.75, -57.2), Vector3(0.25, 1.75, -57.2), Vector3(0, 1.65, -54.6), Vector3(0, 1.65, -54.6), 35.0, 35.0],
	[31.0, 45.0, Vector3(0, 9, -38), Vector3(0, 14, -34), Vector3(0, 1, -56), Vector3(40, 20, -400), 50.0, 50.0],
]

func _ready() -> void:
	_build()
	super()

func _build() -> void:
	var a := Animation.new()
	a.length = LENGTH
	var pos := a.add_track(Animation.TYPE_POSITION_3D)
	var rot := a.add_track(Animation.TYPE_ROTATION_3D)
	var fov := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(pos, "Camera3D")
	a.track_set_path(rot, "Camera3D")
	a.track_set_path(fov, "Camera3D:fov")
	for s in SHOTS:
		for i in 2: # key at the start and just before the end; the next shot's start key is the cut
			var t: float = s[0] if i == 0 else s[1] - 0.01
			var p: Vector3 = s[2] if i == 0 else s[3]
			var target: Vector3 = s[4] if i == 0 else s[5]
			a.position_track_insert_key(pos, t, p)
			a.rotation_track_insert_key(rot, t, Basis.looking_at(target - p, Vector3.UP).get_rotation_quaternion())
			a.track_insert_key(fov, t, s[6] if i == 0 else s[7])
	_fade(a, "Fade/Black:modulate:a", [[0.0, 0.0], [42.0, 0.0], [45.0, 1.0]])
	_fade(a, "Fade/Trace:modulate:a", [[0.0, 0.0], [14.0, 0.0], [18.5, 0.2], [23.0, 0.0]])
	var m := a.add_track(Animation.TYPE_METHOD)
	a.track_set_path(m, ".")
	a.track_insert_key(m, 0.0, {"method": &"cue_start", "args": []})
	a.track_insert_key(m, 14.0, {"method": &"cue_stinger", "args": []})
	var lib := AnimationLibrary.new()
	lib.add_animation("play", a)
	$AnimationPlayer.add_animation_library("", lib)

func _fade(a: Animation, path: String, keys: Array) -> void:
	var tr := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(tr, path)
	for k in keys:
		a.track_insert_key(tr, k[0], k[1])

func cue_start() -> void:
	var p := get_tree().get_first_node_in_group("player") as Node3D
	if p:
		p.global_position = KAEL
		p.set_facing(0.0)
	Music.override(ENDING_MUSIC)

func cue_stinger() -> void:
	Music.stinger(STINGER)
