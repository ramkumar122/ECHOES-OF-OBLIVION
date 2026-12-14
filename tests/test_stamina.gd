extends "res://tests/lib/test_case.gd"

const Stamina := preload("res://scripts/movement/stamina.gd")
const Tuning := preload("res://scripts/movement/player_tuning.gd")

func _make():
	return Stamina.new(Tuning.new())

func test_drain() -> void:
	var s = _make()
	check(s.tick(1.0, true), "sprints when full")
	check(is_equal_approx(s.value, 75.0), "drains 25/s")

func test_exhaustion_lockout() -> void:
	var s = _make()
	for i in 40:
		s.tick(0.1, true)
	check(s.exhausted and s.value == 0.0, "exhausted at 0")
	check(not s.tick(0.1, true), "cannot sprint while exhausted")
	for i in 20: # 1s delay then 20/s: ~1s of regen = 20 < 30
		s.tick(0.1, false)
	check(s.exhausted, "still locked below threshold")
	for i in 20:
		s.tick(0.1, false)
	check(not s.exhausted, "unlocked past threshold")
	check(s.tick(0.1, true), "sprint allowed again")

func test_regen_delay() -> void:
	var s = _make()
	s.tick(1.0, true)
	s.tick(0.5, false)
	check(is_equal_approx(s.value, 75.0), "no regen during delay")
	s.tick(0.6, false)
	s.tick(1.0, false)
	check(s.value > 75.0, "regens after delay")

func test_clamp() -> void:
	var s = _make()
	s.tick(100.0, false)
	check(s.value == 100.0, "clamped to max")
	s.tick(100.0, true)
	check(s.value == 0.0, "clamped to 0")
