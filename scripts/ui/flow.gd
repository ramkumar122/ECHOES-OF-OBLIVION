extends RefCounted
## Shared scene flow: retry from checkpoint and return to menu (death screen, pause menu).

static func retry(tree: SceneTree) -> void:
	tree.paused = false
	if not GameState.load_game():
		GameState.new_game() # no save: start clean, not with stale items/flags
		tree.reload_current_scene()

static func to_menu(tree: SceneTree) -> void:
	tree.paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Music.stop_all() # the menu zone starts its own track
	tree.change_scene_to_file("res://scenes/ui/main_menu.tscn")
