class_name SkiState
extends RefCounted
## The rules of one run down from the top of the Eagle chair at Badger Pass,
## with no pictures: where you are on the hill, how fast you're going, and
## what you've hit. SkiMinigame draws it and turns the keys into steering.
##
## The hill is seen from above, the fall line running down the screen. You
## steer your skis left and right of the fall line: pointed straight down you
## gather speed, turned across the hill you slow. Each turn from one side to
## the other is a turn, and turns linked in a steady rhythm build flow, which
## scores. Up tucks (faster), Down snowplows (slower).
##
## Nothing ends a run but the bottom. Clip a red fir, a lift tower or another
## skier and you tumble: a puff of snow, a moment to get up, your flow gone.
## Run through the ski school's slow zone too fast and the instructor calls you
## on it (no points for the turns in there). Small rollers give a hop of air.
## Wander off the groomed run and the deep snow slows you to a crawl.
##
## Badger Pass is a family hill: ten runs, about 35% green, 50% blue and 15%
## black, the longest about 0.4 mile, 800 feet of vertical. The runs here are
## the three ways down from the top of Eagle, named by their colour rather
## than by name.

enum Status { SKIING, TUMBLE, DOWN }

## The ways down. "length" and "width" in meters, "slope" the pull of the
## hill (m/s² straight down the fall line before drag), "top" the top speed in
## m/s, "trees" tree islands per 100 m, "skiers" other skiers on the run,
## "rollers" bumps for a hop, "silver"/"gold" the scores for those medals (any
## run to the bottom is bronze).
const RUNS: Array[Dictionary] = [
	{"id": "green", "name": "Green: the easy way down", "short": "Green", "color": Color("5aa04a"),
		"blurb": "A wide, gentle road of a run that wanders down through the red firs. Where most people in the park learn to turn.",
		"length": 620.0, "width": 46.0, "slope": 2.6, "top": 9.0, "wiggle": 16.0, "trees": 1.6, "skiers": 5,
		"rollers": 3, "silver": 1400, "gold": 2800},
	{"id": "blue", "name": "Blue: down the middle", "short": "Blue", "color": Color("3a86a8"),
		"blurb": "Half the hill is blue: steady, open cruising under the Eagle chair, past the lift towers, with tree islands to pick a line around.",
		"length": 560.0, "width": 40.0, "slope": 3.6, "top": 12.5, "wiggle": 11.0, "trees": 2.4, "skiers": 4,
		"rollers": 5, "silver": 1300, "gold": 2600},
	{"id": "black", "name": "Black: the steep pitch", "short": "Black", "color": Color("2a2a30"),
		"blurb": "The one short steep at Badger Pass, a narrow chute through the trees off the ridge. Turn often or it runs away with you.",
		"length": 440.0, "width": 30.0, "slope": 5.0, "top": 16.0, "wiggle": 7.0, "trees": 3.4, "skiers": 2,
		"rollers": 6, "silver": 1000, "gold": 2000},
]

## How fast the skis swing round under you (radians a second at full lock),
## and how far round they go (a bit short of straight across the hill).
const TURN_RATE := 2.7
const MAX_ANGLE := 1.45
## Air drag, per m/s of speed, and how much a skid (turning hard) and a
## snowplow scrub off.
const DRAG := 0.028
const SKID := 1.6
const PLOW := 4.0
## A tuck goes this much faster, and pulls this much harder.
const TUCK_TOP := 1.18
const TUCK_PULL := 1.15
## You're turned "to a side" past this angle; swinging from one side past it
## to the other is a turn.
const TURN_EDGE := 0.32
## Turns this far apart (seconds) are linked and build flow.
const RHYTHM := Vector2(0.45, 2.3)
const MAX_FLOW := 5
## The flow that counts as linking your turns (Nic Fiore's "Soft Knees").
const LINKED_FLOW := 4
const TURN_POINTS := 10
const AIR_POINTS := 40
const FINISH_POINTS := 200
const CLEAN_POINTS := 150
## Seconds on the ground after a tumble.
const TUMBLE_TIME := 1.4
## Brief grace window after standing up so adjacent trees don't immediately re-tumble you.
const GRACE_TIME := 1.0
## The ski school's slow zone: under this speed (m/s) is slow enough.
const SLOW_ZONE_SPEED := 6.0
## Deep snow off the side of the run: how fast it bogs you down.
const DEEP_SNOW := 2.4
## The skier's own size for bumping into things (m).
const BODY := 0.7
## The last stretch, where the run opens out into the base area by the lodge.
const RUNOUT := 60.0
## Skis laid across the hill (past this angle) at a crawl (under this speed)
## swing back toward the fall line on their own once you let go of the
## steering, so one held key never strands you.
const SETTLE_ANGLE := 1.0
const SETTLE_SPEED := 1.0
const SETTLE_RATE := 0.9
## ...and settle to about this far off the fall line.
const SETTLE_TO := 0.45
## Seconds of crawling sideways before the screen says what to do.
const STALL_TIME := 1.6
## How far off the groomed run (m) the trees start to warn you.
const EDGE_WARN := 4.0

var run: Dictionary
var status := Status.SKIING
## Across the hill (m, 0 is the run's start line) and down it (m from the top).
var x := 0.0
var y := 0.0
## Ski direction (radians from the fall line, + to the right) and speed (m/s).
var angle := 0.0
var speed := 0.0
var tucked := false
var plowing := false
var time := 0.0
var score := 0
var turns := 0
var linked := 0
var flow := 1
var best_flow := 1
var tumbles := 0
var airs := 0
var top_speed := 0.0
## Seconds left in the air (a roller) or on the ground (a tumble).
var air := 0.0
var down_for := 0.0
var turn_points := 0
var air_points := 0
## Trees, lift towers, other skiers, rollers and the slow zone: each
## {kind, x, y, r} (skiers also vx, vy, and a phase).
var things: Array[Dictionary] = []
## Ski tracks behind you, newest last (x, y pairs).
var tracks: PackedVector2Array = []

var _rng := RandomNumberGenerator.new()
var _side := 0
var _since_turn := 99.0
var _in_slow_zone := false
var _slow_warned := false
## Times you came into the slow zone, and times you were called on it.
var _zones := 0
var _called := 0
var _events: Array[Dictionary] = []
var _track_wait := 0.0
var _grace := 0.0
var _stall := 0.0
var _stall_said := false
var _off_run := false
var _edge_warned := false


## A run down [param run_id] ("green", "blue" or "black"). A [param seed] of
## 0 or more lays the trees and skiers the same way every time (tests).
func _init(seed := -1, run_id := "green") -> void:
	run = run_by_id(run_id)
	if seed >= 0:
		_rng.seed = seed
	else:
		_rng.randomize()
	x = center(0.0)
	_lay_out()


static func run_by_id(id: String) -> Dictionary:
	for r: Dictionary in RUNS:
		if r.id == id:
			return r
	return RUNS[0]


## The middle of the run [param at] meters down: it wanders gently from side
## to side round the tree islands.
func center(at: float) -> float:
	var wiggle: float = run.wiggle
	return sin(at / 70.0) * wiggle + sin(at / 23.0 + 1.3) * wiggle * 0.25


## Half the run's width [param at] meters down (it opens out at the bottom).
func half_width(at: float) -> float:
	var hw: float = run.width / 2.0
	var length: float = run.length
	if at > length - RUNOUT:
		hw += (at - (length - RUNOUT)) * 0.6
	return hw


## Places the tree islands, the lift towers, the rollers, the other skiers
## and, near the bottom, the ski school.
func _lay_out() -> void:
	var length: float = run.length
	# Tree islands in the run, kept off the first 40 m and the runout.
	var n := int(length / 100.0 * float(run.trees))
	for i in n:
		var at := _rng.randf_range(45.0, length - RUNOUT - 10.0)
		var off := _rng.randf_range(-0.8, 0.8) * half_width(at)
		var clump := _rng.randi_range(1, 3)
		for c in clump:
			things.append({"kind": "tree", "x": center(at) + off + c * 1.8 - clump, "y": at + _rng.randf_range(-1.5, 1.5),
				"r": _rng.randf_range(0.9, 1.3), "seed": _rng.randi()})
	# The Eagle chair's towers, every 70 m down one side of the blue run (it
	# runs under the lift); the other runs pass a tower or two at the top.
	if run.id == "blue":
		for at in range(40, int(length - RUNOUT), 70):
			things.append({"kind": "tower", "x": center(at) - 0.35 * half_width(at), "y": float(at), "r": 0.8})
	else:
		things.append({"kind": "tower", "x": center(20.0) - half_width(20.0) * 0.7, "y": 20.0, "r": 0.8})
	# Rollers: a gentle bump across part of the run.
	for i in int(run.rollers):
		var at := _rng.randf_range(60.0, length - RUNOUT - 20.0)
		things.append({"kind": "roller", "x": center(at) + _rng.randf_range(-0.4, 0.4) * half_width(at), "y": at, "r": 3.0})
	# Other skiers, making their own slow turns down.
	for i in int(run.skiers):
		var at := _rng.randf_range(50.0, length - RUNOUT - 20.0)
		things.append({"kind": "skier", "x": center(at) + _rng.randf_range(-0.5, 0.5) * half_width(at), "y": at, "r": 0.8,
			"vy": _rng.randf_range(1.6, 3.2), "phase": _rng.randf() * TAU, "look": _rng.randi_range(0, 5), "x0": 0.0})
	for t in things:
		if t.kind == "skier":
			t.x0 = t.x
			t.c0 = center(t.y)
	# The ski school: a line of kids snowplowing after their instructor, in
	# a slow zone just above the runout on the green run (and the blue, which
	# joins it at the bottom).
	if run.id != "black":
		var at := length - RUNOUT - 30.0
		things.append({"kind": "slow_zone", "x": center(at), "y": at, "r": 22.0})
		for k in 5:
			things.append({"kind": "kid", "x": center(at) + 6.0 + k * 1.6, "y": at - 4.0 + k * 1.4, "r": 0.5, "k": k})


## Moves the run on by [param dt] seconds. [param steer] is -1 (left) to 1
## (right); [param pull] is 1 to tuck, -1 to snowplow, 0 to ride.
func step(dt: float, steer: float, pull := 0.0) -> void:
	if status == Status.DOWN:
		return
	time += dt
	_move_skiers(dt)
	if status == Status.TUMBLE:
		down_for -= dt
		speed = move_toward(speed, 0.0, dt * 20.0)
		if down_for <= 0.0:
			status = Status.SKIING
			_grace = GRACE_TIME
			_events.append({"kind": "up"})
		return
	if _grace > 0.0:
		_grace = maxf(_grace - dt, 0.0)
	tucked = pull > 0.5
	plowing = pull < -0.5
	steer = clampf(steer, -1.0, 1.0)
	if air <= 0.0:
		angle = clampf(angle + steer * TURN_RATE * dt, -MAX_ANGLE, MAX_ANGLE)
		if absf(steer) < 0.05 and absf(angle) > SETTLE_TO and speed < SETTLE_SPEED:
			angle = move_toward(angle, signf(angle) * SETTLE_TO, SETTLE_RATE * dt)
	# crawling sideways with the key still held: say what to do, once
	if absf(angle) > 0.85 and speed < 1.2 and not _in_slow_zone and not plowing:
		_stall += dt
		if _stall >= STALL_TIME and not _stall_said:
			_stall_said = true
			_events.append({"kind": "stalled"})
	else:
		_stall = 0.0
		_stall_said = false
	var slope: float = run.slope * (TUCK_PULL if tucked else 1.0)
	var accel := slope * cos(angle) - DRAG * speed * speed
	accel -= absf(steer) * SKID * (speed / maxf(run.top, 1.0)) if air <= 0.0 else 0.0
	if plowing:
		accel -= PLOW
	var off := absf(x - center(y)) - half_width(y)
	if off > 0.0 and y < run.length - RUNOUT:
		if not _off_run:
			_off_run = true
			_events.append({"kind": "deep_snow"})
		if off > EDGE_WARN and not _edge_warned:
			_edge_warned = true
			_events.append({"kind": "trees_close"})
		accel -= DEEP_SNOW * minf(off, 3.0) + speed * 0.6
		if off > 6.0:
			# the trees at the edge of the run: you fetch up against them
			_tumble("trees")
			x = center(y) + signf(x - center(y)) * (half_width(y) + 0.8)
			return
	if off <= 0.0:
		_off_run = false
		_edge_warned = false
	speed = clampf(speed + accel * dt, 0.0, run.top * (TUCK_TOP if tucked else 1.0))
	# From a standstill, pointed down the hill, you always get going.
	if speed < 0.6 and absf(angle) < 0.9:
		speed = 0.6
	top_speed = maxf(top_speed, speed)
	x += sin(angle) * speed * dt
	y += cos(angle) * speed * dt
	_since_turn += dt
	_count_turns()
	if air > 0.0:
		air -= dt
	else:
		_hit_things()
	_track_wait -= dt
	if _track_wait <= 0.0 and air <= 0.0:
		_track_wait = 0.05
		tracks.append(Vector2(x, y))
		if tracks.size() > 400:
			tracks.remove_at(0)
	if y >= run.length:
		_finish()


## A turn is the skis swinging from one side of the fall line, past it, to
## the other. Linked turns (each in rhythm after the last) build flow.
func _count_turns() -> void:
	var side := 0
	if angle > TURN_EDGE:
		side = 1
	elif angle < -TURN_EDGE:
		side = -1
	if side == 0 or side == _side:
		return
	if _side != 0:
		turns += 1
		if _since_turn >= RHYTHM.x and _since_turn <= RHYTHM.y:
			linked += 1
			flow = mini(flow + 1, MAX_FLOW) if linked % 2 == 0 else flow
		else:
			linked = 0
			flow = 1
		best_flow = maxi(best_flow, flow)
		if not _in_slow_zone:
			# a turn at speed is worth more than a crawl
			var points := int(round(TURN_POINTS * flow * clampf(speed / float(run.top), 0.2, 1.0)))
			turn_points += points
			score += points
			_events.append({"kind": "turn", "flow": flow, "points": points})
		else:
			_events.append({"kind": "turn", "flow": flow, "points": 0})
	_side = side
	_since_turn = 0.0


## Bumping into trees, towers and skiers, hopping off rollers, and the slow
## zone.
func _hit_things() -> void:
	var was_in_zone := _in_slow_zone
	_in_slow_zone = false
	for t in things:
		var dy: float = t.y - y
		if absf(dy) > 25.0:
			continue
		match str(t.kind):
			"slow_zone":
				if absf(dy) < float(t.r) and absf(t.x - x) < half_width(y) + 4.0:
					_in_slow_zone = true
			"roller":
				if absf(dy) < 0.6 and absf(t.x - x) < float(t.r) and speed > 6.0:
					air = clampf(speed / 18.0, 0.3, 0.8)
					airs += 1
					air_points += AIR_POINTS
					score += AIR_POINTS
					_events.append({"kind": "air", "points": AIR_POINTS})
			"tree", "tower", "skier", "kid":
				if _grace <= 0.0 and Vector2(t.x - x, dy).length() < float(t.r) + BODY:
					_tumble(str(t.kind))
					# you end up beside it, not in it, and never pushed into the edge trees
					var edge := half_width(y) + 2.0
					x = clampf(x + signf(x - t.x if x != t.x else 1.0) * (float(t.r) + BODY + 0.3), center(y) - edge, center(y) + edge)
					return
	if _in_slow_zone and not was_in_zone:
		_slow_warned = false
		_zones += 1
		_events.append({"kind": "slow_zone"})
	if _in_slow_zone and speed > SLOW_ZONE_SPEED and not _slow_warned:
		_slow_warned = true
		_called += 1
		flow = 1
		linked = 0
		_events.append({"kind": "too_fast"})


func _tumble(what: String) -> void:
	status = Status.TUMBLE
	down_for = TUMBLE_TIME
	tumbles += 1
	flow = 1
	linked = 0
	_side = 0
	angle = 0.0
	air = 0.0
	_events.append({"kind": "tumble", "what": what, "speed": speed})


func _move_skiers(dt: float) -> void:
	for t in things:
		if t.kind != "skier":
			continue
		t.phase = float(t.phase) + dt * 1.4
		t.y = float(t.y) + float(t.vy) * dt
		t.x = float(t.x0) + sin(float(t.phase)) * 5.0 + center(t.y) - float(t.c0)


func _finish() -> void:
	status = Status.DOWN
	score += FINISH_POINTS
	if tumbles == 0:
		score += CLEAN_POINTS
	_events.append({"kind": "down"})


## The medal for this run: 1 bronze (any run to the bottom), 2 silver, 3 gold.
func medal() -> int:
	if status != Status.DOWN:
		return 0
	if score >= int(run.gold):
		return 3
	if score >= int(run.silver):
		return 2
	return 1


## What this run showed Nic Fiore, down at the lodge: the run itself, and
## "linked" (turns linked up to a flow of LINKED_FLOW), "slow_zone" (past the
## ski school without being called on it), "clean" (no tumbles) and
## "silver_<run>" (a silver medal or better). SkiMinigame marks each as a
## QuestLog event, "skied_linked" and so on.
func shown() -> PackedStringArray:
	var out: PackedStringArray = []
	if status != Status.DOWN:
		return out
	out.append(run.id)
	if best_flow >= LINKED_FLOW:
		out.append("linked")
	if _zones > 0 and _called == 0:
		out.append("slow_zone")
	if tumbles == 0:
		out.append("clean")
	if medal() >= 2:
		out.append("silver_" + str(run.id))
	return out


## How far down, 0 to 1.
func progress() -> float:
	return clampf(y / float(run.length), 0.0, 1.0)


## The skier's heading as the direction they're moving on the hill.
func heading() -> Vector2:
	return Vector2(sin(angle), cos(angle))


## The ski school's instructor's slow zone, if you're in it.
func in_slow_zone() -> bool:
	return _in_slow_zone


## What happened since the last call (turns, air, tumbles, the bottom).
func take_events() -> Array[Dictionary]:
	var out := _events
	_events = []
	return out


## A steady skier's steering, for tests and screenshots: linked turns either
## side of the fall line, drifting back toward the middle of the run, and a
## swerve round anything just ahead.
func autopilot() -> float:
	var want := 0.65 if fmod(time, 1.4) < 0.7 else -0.65
	want += clampf((center(y) - x) * 0.06, -0.5, 0.5)
	for t in things:
		if not (t.kind in ["tree", "tower", "skier", "kid"]):
			continue
		var dy: float = t.y - y
		if dy > 0.0 and dy < 9.0 and absf(t.x - x) < 2.6:
			want = 1.1 if x >= t.x else -1.1
			break
	return clampf((want - angle) * 3.0, -1.0, 1.0)
