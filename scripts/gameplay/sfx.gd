extends RefCounted
## One-shot 3D sound on the SFX bus. Parented to `at`'s parent so it survives `at` being freed.

static func play_at(at: Node3D, stream: AudioStream) -> void:
	if stream == null or not at.is_inside_tree():
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.bus = "SFX"
	p.finished.connect(p.queue_free)
	(at.get_parent() if at.get_parent() else at).add_child(p)
	p.global_position = at.global_position
	p.play()
