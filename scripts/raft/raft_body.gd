class_name RaftBody
extends RefCounted
## How a raft goes down the river, whoever is in it: it takes on the current's
## pace, paddle strokes shove it through the water, and it swings about,
## bumps off rocks and other rafts and slides up onto sand. Places are in the
## Valley's one frame, like the river's (River, RiverChart).

## How quickly the water carries it along (the share of the difference it
## takes on each second).
const GRIP := 1.5
## How fast paddling takes it through the water, px a second: easy, and hard.
const PACE_EASY := 52.0
const PACE_HARD := 88.0
## Seconds from one stroke to the next, easy and hard, and the part of it the
## blades are in the water.
const STROKE_EASY := 0.72
const STROKE_HARD := 0.46
const PULL := 0.5
## The hull is three circles in a row: their radius, and how far apart they are.
const HULL_R := 17.0
const HULL_AHEAD := 25.0
## It's a bag of air: jammed, with the river pushing, it squeezes down to this
## and slips through.
const SQUEEZED := 9.0
## The picture lays the ground down a little: depth on screen is this much of
## what it is on the ground.
const FLAT := 0.86
## How far up onto sand the bow slides before it stops.
const UP_SAND := 15.0
## How hard the crew can turn it (radians a second a second), and how quickly
## the water stops a turn.
const TURN := 5.2
const TURN_DRAG := 2.6
## Pushing further than this off the bow, they back-paddle instead of turning.
const BACK := deg_to_rad(118.0)

var at := Vector2.ZERO
var velocity := Vector2.ZERO
## Which way the bow points on the ground, and how fast it's turning.
var heading := PI
var spin := 0.0
## How far through a stroke they are, 0 to 1 (the blades go in at 0), or below
## 0 with the paddles resting.
var stroke := -1.0
## Paddling backwards.
var backing := false
## How much of it sits on sand or gravel, 0 afloat to 1.
var aground := 0.0
## What is under it when it is: true for a gravel bar in midstream.
var on_bar := false
## The current under it, px a second.
var water := Vector2.ZERO
## Held where it is: pulled up on a beach.
var beached := false
## How far it is squeezed, jammed between things with the river behind it.
var squeeze := 0.0
## What it hit this tick: [River.Kind, or -1 for the bank and -2 for another
## raft; how hard, px a second; where].
var bumps: Array = []
## The other rafts out today, to bump into.
var others: Array[RaftBody] = []

var _near: Array[River.Snag] = []
var _near_at := Vector2.INF
var _drift := 0.0
## Seconds left of a shove off the ground (see [method shove_off]).
var _shoved := 0.0


## The bow's way on screen.
func ahead() -> Vector2:
	return Vector2(cos(heading), sin(heading) * FLAT)


func bow() -> Vector2:
	return at + ahead() * (HULL_AHEAD + HULL_R)


## One tick: [param push] is which way they want to go (up to 1 long, zero to
## drift), [param hard] whether they dig in.
func tick(delta: float, push: Vector2, hard: bool) -> void:
	bumps.clear()
	if beached:
		velocity = Vector2.ZERO
		spin = 0.0
		stroke = -1.0
		return
	if _near_at.distance_squared_to(at) > 48.0 * 48.0:
		_near_at = at
		_near.assign(River.snags().filter(func(snag: River.Snag) -> bool:
			return snag.nearest(at).distance_to(at) < 220.0 + snag.r))
	var way := ahead()
	var usual := River.pace()
	var front := River.current(at + way * HULL_AHEAD, _near, usual)
	var back := River.current(at - way * HULL_AHEAD, _near, usual)
	water = (front + back + River.current(at, _near, usual)) / 3.0
	var shove := _paddle(delta, push, hard)
	# aground, the ground holds it and the water pulls less
	var held := aground * (0.35 if push != Vector2.ZERO else 1.0) if _shoved <= 0.0 else 0.0
	velocity += (water * (1.0 - held) - velocity) * minf(GRIP * delta, 1.0)
	velocity += shove * delta
	velocity *= exp(-held * 5.0 * delta)
	_swing(delta, push, front - back, held)
	at += velocity * delta
	heading = wrapf(heading + spin * delta, -PI, PI)
	var jammed := velocity.length() < usual * 0.3 and aground < 0.05
	squeeze = clampf(squeeze + delta * (0.6 if jammed else -0.8), 0.0, 1.0)
	_shoved = maxf(_shoved - delta, 0.0)
	_touch()


## Someone hops out and shoves it off the sand or the gravel: it slides out
## into the river, and nothing holds it for a moment.
func shove_off() -> void:
	beached = false
	_shoved = 1.6
	aground = 0.0
	var out := RiverChart.off_bank(at)
	if on_bar or out == Vector2.ZERO:
		# along the channel, to the side it's nearest
		out = (Vector2(at.x - 70.0, River.lane(at.x - 70.0)) - at).normalized()
	velocity = out * 74.0


## Half the hull's width as it is now.
func _hull() -> float:
	return lerpf(HULL_R, SQUEEZED, smoothstep(0.3, 1.0, squeeze))


## The strokes: a push while the blades are in the water. Returns its
## acceleration.
func _paddle(delta: float, push: Vector2, hard: bool) -> Vector2:
	var want := push.limit_length()
	if want.length() < 0.15:
		if stroke >= 0.0:
			# lift the blades out and rest
			stroke += delta / STROKE_EASY
			if stroke >= 1.0:
				stroke = -1.0
		return Vector2.ZERO
	var every := STROKE_HARD if hard else STROKE_EASY
	stroke = 0.0 if stroke < 0.0 else fposmod(stroke + delta / every, 1.0)
	if stroke > PULL:
		return Vector2.ZERO
	# as much in all as the pace asks for, in one swell a stroke
	var top := (PACE_HARD if hard else PACE_EASY) * GRIP
	var swell := sin(stroke / PULL * PI) * (PI / 2.0) / PULL
	# they have the most purchase along the raft
	var along := absf(want.normalized().dot(ahead().normalized()))
	return want * top * swell * lerpf(0.72, 1.0, along)


## Turns it: toward where they're paddling, or with the water when drifting.
func _swing(delta: float, push: Vector2, shear: Vector2, held: float) -> void:
	# the bow and the stern in different water
	var drifting := ahead().cross(shear) / (HULL_AHEAD * 2.0) * 1.4
	_drift += delta
	drifting += sin(_drift * 0.43) * 0.10 + sin(_drift * 0.171 + 2.0) * 0.08
	if push.length() >= 0.15:
		var off := wrapf(Vector2(push.x, push.y / FLAT).angle() - heading, -PI, PI)
		backing = absf(off) > (BACK - 0.35 if backing else BACK)
		if backing:
			off = wrapf(off + PI, -PI, PI)
		spin += clampf(off * 1.8, -1.0, 1.0) * TURN * delta
		drifting *= 0.3
	else:
		backing = false
	spin += (drifting * (1.0 - held) - spin) * minf((TURN_DRAG + held * 6.0) * delta, 1.0)


## Keeps the hull out of the banks, the rocks and the other rafts.
func _touch() -> void:
	var ground := 0.0
	var hull := _hull()
	on_bar = false
	for i in 3:
		var arm := ahead() * HULL_AHEAD * float(1 - i)
		var p := at + arm
		# the bank
		var room := RiverChart.to_bank(p)
		if room < hull:
			var sandy := RiverChart.sand(p) > 0.4
			var give := UP_SAND if sandy else 0.0
			if sandy:
				ground = maxf(ground, clampf((hull - room) / UP_SAND, 0.0, 1.0))
			if room < hull - give:
				_shove_off(arm, RiverChart.off_bank(p), hull - give - room, 0.05 if sandy else 0.25, -1, p)
		for snag in _near:
			var spot := snag.nearest(p)
			var off := (p - spot) / Vector2(1.0, FLAT)
			var gap := off.length() - snag.r
			if snag.kind == River.Kind.BAR:
				if gap < 0.0:
					ground = maxf(ground, clampf(-gap / maxf(snag.r, 1.0) * 1.5, 0.0, 1.0))
					on_bar = true
				continue
			if gap < hull:
				var bounce := 0.1 if snag.kind == River.Kind.LOG else 0.35
				_shove_off(arm, off.normalized(), hull - gap, bounce, snag.kind, spot)
	for other in others:
		if other == self or other.at.distance_squared_to(at) > 110.0 * 110.0:
			continue
		for i in 3:
			for k in 3:
				var arm := ahead() * HULL_AHEAD * float(1 - i)
				var spot := other.at + other.ahead() * HULL_AHEAD * float(1 - k)
				var off := (at + arm - spot) / Vector2(1.0, FLAT)
				var gap := off.length() - HULL_R * 2.0
				if gap < 0.0:
					_bump_raft(other, arm, off.normalized(), -gap, spot)
	aground = move_toward(aground, ground, 0.08)


## Pushes the hull [param by] px out of something along [param out], and takes
## away the speed it went in with. [param arm] is where on the raft it touched.
func _shove_off(arm: Vector2, out: Vector2, by: float, bounce: float, what: int, where: Vector2) -> void:
	at += out * by * 0.6
	var into := -velocity.dot(out)
	spin += arm.cross(out) * clampf(by, 0.0, 6.0) * 0.0022
	if into <= 0.0:
		return
	velocity += out * into * (1.0 + bounce)
	spin += arm.cross(out) * into * 0.0011
	if into > 6.0:
		bumps.append([what, into, where])


func _bump_raft(other: RaftBody, arm: Vector2, out: Vector2, by: float, where: Vector2) -> void:
	at += out * by * 0.3
	if not other.beached:
		other.at -= out * by * 0.3
	var into := -(velocity - other.velocity).dot(out)
	if into <= 0.0:
		return
	velocity += out * into * 0.75
	spin += arm.cross(out) * into * 0.0008
	if not other.beached:
		other.velocity -= out * into * 0.75
		other.spin -= (where - other.at).cross(out) * into * 0.0008
	if into > 6.0:
		bumps.append([-2, into, where])


## Which way to paddle to keep to the channel, or zero where drifting will do:
## how a raft nobody at the keys is steering goes down. [param off] is how far
## to one side of it they keep, in px.
func helm(off := 0.0) -> Vector2:
	var here := River.lane(at.x - 40.0)
	var soon := River.lane(at.x - 130.0)
	var want := here if absf(here - at.y) > 14.0 else soon
	var aim := Vector2(-90.0, want + off - at.y)
	if absf(aim.y) < 10.0 and velocity.length() > River.pace() * 0.4:
		return Vector2.ZERO
	return aim.normalized()
