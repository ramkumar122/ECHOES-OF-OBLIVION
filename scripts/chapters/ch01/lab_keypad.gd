extends "res://scripts/gameplay/keypad.gd"
## Vault keypad: a wrong code also plays the `keypad_wrong` bark.

func try_code(entered: String) -> bool:
	var ok := super.try_code(entered)
	if not ok:
		get_tree().call_group("hud", "play_sequence", "keypad_wrong")
	return ok
