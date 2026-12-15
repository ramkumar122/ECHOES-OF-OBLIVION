extends Control
## Chapter-complete screen: title and run stats read from flags. Continue on the chapter-complete save loads it.

const Flow := preload("res://scripts/ui/flow.gd")

@export var chapter := "ch01"
@export var title := "Chapter 1 — The Awakening"
@export var fragments_total := 2

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	%Title.text = title.to_upper() + "\nCOMPLETE"
	%Stats.text = stats_text()
	%ToMenu.pressed.connect(func(): Flow.to_menu(get_tree()))
	UiSound.wire(self)
	%ToMenu.grab_focus()

func stats_text() -> String:
	var frags := 0
	for f in GameState.flags:
		if String(f).begins_with("frag_%s_" % chapter) and GameState.flags[f]:
			frags += 1
	return "Drones disabled: %d\nSpotted: %s\nMemory fragments: %d/%d" % [
		int(GameState.get_flag("%s_drones_disabled" % chapter, 0)),
		"yes" if GameState.get_flag("%s_spotted" % chapter) else "no",
		mini(frags, fragments_total), fragments_total]
