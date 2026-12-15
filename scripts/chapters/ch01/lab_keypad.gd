extends "res://scripts/gameplay/keypad.gd"
## Vault keypad: a wrong code also plays the `keypad_wrong` bark; `light_key` flashes a key
## (called from Brenn's residue loop so the keys light in sync).

const LIT_SECONDS := 0.5
var _lit: StandardMaterial3D

func try_code(entered: String) -> bool:
	var ok := super.try_code(entered)
	if not ok:
		get_tree().call_group("hud", "play_sequence", "keypad_wrong")
	return ok

func light_key(d: String) -> void:
	var k := find_child("Key" + d, true, false) as MeshInstance3D
	if k == null:
		return
	if _lit == null:
		_lit = StandardMaterial3D.new()
		_lit.albedo_color = Color(0.5, 0.95, 1.0)
		_lit.emission_enabled = true
		_lit.emission = Color(0.3, 0.9, 1.0)
		_lit.emission_energy_multiplier = 3.0
	k.material_override = _lit
	var t := create_tween()
	t.tween_interval(LIT_SECONDS)
	t.tween_callback(func(): k.material_override = null)
