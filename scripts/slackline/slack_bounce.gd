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
## In the air a trick can be started: a jump 180 (turn in the air), a butt
## bounce (tuck, land sitting, rebound, stand) or a chest bounce (land face-down
## on the line). On the line a surf sways the webbing side to side. Tricks that
## land inside [constant COMBO_WINDOW] of the last chain into a combo.
##
## What the line drawing wants: [member ld] (the dip under the walker, negative
## when it springs above rest), [member swing] (sideways px of a surf), [member load]
## (0..1 weight of the last landing, fading fast) and [member vy].

## The most a chain of tricks multiplies their points by.
const COMBO_MOST := 2.5
## A hop lower than this (px) dies away when it lands.
const DYING_HOP := 4.0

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
const MIN_AIR := {"jump_turn": 0.30, "butt_bounce": 0.24, "chest_bounce": 0.26}
const COMBO_WINDOW := 4.5
const SURF_TIME := 2.4
const SURF_W := TAU / 0.9
## Sideways px of the line at the top of a surf, and how hard it shoves the lean.
const SURF_PX := 5.0
const SURF_FORCE := 3.2
## Landings quieter than this don't count as a bounce.
const MIN_IMPACT := 12.0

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
var swing := 0.0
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
## You pumped since the last landing, so the next one keeps its spring.
var _pumped := false
## The air or seat trick in progress ("" none), its stage and clock.
var tuck := ""
var stage := ""
var tuck_t := 0.0
var tuck_dur := 0.3
## Landing in a seat or on the chest: the body is on the line, not the feet.
var seat := false
var surf_t := -1.0
var mounting := false
## Events since the state last asked: {"kind": "bounce_start"|"takeoff"|"land"|
## "settled"|"trick_done"|"too_low", ...}.
var events: Array[Dictionary] = []

var _t := 0.0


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
	_pumped = true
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


func surfing() -> bool:
	return surf_t >= 0.0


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
		_pumped = true
	return q


## Starts a trick in the air ("jump_turn", "butt_bounce", "chest_bounce").
## False if you're not high enough (an event says so).
func air_trick(id: String) -> bool:
	if not active or not air or tuck != "" or surfing():
		return false
	var rest := maxf(y + ld, 0.0)
	var t_left := (vy + sqrt(vy * vy + 2.0 * G * rest)) / G
	if t_left < float(MIN_AIR.get(id, 0.25)):
		events.append({"kind": "too_low", "id": id})
		return false
	tuck = id
	stage = "tuck" if id != "jump_turn" else "turn"
	tuck_t = 0.0
	tuck_dur = t_left
	return true


## Starts a surf (needs to be on the line, bouncing or not).
func start_surf() -> bool:
	if air or tuck != "" or surfing() or mounting:
		return false
	if not active:
		active = true
		vy = 0.0
		y = 0.0
	surf_t = 0.0
	return true


## The sideways shove a surf gives the lean right now (acceleration).
func surf_force() -> float:
	if not surfing():
		return 0.0
	return SURF_FORCE * _surf_env() * cos(SURF_W * surf_t)


func _surf_env() -> float:
	return minf(1.0, surf_t * 2.0) * minf(1.0, (SURF_TIME - surf_t) * 2.0)


## Drops a trick that went wrong (the lean got away from you).
func abort_trick() -> void:
	tuck = ""
	stage = ""
	seat = false
	mounting = false
	surf_t = -1.0
	swing = 0.0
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
	if surfing():
		surf_t += delta
		swing = SURF_PX * _surf_env() * sin(SURF_W * surf_t)
		if surf_t >= SURF_TIME:
			surf_t = -1.0
			swing = 0.0
			events.append({"kind": "trick_done", "id": "surf"})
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
	elif tuck == "" and not surfing() and absf(y) < 0.4 and absf(vy) < 8.0:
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
		"butt_bounce", "chest_bounce":
			if stage == "tuck":
				stage = "seat"
				seat = true
			elif stage == "up":
				done = tuck
				tuck = ""
				stage = ""
	if impact >= MIN_IMPACT:
		events.append({"kind": "land", "impact": impact, "height": peak, "seat": seat, "trick": tuck})
	# The webbing's own ringing can feed a tiny hop for ever, and you can't walk
	# while it does: one too small to see, and not pumped, dies on landing.
	if tuck == "" and not seat and peak < DYING_HOP and not _pumped:
		vy *= 0.4
		ldv = -vy
	_pumped = false
	if done != "":
		events.append({"kind": "trick_done", "id": done})


## One more trick in the chain: returns the points multiplier.
func bump_combo() -> float:
	combo = combo + 1 if combo_t > 0.0 and combo > 0 else 1
	combo_t = COMBO_WINDOW
	return minf(1.0 + 0.5 * float(combo - 1), COMBO_MOST)


func take_events() -> Array[Dictionary]:
	var out := events
	events = []
	return out
