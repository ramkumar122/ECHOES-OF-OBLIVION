class_name UiSound
extends RefCounted
## Menu sounds: UiSound.wire(root) makes every button under root blip on focus/hover and click.

static func play(tree: SceneTree, sfx: String) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = load("res://assets/audio/sfx/%s.wav" % sfx)
	p.bus = "SFX"
	p.process_mode = Node.PROCESS_MODE_ALWAYS # menus run while paused
	p.finished.connect(p.queue_free)
	p.autoplay = true
	tree.root.add_child.call_deferred(p) # the root is busy when the main scene's _ready focuses a button

static func wire(root: Node) -> void:
	for b in root.find_children("*", "BaseButton", true, false):
		if b.has_meta("ui_sound"): # nested menus wire themselves too
			continue
		b.set_meta("ui_sound", true)
		b.pressed.connect(play.bind(root.get_tree(), "ui_confirm"))
		b.focus_entered.connect(play.bind(root.get_tree(), "ui_move"))
