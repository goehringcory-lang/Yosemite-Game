class_name SlackGait
extends RefCounted
## How the slackliner's feet go: pure data, no drawing, owned by a
## SlacklineState as `state.gait` so tests can walk it headless. A figure
## (SlackBalance / SlackFigure) reads it each frame.
##
## A real line walk is slow and deliberate. Each step is one cycle [member p]
## from 0 to 1: the weight sits over the stance foot, the other foot lifts,
## swings in a low arc along the webbing and reaches for it toe-first, then
## weight rolls onto it slowly while the other foot unloads. The hip travels
## slowest around the plant (weight transfer) and fastest over the stance
## foot, so a walk is a rhythm of pushes and pauses, not a slide.
##
## The pace follows your balance: calm and centred, you step at the line's
## own walk_time; lean toward the edge and you slow, then stop with a foot
## hovering to feel for the line; after a wobble you go on timid and speed
## back up. Hold [code]move_down[/code] and you walk backwards, slowly.
##
## Positions are metres along the line relative to the hip (+ ahead). With
## the hip centred between the feet at each plant, one step carries the body
## [constant STRIDE] metres.

enum Mode { WALK, SETTLE, HOVER, BACK }

## Metres the body advances per step.
const STRIDE := 0.55
## The swing happens inside this part of the cycle; before and after it both
## feet are down.
const SWING_FROM := 0.14
const SWING_TO := 0.82
## How much the hip speeds up and slows down within one step (0 = steady).
const SURGE := 0.55
## Walking backwards is this much of a forward pace.
const BACK_PACE := 0.55
## Seconds a wobble leaves you timid, and how timid at first.
const NERVE_TIME := 1.6
const NERVE_START := 0.6
## Lean at which the pace starts to fall, and where it bottoms out.
const EASE_FROM := 0.12
const EASE_TO := 0.5
const SLOWEST := 0.6

## Where in the step we are, 0..1.
var p := 0.0
## Which foot (0 left, 1 right) swings this step.
var swing := 1
## Steps taken (forward) so far.
var steps := 0
var mode := Mode.SETTLE
## How brisk the walk is right now: 0 stopped .. 1 at the line's own pace.
var step_pace := 0.0
## +1 walking toward the far tree. (The turnaround trick spins the figure
## itself; this stays +1.)
var facing := 1

var _step_time := 0.6
var _nerve := 1.0
var _stalled := 0.0
var _events: Array[Dictionary] = []


## [param meters] and [param walk_time] are the line's: a step takes the time
## the body needs to cover [constant STRIDE].
func _init(meters := 20.0, walk_time := 22.0) -> void:
	_step_time = walk_time * STRIDE / maxf(meters, 1.0)


## Seconds one step takes at full pace.
func step_time() -> float:
	return _step_time


# ---------------------------------------------------------------- driving

## Moves the walk on by [param dt] seconds and returns how fast the hip goes
## right now, as a multiple of the line's steady pace (about 1 averaged over a
## step when you're calm, 0 when [param can_walk] is false). [param lean] is
## the state's -1..1 lean; [param back] is true while walking backwards.
func drive(dt: float, lean: float, can_walk: bool, back := false) -> float:
	_nerve = minf(1.0, _nerve + dt / NERVE_TIME * (1.0 - NERVE_START))
	if not can_walk:
		_stall(dt)
		return 0.0
	_stalled = 0.0
	var ease_amount := smoothstep(EASE_FROM, EASE_TO, absf(lean))
	var pace := lerpf(1.0, SLOWEST, ease_amount) * _nerve
	step_pace = pace
	mode = Mode.BACK if back else Mode.WALK
	if back:
		pace *= BACK_PACE
	var before := p
	var rate := pace / _step_time * (-1.0 if back else 1.0)
	p += dt * rate
	_crossings(before, p)
	if p >= 1.0:
		p -= 1.0
		swing = 1 - swing
		steps += 1
	elif p < 0.0:
		p += 1.0
		swing = 1 - swing
		steps = maxi(0, steps - 1)
	return pace * surge(p)


## A wobble, or a trick, has stopped the walk: any foot in the air hovers
## feeling for the line, otherwise you just stand and settle.
func _stall(dt: float) -> void:
	_stalled += dt
	step_pace = move_toward(step_pace, 0.0, dt * 4.0)
	mode = Mode.HOVER if p > SWING_FROM and p < SWING_TO else Mode.SETTLE


## Called when the lean has just gone past the steady limit: the next steps
## come cautiously.
func startled() -> void:
	_nerve = NERVE_START


## The hip's speed over one step, mean 1: slow at the plants, quick mid-swing.
static func surge(at: float) -> float:
	return 1.0 - SURGE * cos(TAU * at)


## How far the hip has gone within the step, 0..1 (the integral of [method
## surge]).
static func hip_travel(at: float) -> float:
	return at - SURGE * sin(TAU * at) / TAU


func _crossings(a: float, b: float) -> void:
	# planting and lifting, forward or back
	for edge: float in [SWING_FROM, SWING_TO]:
		if (a < edge and b >= edge) or (a > edge and b <= edge):
			var landing := edge == SWING_TO
			if b < a:
				landing = not landing
			_events.append({"kind": "plant" if landing else "lift", "foot": swing})


## The plant/lift events since the last call: {"kind", "foot"}.
func take_events() -> Array[Dictionary]:
	var out := _events
	_events = []
	return out


# ---------------------------------------------------------------- reading

## How far through the swing the swing foot is: 0 not yet, 1 landed.
func swing_t() -> float:
	return clampf((p - SWING_FROM) / (SWING_TO - SWING_FROM), 0.0, 1.0)


## Weight on the swinging foot, 0..1 (the stance foot has the rest).
func swing_load() -> float:
	if p < SWING_FROM:
		return 0.5 * (1.0 - smoothstep(0.0, SWING_FROM, p))
	if p > SWING_TO:
		return 0.5 * smoothstep(SWING_TO, 1.0, p)
	return 0.0


## Foot [param i] (0 left, 1 right): {"along": metres ahead of the hip,
## "lift": 0..1 off the line, "load": 0..1 of the body's weight, "toe": the
## toe's tilt in radians (+ down) as it reaches for the line}.
func foot(i: int) -> Dictionary:
	var s := STRIDE
	var hip := -s * 0.5 + s * hip_travel(p)
	var t := swing_t()
	var lift := 0.0
	var toe := 0.0
	var along := 0.0
	var load_swing := swing_load()
	if i == swing:
		# minimum-jerk reach from behind (-s) to ahead (+s) in the world
		var k := t * t * t * (t * (t * 6.0 - 15.0) + 10.0)
		along = lerpf(-s, s, k) - hip
		lift = sin(PI * t)
		# heel leaves first, then the toe reaches down for the webbing
		toe = lerpf(0.5, -0.1, smoothstep(0.0, 0.35, t)) if t < 0.5 else lerpf(-0.1, 0.45, smoothstep(0.55, 0.95, t))
		if mode == Mode.HOVER:
			var w := Time.get_ticks_msec() * 0.001
			along += sin(w * 7.0) * 0.03
			lift = maxf(lift, 0.35) + sin(w * 9.0) * 0.06
			toe = 0.35 + sin(w * 8.0) * 0.15
		return {"along": along, "lift": lift, "load": load_swing, "toe": toe}
	return {"along": -hip, "lift": 0.0, "load": 1.0 - load_swing, "toe": 0.0}


## Weight over the left (-1) or the right (+1) foot, for the pelvis sway.
func hip_shift() -> float:
	var r := float(foot(1).load) - float(foot(0).load)
	return r

