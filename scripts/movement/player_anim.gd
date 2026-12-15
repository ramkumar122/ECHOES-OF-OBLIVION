extends RefCounted
## Kael's AnimationTree: state machine loco / crouch (speed blend spaces), jump, fall, land, hit, takedown, death.
## Rules live in pick(); one-shots hold for a timer, death is final.

const STATES: Array[StringName] = [&"loco", &"crouch", &"jump", &"fall", &"land", &"hit", &"takedown", &"death"]
const XFADE := 0.12

var tree: AnimationTree
var state: StringName = &"loco"
var _pb: AnimationNodeStateMachinePlayback
var _ap: AnimationPlayer
var _hold := 0.0
var _oneshot: StringName = &""

## Pure: which state to be in. oneshot is "" when none is playing.
static func pick(air: bool, vy: float, crouching: bool, dead: bool, oneshot: StringName) -> StringName:
	if dead:
		return &"death"
	if air:
		return &"jump" if vy > 0.0 else &"fall"
	if oneshot != &"":
		return oneshot
	return &"crouch" if crouching else &"loco"

func _init(parent: Node, ap: AnimationPlayer, t: Resource) -> void:
	_ap = ap
	var sm := AnimationNodeStateMachine.new()
	sm.add_node(&"loco", _space([[&"idle", 0.0], [&"walk", t.walk_speed], [&"run", t.run_speed], [&"sprint", t.sprint_speed]], t.sprint_speed))
	sm.add_node(&"crouch", _space([[&"crouch_idle", 0.0], [&"crouch_walk", t.crouch_speed]], t.crouch_speed))
	for s in STATES.slice(2):
		var a := AnimationNodeAnimation.new()
		a.animation = s
		sm.add_node(s, a)
	for a in STATES:
		for b in STATES:
			if a != b:
				sm.add_transition(a, b, _tr(AnimationNodeStateMachineTransition.ADVANCE_MODE_ENABLED))
	sm.add_transition(&"Start", &"loco", _tr(AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO))
	tree = AnimationTree.new()
	tree.name = "AnimationTree"
	tree.tree_root = sm
	parent.add_child(tree)
	tree.anim_player = tree.get_path_to(ap)
	tree.active = true
	_pb = tree.get("parameters/playback")

func _tr(mode: int) -> AnimationNodeStateMachineTransition:
	var t := AnimationNodeStateMachineTransition.new()
	t.xfade_time = XFADE
	t.advance_mode = mode
	return t

func _space(pts: Array, top: float) -> AnimationNodeBlendSpace1D:
	var bs := AnimationNodeBlendSpace1D.new()
	bs.max_space = top
	for p in pts:
		var a := AnimationNodeAnimation.new()
		a.animation = p[0]
		bs.add_blend_point(a, p[1], -1, p[0])
	return bs

## Start a one-shot (land/hit/takedown) for `seconds`, capped by the clip length.
func trigger(clip: StringName, seconds: float) -> void:
	_oneshot = clip
	_hold = minf(seconds, _ap.get_animation(clip).length)

func update(dt: float, air: bool, vy: float, crouching: bool, dead: bool, speed: float) -> void:
	_hold -= dt
	if _hold <= 0.0 or air:
		_oneshot = &""
	var want := pick(air, vy, crouching, dead, _oneshot)
	if want != state:
		state = want
		_pb.travel(want)
	tree.set("parameters/loco/blend_position", speed)
	tree.set("parameters/crouch/blend_position", speed)
