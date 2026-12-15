extends Node3D
# GLB clips import non-looping; make every clip loop except the one-shots.
const ONE_SHOT := ["jump", "land", "death", "hit", "takedown", "activate", "beam_charge", "stagger"]

func _ready() -> void:
	var ap := find_child("AnimationPlayer", true, false) as AnimationPlayer
	for a in ap.get_animation_list():
		ap.get_animation(a).loop_mode = Animation.LOOP_NONE if a in ONE_SHOT else Animation.LOOP_LINEAR
