extends "res://tests/lib/test_case.gd"

const ACTIONS := ["move_forward", "move_back", "move_left", "move_right", "look_left", "look_right",
	"look_up", "look_down", "jump", "sprint", "crouch", "walk", "pause", "toggle_perf_overlay"]
const LAYERS := ["world", "player", "enemy", "interactable", "projectile", "hitbox", "hurtbox", "trigger"]

func test_input_actions_exist() -> void:
	for a in ACTIONS:
		check(InputMap.has_action(a), "missing input action " + a)

func test_physics_layer_names() -> void:
	for i in LAYERS.size():
		check(ProjectSettings.get_setting("layer_names/3d_physics/layer_%d" % (i + 1), "") == LAYERS[i], "layer %d should be %s" % [i + 1, LAYERS[i]])

func test_perf_overlay_autoload() -> void:
	check(ProjectSettings.has_setting("autoload/PerfOverlay"), "PerfOverlay autoload not registered")
