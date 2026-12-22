class_name SlackBounce
extends RefCounted
## The slackline as a trampoline: the body's bounce on the webbing, apart from
## any drawing so tests can run it. SlacklineState owns one ([code]state.bounce[/code])
## and feeds it each step.
##
## The body is one mass on a spring. [member y] is its height above standing,
## in screen px (+ up, negative while the line is loaded). On the line, body and
## webbing move together as a damped spring; past the top of the spring the body
## flies free under gravity while the webbing rings on by itself ([member ld],
## how far it is pushed down, +down), then catches the body again on landing.
##
## Pumping (a press timed to the bottom of the compression) puts energy in; a
## bad press takes it out. Left alone the bounce dies away in a few hops.
##
## In the air a trick can be started: a jump 180 (turn in the air), a tuck grab
## (knees up, a hand on a shoe) or a butt bounce (land sitting, rebound,
## stand). Tricks that land inside [constant COMBO_WINDOW] of the last chain
## into a combo.
##
## What the line drawing wants: [member ld] (the dip under the walker, negative
## when it springs above rest), [member load] (0..1 weight of the last landing,
## fading fast) and [member vy].

## px/s^2 (a person is ~40 px tall, so ~23 px per metre).
const G := 225.0
## Spring stiffness on the line, giving a ~0.55 s bounce, and its damping.
const K := 130.0
const DAMP := 1.0
## Velocity added by a perfectly timed pump, and the fastest the body can leave.
const PUMP := 55.0
const MAX_V := 82.0
## The free webbing rings at the same pitch and dies away quicker.
const RING_C := 2.4
## Air time (seconds) a trick needs before it is worth starting.
const MIN_AIR := {"jump_turn": 0.30, "butt_bounce": 0.24, "grab": 0.36}
const COMBO_WINDOW := 4.5
## The most a combo multiplies by.
const COMBO_MAX := 2.5
## Landings quieter than this don't count as a bounce.
const MIN_IMPACT := 12.0
## This many hops lower than LAST_HOP (px) with no pump between them is the end
## of the bounce: each landing soaks most of the next up. Otherwise the ringing
## webbing can hand a tiny hop back just what it lost, for ever, and you could
## never walk on.
const LAST_HOP := 4.0
const LAST_HOPS := 3
const LAST_HOP_KEEPS := 0.4

var active := false
var y := 0.0
var vy := 0.0
var air := false
## Webbing push-down under the walker (+down), free-ringing in the air.
var ld := 0.0
var ldv := 0.0
## Same as [member ld], named for the line drawing: px the line is pushed down
## under the walker (negative while it springs above rest).
var dip: float:
	get:
		return ld
var load := 0.0
## The highest the body got this hop, how long it has been in the air, and the
## quality (0..1) of the last pump.
var height := 0.0
var air_t := 0.0
var pump_quality := 0.0
## 1 facing the way you walk, -1 turned round by a jump 180.
var facing := 1
## 0 no combo, else how many tricks are chained.
var combo := 0
var combo_t := 0.0
## The air or seat trick in progress ("" none), its stage and clock.
var tuck := ""
var stage := ""
var tuck_t := 0.0
var tuck_dur := 0.3
## Landing in a seat: the body is on the line, not the feet.
var seat := false
var mounting := false
## Events since the state last asked: {"kind": "bounce_start"|"takeoff"|"land"|
## "settled"|"trick_done"|"too_low", ...}.
var events: Array[Dictionary] = []

var _t := 0.0
var _low_hops := 0


func start() -> void:
	if active:
		return
	active = true
	y = 0.0
	vy = 40.0
	air = false
	ld = 0.0
	ldv = 0.0
	height = 0.0
	_low_hops = 0
	events.append({"kind": "bounce_start"})


## Jump on from the tree: the walk begins in the air a hand above the line.
func mount() -> void:
	active = true
	mounting = true
	y = 10.0
	vy = 30.0
	air = true
	air_t = 0.0
	height = y
	ld = 0.0
	ldv = 0.0
	events.append({"kind": "bounce_start", "mount": true})


## Body height above the webbing (0 whenever you're on it).
func lift() -> float:
	return maxf(0.0, y + ld) if air else 0.0


## How far through a jump 180 you are (0..1).
func turn_p() -> float:
	if tuck == "jump_turn":
		return clampf(tuck_t / maxf(tuck_dur, 0.01), 0.0, 1.0)
	return 1.0 if facing < 0 else 0.0


## A press of the jump key. Returns the quality of a pump (0 = nothing).
func pump(gain := 1.0) -> float:
	if not active or air or tuck != "" or mounting:
		return 0.0
	# best at the bottom of the squat, when the body has stopped going down
	var q := clampf(1.0 - absf(vy) / 55.0, 0.0, 1.0)
	if y > -0.5:
		q = minf(q, 0.35)
	pump_quality = q
	if q < 0.25:
		vy *= 0.75
	else:
		vy = minf(vy + PUMP * q * gain, MAX_V)
		_low_hops = 0
	return q


## Starts a trick in the air ("jump_turn", "butt_bounce", "grab").
## False if you're not high enough (an event says so).
func air_trick(id: String) -> bool:
	if not active or not air or tuck != "":
		return false
	# down to the line where it hangs at rest, which is about where it will be
	var t_left := (vy + sqrt(vy * vy + 2.0 * G * maxf(y, 0.0))) / G
	if t_left < float(MIN_AIR.get(id, 0.25)):
		events.append({"kind": "too_low", "id": id})
		return false
	tuck = id
	stage = "tuck" if id != "jump_turn" else "turn"
	tuck_t = 0.0
	tuck_dur = t_left
	return true


## Drops a trick that went wrong (the lean got away from you).
func abort_trick() -> void:
	tuck = ""
	stage = ""
	seat = false
	mounting = false
	combo = 0
	combo_t = 0.0


## Steps the body. [param kmul] softens the spring toward the middle of a long
## line.
func step(delta: float, kmul := 1.0) -> void:
	_t += delta
	load = maxf(0.0, load - delta * 4.0)
	if combo_t > 0.0:
		combo_t -= delta
		if combo_t <= 0.0:
			combo = 0
	if not active:
		return
	var n := maxi(1, ceili(delta / 0.008))
	var h := delta / float(n)
	for i in n:
		_sub(h, kmul)


func _sub(h: float, kmul: float) -> void:
	if air:
		vy -= G * h
		y += vy * h
		height = maxf(height, y)
		air_t += h
		if tuck != "":
			tuck_t += h
		var la := -K * kmul * ld - RING_C * ldv
		ldv += la * h
		ld += ldv * h
		if y <= -ld and vy < 0.0:
			_land()
		return
	var a := -K * kmul * y - DAMP * vy
	vy += a * h
	y += vy * h
	ld = -y
	ldv = -vy
	if y >= 0.0 and vy > 1.0:
		_takeoff()
	elif tuck == "" and absf(y) < 0.4 and absf(vy) < 8.0:
		active = false
		y = 0.0
		vy = 0.0
		ld = 0.0
		ldv = 0.0
		events.append({"kind": "settled"})


func _takeoff() -> void:
	air = true
	air_t = 0.0
	height = maxf(y, 0.0)
	ld = -y
	ldv = -vy
	if seat:
		seat = false
		stage = "up"
		tuck_t = 0.0
		tuck_dur = 0.5
	events.append({"kind": "takeoff", "vy": vy})


func _land() -> void:
	var impact := -vy
	var peak := height
	y = -ld
	air = false
	# the webbing was moving too: share momentum, and lose some to the impact
	vy = (vy + 0.3 * -ldv) / 1.3 * 0.93
	_low_hops = _low_hops + 1 if peak < LAST_HOP and tuck == "" else 0
	if _low_hops >= LAST_HOPS:
		vy *= LAST_HOP_KEEPS
	ld = -y
	ldv = -vy
	load = clampf(impact / 80.0, 0.0, 1.0)
	var done := ""
	if mounting:
		mounting = false
		done = "jump_mount"
	match tuck:
		"jump_turn":
			facing = -facing
			done = "jump_turn"
			tuck = ""
			stage = ""
		"grab":
			done = "grab"
			tuck = ""
			stage = ""
		"butt_bounce":
			if stage == "tuck":
				stage = "seat"
				seat = true
			elif stage == "up":
				done = tuck
				tuck = ""
				stage = ""
	if impact >= MIN_IMPACT:
		events.append({"kind": "land", "impact": impact, "height": peak, "seat": seat, "trick": tuck})
	if done != "":
		events.append({"kind": "trick_done", "id": done})


## One more trick in the chain: returns the points multiplier (at most
## [constant COMBO_MAX]).
func bump_combo() -> float:
	combo = combo + 1 if combo_t > 0.0 and combo > 0 else 1
	combo_t = COMBO_WINDOW
	return minf(1.0 + 0.5 * float(combo - 1), COMBO_MAX)


func take_events() -> Array[Dictionary]:
	var out := events
	events = []
	return out
