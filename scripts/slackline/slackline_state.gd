class_name SlacklineState
extends RefCounted
## The rules of a slackline walk, apart from its drawing so tests can walk it.
##
## Balancing is two things moving against each other: your body, and the
## webbing under your feet.
##
##  - [member lean] is your body, an upside-down pendulum: near the middle it
##    is easy to keep, further out it tips faster and faster, and at -1 or 1
##    you're off.
##  - [member sway] is the webbing, a weight on a spring. It swings side to
##    side on its own beat ([method beat]), slower and wider the longer the
##    line and the nearer the middle you stand, and it keeps swinging for a
##    while once it's moving.
##
## They push each other. Shift your weight right and the line squirts left
## from under you, then swings back and carries you left: hold a key too long
## and your own correction comes back at you. Every step sets the line going
## toward the foot that lands, so walking fast stirs it up and a step on the
## backswing quiets it. Nothing shoves you at random. What moves the line is
## you (and, on a long one, the wind, which you hear coming).
##
## So there are four things to do ([method step]): shift your weight, step
## along, sink into soft knees (the line goes quiet and you tip slower, but
## you can't step), and strike a pose.
##
## A pose ([constant TRICKS]) is held on the balance you have, with less to
## balance with. Hold it steady and it sticks, and its points go in the pot.
## Then push it further into the next pose of its chain for more, or stand up
## and keep what's in the pot. Wobble out of it and the pot is gone.
##
## Tip right off the balance and there is one last chance ([member slip]): once
## a walk, for a moment, you can throw yourself down onto the webbing and catch
## it ([method catch_line]). You're still on, but your flow and pot are gone.
##
## Scoring: new ground earns points times your flow (how long you've been
## moving well, see [method flow]); poses, jumps and riding a big swing earn
## more; pulling back from the very edge is a close call; the far tree adds a
## bonus. A crossing wins bronze, a high enough score silver or gold.

enum Status { WALKING, FELL, WALKED }

## The lines strung at Camp 4, easiest first. walk_time is seconds to cross
## without a pause; tip how fast a lean grows; beat the seconds of one swing
## of the webbing (at the trees; it's slower in the middle); live how much a
## step stirs it; gusts whether the wind blows; height how far the line is off
## the ground and sag how far it dips in the middle, in metres. "needs" is the
## unlock that opens it.
const LINES: Array[Dictionary] = [
	{"id": "short", "name": "The Short Line", "meters": 10, "height": "knee-high",
		"walk_time": 13.0, "tip": 1.7, "beat": 0.85, "live": 0.75, "gusts": false,
		"up": 0.55, "sag": 0.12, "silver": 3000, "gold": 5000, "needs": "", "young": true,
		"blurb": "Knee-high and tight, strung between two young pines by the picnic tables. Where everybody starts."},
	{"id": "camp4", "name": "The Camp 4 Line", "meters": 20, "height": "waist-high",
		"walk_time": 23.0, "tip": 2.0, "beat": 1.05, "live": 1.0, "gusts": false,
		"up": 1.0, "sag": 0.25, "silver": 3500, "gold": 5800, "needs": "",
		"blurb": "The classic, between two big ponderosas. Somebody's left a six-pack of King Cobra on the stump at the far end."},
	{"id": "long", "name": "The Long Line", "meters": 35, "height": "head-high",
		"walk_time": 34.0, "tip": 2.1, "beat": 1.35, "live": 1.15, "gusts": true,
		"up": 1.7, "sag": 0.42, "silver": 3800, "gold": 6000, "needs": "slackline_walked",
		"blurb": "Long, saggy and high, across the whole clearing. The wind off the wall finds you halfway."},
]

## The id of the line you carry (see [method travel_line]), and how long it
## must be before the wind finds it.
const TRAVEL := "travel"
const TRAVEL_WINDY := 24

## The body. How much of a lean's speed dies away by itself, how hard your
## arms and hips can shift you, and how quickly they answer a key.
const DAMP := 1.7
const PUSH := 4.2
const ARMS_RATE := 16.0
## How much of a full tip you feel standing up straight: small leans barely
## grow, so there is a calm middle to rest in.
const CALM := 0.35
## The webbing. How fast a swing dies away by itself; how far it squirts out
## from under a shift of your weight, and from under a lean; and how much of
## its jerk is passed up to your body.
const LINE_DAMP := 0.75
const LINE_REACT := 3.4
const LINE_LEAN := 1.6
const LINE_TO_BODY := 0.33
## Furthest the webbing goes (1 is a big swing, [constant SWAY_M] metres).
const SWAY_MAX := 1.5
const SWAY_M := 0.34
## A foot landing sends the line this fast toward its side.
const STEP_KICK := 1.15
## Soft knees: how fast you sink, how much faster the swing dies, and how much
## slower you tip.
const SINK_RATE := 5.0
const SINK_DAMP := 4.2
const SINK_TIP := 0.4

## Past this lean you stop to steady yourself instead of stepping on.
const STEADY_LEAN := 0.55
## Inside this lean you're steady: your flow builds.
const CENTER := 0.35
## Past this lean you're nearly off. Coming back from it is a close call.
const EDGE := 0.85
## Seconds of warning before a gust, how often they come on a windy line, how
## long they blow and how hard.
const GUST_WARN := 1.2
const GUST_GAP := Vector2(5.0, 9.0)
const GUST_TIME := Vector2(1.2, 2.0)
const GUST_FORCE := 1.3
## The first steps off the tree are calm, so you can find your feet.
const CALM_START := 0.05

## Points: a whole crossing at flow x1, a finished line, a close call.
const DISTANCE_POINTS := 1000
const FINISH_POINTS := 500
const CLOSE_CALL_POINTS := 100
## New ground covered facing the way you came is worth this much more.
const SWITCH_PAYS := 1.5
## Flow: seconds of moving well for x2 and x3. A wobble costs you a step.
const FLOW_STEPS := [2.5, 6.0]
## Riding a big swing: how far the line has to go each way, how many ways
## before it counts, what each one after that pays, and how many a walk pays
## for.
const RIDE_SWAY := 0.62
const RIDE_FROM := 3
const RIDE_POINTS := 60
const RIDE_MAX := 8

## The poses and jumps. "chain" and "step" say where a pose sits: E starts a
## chain (which one depends on what you're doing, see [method offer]) and E
## again, once it has stuck, goes on to its next step. "time" is how long to
## hold it before it sticks, "tip" how much livelier your balance is in it,
## "push" how much you have left to balance with, "shake" how much your legs
## tremble. "min_meters" poses want a big line.
const TRICKS: Array[Dictionary] = [
	{"id": "one_foot", "name": "Flamingo", "chain": "stand", "step": 0, "kind": "static", "time": 1.1, "points": 150,
		"tip": 1.1, "push": 0.95, "shake": 0.5, "blurb": "One foot up off the line and held, arms wide."},
	{"id": "foot_plant", "name": "Tree pose", "chain": "stand", "step": 1, "kind": "static", "time": 1.4, "points": 250,
		"tip": 1.2, "push": 0.75, "shake": 0.8, "blurb": "Sole of one foot on the inside of the other knee, hands together overhead."},
	{"id": "handstand", "name": "Handstand", "chain": "stand", "step": 2, "kind": "static", "time": 1.6, "points": 500,
		"tip": 1.35, "push": 0.7, "shake": 1.2, "min_meters": 20, "blurb": "Hands on the webbing, feet in the trees."},
	{"id": "drop_knee", "name": "Drop knee", "chain": "low", "step": 0, "kind": "static", "time": 0.9, "points": 100,
		"tip": 0.9, "push": 0.9, "shake": 0.4, "blurb": "One knee down on the webbing, arms out."},
	{"id": "kneel_free", "name": "Hands-free kneel", "chain": "low", "step": 1, "kind": "static", "time": 1.3, "points": 200,
		"tip": 1.1, "push": 0.7, "shake": 0.7, "blurb": "Both knees down, arms folded: nothing to balance with but your hips."},
	{"id": "sit", "name": "Sit down", "chain": "low", "step": 2, "kind": "static", "time": 1.2, "points": 250,
		"tip": 1.0, "push": 0.75, "shake": 0.7, "blurb": "Down onto the webbing, legs hanging either side."},
	{"id": "buddha", "name": "Buddha sit", "chain": "low", "step": 3, "kind": "static", "time": 1.6, "points": 400,
		"tip": 1.25, "push": 0.6, "shake": 1.0, "blurb": "Cross-legged on the webbing, hands in your lap."},
	{"id": "exposure", "name": "Exposure turn", "chain": "turn", "step": 0, "kind": "static", "time": 1.1, "points": 200,
		"tip": 1.25, "push": 0.8, "shake": 0.6, "blurb": "Side-on to the line with both feet across it, looking down past your toes."},
	{"id": "turnaround", "name": "Turnaround", "chain": "turn", "step": 1, "kind": "static", "time": 0.9, "points": 200,
		"tip": 1.15, "push": 0.85, "shake": 0.5, "blurb": "On round to face the other way. Walk on backwards from here and the ground pays half as much again."},
	# In the air (see SlackBounce): slack_jump starts a bounce and pumps it, and
	# E in the air is a jump. The body's flight sets how long it takes.
	{"id": "jump_turn", "name": "Jump 180", "kind": "dynamic", "time": 0.6, "points": 300, "tip": 1.0, "push": 0.4, "shake": 0.0, "hint": "E in the air"},
	{"id": "butt_bounce", "name": "Butt bounce", "kind": "dynamic", "time": 1.4, "points": 350, "tip": 1.1, "push": 0.5, "shake": 0.0, "hint": "Down + E in the air"},
	{"id": "grab", "name": "Tuck grab", "kind": "dynamic", "time": 0.6, "points": 400, "tip": 1.1, "push": 0.4, "shake": 0.0, "hint": "Up + E in the air"},
	{"id": "jump_mount", "name": "Jump mount", "kind": "dynamic", "time": 0.7, "points": 200, "tip": 1.0, "push": 0.5, "shake": 0.0, "hint": "Space before the walk"},
]
## Coming off: how long you have to catch the line, how many times a walk, and
## where you end up: sat on the webbing, which counts as a pose while you're in
## it but pays nothing.
const SLIP_TIME := 0.5
const CATCHES := 1
const CATCH := {"id": "catch", "name": "Caught it!", "chain": "catch", "step": 0, "kind": "static", "time": 0.7, "points": 0,
	"tip": 0.8, "push": 0.9, "shake": 0.3}
## Lean past this in a pose and you're out of it.
const POSE_LIMIT := 0.62
## Each pose past the first in a chain adds this share to the whole pot, and a
## pose you've already kept on this walk pays this much of its points.
const CHAIN_PAYS := 0.25
const REPEAT_PAYS := 0.5
## Getting into a pose shifts your weight: how fast it sets the line going.
const POSE_KICK := 0.9
## Held on past sticking, your legs burn: the tremble grows this much a second.
const BURN := 0.35
## Seconds after one trick before the next can start, and how much further
## along the line you must walk first (so tricks can't be strung forever).
const TRICK_REST := 0.6
const TRICK_SPACING := 0.1
## Tricks in the air can be strung together on the spot, but only this many pay
## before you must walk on TRICK_SPACING for more.
const AIR_PER_SPOT := 4
## Bounce: how hard a landing shoves the lean (at 70 px/s), the most points plain
## hops (big air and all) earn in a walk, and the height (px) of a big-air hop
## and what it pays.
const LAND_KICK := 0.42
const BOUNCE_POINTS_MAX := 400
const BIG_AIR := 11.0
const BIG_AIR_POINTS := 60
## The rules run in steps no longer than this, whatever the frame rate.
const MAX_STEP := 1.0 / 120.0

var line: Dictionary
var status := Status.WALKING
## -1 (all the way left, falling) to 1 (all the way right, falling).
var lean := 0.0
var lean_speed := 0.0
## The webbing under your feet: how far it has swung (1 is [constant SWAY_M]
## metres to the right) and how fast.
var sway := 0.0
var sway_speed := 0.0
## What your arms and hips are doing about it, -1..1 (the keys, a beat late).
var effort := 0.0
## How far down you've sunk into your knees, 0..1.
var sink := 0.0
## 0 at the first tree, 1 at the far one.
var progress := 0.0
var time := 0.0
## The side you fell to: -1 left, 1 right (0 while you're on the line).
var fell_to := 0
## True while you're stepping along.
var walking := false

## Seconds left to catch the line as you go (0 when you're not going), and the
## catches left this walk.
var slip := 0.0
var catches_left := CATCHES
var caught := 0

## Score so far, and what it's made of (for the results card).
var score := 0
var distance_points := 0.0
var trick_points := 0
var tricks_landed := 0
var close_calls := 0
var finish_points := 0
## Seconds you've been moving well without a wobble, and the best flow.
var steady_time := 0.0
var best_flow := 1
## Times you leaned past STEADY_LEAN.
var wobbles := 0

## The pose or jump in progress (an entry of TRICKS, empty if none), its
## clock, and whether it has stuck.
var trick: Dictionary = {}
var trick_age := 0.0
var stuck := false
## The pose you came from (its id, "" from standing), for easing between them.
var trick_before := ""
## Points waiting for you to stand up, and the names of the poses in them.
var pot := 0
var chain: Array[String] = []
## Every pose kept so far, by id.
var landed := {}
## Swings ridden in a row, and swings paid for so far.
var ride := 0
var rides_paid := 0
## The body on the webbing: bouncing and air tricks (SlackBounce).
var bounce := SlackBounce.new()
## Points from plain hops, capped so hopping alone can't farm a score.
var bounce_points := 0
## Which way you face: 1 toward the far tree, -1 back the way you came.
var facing: int:
	get:
		return bounce.facing

## Events since the screen last asked (see [method take_events]): each is
## {"kind": "step"|"gust"|"wobble"|"close_call"|"flow"|"pose"|"stuck"|"trick"|
## "trick_fail"|"ride"|"slip"|"caught"|"gust_over"|"milestone"|"fell"|"walked"|..., ...}.
var _events: Array[Dictionary] = []

var _next_gust := 0.0
var _gust_side := 0.0
var _gust_left := 0.0
var _gust := 0.0
var _gust_steady := true
var _trick_rest := 0.0
var _trick_from := 0.0
var _go_on := false
## Where along the line the last air tricks started paying, and how many have.
var _air_from := 0.0
var _air_paid := 0
var _was_edge := false
var _was_wobbling := false
var _milestone := 0
var _peak := 0.0
var _peak_side := 0
var _tremble := Vector2.ZERO
var _rng := RandomNumberGenerator.new()
## The furthest you've got along the line: only new ground scores, so
## stepping back and forth earns nothing.
var _best := 0.0

## The feet: how each step goes, and how brisk (see [SlackGait]).
var gait: SlackGait
## True while the player is walking backwards (see [method step]).
var backing := false


## [param line_id] picks one of LINES (the Camp 4 line if it's unknown), or
## [param custom] is a whole line of its own (see [method travel_line]). A
## [param seed] of 0 or more makes the line behave the same way every time.
func _init(seed := -1, line_id := "camp4", custom := {}) -> void:
	line = custom if not custom.is_empty() else line_by_id(line_id)
	gait = SlackGait.new(float(line.meters), float(line.walk_time))
	if seed >= 0:
		_rng.seed = seed
	else:
		_rng.randomize()
	_next_gust = _rng.randf_range(GUST_GAP.x * 0.5, GUST_GAP.y * 0.6)
	_tremble = Vector2(_rng.randf(), _rng.randf()) * TAU
	# never perfectly upright, or there'd be nothing to catch at first
	lean = _rng.randf_range(0.04, 0.08) * (1.0 if _rng.randf() < 0.5 else -1.0)


## Your own slackline (TravelSlackline), rigged [param meters] long between
## two trees somewhere in the park, [param where] (for its blurb). It sits
## between the short line and the long one: a longer rig sags more, swings
## slower and wider, is strung higher, and past [constant TRAVEL_WINDY]
## meters the wind finds it.
static func travel_line(meters: int, where := "") -> Dictionary:
	var short := line_by_id("short")
	var long := line_by_id("long")
	var t := clampf(float(meters - int(short.meters)) / float(int(long.meters) - int(short.meters)), 0.0, 1.0)
	var height := "knee-high" if t < 0.3 else ("waist-high" if t < 0.7 else "head-high")
	var l := {"id": TRAVEL, "name": "Your Slackline", "meters": meters, "height": height,
		"gusts": meters >= TRAVEL_WINDY,
		"silver": int(lerpf(short.silver, long.silver, t) / 100.0) * 100, "gold": int(lerpf(short.gold, long.gold, t) / 100.0) * 100,
		"needs": "", "young": t < 0.3,
		"blurb": "Your own line, rigged %d m between two trees%s." % [meters, " at " + where if where != "" else ""]}
	for key in ["walk_time", "tip", "beat", "live", "up", "sag"]:
		l[key] = lerpf(short[key], long[key], t)
	return l


static func line_by_id(id: String) -> Dictionary:
	for l: Dictionary in LINES:
		if l.id == id:
			return l
	return LINES[1]


## How much the line sags and gives where you stand: 0 at the trees, 1 in
## the middle.
func sag() -> float:
	return sin(progress * PI)


## Seconds the webbing takes to swing over and back where you stand.
func beat() -> float:
	return float(line.beat) * lerpf(0.8, 1.15, sag())


## The multiplier your flow has earned: 1, 2 or 3.
func flow() -> int:
	var f := 1
	for need: float in FLOW_STEPS:
		if steady_time >= need:
			f += 1
	return f


## Where your lean is heading: the lean about [param ahead] seconds from now if
## you do nothing new.
func heading(ahead := 0.3) -> float:
	return clampf(lean + lean_speed * ahead, -1.2, 1.2)


## A gust that's on its way: {"side": -1 or 1, "t": 0 just heard .. 1 now,
## "kind": "gust"}, or empty. One that's blowing reports t = 1.
func warning() -> Dictionary:
	if status != Status.WALKING or not line.gusts:
		return {}
	if _gust_left > 0.0:
		return {"side": int(_gust_side), "t": 1.0, "kind": "gust"}
	if _next_gust <= GUST_WARN and _gust_side != 0.0:
		return {"side": int(_gust_side), "t": 1.0 - _next_gust / GUST_WARN, "kind": "gust"}
	return {}


## True while the wind is actually blowing.
func gusting() -> bool:
	return line.gusts and _gust_left > 0.0


# ------------------------------------------------------------------ poses

static func trick_by_id(id: String) -> Dictionary:
	for t: Dictionary in TRICKS:
		if t.id == id:
			return t
	return {}


## True if the pose can be done on this line (a handstand wants a big one).
func trick_open(t: Dictionary) -> bool:
	return int(line.meters) >= int(t.get("min_meters", 0))


## The pose at [param step] of [param chain_id] ("stand", "low" or "turn"), or
## empty if the chain ends before it on this line.
func pose_at(chain_id: String, step_no: int) -> Dictionary:
	if chain_id == CATCH.chain:
		return CATCH if step_no == 0 else {}
	for t: Dictionary in TRICKS:
		if str(t.get("chain", "")) == chain_id and int(t.step) == step_no:
			return t if trick_open(t) else {}
	return {}


## Which chain E starts from what you're doing: sunk into your knees goes low,
## walking stops you on one foot, and standing still turns you round.
static func chain_for(walk: float, down: bool) -> String:
	if down:
		return "low"
	return "stand" if walk > 0.0 else "turn"


## The pose E would start.
func offer(walk: float, down: bool) -> Dictionary:
	return pose_at(chain_for(walk, down), 0)


## The next pose of the chain you're in, or empty.
func next_pose() -> Dictionary:
	if trick.is_empty() or not trick.has("chain"):
		return {}
	return pose_at(str(trick.chain), int(trick.step) + 1)


## True while you're holding a pose (not a jump).
func posing() -> bool:
	return trick.has("chain")


func can_trick() -> bool:
	return status == Status.WALKING and slip <= 0.0 and trick.is_empty() and _trick_rest <= 0.0 and not bounce.active \
		and absf(lean) < CENTER and progress > CALM_START and progress < 0.97 \
		and progress >= _trick_from


## Starts the first pose of [param chain_id] if it can. Returns true if it
## started.
func start_trick(chain_id := "stand") -> bool:
	if not can_trick():
		return false
	var t := pose_at(chain_id, 0)
	if t.is_empty():
		return false
	pot = 0
	chain.clear()
	trick_before = ""
	_enter(t)
	return true


## E in a pose: on to the next one in its chain. Pressed before this one has
## stuck, it waits for it. False if there's nowhere further to go.
func push_on() -> bool:
	var t := next_pose()
	if t.is_empty():
		return false
	if not stuck:
		_go_on = true
		return true
	trick_before = str(trick.id)
	_enter(t)
	return true


func _enter(t: Dictionary) -> void:
	trick = t
	trick_age = 0.0
	stuck = false
	_go_on = false
	# getting there shifts your weight, and the line answers
	var side := 1.0 if _rng.randf() < 0.5 else -1.0
	sway_speed += side * POSE_KICK * float(t.tip) * float(line.live) * (0.55 + 0.45 * sag())
	_event({"kind": "pose", "id": t.id, "name": t.name, "step": t.step})


## Up out of the pose: whatever is in the pot is yours.
func stand_up() -> bool:
	if not posing():
		return false
	var last := trick
	var poses := chain.duplicate()
	var paid := int(round(pot * (1.0 + CHAIN_PAYS * maxf(0.0, poses.size() - 1.0))))
	_leave_pose()
	if poses.is_empty():
		return true
	for id: String in poses:
		landed[id] = int(landed.get(id, 0)) + 1
	trick_points += paid
	tricks_landed += poses.size()
	_event({"kind": "trick", "id": poses[-1], "name": trick_by_id(poses[-1]).name, "points": paid, "poses": poses,
		"early": str(last.id) != poses[-1]})
	return true


func _leave_pose() -> void:
	trick = {}
	trick_age = 0.0
	stuck = false
	pot = 0
	chain.clear()
	_go_on = false
	_trick_rest = TRICK_REST
	_trick_from = progress + TRICK_SPACING


func _update_pose(delta: float) -> void:
	trick_age += delta
	if absf(lean) >= POSE_LIMIT:
		_event({"kind": "trick_fail", "name": trick.name, "id": trick.id, "lost": pot})
		_leave_pose()
		return
	if stuck or trick_age < float(trick.time):
		return
	stuck = true
	if trick.id == CATCH.id:
		return
	var worth := int(trick.points)
	if landed.has(trick.id):
		worth = int(worth * REPEAT_PAYS)
	pot += worth * flow()
	chain.append(str(trick.id))
	if trick.id == "turnaround":
		bounce.facing = -bounce.facing
	_event({"kind": "stuck", "id": trick.id, "name": trick.name, "pot": pot, "more": not next_pose().is_empty()})
	if _go_on:
		push_on()


# --------------------------------------------------------------- the walk

## Moves time on by [param delta] seconds. [param push] shifts your weight, -1
## left to 1 right. [param walk] above 0 steps on toward the far tree, below 0
## steps back (slowly, and ground you've covered earns nothing). [param down]
## sinks into soft knees.
func step(delta: float, push: float, walk := 1.0, down := false) -> void:
	var n := maxi(1, ceili(delta / MAX_STEP - 0.001))
	for i in n:
		if status != Status.WALKING:
			return
		_sub(delta / n, clampf(push, -1.0, 1.0), walk, down)


func _sub(delta: float, push: float, walk: float, down: bool) -> void:
	time += delta
	if slip > 0.0:
		slip -= delta
		if slip <= 0.0:
			_fall()
		return
	var in_air := not trick.is_empty() and not posing()
	sink = move_toward(sink, 1.0 if down and not posing() and not bounce.active else 0.0, SINK_RATE * delta)
	effort = lerpf(effort, push, minf(1.0, ARMS_RATE * delta))
	if line.gusts and progress > CALM_START:
		_update_gust(delta)
	_balance(delta)
	if bounce.active or bounce.combo_t > 0.0:
		bounce.step(delta, 1.0 - 0.3 * sag() * float(line.sag) / 0.42)
		_handle_bounce()
	if absf(lean) >= 1.0:
		if catches_left > 0 and not bounce.active and (trick.is_empty() or posing()):
			_slip()
		else:
			_fall()
		return
	_score_balance(delta)
	backing = false
	walking = false
	if in_air:
		gait.drive(delta, lean, false)
		if not trick.is_empty(): # it may have landed on this very step
			_update_air(delta)
	elif posing():
		gait.drive(delta, lean, false)
		_update_pose(delta)
	else:
		_trick_rest -= delta
		_walk(delta, walk)
	score = int(distance_points) + trick_points + close_calls * CLOSE_CALL_POINTS + finish_points
	if progress >= 1.0:
		status = Status.WALKED
		finish_points = FINISH_POINTS
		score += FINISH_POINTS
		_event({"kind": "walked"})


## The body and the webbing, pushing on each other.
func _balance(delta: float) -> void:
	var busy := not trick.is_empty()
	var tip := float(line.tip) * (float(trick.tip) if busy else 1.0) * (1.0 - SINK_TIP * sink)
	var arms := effort * (float(trick.push) if busy else 1.0)
	if bounce.active:
		# the line is livelier the harder you bounce; in the air arms do little
		tip *= 1.0 + 0.012 * absf(bounce.y)
		if not busy:
			arms *= 0.4 if bounce.air else 0.85
	# the line: a weight on a spring, squirting away from a push and a lean
	var w := TAU / beat()
	var damp := LINE_DAMP + SINK_DAMP * sink
	var pull := -w * w * sway - damp * sway_speed - LINE_REACT * arms - LINE_LEAN * lean
	if bounce.air:
		pull = -w * w * sway - damp * sway_speed
	# legs tremble in a hard pose, more the longer you hang on to it
	if posing():
		_tremble += Vector2(delta * 5.3, delta * 8.1)
		var burn := float(trick.shake) * (1.0 + BURN * maxf(0.0, trick_age - float(trick.time)))
		pull += (sin(_tremble.x) + sin(_tremble.y)) * burn * 2.0
	pull += _gust * 1.5
	sway_speed += pull * delta
	sway += sway_speed * delta
	if absf(sway) > SWAY_MAX:
		sway = signf(sway) * SWAY_MAX
		sway_speed = 0.0
	# the body: barely tipping in the middle, faster and faster further out,
	# and left behind when the line jerks from under it
	var grow := lerpf(CALM, 1.0, smoothstep(0.0, 0.5, absf(lean)))
	var jerk := 0.0 if bounce.air else pull
	lean_speed += (tip * grow * lean - DAMP * lean_speed + PUSH * arms - LINE_TO_BODY * jerk + _gust) * delta
	lean += lean_speed * delta
	_ride()


## A big swing ridden from side to side, without coming off, is a trick of its
## own.
func _ride() -> void:
	if signf(sway) != float(_peak_side) and absf(sway) > 0.08:
		# it has come through the middle: how far did it get on the last side?
		if _peak_side != 0:
			if _peak >= RIDE_SWAY and absf(lean) < STEADY_LEAN and not bounce.active:
				ride += 1
				if ride >= RIDE_FROM and rides_paid < RIDE_MAX:
					rides_paid += 1
					trick_points += RIDE_POINTS * flow()
					_event({"kind": "ride", "count": ride, "points": RIDE_POINTS * flow()})
			else:
				ride = 0
		_peak_side = int(signf(sway))
		_peak = 0.0
	_peak = maxf(_peak, absf(sway))


## Going: the pose is lost, and there's a moment to catch the line.
func _slip() -> void:
	lean = signf(lean)
	slip = SLIP_TIME
	walking = false
	catches_left -= 1
	if not trick.is_empty():
		_event({"kind": "trick_fail", "name": trick.name, "id": trick.id, "lost": pot})
		_leave_pose()
	_event({"kind": "slip", "side": int(signf(lean))})


## Throws yourself down onto the webbing as you go. Returns true if it caught
## you: you're sat on the line, tipped a little, with it swinging under you.
func catch_line() -> bool:
	if status != Status.WALKING or slip <= 0.0:
		return false
	var side := signf(lean)
	slip = 0.0
	caught += 1
	lean = side * 0.3
	lean_speed = 0.0
	sway_speed = -side * 1.1
	steady_time = 0.0
	# not a close call: you were off
	_was_edge = false
	_was_wobbling = false
	trick = CATCH
	trick_age = 0.0
	trick_before = ""
	stuck = false
	_go_on = false
	_event({"kind": "caught", "side": int(side)})
	return true


func _fall() -> void:
	slip = 0.0
	lean = signf(lean)
	fell_to = int(signf(lean))
	status = Status.FELL
	if not trick.is_empty():
		_event({"kind": "trick_fail", "name": trick.name, "id": trick.id, "lost": pot})
		bounce.abort_trick()
	_leave_pose()
	_event({"kind": "fell", "side": fell_to})


func _walk(delta: float, walk: float) -> void:
	var going := walk != 0.0 and absf(lean) < STEADY_LEAN and sink < 0.35 and not bounce.active
	var back := walk < 0.0
	if back and progress <= 0.0:
		going = false
	if not going:
		gait.drive(delta, lean, false)
		return
	walking = true
	backing = back
	var pace := gait.drive(delta, lean, true, back)
	var before := progress
	progress = clampf(progress + delta / float(line.walk_time) * pace * (-1.0 if back else 1.0), 0.0, 1.0)
	for e in gait.take_events():
		if e.kind == "plant":
			# the line goes toward the foot that lands on it
			var side := -1.0 if int(e.foot) == 0 else 1.0
			var kick := STEP_KICK * float(line.live) * (0.45 + 0.55 * sag()) * lerpf(0.7, 1.0, gait.step_pace)
			var quiet := signf(sway_speed) != side and absf(sway_speed) > kick * 0.6
			if progress > CALM_START:
				sway_speed += side * kick
			_event({"kind": "step", "foot": e.foot, "quiet": quiet})
	if progress > _best:
		distance_points += (progress - maxf(before, _best)) * DISTANCE_POINTS * flow() * (SWITCH_PAYS if facing < 0 else 1.0)
		_best = progress
	var quarter := int(progress * 4.0)
	if quarter > _milestone and quarter < 4:
		_milestone = quarter
		_event({"kind": "milestone", "quarter": quarter})


## Flow, wobbles and close calls.
func _score_balance(delta: float) -> void:
	var a := absf(lean)
	var flow_before := flow()
	if a >= STEADY_LEAN:
		if not _was_wobbling:
			wobbles += 1
			gait.startled()
			_gust_steady = false
			_event({"kind": "wobble"})
			# down one step of flow, not all the way to nothing
			steady_time = 0.0 if flow_before < 3 else float(FLOW_STEPS[0])
		_was_wobbling = true
	else:
		if a < CENTER:
			_was_wobbling = false
			# standing about doesn't build it: walk, pose or bounce
			if walking or not trick.is_empty() or bounce.active:
				steady_time += delta
	if a >= EDGE:
		_was_edge = true
	elif _was_edge and a < CENTER:
		_was_edge = false
		close_calls += 1
		_event({"kind": "close_call"})
	if flow() > flow_before:
		_event({"kind": "flow", "flow": flow()})
	best_flow = maxi(best_flow, flow())


# ------------------------------------------------------------- in the air

## Press of the jump key: starts a bounce (steady, off the first and last
## steps), or pumps one. Returns true if the press did something.
func jump() -> bool:
	if status != Status.WALKING or slip > 0.0:
		return false
	if bounce.active:
		return bounce.pump(1.0 + 0.25 * sag()) > 0.0
	if not trick.is_empty() or absf(lean) >= CENTER or progress <= CALM_START or progress >= 0.97:
		return false
	bounce.start()
	_handle_bounce()
	return true


## The jump mount: hop onto the line from the tree instead of stepping on.
## Only before the first step. Worth points if you stay on.
func jump_mount() -> bool:
	if status != Status.WALKING or progress > 0.0 or bounce.active or time > 0.0:
		return false
	bounce.mount()
	trick = _dynamic_entry("jump_mount")
	trick_age = 0.0
	sway_speed += _rng.randf_range(-0.5, 0.5)
	_handle_bounce()
	return true


## E while you're in the air. [param vertical] is the stick: 0 a jump 180, 1
## (down) a butt bounce, -1 (up) a tuck grab. Returns true if one started.
func dynamic_trick(vertical: int) -> bool:
	if status != Status.WALKING or not trick.is_empty() or not bounce.active or not bounce.air:
		return false
	if absf(lean) >= POSE_LIMIT:
		return false
	var id := "butt_bounce" if vertical > 0 else ("grab" if vertical < 0 else "jump_turn")
	if not bounce.air_trick(id):
		_handle_bounce()
		return false
	trick = _dynamic_entry(id, bounce.tuck_dur + (1.1 if id == "butt_bounce" else 0.0))
	trick_age = 0.0
	return true


func _dynamic_entry(id: String, time := -1.0) -> Dictionary:
	var t := trick_by_id(id).duplicate()
	if time > 0.0:
		t["time"] = time
	return t


## Sorts out what the body did since last step: landings shove the lean,
## finished tricks score, hops earn a little.
func _handle_bounce() -> void:
	for e in bounce.take_events():
		match str(e.kind):
			"bounce_start":
				_event({"kind": "bounce_start", "mount": e.get("mount", false)})
			"takeoff":
				_event({"kind": "takeoff", "vy": e.vy})
			"land":
				var impact := float(e.impact)
				var weight := 1.0
				if bool(e.seat):
					weight = 1.25
				var side := signf(lean) if _rng.randf() < 0.6 and lean != 0.0 else (1.0 if _rng.randf() < 0.5 else -1.0)
				lean_speed += side * LAND_KICK * clampf(impact / 70.0, 0.0, 1.4) * weight
				sway_speed += side * clampf(impact / 70.0, 0.0, 1.4) * weight
				_event({"kind": "land", "impact": impact, "height": e.height, "seat": e.seat})
				if float(e.height) >= 5.0 and not bool(e.seat):
					_pay_hop(12 * flow())
				if float(e.height) >= BIG_AIR and not bool(e.seat):
					var paid := _pay_hop(BIG_AIR_POINTS)
					if paid > 0:
						_event({"kind": "big_air", "height": e.height, "points": paid})
			"too_low":
				_event({"kind": "too_low", "name": trick_by_id(str(e.id)).get("name", "")})
			"settled":
				_event({"kind": "settled"})
			"trick_done":
				_dynamic_done(str(e.id))


## Points for a plain hop, while there are any left for hopping. Returns what
## it paid.
func _pay_hop(points: int) -> int:
	var paid := mini(BOUNCE_POINTS_MAX - bounce_points, points)
	bounce_points += paid
	trick_points += paid
	return paid


func _dynamic_done(id: String) -> void:
	var def := trick_by_id(id)
	if def.is_empty():
		return
	if id == "jump_mount" and absf(lean) >= STEADY_LEAN:
		trick = {}
		return # slipped on the landing: no points
	var mult := bounce.bump_combo()
	var points := int(round(float(def.points) * float(flow()) * mult * (REPEAT_PAYS if int(landed.get(id, 0)) > 1 else 1.0)))
	if _air_paid == 0 or progress >= _air_from + TRICK_SPACING:
		_air_from = progress
		_air_paid = 0
	_air_paid += 1
	if _air_paid > AIR_PER_SPOT:
		points = 0 # they've seen it from here: walk on for more
	landed[id] = int(landed.get(id, 0)) + 1
	trick_points += points
	tricks_landed += 1
	_event({"kind": "trick", "name": def.name, "id": id, "points": points, "dynamic": true, "combo": bounce.combo})
	trick = {}
	_trick_rest = TRICK_REST * 0.5


## A jump in progress ends when the body says so (it landed); here only the
## lean can ruin it.
func _update_air(delta: float) -> void:
	trick_age += delta
	if absf(lean) >= POSE_LIMIT:
		_event({"kind": "trick_fail", "name": trick.name, "id": trick.id, "lost": 0})
		trick = {}
		bounce.abort_trick()
		_trick_rest = TRICK_REST


## The wind, easing in and out rather than hitting you.
func _update_gust(delta: float) -> void:
	_gust = move_toward(_gust, GUST_FORCE * _gust_side if _gust_left > 0.0 else 0.0, delta * GUST_FORCE * 2.5)
	if _gust_left > 0.0:
		_gust_left -= delta
		if _gust_left <= 0.0:
			_event({"kind": "gust_over", "steady": _gust_steady})
			_gust_side = 0.0
			_next_gust = _rng.randf_range(GUST_GAP.x, GUST_GAP.y)
		return
	if _gust_side == 0.0:
		_gust_side = 1.0 if _rng.randf() < 0.5 else -1.0
	_next_gust -= delta
	if _next_gust <= 0.0:
		_gust_left = _rng.randf_range(GUST_TIME.x, GUST_TIME.y)
		_gust_steady = absf(lean) < STEADY_LEAN
		_event({"kind": "gust", "side": int(_gust_side)})


func _event(e: Dictionary) -> void:
	_events.append(e)


## The events since the last call, oldest first.
func take_events() -> Array[Dictionary]:
	var out := _events
	_events = []
	return out


## How far along you got, as a whole percent.
func percent() -> int:
	return int(floor(progress * 100.0))


## 0 no medal, 1 bronze (crossed), 2 silver, 3 gold.
func medal() -> int:
	return medal_for(line, score, status == Status.WALKED)


static func medal_for(l: Dictionary, points: int, crossed: bool) -> int:
	if not crossed:
		return 0
	if points >= int(l.gold):
		return 3
	if points >= int(l.silver):
		return 2
	return 1
