class_name MusicZone
extends Node
## Put one in a level scene: starts that level's music through the Music autoload.

@export var explore: AudioStream
@export var combat: AudioStream
@export var ambience: AudioStream

func _ready() -> void:
	Music.play_zone(explore, combat, ambience)
