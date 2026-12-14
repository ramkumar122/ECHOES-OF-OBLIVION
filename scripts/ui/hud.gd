extends CanvasLayer
## Minimal HUD: stamina bar read from the player in group "player".

@onready var bar: ProgressBar = $Stamina
var _player: Node

func _process(_d: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
	elif _player.stamina:
		bar.value = _player.stamina.fraction() * 100.0
		bar.modulate = Color(1, 0.35, 0.3) if _player.stamina.exhausted else Color.WHITE
