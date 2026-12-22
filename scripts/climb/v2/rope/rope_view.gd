class_name RopeView
extends RefCounted
## Draws the lead rope and everything it runs through on the wall: quickdraws,
## the long slings and the carabiners, from the belay up to your knot. The
## climber draws it each frame, behind the body. It reads the session and
## keeps only how each sling hangs, eased, so a sling swings over as you
## climb past it instead of jumping.
##
## A sling leans toward the straight line between the pieces either side of
## it. That lean is the whole reason to extend: on a short draw you see the
## rope bend at the piece, on a long sling you see it run straight.

const DRAW_COLOR := Color("e8743a")
const SLING_COLOR := Color("3f92dc")
const STEEL := Color("d5d7d8")
## The rope's weight on screen, pixels. Truer than this it would be a hair.
const ROPE_W := 3.0
## Pixels above and below the climber the rope is worth detailing.
const DETAIL_PX := 420.0
const LEAN_MAX := 1.25
const LEAN_RATE := 7.0
const TUG_S := 0.9

## Set by the climber each frame: where the rope comes from (your partner's
## belt and hand; empty = the belay), the spots of pieces about to rip in a
## fall (it still runs through them), and whether you're in the air.
var feed: Array[Vector2] = []
var ripping: Array[Vector2] = []
var in_the_air := false

## piece id -> lean from straight down, radians (+ right).
var _lean := {}
## piece id -> seconds since the rope tugged it.
var _tugs := {}
var _last_time := -1.0


func reset() -> void:
	_lean.clear()
	_tugs.clear()


func tugged(piece_id: String) -> void:
	_tugs[piece_id] = 0.0


## Where the rope runs through [param p] as drawn (metres).
func rope_at(p: V2Piece, sling := -1.0) -> Vector2:
	var length := p.sling_m if sling < 0.0 else sling
	var a := float(_lean.get(p.id, 0.0))
	return p.pos + Vector2(sin(a), -cos(a)) * length


## One frame. [param c] draws in world pixels; [param tie] is the knot and
## [param hand] the hand on the rope (Vector2.INF for none), both metres;
## [param whip] is 1 at rest, 0 snapped taut by a catch.
func draw(c: CanvasItem, session: ClimbSession, tie: Vector2, hand: Vector2, whip: float, time: float, ramp: PackedColorArray, tint: Color) -> void:
	var dt := clampf(time - _last_time, 0.0, 0.1) if _last_time >= 0.0 else 1.0
	_last_time = time
	var pieces: Array[V2Piece] = []
	for id in session.rope.clipped:
		var p := session.piece(id)
		if p and not p.popped:
			pieces.append(p)
	_ease_leans(session, pieces, tie, dt)
	var hanging := session.pose != null and session.pose.tags.has("hang")
	var pts: Array[Vector2] = [session.wall.start]
	var extra: Array[float] = []
	if not feed.is_empty():
		pts.assign(feed)
		if feed.size() > 1:
			extra.append(0.004)
	var first := extra.size()
	for p in pieces:
		pts.append(rope_at(p))
		extra.append(0.004 if hanging else (0.025 if extra.size() == first else 0.012))
	for at in ripping:
		pts.append(at)
		extra.append(0.012)
	var slack := maxf(session.rope.slack_m, 0.0)
	if hand != Vector2.INF:
		pts.append(hand)
		extra.append(0.03)
		pts.append(tie)
		extra.append(maxf(slack, 0.12))
	else:
		pts.append(tie)
		extra.append(0.25 if in_the_air else (0.004 if hanging else slack + 0.06))
	var line := PackedVector2Array()
	for i in pts.size() - 1:
		var seg := _sag(pts[i], pts[i + 1], extra[i] * maxf(whip, 0.0), i == pts.size() - 2, time)
		if i > 0:
			seg.remove_at(0)
		line.append_array(seg)
	for p: V2Piece in pieces:
		_hanging(c, session, p, p.sling_m, tint)
	# The draw you've just hung, waiting for the rope.
	var pulling := session.piece(session.rope.pulling_for) if session.rope.pulling_for != "" else null
	if pulling and not pulling.clipped:
		var hang: Variant = session.notes.get(&"rope", {}).get("hang", {})
		var long := bool((hang as Dictionary).get("long", false)) if hang is Dictionary else false
		_lean[pulling.id] = 0.0
		_hanging(c, session, pulling, 0.6 if long else (0.12 if pulling.fixed else 0.15), tint)
	_rope(c, line, ClimberView.px(tie), ramp, tint)
	# The gate side of each carabiner sits over the rope it holds.
	for p: V2Piece in pieces:
		_gate(c, ClimberView.px(rope_at(p)), _gate_side(session, p), p.back_clipped, tint)


func _ease_leans(session: ClimbSession, pieces: Array[V2Piece], tie: Vector2, dt: float) -> void:
	var k := 1.0 - exp(-LEAN_RATE * dt)
	for i in pieces.size():
		var p := pieces[i]
		var before := pieces[i - 1].pos if i > 0 else session.wall.start
		var after := pieces[i + 1].pos if i + 1 < pieces.size() else tie
		var want := 0.0
		if after.y > p.pos.y - p.sling_m:
			var near := Geometry2D.get_closest_point_to_segment(p.pos, before, after)
			want = clampf(asin(clampf((near.x - p.pos.x) / maxf(p.sling_m, 0.05), -1.0, 1.0)), -LEAN_MAX, LEAN_MAX)
		_lean[p.id] = lerpf(float(_lean.get(p.id, 0.0)), want, k)
		if _tugs.has(p.id):
			_tugs[p.id] = float(_tugs[p.id]) + dt
			var t := float(_tugs[p.id])
			if t > TUG_S:
				_tugs.erase(p.id)
			else:
				_lean[p.id] = float(_lean[p.id]) + sin(t * 24.0) * 0.12 * (1.0 - t / TUG_S)


## Where a draw or sling clips to [param p], world pixels.
static func eye_px(p: V2Piece) -> Vector2:
	var at := ClimberView.px(p.pos)
	if p.fixed:
		return at + Vector2(0, 2)
	match p.kind:
		&"cam", &"nut":
			return at + Vector2(0, 13)
		&"sling":
			return at + Vector2(0, 11)
	return at


func _hanging(c: CanvasItem, session: ClimbSession, p: V2Piece, sling: float, tint: Color) -> void:
	if p.kind == &"anchor":
		return
	var eye := eye_px(p)
	var at := ClimberView.px(rope_at(p, sling))
	if at.distance_to(eye) > 5.0:
		if sling > 0.3:
			GearArt.webbing(c, eye, at - Vector2(0, 5), 2.0, SLING_COLOR * tint)
		elif p.fixed:
			GearArt.webbing(c, eye + Vector2(0, 2), at - Vector2(0, 5), 3.0, DRAW_COLOR * tint)
		elif p.kind != &"sling":
			# Its own short sling, drawn over by the rope.
			var item := session.rack.item(p.gear_id) if session.rack else {}
			GearArt.webbing(c, eye, at, 2.0, (GearArt.item_color(item) if p.kind == &"cam" and item.has("color") else STEEL.darkened(0.3)) * tint)
	if p.fixed or sling > 0.3:
		c.draw_arc(eye, 2.5, 0.0, TAU, 8, STEEL.darkened(0.2) * tint, 1.0)
	c.draw_arc(at - Vector2(0, 1), 4.0, 0.0, TAU, 12, STEEL.darkened(0.55) * tint, 3.0)
	c.draw_arc(at - Vector2(0, 1), 4.0, 0.0, TAU, 12, STEEL * tint, 1.5)


func _gate_side(session: ClimbSession, p: V2Piece) -> int:
	var gates: Variant = session.notes.get(&"rope", {}).get("gates", {})
	var side := int((gates as Dictionary).get(p.id, 1)) if gates is Dictionary else 1
	return side if side != 0 else 1


## The gate: a dark bar on its side; a back-clipped one sits open on the rope.
func _gate(c: CanvasItem, at: Vector2, side: int, back: bool, tint: Color) -> void:
	var x := at.x + side * 4.0
	if back:
		c.draw_line(Vector2(x, at.y + 2), Vector2(at.x, at.y - 3), Color("2a2a32") * tint, 2.0)
	else:
		c.draw_line(Vector2(x, at.y - 4), Vector2(x, at.y + 2), Color("2a2a32") * tint, 2.0)


## The rope: a soft shadow on the rock, a dark edge, the sheath, and the
## lighter fleck woven into it.
func _rope(c: CanvasItem, line: PackedVector2Array, near: Vector2, ramp: PackedColorArray, tint: Color) -> void:
	if line.size() < 2:
		return
	var shadow := line.duplicate()
	for i in shadow.size():
		shadow[i] += Vector2(3, 3)
	c.draw_polyline(shadow, Color(0.05, 0.04, 0.08, 0.28), ROPE_W)
	c.draw_polyline(line, ramp[ClimberStyle.OUTLINE] * tint, ROPE_W + 1.0)
	c.draw_polyline(line, ramp[ClimberStyle.BASE] * tint, ROPE_W - 1.0)
	var flecks := PackedVector2Array()
	var run := 0.0
	for i in line.size() - 1:
		var a := line[i]
		var b := line[i + 1]
		var length := a.distance_to(b)
		if length < 0.01:
			continue
		if absf(a.y - near.y) < DETAIL_PX:
			var t := fposmod(-run, 7.0)
			while t < length:
				flecks.append(a.lerp(b, t / length))
				flecks.append(a.lerp(b, minf(1.0, (t + 2.0) / length)))
				t += 7.0
		run += length
	if flecks.size() >= 2:
		c.draw_multiline(flecks, ramp[ClimberStyle.HI] * tint, 1.0)


## A rope segment from [param a] to [param b] (metres) with [param extra]
## metres more rope than the straight line, hanging under gravity (a parabola
## close enough to a catenary), as world pixels.
func _sag(a: Vector2, b: Vector2, extra: float, last: bool, time: float) -> PackedVector2Array:
	var d := b - a
	var length := d.length()
	var out := PackedVector2Array()
	var n := clampi(int(length / 0.12), 2, 48)
	var depth := sqrt(3.0 * maxf(length, 0.05) * maxf(extra, 0.0) / 8.0)
	depth = minf(depth, 4.0)
	var dir := d / length if length > 0.001 else Vector2.DOWN
	var perp := Vector2(1, 0) if absf(dir.y) > 0.7 else Vector2(-dir.y, dir.x)
	var side := absf(dir.y) * 0.55
	var sway := sin(time * 1.1 + a.x) * 0.012 * (1.0 if last else 0.4)
	for i in n + 1:
		var t := float(i) / n
		var bow := 4.0 * t * (1.0 - t)
		var p := a.lerp(b, t) + Vector2(0, -depth * bow) + perp * (depth * side + sway) * bow
		out.append(ClimberView.px(p))
	return out
