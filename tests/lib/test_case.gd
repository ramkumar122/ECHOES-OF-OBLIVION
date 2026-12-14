extends RefCounted
# Base for tests/test_*.gd. Extend by path: extends "res://tests/lib/test_case.gd"

var tree: SceneTree
var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		print("    check failed: ", msg)
