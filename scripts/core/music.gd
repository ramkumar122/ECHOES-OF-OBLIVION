extends Node
## Autoload "Music". Zone music (explore/combat crossfade), ambience, override, stingers.
## API: play_zone(explore, combat, ambience), override(stream), clear_override(), stinger(stream), stop_all().
## Combat = any node in groups enemy/boss with is_alerted() true, polled at POLL_HZ; explore returns HOLD s after the last.

const HOLD := 4.0
const FADE := 1.5
const POLL_HZ := 4.0
const LAYERS := ["explore", "combat", "ambience", "override"]

var hold_left := 0.0
var _alerted := false
var _poll := 0.0
var _override: AudioStream
var _zone := {}                 # layer name -> AudioStream
var _players := {}              # layer name -> AudioStreamPlayer
var _gain := {}                 # layer name -> current linear gain 0..1
var _stinger := AudioStreamPlayer.new()

## Pure: true if any node reports is_alerted().
static func any_alerted(nodes: Array) -> bool:
	for n in nodes:
		if is_instance_valid(n) and n.has_method("is_alerted") and n.is_alerted():
			return true
	return false

## Pure: remaining combat hold after dt seconds.
static func step_hold(hold: float, alerted: bool, dt: float) -> float:
	return HOLD if alerted else maxf(hold - dt, 0.0)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for l in LAYERS:
		var p := AudioStreamPlayer.new()
		p.bus = "Ambience" if l == "ambience" else "Music"
		add_child(p)
		_players[l] = p
		_gain[l] = 0.0
	_stinger.bus = "Music"
	add_child(_stinger)

func play_zone(explore: AudioStream, combat: AudioStream, ambience: AudioStream) -> void:
	_zone = {"explore": explore, "combat": combat, "ambience": ambience}
	hold_left = 0.0

func override(stream: AudioStream) -> void:
	_override = stream

func clear_override() -> void:
	_override = null

func stinger(stream: AudioStream) -> void:
	_stinger.stream = stream
	_stinger.play()

func stop_all() -> void:
	_zone = {}
	_override = null
	hold_left = 0.0
	_stinger.stop()
	for l in LAYERS:
		_gain[l] = 0.0
		_players[l].stop()

func in_combat() -> bool:
	return hold_left > 0.0

## Layer the mix is heading to: "override", "combat" or "explore".
func state() -> String:
	return "override" if _override else ("combat" if in_combat() else "explore")

func target_gain(layer: String) -> float:
	var s := state()
	if layer == "ambience":
		return 1.0 if _zone.get("ambience") else 0.0
	return 1.0 if layer == s and _stream_for(layer) else 0.0

func _stream_for(layer: String) -> AudioStream:
	return _override if layer == "override" else _zone.get(layer)

func _process(delta: float) -> void:
	_poll += delta
	if _poll >= 1.0 / POLL_HZ:
		_poll = 0.0
		var t := get_tree()
		_alerted = any_alerted(t.get_nodes_in_group("enemy")) or any_alerted(t.get_nodes_in_group("boss"))
	tick(delta, _alerted)

## One mix step; public so tests can drive time and alert state directly.
func tick(delta: float, alerted: bool) -> void:
	hold_left = step_hold(hold_left, alerted, delta)
	for l in LAYERS:
		var p: AudioStreamPlayer = _players[l]
		var g: float = move_toward(_gain[l], target_gain(l), delta / FADE)
		_gain[l] = g
		var s := _stream_for(l)
		if p.stream != s:
			p.stream = s
			if p.playing:
				p.stop()
		if g <= 0.0:
			if p.playing:
				p.stop()
			continue
		if not p.playing:
			p.play()
		p.volume_db = linear_to_db(g)
