class_name ClimberPainter
extends RefCounted
## Draws a solved ClimberRig onto a CanvasItem (the climber's bake canvas),
## seen from behind as the camera sees a climber on the wall, in the game's
## people style: the ramps of the walking sheets (ClimberStyle), a dark ink
## outline, a shade away from the sun, a base and a light toward it, with the
## clothes, hair, hat, harness and shoes the player wears. Polygons have no
## anti-aliasing, so at the bake's fixed density every edge lands on whole
## texels like painted pixel art.
##
## Painted back to front: the far arm and leg (when turned side-on), the near
## legs, the torso with shirt, harness, rack and chalk bag, the near arms,
## then the head. An arm or a leg is one tapered shape ([method _tube]) with
## one outline, not a chain of parts. Turn the head far enough and the face
## comes round in profile ([method _head]).
##
## On snow and ice ([member ice]) the hands wear gloves and hold ice axes, the
## pick on the hold and the hand down the shaft (ClimberRig.tool), and the
## feet wear boots with crampons.
##
## Hands are the back of the hand on the hold, its fingers set by the hold;
## there are no close-ups of fingers gripping.

const L = preload("res://scripts/climb/v2/art/climber_style.gd")
## The light comes from the upper left (texel space: y down).
const LIGHT_DIR := Vector2(-0.6, -0.8)

## Texels per metre and where the rig's hips land on the canvas.
var k := 120.0
var origin := Vector2.ZERO
## The rig's hips (wall metres): every point is placed relative to them.
var hip := Vector2.ZERO
## A hand closer than this to the spine (metres across the back) is in front
## of the body, so its arm is painted under the torso.
const TUCK_HALF := 0.17
## ...and this far above the crown still counts (the hat covers it).
const TUCK_OVER_HEAD := 0.15
## The head as drawn: a little bigger than the rig's, like the game's people.
const HEAD := ClimberRig.HEAD_R * 1.1
## How far above a hand on an ice axe its pick bites, metres.
const TOOL_M := 0.26
## How far round the face comes for a full turn of the head, radians.
const FACE_TURN := 2.35
## Outline width, texels.
var ol := 1.0
## Single-tone silhouette for the ghost (white fill, dark outline).
var ghost := false
var style: ClimberStyle
## Current light direction in texel space (synced from ClimbLookLive.sun_at).
var light_dir := LIGHT_DIR

## Per-drawing extras, set by the climber view before [method paint]:
## lh/rh/lf/rf -> what the limb is doing (V2Limb kind).
var kinds := {}
## lh/rh/lf/rf -> the hold kind under it (V2Hold.KINDS) or &"".
var holds := {}
## lh/rh -> chalk on the fingers, 0..1.
var chalk := {&"lh": 0.6, &"rh": 0.6}
## What hangs on the harness: cams (Array of Color), draws, nuts, slings.
var rack := {"cams": [], "draws": 0, "nuts": 0, "slings": 0}
## Dangling things swing by this (metres; secondary motion from the hips).
var swing := Vector2.ZERO
## A dark sweat patch on the back, 0..1.
var sweat := 0.0
## The forearms flush a little with pump, 0..1.
var flush := 0.0
## Ghost only: limbs drawn as wrong (the crux wants the other hand).
var warn := {}
## The color of a piece in the gear hand (placing), or transparent.
var held_piece := Color(0, 0, 0, 0)
## False on a boulder problem: no harness or leg loops, just the chalk bag.
var roped := true
## On snow and ice: gloves, axes, boots and crampons.
var ice := false

## A 16-sided disc as loose triangles.
static var _unit := PackedVector2Array()
## 0, 1, 2, 3...: the corners below are loose triangles, already in order.
static var _count := PackedInt32Array()

var _c: CanvasItem
## Everything painted so far as triangles, three corners each. A body is some
## 500 shapes; handed over one at a time each was a draw call of its own.
var _corners := PackedVector2Array()
var _colors := PackedColorArray()
var _r: ClimberRig
## What the ghost fills with (white, or red on a limb marked wrong).
var _ghost_fill := Color.WHITE
## The head's frame while it's painted: center, its x and y (texels per
## head radius) and the side the face is on.
var _hc := Vector2.ZERO
var _hx := Vector2.RIGHT
var _hy := Vector2.UP
var _side_sign := 1.0


## Texel position of wall point [param p].
func t(p: Vector2) -> Vector2:
	return origin + Vector2(p.x - hip.x, hip.y - p.y) * k


## Metres to texels, never thinner than one texel.
func m(v: float) -> float:
	return maxf(v * k, 1.0)


func paint(canvas: CanvasItem, rig: ClimberRig) -> void:
	_c = canvas
	_r = rig
	if style == null:
		style = ClimberStyle.current()
	var far_side := signf(rig.twist) if absf(rig.twist) > 0.3 else 0.0
	var far_arm: StringName = &"rh" if far_side > 0 else &"lh"
	var far_leg: StringName = &"rf" if far_side > 0 else &"lf"
	if far_side != 0.0:
		_arm(far_arm, true)
		_leg(far_leg, true)
		_leg(&"lf" if far_leg == &"rf" else &"rf", false)
	else:
		_leg(&"lf", false)
		_leg(&"rf", false)
	# A hand on rock in front of the chest or face is hidden by the body (we
	# look from behind): that arm goes under the torso, so only its elbow
	# shows past the ribs instead of a hand laid over the back of the head.
	var near_arms: Array[StringName] = [&"lh", &"rh"]
	if far_side != 0.0:
		near_arms = [&"lh" if far_arm == &"rh" else &"rh"]
	var over: Array[StringName] = []
	for l in near_arms:
		if tucked(rig, l):
			_arm(l, false)
		else:
			over.append(l)
	_torso()
	for l in over:
		_arm(l, false, true)
	_head()
	_flush()
	_c = null
	_r = null


## True if limb [param l]'s hand sits in front of the climber's own chest,
## neck or head (inside the back's outline as seen from behind).
static func tucked(rig: ClimberRig, l: StringName) -> bool:
	var d: Vector2 = (rig.tip[l] as Vector2) - rig.hip
	var across := Vector2(rig.up.y, -rig.up.x)
	var x := d.dot(across)
	var y := d.dot(rig.up)
	# Reaching across, the arm passes between the chest and the rock.
	if x * float(ClimberRig.SIDE[l]) < -0.05 and y > 0.1 and y < ClimbV2.TORSO_M + ClimberRig.HEAD_R * 2.0:
		return true
	return absf(x) < TUCK_HALF and y > 0.1 and y < ClimbV2.TORSO_M + ClimberRig.NECK + ClimberRig.HEAD_R * 2.0 + TUCK_OVER_HEAD


# ---------------------------------------------------------------- primitives

## Hands what has been collected to the canvas as one draw.
func _flush() -> void:
	if _corners.is_empty():
		return
	while _count.size() < _corners.size():
		_count.append(_count.size())
	RenderingServer.canvas_item_add_triangle_array(_c.get_canvas_item(), _count.slice(0, _corners.size()), _corners, _colors)
	_corners = PackedVector2Array()
	_colors = PackedColorArray()


## The canvas itself, for the few things drawn without collecting them.
func _plain() -> CanvasItem:
	_flush()
	return _c


## Collects triangles, all one color.
func _add(corners: PackedVector2Array, col: Color) -> void:
	var cols := PackedColorArray()
	cols.resize(corners.size())
	cols.fill(col)
	_corners.append_array(corners)
	_colors.append_array(cols)


## draw_line and draw_rect, collected.
func _line(from: Vector2, to: Vector2, col: Color, width: float) -> void:
	var n := (from - to).orthogonal().normalized() * width * 0.5
	_add(PackedVector2Array([from + n, from - n, to - n, from + n, to - n, to + n]), col)


func _rect(rect: Rect2, col: Color) -> void:
	var a := rect.position
	var b := rect.end
	_add(PackedVector2Array([a, Vector2(b.x, a.y), b, a, b, Vector2(a.x, b.y)]), col)


## A filled circle, in few enough sides for its size.
func _disc(at: Vector2, r: float, col: Color) -> void:
	if r > 14.0:
		_plain().draw_circle(at, r, col)
		return
	if _unit.is_empty():
		for i in range(2, 16):
			for j: int in [0, i - 1, i]:
				_unit.append(Vector2.from_angle(TAU * j / 16.0))
	_add(Transform2D(Vector2(r, 0), Vector2(0, r), at) * _unit, col)


## A tapered capsule from a (radius ra) to b (radius rb), in texels.
func _caps(a: Vector2, b: Vector2, ra: float, rb: float, col: Color) -> void:
	var d := b - a
	var len := d.length()
	if len < 0.5:
		_disc(a, maxf(ra, rb), col)
		return
	var n := Vector2(-d.y, d.x) / len
	_add(PackedVector2Array([a + n * ra, b + n * rb, b - n * rb, a + n * ra, b - n * rb, a - n * ra]), col)
	_disc(a, ra, col)
	_disc(b, rb, col)


func _chain(pts: PackedVector2Array, rs: PackedFloat32Array, shift: Vector2, grow: float, scale: float, col: Color) -> void:
	for i in pts.size() - 1:
		_caps(pts[i] + shift * rs[i], pts[i + 1] + shift * rs[i + 1], rs[i] * scale + grow, rs[i + 1] * scale + grow, col)


## A limb through [param pts] (texels) as one shape, [param rs] its half
## widths: outlined once, shaded, with a base and a light toward the sun.
func _tube(pts: PackedVector2Array, rs: PackedFloat32Array, ramp: PackedColorArray, outline := true) -> void:
	if outline:
		_chain(pts, rs, Vector2.ZERO, ol, 1.0, ramp[L.OUTLINE])
	if ghost:
		_chain(pts, rs, Vector2.ZERO, 0.0, 1.0, _ghost_fill)
		return
	_chain(pts, rs, Vector2.ZERO, 0.0, 1.0, ramp[L.SHADE])
	_chain(pts, rs, light_dir * 0.24, 0.0, 0.78, ramp[L.BASE])
	if rs[0] >= 2.5:
		_chain(pts, rs, light_dir * 0.56, 0.0, 0.28, ramp[L.LIGHT])


## Points [param at] (shares of the way) along a to b, for a tube.
static func _along(a: Vector2, b: Vector2, at: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for s: float in at:
		out.append(a.lerp(b, s))
	return out


## A line across a limb running along [param dir] at [param p]: a cuff, a
## stripe, a strap.
func _ring(p: Vector2, dir: Vector2, r: float, col: Color, w: float) -> void:
	var n := Vector2(-dir.y, dir.x)
	_line(p - n * r, p + n * r, col, w)


## Drops consecutive duplicate points and falls back to convex hull if folded.
func _sanitize(points: PackedVector2Array) -> PackedVector2Array:
	if points.size() < 3:
		return PackedVector2Array()
	var clean := PackedVector2Array()
	for p in points:
		if clean.is_empty() or clean[clean.size() - 1].distance_squared_to(p) > 0.01:
			clean.append(p)
	if clean.size() >= 2 and clean[0].distance_squared_to(clean[clean.size() - 1]) <= 0.01:
		clean.remove_at(clean.size() - 1)
	if clean.size() < 3:
		return PackedVector2Array()
	if Geometry2D.triangulate_polygon(clean).is_empty():
		# Folded over itself (an extreme twist): its hull is close enough.
		clean = Geometry2D.convex_hull(clean)
		if clean.size() > 1 and clean[0].distance_squared_to(clean[clean.size() - 1]) <= 0.01:
			clean.remove_at(clean.size() - 1)
		if clean.size() < 3 or Geometry2D.triangulate_polygon(clean).is_empty():
			return PackedVector2Array()
	return clean


## Fills [param points].
func _poly(points: PackedVector2Array, col: Color) -> void:
	var tris := Geometry2D.triangulate_polygon(points)
	if tris.is_empty():
		points = _sanitize(points)
		if points.is_empty():
			return
		tris = Geometry2D.triangulate_polygon(points)
	var corners := PackedVector2Array()
	for i in tris:
		corners.append(points[i])
	_add(corners, col)


## [param poly] with an outline round it.
func _outlined(poly: PackedVector2Array, ramp: PackedColorArray, fill := L.BASE) -> void:
	for grown in Geometry2D.offset_polygon(poly, ol, Geometry2D.JOIN_MITER):
		_poly(grown, ramp[L.OUTLINE])
	_poly(poly, _ghost_fill if ghost else ramp[fill])


## [param poly] as a rounded solid: outlined, shaded, the base where the sun
## reaches (moved [param turn] texels toward it), a light along that edge.
func _solid(poly: PackedVector2Array, ramp: PackedColorArray, turn: float, light := true) -> void:
	_outlined(poly, ramp, L.SHADE)
	if ghost:
		return
	_clip(poly, _moved(poly, light_dir * turn), ramp[L.BASE])
	if light:
		for part in Geometry2D.clip_polygons(poly, _moved(poly, -light_dir * maxf(turn * 0.45, 1.0))):
			if not Geometry2D.is_polygon_clockwise(part):
				_poly(part, ramp[L.LIGHT])


static func _moved(poly: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	return Transform2D(0.0, by) * poly


## A closed curve through [param points] (Catmull-Rom, [param steps] a side).
static func _smooth(points: PackedVector2Array, steps := 4) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := points.size()
	for i in n:
		for s in steps:
			out.append(points[i].cubic_interpolate(points[(i + 1) % n], points[(i - 1 + n) % n], points[(i + 2) % n], float(s) / steps))
	return out


func _clip(poly: PackedVector2Array, shape: PackedVector2Array, col: Color) -> void:
	for part in Geometry2D.intersect_polygons(poly, shape):
		_poly(part, col)


## A band across [param poly]: centered on [param at], along [param dir],
## [param w] texels wide.
func _band(poly: PackedVector2Array, at: Vector2, dir: Vector2, w: float, col: Color) -> void:
	var a := dir.normalized()
	var n := Vector2(-a.y, a.x) * w * 0.5
	a *= 300.0
	_clip(poly, PackedVector2Array([at - a - n, at + a - n, at + a + n, at - a + n]), col)


# ---------------------------------------------------------------- torso

func _torso() -> void:
	var r := _r
	var s := style
	var up := r.up
	var across := Vector2(up.y, -up.x)
	var tw := 1.0 - 0.3 * absf(r.twist)
	var w := 0.118 * tw
	_seat(across, up, w)
	var half: Array[Vector2] = []
	var shirt := PackedVector2Array()
	for side: float in [-1.0, 1.0]:
		var sh := r.shoulder_l if side < 0 else r.shoulder_r
		var x := across * side
		half = [
			r.neck - up * 0.012 + x * 0.045,
			r.neck.lerp(sh, 0.45) + up * 0.022,
			sh + up * 0.045 + x * 0.012,
			sh - up * 0.02 + x * 0.036,
			sh - up * 0.13 + x * 0.012,
			(sh - up * 0.25).lerp(r.hip + up * 0.26 + x * w, 0.45) + x * 0.012,
			r.hip + up * 0.17 + x * (w + 0.004),
			r.hip + up * 0.075 + x * (w + 0.014),
		]
		if side < 0:
			for p in half:
				shirt.append(t(p))
		else:
			half.reverse()
			for p in half:
				shirt.append(t(p))
	shirt = _smooth(shirt, 3)
	var cloth := s.shirt2 if s.top_style == "vest" else s.shirt
	_solid(shirt, cloth, m(0.045))
	if ghost:
		return
	_pattern(shirt, up, across)
	# The spine's hollow, the shoulder blades and the folds that gather
	# above the belt and under the arms, drawn in the cloth's own shade.
	var turn := -0.05 * r.twist
	var spine := across * turn
	if s.top_cut != "puffy":
		_line(t(r.chest + spine - up * 0.03), t(r.hip + spine + up * 0.2), cloth[L.SHADE], ol)
		for side: float in [-1.0, 1.0]:
			var x := across * side * tw
			_plain().draw_polyline(PackedVector2Array([
				t(r.chest + spine + x * 0.045 - up * 0.05), t(r.chest + spine + x * 0.06 - up * 0.13),
				t(r.chest + spine + x * 0.115 - up * 0.165)]), cloth[L.SHADE if side * light_dir.x > 0.0 else L.DEEP], ol)
			_line(t(r.hip + up * 0.15 + x * (w + 0.0)), t(r.hip + up * 0.18 + x * 0.05), cloth[L.DEEP], ol)
			_line(t(r.hip + up * 0.2 + x * w), t(r.hip + up * 0.215 + x * 0.075), cloth[L.SHADE], ol)
			var sh := r.shoulder_l if side < 0 else r.shoulder_r
			_line(t(sh - up * 0.13 + x * 0.004), t(sh - up * 0.18 - x * 0.05), cloth[L.DEEP], ol)
	if sweat > 0.15:
		var damp := PackedVector2Array()
		for i in 12:
			var a := TAU * i / 12.0
			damp.append(t(r.chest + spine - up * 0.1 + (across * cos(a) * 0.6 + up * sin(a)) * (0.05 + 0.07 * sweat)))
		_clip(shirt, damp, Color(cloth[L.SHADE], 0.55))
	_collar(across, up)
	_harness(across, up, w)


## The seat of the trousers, or the skirt.
func _seat(across: Vector2, up: Vector2, w: float) -> void:
	var r := _r
	var s := style
	var h_up := (Vector2(0, 1) + up).normalized()
	var h_ac := Vector2(h_up.y, -h_up.x)
	var mid := (r.pelvis_l + r.pelvis_r) * 0.5
	if s.bottom_style == "skirt":
		_skirt(across, up, w)
		return
	var seat := _smooth(PackedVector2Array([
		t(r.hip + up * 0.1 - across * w), t(r.hip + up * 0.1 + across * w),
		t(r.pelvis_r + h_ac * 0.05), t(r.pelvis_r + h_ac * 0.035 - h_up * 0.08),
		t(r.pelvis_r - h_ac * 0.02 - h_up * 0.115), t(mid - h_up * 0.085),
		t(r.pelvis_l + h_ac * 0.02 - h_up * 0.115), t(r.pelvis_l - h_ac * 0.035 - h_up * 0.08),
		t(r.pelvis_l - h_ac * 0.05)]), 3)
	_solid(seat, s.pants, m(0.03), false)
	if ghost:
		return
	# The thighs run into the seat without a line between them.
	for l: StringName in [&"lf", &"rf"]:
		if r.twist != 0.0 and absf(r.twist) > 0.3 and (l == &"rf") == (r.twist > 0.0):
			continue
		var root: Vector2 = r.pelvis_l if l == &"lf" else r.pelvis_r
		var d := ((r.joint[l] as Vector2) - root).normalized()
		_caps(t(root + h_up * 0.02), t(root + d * 0.05), m(0.05), m(0.052), s.pants[L.BASE])
	# The seam and the back pockets.
	_line(t(r.hip + up * 0.05), t(mid - h_up * 0.085), s.pants[L.DEEP], ol)
	for side: float in [-1.0, 1.0]:
		var c := r.hip + h_ac * side * 0.068 * (w / 0.118) - h_up * 0.02
		var pocket := PackedVector2Array([t(c - h_ac * 0.032 + h_up * 0.03), t(c + h_ac * 0.032 + h_up * 0.03),
			t(c + h_ac * 0.03 - h_up * 0.028), t(c - h_up * 0.042), t(c - h_ac * 0.03 - h_up * 0.028), t(c - h_ac * 0.032 + h_up * 0.03)])
		_plain().draw_polyline(pocket, s.pants[L.SHADE], ol)


## A skirt hangs from the belt over the tops of both thighs.
func _skirt(across: Vector2, up: Vector2, w: float) -> void:
	var r := _r
	var points := PackedVector2Array([t(r.hip + up * 0.1 - across * w), t(r.hip + up * 0.1 + across * w)])
	var hems := PackedVector2Array()
	for l: StringName in [&"lf", &"rf"]:
		var root: Vector2 = r.pelvis_l if l == &"lf" else r.pelvis_r
		var knee: Vector2 = r.joint[l]
		var d := (knee - root).normalized()
		var n := Vector2(-d.y, d.x)
		var hem := root.lerp(knee, 0.52)
		points.append_array(PackedVector2Array([t(root + n * 0.07), t(root - n * 0.07), t(hem + n * 0.1), t(hem - n * 0.1)]))
		hems.append(t(hem))
	var hull := Geometry2D.convex_hull(points)
	hull.remove_at(hull.size() - 1)
	if not Geometry2D.is_polygon_clockwise(hull):
		hull.reverse()
	_solid(hull, style.pants, m(0.04))
	if ghost:
		return
	var top := t(r.hip + up * 0.06)
	for i in 5:
		var at := hems[0].lerp(hems[1], i / 4.0) + Vector2(swing.x, -swing.y) * k * 0.4
		var from := top.lerp(at, 0.3)
		_line(from, top.lerp(at, 0.92), style.pants[L.DEEP if i % 2 == 0 else L.LIGHT], ol)


func _pattern(shirt: PackedVector2Array, up: Vector2, across: Vector2) -> void:
	var s := style
	var r := _r
	var c2 := s.shirt2
	var mid := r.hip + up * 0.33 - across * 0.05 * r.twist
	var u := (t(mid + up) - t(mid)).normalized()
	var a := (t(mid + across) - t(mid)).normalized()
	match s.top_cut:
		"stripes":
			for i in range(-4, 5):
				_band(shirt, t(mid + up * i * 0.062), a, m(0.024), c2[L.BASE])
		"plaid":
			for i in range(-4, 5):
				_band(shirt, t(mid + up * i * 0.075), a, m(0.026), c2[L.BASE])
			for i in range(-2, 3):
				_band(shirt, t(mid + across * i * 0.08), u, m(0.02), c2[L.BASE])
			for i in range(-4, 5):
				for j in range(-2, 3):
					var p := t(mid + up * i * 0.075 + across * j * 0.08)
					_clip(shirt, PackedVector2Array([p - a * m(0.01) - u * m(0.013), p + a * m(0.01) - u * m(0.013), p + a * m(0.01) + u * m(0.013), p - a * m(0.01) + u * m(0.013)]), c2[L.DEEP])
		"sweater":
			for i in range(-3, 5):
				_band(shirt, t(mid + up * (i * 0.055 + 0.02)), a, ol, Color(s.shirt[L.SHADE], 0.6))
			_band(shirt, t(r.hip + up * 0.1), a, m(0.05), s.shirt[L.SHADE])
			for i in range(-4, 5):
				_line(t(r.hip + up * 0.122 + across * i * 0.028), t(r.hip + up * 0.085 + across * i * 0.028), s.shirt[L.DEEP], ol)
		"vest":
			# The shirt's sleeves and shoulders in its own color, the back in
			# the vest's, with a cinch strap low on it.
			for side: float in [-1.0, 1.0]:
				var sh := r.shoulder_l if side < 0 else r.shoulder_r
				var x := across * side
				_clip(shirt, PackedVector2Array([t(sh + up * 0.1 - x * 0.02), t(sh + up * 0.1 + x * 0.1), t(sh - up * 0.2 + x * 0.1), t(sh - up * 0.1 - x * 0.02)]), s.shirt[L.BASE])
				_line(t(sh + up * 0.05 - x * 0.022), t(sh - up * 0.11 - x * 0.014), c2[L.OUTLINE], ol)
			_line(t(r.hip + up * 0.2 - across * 0.07), t(r.hip + up * 0.2 + across * 0.07), c2[L.DEEP], m(0.016))
			_rect(Rect2(t(r.hip + up * 0.2) - Vector2.ONE * m(0.012), Vector2.ONE * m(0.024)), s.steel[L.BASE])
		"jacket":
			_band(shirt, t(r.chest - up * 0.075), a, m(0.018), c2[L.BASE])
			_band(shirt, t(r.hip + up * 0.1), a, m(0.045), s.shirt[L.SHADE])
			_line(t(r.hip + up * 0.125 - across * 0.12), t(r.hip + up * 0.125 + across * 0.12), s.shirt[L.DEEP], ol)
		"puffy":
			# Fat baffles, each lit along its top and stitched below.
			for i in range(-4, 5):
				var y := mid + up * i * 0.072
				_band(shirt, t(y + up * 0.012), a, m(0.014), s.shirt[L.LIGHT])
				_band(shirt, t(y - up * 0.006), a, m(0.014), s.shirt[L.DEEP])
		"suspenders":
			var join := r.chest - up * 0.2 - across * 0.03 * r.twist
			for side: float in [-1.0, 1.0]:
				_strap(t(r.neck.lerp(r.shoulder_l if side < 0 else r.shoulder_r, 0.42) + up * 0.02), t(join), c2)
			for side: float in [-1.0, 1.0]:
				_strap(t(join), t(r.hip + up * 0.1 + across * side * 0.055), c2)
			_disc(t(join), m(0.022), c2[L.OUTLINE])
			_disc(t(join), m(0.014), s.wood[L.SHADE])
		_:
			# A work shirt's yoke, and the pleat under it.
			_line(t(r.shoulder_l - up * 0.045 + across * 0.02), t(r.shoulder_r - up * 0.045 - across * 0.02), s.shirt[L.SHADE], ol)


func _strap(a: Vector2, b: Vector2, ramp: PackedColorArray) -> void:
	_line(a, b, ramp[L.OUTLINE], m(0.024) + ol)
	_line(a, b, ramp[L.BASE], m(0.024))


func _collar(across: Vector2, up: Vector2) -> void:
	var r := _r
	var s := style
	var ramp := s.shirt
	var rise := 0.018
	var half := 0.058
	if s.top_cut in ["jacket", "puffy", "sweater"]:
		rise = 0.032
		half = 0.066
	if not s.neckwear.is_empty():
		ramp = s.neckwear
		rise = 0.03
		half = 0.07
	var base := r.neck - up * 0.02
	var collar := _smooth(PackedVector2Array([t(base - across * half), t(base - across * half * 0.8 + up * (rise + 0.012)),
		t(base + across * half * 0.8 + up * (rise + 0.012)), t(base + across * half), t(base - up * 0.018)]), 3)
	_solid(collar, ramp, m(0.012))
	if not s.neckwear.is_empty():
		# The bandana's point down the back, and its knot.
		var tail := base - up * 0.11 + swing * 0.2
		_solid(PackedVector2Array([t(base - across * 0.055 - up * 0.008), t(base + across * 0.055 - up * 0.008), t(tail)]), ramp, m(0.012))
		_disc(t(base - up * 0.03), 1.0, ramp[L.HI])
		_disc(t(base - up * 0.055 + across * 0.012), 1.0, ramp[L.HI])


## The harness from behind: the padded waist belt, gear loops with the rack
## hanging off them, the chalk bag on the back.
func _harness(across: Vector2, up: Vector2, w: float) -> void:
	var r := _r
	var s := style
	var belt_y := r.hip + up * 0.08
	var hw := w + 0.018
	var sw := swing
	if roped and s.waist_rope:
		# Tied in round the waist (before harnesses): a few turns of the rope
		# and the knot's tail, no leg loops, gear loops or chalk bag.
		var turns := _smooth(PackedVector2Array([t(belt_y - across * hw + up * 0.02), t(belt_y + up * 0.03), t(belt_y + across * hw + up * 0.02),
			t(belt_y + across * hw - up * 0.02), t(belt_y - up * 0.028), t(belt_y - across * hw - up * 0.02)]), 3)
		_solid(turns, s.harness, m(0.012))
		_plain().draw_polyline(PackedVector2Array([t(belt_y - across * hw), t(belt_y + up * 0.002), t(belt_y + across * hw)]), s.harness[L.DEEP], ol)
		return
	if roped:
		# Elastics down to the leg loops.
		for side: float in [-1.0, 1.0]:
			_line(t(belt_y + across * side * 0.045), t(r.hip + across * side * 0.075 - up * 0.1), s.harness[L.OUTLINE], m(0.01) + ol)
			_line(t(belt_y + across * side * 0.045), t(r.hip + across * side * 0.075 - up * 0.1), s.harness[L.SHADE], m(0.01))
		var belt := _smooth(PackedVector2Array([t(belt_y - across * hw + up * 0.02), t(belt_y + up * 0.033), t(belt_y + across * hw + up * 0.02),
			t(belt_y + across * hw - up * 0.024), t(belt_y - up * 0.032), t(belt_y - across * hw - up * 0.024)]), 3)
		_solid(belt, s.harness, m(0.016))
		_plain().draw_polyline(PackedVector2Array([t(belt_y - across * hw), t(belt_y + up * 0.002), t(belt_y + across * hw)]), s.harness[L.DEEP], ol)
		# Gear loops.
		for side: float in [-1.0, 1.0]:
			_plain().draw_polyline(PackedVector2Array([t(belt_y + across * side * (hw - 0.075) - up * 0.025), t(belt_y + across * side * (hw - 0.05) - up * 0.055),
				t(belt_y + across * side * (hw - 0.008) - up * 0.052), t(belt_y + across * side * (hw + 0.004) - up * 0.016)]), s.rubber[L.BASE], ol)
	# Draws on the right gear loops, cams on the left (a right-hander's rack).
	if int(rack.get("slings", 0)) > 0:
		var at := belt_y + across * (hw - 0.07) - up * 0.045
		_line(t(at), t(at + Vector2(0.004, -0.15) + sw), Color("143a58"), m(0.014) + ol)
		_line(t(at), t(at + Vector2(0.004, -0.15) + sw), Color("4ea6c8"), m(0.012))
	var draws: int = mini(int(rack.get("draws", 0)), 5)
	for i in draws:
		var at := belt_y + across * (hw + 0.008 - i * 0.017) - up * (0.03 + 0.016 * mini(i, 2))
		_draw_quickdraw(t(at), t(at + Vector2(0.004 * (i % 3), -0.115 - 0.012 * (i % 2)) + sw * (0.6 + 0.1 * (i % 3))), i)
	if int(rack.get("nuts", 0)) > 0:
		var at := belt_y - across * (hw - 0.072) - up * 0.045
		var hang := Vector2(0, -0.1) + sw * 0.6
		for j in mini(int(rack.nuts), 4):
			var p := t(at + hang * (0.6 + (j % 2) * 0.28) + Vector2((j - 1.5) * 0.012, 0))
			_line(t(at), p, s.steel[L.SHADE], ol)
			var box := Vector2(m(0.02), m(0.024))
			_rect(Rect2((p - box * 0.5).round() - Vector2(ol, ol), box.round() + Vector2(ol, ol) * 2.0), s.steel[L.OUTLINE])
			_rect(Rect2((p - box * 0.5).round(), box.round()), Color("dc9e2a") if j % 2 == 0 else Color("b8b6bc"))
	var cams: Array = rack.get("cams", [])
	for i in mini(cams.size(), 5):
		var at := belt_y - across * (hw + 0.012 - i * 0.02) - up * (0.03 + 0.016 * mini(i, 2))
		_draw_cam(t(at), t(at + Vector2(-0.004 * (i % 2), -0.1 - 0.026 * (i % 2)) + sw * (0.7 + 0.1 * (i % 2))), cams[i])
	# The chalk bag on the small of the back: a fleece rim and a drawstring.
	var top := belt_y - up * 0.035 + sw * 0.25
	var low := top - up * 0.095 + sw * 0.4
	var bw := 0.044
	var bag := _smooth(PackedVector2Array([t(top - across * bw), t(top + across * bw), t(low + across * bw * 1.05 + up * 0.02),
		t(low), t(low - across * bw * 1.05 + up * 0.02)]), 3)
	_solid(bag, s.chalk_bag, m(0.022))
	_line(t(top.lerp(low, 0.45) - across * bw), t(top.lerp(low, 0.45) + across * bw), s.chalk_bag[L.DEEP], ol)
	_caps(t(top - across * bw), t(top + across * bw), m(0.014) + ol, m(0.014) + ol, s.tape[L.OUTLINE])
	_caps(t(top - across * bw), t(top + across * bw), m(0.014), m(0.014), s.tape[L.SHADE])
	_line(t(top - across * bw * 0.9 + up * 0.005), t(top + across * bw * 0.5 + up * 0.005), s.tape[L.LIGHT], ol)


func _draw_quickdraw(a: Vector2, b: Vector2, i: int) -> void:
	var s := style
	var d := (b - a).normalized()
	var high := a.lerp(b, 0.3)
	var low := a.lerp(b, 0.72)
	var sling: Color = [Color("c03c30"), Color("dc9e2a"), Color("5a80bc")][i % 3]
	_line(high, low, s.rubber[L.OUTLINE], m(0.017) + ol)
	_line(high, low, sling, m(0.017))
	for pair: Array in [[a, high], [low, b]]:
		_line(pair[0], pair[1] + d, s.steel[L.OUTLINE], m(0.022) + ol)
		_line(pair[0], pair[1], s.steel[L.LIGHT], m(0.022))
		_line((pair[0] as Vector2).lerp(pair[1], 0.3), (pair[0] as Vector2).lerp(pair[1], 0.8), s.steel[L.OUTLINE], ol)


## A cam hanging head down: sling, stem, trigger and two pairs of lobes.
func _draw_cam(a: Vector2, b: Vector2, col: Color) -> void:
	var s := style
	var d := (b - a).normalized()
	var n := Vector2(-d.y, d.x)
	_line(a, a.lerp(b, 0.42), col.darkened(0.6), m(0.016) + ol)
	_line(a, a.lerp(b, 0.42), col, m(0.016))
	_line(a.lerp(b, 0.42), b, s.steel[L.OUTLINE], m(0.01) + ol)
	_line(a.lerp(b, 0.42), b, s.steel[L.LIGHT], m(0.01))
	var trigger := a.lerp(b, 0.62)
	_line(trigger - n * m(0.018), trigger + n * m(0.018), s.steel[L.SHADE], m(0.01))
	for side: float in [-1.0, 1.0]:
		_disc(b + n * side * m(0.015), m(0.02) + ol, col.darkened(0.65))
	for side: float in [-1.0, 1.0]:
		_disc(b + n * side * m(0.015), m(0.02), col if side * n.dot(light_dir) > 0.0 else col.darkened(0.25))
	_disc(b, 1.0, s.steel[L.HI])


# ---------------------------------------------------------------- arms

func _arm(l: StringName, far: bool, over_torso := false) -> void:
	_ghost_fill = Color(1, 0, 0) if warn.get(l, false) else Color.WHITE
	_arm_body(l, far, over_torso)
	_ghost_fill = Color.WHITE


func _arm_body(l: StringName, far: bool, over_torso: bool) -> void:
	var r := _r
	var s := style
	var root: Vector2 = r.shoulder_l if l == &"lh" else r.shoulder_r
	var elbow: Vector2 = r.joint[l]
	var hand: Vector2 = r.tip[l]
	var shirt := ClimberStyle.far(s.shirt) if far else s.shirt
	var skin := ClimberStyle.far(s.skin) if far else s.skin
	if flush > 0.05 and not ghost:
		skin = skin.duplicate()
		for i in range(1, skin.size()):
			skin[i] = skin[i].lerp(Color("c8504a"), 0.14 * flush)
	var fore := hand - elbow
	var wrist := hand - fore.normalized() * 0.085 if fore.length() > 0.12 else elbow.lerp(hand, 0.4)
	var a := t(root)
	var e := t(elbow)
	var w := t(wrist)
	var h := t(hand)
	var up_dir := (e - a).normalized()
	var fore_dir := (w - e).normalized() if w.distance_to(e) > 0.5 else up_dir
	var long := s.top_cut in ["sweater", "jacket", "puffy"]
	var fat := {"puffy": 1.28, "sweater": 1.1, "jacket": 1.12}.get(s.top_cut, 1.0) as float
	if kinds.get(l, &"hold") == &"hold" or not ice:
		_axe_behind(l, h)
	if not long:
		# A bare forearm: the muscle below the elbow, the slim wrist.
		var pts := _along(a, e, [0.66, 1.0])
		pts.append_array(_along(e, w, [0.12, 0.3, 0.6, 1.0]))
		_tube(pts, PackedFloat32Array([m(0.038), m(0.037), m(0.043), m(0.044), m(0.036), m(0.027)]), skin)
		if not ghost:
			_line(e.lerp(w, 0.18) - light_dir * m(0.012), e.lerp(w, 0.55) - light_dir * m(0.008), skin[L.SHADE], ol)
		# The sleeve, rolled above the elbow.
		var cuff := a.lerp(e, 0.76)
		_tube(_along(a, e, [0.0, 0.22, 0.5, 0.76]), PackedFloat32Array([m(0.05), m(0.055), m(0.05), m(0.046)]), shirt)
		_sleeve_pattern(a, e, 0.12, 0.62, m(0.05), far)
		_cuff(cuff, up_dir, m(0.047), shirt)
	else:
		var pts := _along(a, e, [0.0, 0.22, 0.6, 1.0])
		pts.append_array(_along(e, w, [0.3, 0.7, 1.0]))
		_tube(pts, PackedFloat32Array([m(0.05 * fat), m(0.056 * fat), m(0.047 * fat), m(0.043 * fat), m(0.045 * fat), m(0.039 * fat), m(0.032 * fat)]), shirt)
		_sleeve_pattern(a, e, 0.12, 0.9, m(0.05 * fat), far)
		_sleeve_pattern(e, w, 0.15, 0.85, m(0.04 * fat), far)
		if not ghost:
			# Cloth bunches in the crook of the elbow.
			_line(e, e + (a.lerp(w, 0.5) - e).normalized() * m(0.04), shirt[L.DEEP], ol)
		_cuff(w, fore_dir, m(0.032 * fat), shirt)
	if over_torso and not ghost:
		# The sleeve grows out of the shoulder: no line where they meet.
		var into := t(r.chest - r.up * 0.05)
		_caps(a + (into - a).normalized() * m(0.05), a + up_dir * m(0.05), m(0.034), m(0.046), shirt[L.BASE])
	if not ghost and not s.patch.is_empty() and l == &"lh":
		var at := a.lerp(e, 0.36)
		_disc(at, m(0.024) + ol, s.patch[L.OUTLINE])
		_disc(at, m(0.024), s.patch[L.BASE])
		_disc(at, m(0.009), s.tape[L.BASE])
	if ice:
		_glove(l, e, w, h, far)
	else:
		_hand(l, w, h, skin, far)


func _cuff(at: Vector2, dir: Vector2, r: float, ramp: PackedColorArray) -> void:
	if ghost:
		return
	_ring(at + dir * ol, dir, r + ol, ramp[L.OUTLINE], m(0.024) + ol)
	_ring(at, dir, r, ramp[L.LIGHT], m(0.024))
	_ring(at + dir * m(0.008), dir, r, ramp[L.SHADE], ol)


## Stripes, checks and baffles run round the sleeves too.
func _sleeve_pattern(a: Vector2, b: Vector2, from: float, to: float, r: float, far: bool) -> void:
	if ghost or not style.top_cut in ["stripes", "plaid", "puffy", "sweater"]:
		return
	var ramp := style.shirt2 if style.top_cut in ["stripes", "plaid"] else style.shirt
	var col := ramp[L.BASE] if style.top_cut in ["stripes", "plaid"] else ramp[L.DEEP]
	if far:
		col = ramp[L.SHADE] if style.top_cut in ["stripes", "plaid"] else ramp[L.OUTLINE]
	if style.top_cut == "sweater":
		col = ramp[L.SHADE]
	var dir := (b - a).normalized()
	var gap := m(0.055)
	var d := a.distance_to(b) * from
	while d < a.distance_to(b) * to:
		_ring(a + dir * d, dir, r * 0.94, col, m(0.02) if style.top_cut in ["stripes", "plaid"] else ol)
		if style.top_cut == "puffy" and not far:
			_ring(a + dir * (d + m(0.014)), dir, r * 0.6, ramp[L.LIGHT], ol)
		d += gap
	if style.top_cut == "plaid":
		_line(a.lerp(b, from), a.lerp(b, to), col, m(0.016))


## The back of a bare hand: a palm, four fingers and a thumb, set by the hold.
func _hand(l: StringName, wrist: Vector2, at: Vector2, skin: PackedColorArray, far: bool) -> void:
	var kind: StringName = kinds.get(l, &"hold")
	var hold: StringName = holds.get(l, &"") if kind == &"hold" else &""
	var dir := (at - wrist).normalized() if at.distance_to(wrist) > 0.5 else Vector2.UP
	# The palm faces the rock, so the thumb is on the side toward the body
	# whichever way the hand points.
	var thumb := Vector2(-dir.y, dir.x) * (1.0 if l == &"lh" else -1.0)
	if kind == &"chalk":
		# Fingers in the bag: the wrist disappears into it.
		_disc(wrist, m(0.034) + ol, skin[L.OUTLINE])
		_disc(wrist, m(0.034), _ghost_fill if ghost else skin[L.SHADE])
		return
	var main := skin
	if hold == &"jam":
		main = ClimberStyle.far(style.tape) if far else style.tape
	var half := m(0.041)
	# How far the fingers reach past the knuckles, and how they spread.
	var reach := m(0.046)
	var spread := 1.0
	match hold:
		&"sloper":
			spread = 1.3
			reach = m(0.05)
		&"crimp":
			reach = m(0.03)
		&"jam":
			reach = m(0.022)
			half = m(0.036)
		&"jug", &"horn", &"stance":
			reach = m(0.036)
	if kind == &"free" or kind == &"gear" or kind == &"rope" or kind == &"food":
		reach = m(0.03)
	var knuckles := at - dir * reach
	var heel := knuckles - dir * m(0.05)
	# The thumb first, so the palm overlaps it: wrapped wide on a pinch.
	var wide_thumb := hold in [&"pinch", &"sidepull", &"gaston", &"sloper"]
	if hold != &"jam":
		var t0 := heel + thumb * half * 0.7
		var t1 := knuckles + thumb * (half * (1.75 if wide_thumb else 1.3)) + dir * (m(0.012) if wide_thumb else -m(0.006))
		_caps(t0, t1, m(0.016) + ol, m(0.013) + ol, main[L.OUTLINE])
		_caps(t0, t1, m(0.016), m(0.013), _ghost_fill if ghost else main[L.BASE])
	var fingers: Array[PackedVector2Array] = []
	for i in 4:
		var x := (i - 1.5) / 1.5
		var from := knuckles - thumb * x * half * 0.74
		var len: float = reach * [0.9, 1.0, 0.96, 0.74][i]
		if hold == &"pocket" and (i == 0 or i == 3):
			len *= 0.35
		fingers.append(PackedVector2Array([from, from + dir * len - thumb * x * half * 0.24 * (spread - 0.7) * 2.0]))
	var fr := maxf(half * 0.24, 1.0)
	for f in fingers:
		_caps(f[0], f[1], fr + ol, fr * 0.9 + ol, main[L.OUTLINE])
	var palm := _smooth(PackedVector2Array([
		heel - thumb * half * 0.62, heel + dir * m(0.02) - thumb * half * 0.92, knuckles - thumb * half,
		knuckles + thumb * half, heel + dir * m(0.02) + thumb * half * 0.95, heel + thumb * half * 0.62]), 3)
	_outlined(palm, main)
	for i in 4:
		_caps(fingers[i][0], fingers[i][1], fr, fr * 0.9, _ghost_fill if ghost else main[L.BASE if i % 2 == 0 else L.LIGHT])
	if ghost:
		return
	# Shade down the side away from the sun, gaps between the fingers, and
	# knuckles that catch the light (tented high on a crimp).
	var away := -1.0 if thumb.dot(light_dir) > 0.0 else 1.0
	_line(heel + thumb * away * half * 0.6, knuckles + thumb * away * half * 0.8, main[L.SHADE], m(0.014))
	for i in 3:
		var gap: Vector2 = (fingers[i][0] + fingers[i + 1][0]) * 0.5
		_line(gap, (fingers[i][1] + fingers[i + 1][1]) * 0.5, main[L.SHADE], ol)
	for i in 4:
		_disc(fingers[i][0], 1.0, main[L.HI if hold == &"crimp" else L.LIGHT])
	if hold == &"jam":
		# Tape round the hand, the fingers gone into the crack.
		_ring(heel + dir * m(0.016), dir, half * 0.8, main[L.SHADE], ol)
		_ring(knuckles - dir * m(0.006), dir, half * 0.9, main[L.SHADE], ol)
		_ring(at, dir, half * 0.85, style.rubber[L.OUTLINE], ol)
	var dust: float = chalk.get(l, 0.0)
	if dust > 0.1 and hold != &"jam":
		for i in 4:
			if i / 4.0 < dust:
				_disc(fingers[i][1], fr * 0.8, style.tape[L.LIGHT])
		if dust > 0.5:
			_line(knuckles - dir * m(0.02) - thumb * half * 0.4, knuckles - dir * m(0.02) + thumb * half * 0.3, Color(style.tape[L.LIGHT], 0.6), ol)
	_held(kind, at, dir, thumb, half)


## What a hand off the rock is holding: rope, a piece of gear, food.
func _held(kind: StringName, at: Vector2, dir: Vector2, side: Vector2, half: float) -> void:
	if ghost:
		return
	match kind:
		&"rope":
			var mid := at - dir * m(0.012)
			_line(mid - side * half * 1.5, mid + side * half * 1.5, style.rope[L.OUTLINE], m(0.018) + ol)
			_line(mid - side * half * 1.5, mid + side * half * 1.5, style.rope[L.BASE], m(0.018))
			_line(mid - side * half * 1.5, mid + side * half * 0.4, style.rope[L.LIGHT], ol)
		&"gear":
			if held_piece.a > 0.0:
				_draw_cam(at - dir * m(0.06), at + dir * m(0.045), held_piece)
		&"food":
			var bar := Rect2((at + dir * m(0.01) - Vector2(m(0.034), m(0.018))).round(), Vector2(m(0.068), m(0.036)).round())
			_rect(bar.grow(ol), Color("3a1e08"))
			_rect(bar, Color("dc7a3a"))
			_rect(Rect2(bar.position, Vector2(bar.size.x, 1.0)), Color("f6cc50"))


# ---------------------------------------------------------------- snow and ice

## True while hand [param l] holds its axe in the ice (part way there counts).
func _axe_set(l: StringName) -> bool:
	return ice and float(_r.tool.get(l, 0.0)) > 0.08


## The axe, drawn before the hand so the fist closes over the shaft: planted
## with its pick on the hold, or hanging from the wrist by its leash.
func _axe_behind(l: StringName, hand: Vector2) -> void:
	if not ice:
		return
	var kind: StringName = kinds.get(l, &"hold")
	var side := -1.0 if l == &"lh" else 1.0
	if _axe_set(l):
		var bite := hand - Vector2(0, float(_r.tool[l]) * k)
		_axe(hand, bite + Vector2(-side * m(0.11), -m(0.012)), side, true)
	elif kind == &"free" or kind == &"smear":
		var tilt := Vector2(side * 0.35, -1.0).normalized()
		_axe(hand, hand + tilt * m(TOOL_M), side, false)
	else:
		var low := hand + Vector2(side * m(0.05), m(0.2)) + Vector2(swing.x, -swing.y) * k * 0.8
		_line(hand, low, style.glove_cuff[L.LIGHT], ol)
		_axe(low + Vector2(0, m(0.1)), low, side, false)


## An ice axe held at [param hand] with its head at [param head]: an ash
## shaft with a steel spike, and a steel head, the pick on side [param side].
func _axe(hand: Vector2, head: Vector2, side: float, planted: bool) -> void:
	var s := style
	var d := (head - hand).normalized() if head.distance_to(hand) > 0.5 else Vector2.UP
	var spike := hand - d * m(0.15)
	var n := Vector2(-d.y, d.x)
	if n.x * side < 0.0:
		n = -n
	_line(spike, head, s.wood[L.OUTLINE], m(0.022) + ol * 2.0)
	_line(spike - d * m(0.035), spike, s.steel[L.OUTLINE], m(0.012) + ol * 2.0)
	var pick := PackedVector2Array([
		head - n * m(0.014) + d * m(0.018), head + n * m(0.05) + d * m(0.017), head + n * m(0.1) + d * m(0.002), head + n * m(0.14) - d * m(0.034),
		head + n * m(0.09) - d * m(0.014), head + n * m(0.045) - d * m(0.004), head - n * m(0.014) - d * m(0.014)])
	var adze := PackedVector2Array([head + d * m(0.014), head - n * m(0.05) + d * m(0.022), head - n * m(0.066) - d * m(0.022), head - n * m(0.05) - d * m(0.018), head - d * m(0.01)])
	if ghost:
		_line(spike, head, _ghost_fill, m(0.022))
		_outlined(pick, s.steel)
		_outlined(adze, s.steel)
		return
	_line(spike, head, s.wood[L.BASE], m(0.022))
	_line(spike + n * m(0.006) * signf(n.dot(light_dir)), head + n * m(0.006) * signf(n.dot(light_dir)), s.wood[L.LIGHT], ol)
	_line(spike - d * m(0.035), spike + d * m(0.02), s.steel[L.BASE], m(0.012))
	_outlined(adze, s.steel, L.SHADE)
	_outlined(pick, s.steel)
	_line(head + d * m(0.012), head + n * m(0.05) + d * m(0.008), s.steel[L.HI], ol)
	_line(head - n * m(0.055) + d * m(0.018), head + d * m(0.01), s.steel[L.LIGHT], ol)
	if planted:
		# The ice stars round the pick.
		var bite := head + n * m(0.14) - d * m(0.034)
		for i in 5:
			var a := -2.8 + i * 0.75
			var ray := Vector2(cos(a), sin(a))
			_line(bite + ray * 2.0, bite + ray * m(0.035 + 0.012 * (i % 2)), Color("f5fbff") if i % 2 == 0 else Color("4a78a8"), ol)


## A leather glove with a knit gauntlet, closed round the axe or whatever
## else it holds.
func _glove(l: StringName, elbow: Vector2, wrist: Vector2, at: Vector2, far: bool) -> void:
	var s := style
	var kind: StringName = kinds.get(l, &"hold")
	var leather := ClimberStyle.far(s.glove) if far else s.glove
	var knit := ClimberStyle.far(s.glove_cuff) if far else s.glove_cuff
	var dir := (at - wrist).normalized() if at.distance_to(wrist) > 0.5 else Vector2.UP
	var thumb := Vector2(-dir.y, dir.x) * (1.0 if l == &"lh" else -1.0)
	var back := (elbow - wrist).normalized() if elbow.distance_to(wrist) > 0.5 else -dir
	_tube(PackedVector2Array([wrist + back * m(0.05), wrist + dir * m(0.012)]), PackedFloat32Array([m(0.044), m(0.036)]), knit)
	if not ghost:
		_ring(wrist + back * m(0.052), back, m(0.044), knit[L.LIGHT], m(0.012))
		_ring(wrist + back * m(0.022), back, m(0.04), knit[L.DEEP], ol)
	if kind == &"chalk":
		return
	var gripping := kind != &"hold" or _axe_set(l)
	var half := m(0.045)
	var c := at - dir * m(0.03)
	var t1 := c + thumb * half * 1.15 + dir * m(0.014)
	_caps(c + thumb * half * 0.5 - dir * m(0.02), t1, m(0.02) + ol, m(0.017) + ol, leather[L.OUTLINE])
	_caps(c + thumb * half * 0.5 - dir * m(0.02), t1, m(0.02), m(0.017), _ghost_fill if ghost else leather[L.BASE])
	var top := c + dir * (m(0.024) if gripping else m(0.034))
	var fist := _smooth(PackedVector2Array([wrist - thumb * half * 0.7, c - thumb * half, top - thumb * half * 0.85,
		top + thumb * half * 0.8, c + thumb * half * 0.95, wrist + thumb * half * 0.7]), 3)
	_solid(fist, leather, m(0.02))
	if ghost:
		return
	for i in 3:
		var x := (i - 1) * half * 0.45
		_line(top - thumb * x, c - thumb * x + dir * m(0.002), leather[L.DEEP], ol)
	_line(c - thumb * half * 0.6 - dir * m(0.012), c + thumb * half * 0.5 - dir * m(0.012), leather[L.SHADE], ol)
	_held(kind, at, dir, thumb, half)


# ---------------------------------------------------------------- legs

func _leg(l: StringName, far: bool) -> void:
	var r := _r
	var s := style
	var root: Vector2 = r.pelvis_l if l == &"lf" else r.pelvis_r
	var knee: Vector2 = r.joint[l]
	var foot: Vector2 = r.tip[l]
	var pants := ClimberStyle.far(s.pants) if far else s.pants
	if s.bottom_style == "skirt":
		# Leggings under it.
		pants = ClimberStyle.far(s.glove_cuff) if far else s.glove_cuff
	var kind: StringName = kinds.get(l, &"hold")
	var shin := foot - knee
	# How far the foot turns side-on: out with the knee, or with the body.
	var turn := clampf((knee.x - foot.x) / 0.2, -1.0, 1.0)
	if absf(r.twist) > 0.5:
		turn = signf(r.twist) * maxf(absf(turn), 0.8)
	if kind == &"free":
		turn = signf(turn) * 0.8 if absf(turn) > 0.15 else (-0.8 if l == &"lf" else 0.8)
	var side_on := absf(turn) > 0.35
	var foot_len := lerpf(0.11, 0.165, absf(turn)) if kind != &"free" else 0.19
	# The ankle sits over the heel, the toe on the foothold.
	var toe := foot
	var heel := foot + Vector2(0, 0.004)
	if side_on:
		heel = foot + Vector2(-signf(turn) * foot_len, 0.016)
	if kind == &"free":
		var down := (shin.normalized() + Vector2(signf(turn) * 0.9, 0.0)).normalized()
		heel = foot - down * foot_len * 0.45
		toe = foot + down * foot_len * 0.55
	var ankle := heel + (toe - heel) * 0.36 + Vector2(0, 0.082) if side_on else foot + Vector2(0, 0.085)
	if shin.length() < 0.12:
		ankle = knee.lerp(foot, 0.5)
	var a := t(root)
	var kn := t(knee)
	var an := t(ankle)
	var thigh_dir := (kn - a).normalized()
	var shin_dir := (an - kn).normalized() if an.distance_to(kn) > 0.5 else Vector2.DOWN
	_shoe(t(ankle), t(heel), t(toe), signf(turn) if side_on else 0.0, kind, far)
	var knickers := s.bottom_style == "knickers"
	var hem := an - shin_dir * m(0.03)
	if knickers:
		var sock := ClimberStyle.far(s.tape) if far else s.tape
		_tube(_along(kn, an, [0.1, 0.32, 0.65, 1.0]), PackedFloat32Array([m(0.05), m(0.055), m(0.044), m(0.036)]), sock)
		if not ghost:
			for i in 2:
				_ring(kn.lerp(an, 0.34 + i * 0.09), shin_dir, m(0.052), s.shoe[L.BASE], m(0.014))
		hem = kn.lerp(an, 0.2)
	var pts := _along(a, kn, [0.0, 0.3, 0.7, 1.0])
	var rs := PackedFloat32Array([m(0.078), m(0.08), m(0.065), m(0.06)])
	if knickers:
		pts.append(hem)
		rs.append(m(0.06))
	else:
		pts.append_array(_along(kn, hem, [0.3, 0.65, 1.0]))
		rs.append_array(PackedFloat32Array([m(0.062), m(0.053), m(0.046)]))
	_tube(pts, rs, pants)
	if ghost:
		return
	# The hem, the folds behind the knee and down the shin.
	_ring(hem + shin_dir * ol, shin_dir, m(0.06 if knickers else 0.046) + ol, pants[L.OUTLINE], ol * 2.0)
	_ring(hem - shin_dir * m(0.008), shin_dir, m(0.058 if knickers else 0.045), pants[L.LIGHT], m(0.012))
	var crook := (a.lerp(an, 0.5) - kn)
	if crook.length() > m(0.04):
		var c := crook.normalized()
		_line(kn + c * m(0.055), kn - c * m(0.005) + thigh_dir * m(0.012), pants[L.DEEP], ol)
		_line(kn + c * m(0.05) - thigh_dir * m(0.03), kn - c * m(0.0) - thigh_dir * m(0.022), pants[L.SHADE], ol)
		_line(kn + c * m(0.045) + shin_dir * m(0.035), kn + c * m(0.005) + shin_dir * m(0.045), pants[L.SHADE], ol)
	if not knickers:
		var n := Vector2(-shin_dir.y, shin_dir.x)
		_line(kn.lerp(hem, 0.74) - n * m(0.045), kn.lerp(hem, 0.82) + n * m(0.01), pants[L.SHADE], ol)
	if roped and not s.waist_rope:
		# The leg loop round the top of the thigh.
		var web := ClimberStyle.far(s.harness) if far else s.harness
		var at := a.lerp(kn, 0.27)
		var tilt := (thigh_dir + Vector2(0.0, 0.25)).normalized()
		_ring(at, tilt, m(0.083) + ol, web[L.OUTLINE], m(0.034) + ol * 2.0)
		_ring(at, tilt, m(0.083), web[L.BASE], m(0.034))
		_ring(at - tilt * m(0.01), tilt, m(0.083), web[L.LIGHT], ol)
		_ring(at + tilt * m(0.012), tilt, m(0.083), web[L.SHADE], ol)


## A climbing shoe, or on ice a boot with crampons. [param way] is where the
## toe points (-1 or 1), or 0 seen square from behind, heel toward us.
func _shoe(ankle: Vector2, heel: Vector2, toe: Vector2, way: float, kind: StringName, far: bool) -> void:
	var s := style
	var upper := s.boot if ice else s.shoe
	var rub := s.rubber
	var sock := s.glove_cuff if ice else s.tape
	if far:
		upper = ClimberStyle.far(upper)
		sock = ClimberStyle.far(sock)
	if way == 0.0:
		var w := m(0.044 if not ice else 0.05)
		var top := heel - Vector2(0, m(0.1 if not ice else 0.135))
		var cup := _smooth(PackedVector2Array([top + Vector2(-w * 0.72, 0), top + Vector2(w * 0.72, 0), heel + Vector2(w, -m(0.04)),
			heel + Vector2(w * 0.86, 0), heel + Vector2(-w * 0.86, 0), heel + Vector2(-w, -m(0.04))]), 3)
		_solid(cup, upper, m(0.018))
		if ghost:
			return
		var sole := heel - Vector2(0, m(0.012))
		_band(cup, sole, Vector2.RIGHT, m(0.036 if kind == &"smear" else 0.03), rub[L.BASE])
		_band(cup, sole - Vector2(0, m(0.016)), Vector2.RIGHT, ol, rub[L.LIGHT])
		# The heel's seam and its pull tab.
		_line(heel - Vector2(0, m(0.032)), top, upper[L.DEEP], ol)
		_line(top + Vector2(0, m(0.012)), top - Vector2(0, m(0.01)), upper[L.HI], m(0.014))
		if ice:
			_ring(heel - Vector2(0, m(0.07)), Vector2.DOWN, w, s.harness[L.BASE], m(0.012))
			for x: float in [-0.8, 0.0, 0.8]:
				_line(heel + Vector2(x * w, 0), heel + Vector2(x * w * 1.15, m(0.032)), s.steel[L.OUTLINE], ol * 3.0)
			for x: float in [-0.8, 0.0, 0.8]:
				_line(heel + Vector2(x * w, 0), heel + Vector2(x * w * 1.15, m(0.028)), s.steel[L.LIGHT], ol)
		return
	# In profile: heel cup, ankle, laces, instep, a low toe box.
	var f := (toe - heel)
	var len := f.length()
	f /= maxf(len, 0.01)
	var u := Vector2(f.y, -f.x)
	if u.y > 0.0:
		u = -u
	var high := m(0.1 if not ice else 0.125)
	var box := m(0.036 if not ice else 0.055)
	var shape := _smooth(PackedVector2Array([
		heel, heel - f * m(0.012) + u * m(0.035), heel + f * m(0.004) + u * high, heel + f * len * 0.46 + u * high,
		heel + f * len * 0.62 + u * (box + m(0.022)), heel + f * len * 0.88 + u * box, toe + u * m(0.012), toe, heel + f * len * 0.5]), 3)
	_solid(shape, upper, m(0.018))
	if ghost:
		return
	# Rubber: the sole, up round the toe, and the rand behind the heel.
	_band(shape, heel + u * m(0.006), f, m(0.018), rub[L.BASE])
	_clip(shape, PackedVector2Array([toe - f * m(0.05) - u * m(0.01), toe - f * m(0.028) + u * m(0.08), toe + f * m(0.05) + u * m(0.08), toe + f * m(0.05) - u * m(0.02)]), rub[L.BASE])
	_line(heel + u * m(0.02), heel + f * len * 0.72 + u * m(0.02), rub[L.LIGHT], ol)
	for i in 3:
		var at := heel + f * len * (0.5 + i * 0.09) + u * (high - m(0.012) - i * m(0.017))
		_line(at, at - f * m(0.03) - u * m(0.006), sock[L.LIGHT], ol)
	_line(heel + u * high, heel - f * m(0.014) + u * (high + m(0.006)), upper[L.HI], m(0.014))
	if ice:
		_line(heel + f * len * 0.1 - u * ol, toe - f * m(0.01) - u * ol, s.steel[L.BASE], m(0.012))
		for i in 5:
			var at := heel + f * len * (0.08 + i * 0.21)
			_line(at, at - u * m(0.034), s.steel[L.OUTLINE], ol * 3.0)
			_line(at, at - u * m(0.03), s.steel[L.LIGHT], ol)
		_line(toe - u * m(0.004), toe + f * m(0.035) - u * m(0.016), s.steel[L.OUTLINE], ol * 3.0)
		_line(toe - u * m(0.004), toe + f * m(0.032) - u * m(0.014), s.steel[L.LIGHT], ol)
		_line(heel + f * len * 0.3 + u * m(0.02), heel + f * len * 0.42 + u * high * 0.8, s.harness[L.BASE], m(0.012))


# ---------------------------------------------------------------- head

## A point on the head: [param x] toward the face's side, [param y] up, in
## head radii.
func _hp(x: float, y: float) -> Vector2:
	return _hc + _hx * x * _side_sign + _hy * y


func _hps(points: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Array in points:
		out.append(_hp(p[0], p[1]))
	return out


## Where something [param around] radians round the head from the middle of
## the face shows, with the face turned [param turn] radians from the rock
## (which is straight away from us): its x, or NAN round the far side.
static func _round_x(turn: float, around: float) -> float:
	return sin(turn + around) if cos(turn + around) < 0.05 else NAN


func _head() -> void:
	var r := _r
	var s := style
	_hc = t(r.head)
	var rad := m(HEAD)
	_hy = (t(r.head + r.up) - _hc).normalized() * rad
	_hx = Vector2(-_hy.y, _hy.x)
	_side_sign = 1.0 if r.head_yaw >= 0.0 else -1.0
	var turn := minf(absf(r.head_yaw) * FACE_TURN, 1.95)
	# Looking up tips the face up and the crown back.
	var tip := 0.14 * r.head_pitch
	_tube(PackedVector2Array([t(r.neck - r.up * 0.012), _hp(-0.05, -0.5)]), PackedFloat32Array([m(0.046), m(0.044)]), s.skin)
	if ghost:
		_disc(_hc, rad + ol, s.hair[L.OUTLINE])
		_disc(_hc, rad, Color.WHITE)
		_hat(turn, tip)
		return
	# The nape's shadow on the neck.
	_line(_hp(-0.28, -0.86), _hp(0.25, -0.86), s.skin[L.DEEP], m(0.014))
	var bald := s.hair_style == "bald"
	if turn < 0.4:
		_ear(0.97, tip)
	_ear(-0.97 if turn < 0.12 else NAN, tip)
	# The skull and jaw, fuller toward the chin as the face comes round.
	var jaw := clampf((turn - 0.5) / 1.0, 0.0, 1.0)
	var skull := _smooth(_hps([[0.0, 1.0], [0.72, 0.74], [0.98, 0.15], [lerpf(0.86, 0.97, jaw), lerpf(-0.45, -0.38, jaw)],
		[lerpf(0.42, 0.74, jaw), lerpf(-0.9, -0.92, jaw)], [lerpf(0.0, 0.2, jaw), -0.94], [-0.42, -0.86], [-0.88, -0.42], [-0.98, 0.15], [-0.72, 0.74]]), 4)
	_solid(skull, s.skin, m(0.03), bald)
	if turn > 0.55:
		_face(turn, tip)
	if not bald:
		_hair(turn, tip)
	var ear := _round_x(turn, 1.62)
	if turn >= 0.4 and not is_nan(ear):
		_ear(ear, tip)
	if s.glasses:
		_temples(turn, tip)
	_hat(turn, tip)


func _ear(x: float, tip: float) -> void:
	if is_nan(x) or style.hat_shape in ["trapper", "scarf"]:
		return
	var at := _hp(x, -0.06 + tip)
	var wide := 0.15
	var ear := _smooth(PackedVector2Array([at + _hy * 0.2, at + _hx * wide, at - _hy * 0.2, at - _hx * wide]), 3)
	_outlined(ear, style.skin)
	_line(at + _hy * 0.08, at - _hy * 0.08, style.skin[L.SHADE], ol)


## The face in profile: brow, eye with a glint, nose, cheek and mouth, each
## where it falls round the head.
func _face(turn: float, tip: float) -> void:
	var s := style
	var show := clampf((turn - 0.55) / 0.5, 0.0, 1.0)
	# The nose breaks the outline once the face is nearly side-on.
	var out := sin(clampf(turn, 0.0, PI * 0.5 + 0.2)) * 0.98
	if turn > 0.85:
		var nose := _smooth(_hps([[out - 0.12, 0.08 + tip], [out + 0.17 * show, -0.16 + tip], [out + 0.1 * show, -0.28 + tip], [out - 0.12, -0.28 + tip]]), 3)
		_outlined(nose, s.skin, L.LIGHT)
		_disc(_hp(out - 0.1, -0.14 + tip), m(0.022), s.skin[L.BASE])
	var cheek := _round_x(turn, 0.75)
	if not is_nan(cheek):
		_disc(_hp(cheek * 0.92, -0.34 + tip), m(0.022), s.skin[L.BASE].lerp(Color("e8786c"), 0.35))
	var eye := _round_x(turn, 0.42)
	if not is_nan(eye):
		# Narrow at the edge of the face, fuller as it comes round.
		var w := maxf(m(0.034) * clampf((turn - 1.0) / 0.6, 0.45, 1.0), 2.0)
		var h := m(0.052)
		var at := (_hp(eye * 0.92, -0.08 + tip) - Vector2(w, h) * 0.5).round()
		_rect(Rect2(at, Vector2(w, h).round()), Color("0e0a12"))
		_rect(Rect2(at + Vector2(0, 1), Vector2(maxf(w * 0.4, 1.0), 2.0).round()), Color("fffaf0"))
		_line(_hp(eye * 0.92 - 0.2, 0.2 + tip), _hp(minf(eye * 0.92 + 0.14, out), 0.17 + tip), s.hair[L.SHADE] if s.hair_style != "bald" else s.skin[L.DEEP], ol * 1.5)
	if turn > 0.95:
		_line(_hp(out - 0.05, -0.55 + tip), _hp(out - 0.05 - 0.3 * show, -0.52 + tip), Color("a04a44"), ol * 1.5)
	if s.beard == "none":
		return
	var front := out + 0.02
	var hairy := {
		"mustache": [[front, -0.36], [front - 0.42, -0.42], [front - 0.38, -0.54], [front + 0.02, -0.5]],
		"goatee": [[front - 0.08, -0.66], [front - 0.36, -0.66], [front - 0.42, -0.92], [front - 0.2, -1.12], [front - 0.06, -0.94]],
		"short": [[front, -0.6], [front - 0.4, -0.56], [front - 0.72, -0.2], [front - 0.84, -0.5], [front - 0.5, -1.0], [front - 0.05, -1.04]],
		"long": [[front, -0.6], [front - 0.4, -0.56], [front - 0.72, -0.2], [front - 0.84, -0.5], [front - 0.55, -1.1], [front - 0.2, -1.5], [front + 0.04, -1.1]],
	}.get(s.beard, []) as Array
	if hairy.is_empty():
		return
	var points := _hps(hairy)
	if s.beard != "mustache":
		_solid(_smooth(points, 3), s.hair, m(0.018))
	else:
		_poly(points, s.hair[L.SHADE])


## Hair from the far side of the head round to the hairline, and what hangs,
## knots or sticks out of it.
func _hair(turn: float, tip: float) -> void:
	var s := style
	var style_name := s.hair_style
	var line := _round_x(turn, 1.2)
	if is_nan(line) or line > 0.96:
		line = 1.02
	var nape := -0.62 if style_name in ["short", "wild"] else -0.7
	if style_name == "long":
		# Loose down the back.
		var sway := Vector2(swing.x, -swing.y) * k * 0.8
		var fall := _hps([[-1.02, 0.3], [-1.1, -0.5], [-1.0, -1.2], [-0.5, -1.62], [0.1, -1.7], [minf(line, 0.7), -1.45], [minf(line, 0.95), -0.7], [minf(line, 1.0), 0.3]])
		for i in range(2, 6):
			fall[i] += sway
		_solid(_smooth(fall, 3), s.hair, m(0.03))
		for i in 4:
			var x := -0.7 + i * 0.36
			_line(_hp(x, -0.3), _hp(x * 0.9, -1.35) + sway, s.hair[L.SHADE], ol)
	var front := clampf(turn / 1.4, 0.0, 1.0)
	var cap := _hps([
		[-1.05, 0.1], [-0.78, 0.82], [0.0, 1.12], [0.78, 0.86], [lerpf(1.04, 0.99, front), lerpf(0.2, 0.52, front) + tip],
		[minf(line + 0.12, 1.03), 0.36 + tip], [line, 0.02 + tip], [line - 0.03, -0.32], [line - 0.24, -0.3],
		[minf(line - 0.3, 0.6), nape], [0.0, nape - 0.1], [-0.6, nape], [-0.98, -0.32]])
	var hull := _smooth(cap, 3)
	_solid(hull, s.hair, m(0.035))
	if style_name == "wild":
		for i in 9:
			var a := 0.1 + i * 0.37
			var x := -cos(a)
			var y := sin(a)
			if x > line + 0.1 and y < 0.5:
				continue
			var root := _hp(x * 0.94, y * 0.98 + 0.06)
			var tuft := _hp(x * (1.2 + 0.08 * (i % 2)), y * (1.22 + 0.07 * (i % 3)) + 0.1)
			var n := (tuft - root).orthogonal().normalized() * m(0.024)
			_outlined(PackedVector2Array([root - n, tuft, root + n]), s.hair)
		_clip(hull, hull, s.hair[L.BASE])
	# Locks combed from the crown to the nape.
	for i in 5:
		var x := -0.72 + i * 0.32
		if x > line - 0.2:
			break
		_line(_hp(x * 0.75, 0.25 - 0.12 * (i % 2)), _hp(x, nape + 0.1), s.hair[L.SHADE], ol)
	_line(_hp(-0.5, 0.62), _hp(-0.2, 0.86), s.hair[L.LIGHT], ol * 1.5)
	if style_name == "bun":
		# Under a hat it's tied low.
		var y := 1.12 if s.hat_shape in ["none", "headband"] else -0.42
		var bun := PackedVector2Array()
		for i in 12:
			var a := TAU * i / 12.0
			bun.append(_hp(-0.12 * front + cos(a) * 0.4, y + sin(a) * 0.36))
		_solid(bun, s.hair, m(0.018))
		_plain().draw_arc(_hp(-0.12 * front, y), m(0.024), 0.4, 3.6, 8, s.hair[L.SHADE], ol)
	elif style_name == "braid":
		var top := _hp(-0.1 * front, nape + 0.05)
		var end := _hp(-0.1 * front, nape - 1.45) + Vector2(swing.x, -swing.y) * k * 0.9
		var n := (end - top).orthogonal().normalized()
		for i in 7:
			var p := top.lerp(end, i / 7.0)
			var w := m(0.034) * (1.0 - i * 0.06)
			_disc(p, w + ol, s.hair[L.OUTLINE])
			_disc(p, w, s.hair[L.BASE])
			_line(p - n * w * 0.8 * (1 if i % 2 else -1), p + (end - top).normalized() * w * 0.8, s.hair[L.SHADE], ol)
			_disc(p + light_dir * w * 0.4, 1.0, s.hair[L.LIGHT])
		_line(end - n * m(0.022), end + n * m(0.022), s.shoe[L.BASE], m(0.018))
		_caps(end, end + (end - top).normalized() * m(0.04), m(0.018), m(0.01), s.hair[L.SHADE])


## Glasses from behind and the side: the bows over the ears, and a lens once
## the eye comes round.
func _temples(turn: float, tip: float) -> void:
	var dark := style.rubber[L.OUTLINE]
	var ear := _round_x(turn, 1.62)
	var eye := _round_x(turn, 0.42)
	if is_nan(ear) or turn < 0.4:
		return
	var front := minf(eye if not is_nan(eye) else 0.99, 0.97)
	_line(_hp(ear, 0.0 + tip), _hp(front, 0.0 + tip), dark, ol * 1.5)
	if is_nan(eye):
		return
	var c := _hp(eye * 0.92, -0.08 + tip)
	if style.shades:
		_disc(c, m(0.034), dark)
		_disc(c + light_dir * 1.5, 1.0, Color("8cb0dc"))
	else:
		_plain().draw_arc(c, m(0.036), 0.0, TAU, 14, dark, ol)


# ---------------------------------------------------------------- hats

## The hat, seen from behind and turned with the head.
func _hat(turn: float, tip: float) -> void:
	var s := style
	var h := s.hat
	var b := s.hat_band
	if s.hat_shape == "none":
		return
	# A hat the color of the hair goes a tone up, so it reads as a hat.
	if h[L.BASE].is_equal_approx(s.hair[L.BASE]) and s.hat_shape != "wide":
		h = PackedColorArray([h[L.OUTLINE], h[L.BASE], h[L.LIGHT], h[L.HI], h[L.HI], h[L.SHADE]])
	var lit := m(0.035)
	match s.hat_shape:
		"headband":
			var band := _hps([[-1.04, 0.2], [0.0, 0.1], [1.0, 0.24 + tip], [1.0, 0.46 + tip], [0.0, 0.34], [-1.04, 0.42]])
			if turn < 1.2:
				for side: float in [-1.0, 1.0]:
					var end := _hp(side * 0.22, -0.42) + Vector2(swing.x, -swing.y) * k * 0.6
					_line(_hp(0, 0.2), end, h[L.OUTLINE], m(0.022) + ol)
					_line(_hp(0, 0.2), end, h[L.SHADE], m(0.022))
			_solid(band, h, m(0.014))
			if not ghost:
				_disc(_hp(0.0, 0.22), m(0.02), h[L.LIGHT])
		"cap":
			var bill_x := sin(minf(turn, 1.7))
			if turn > 0.4:
				_solid(_smooth(_hps([[bill_x * 0.7, 0.42 + tip], [bill_x + 0.62 * bill_x, 0.3 + tip], [bill_x + 0.6 * bill_x, 0.2 + tip], [bill_x * 0.7, 0.2 + tip]]), 3), h, m(0.012))
			var dome := _dome(1.08, 0.24, 1.16, tip)
			_solid(dome, h, lit)
			if ghost:
				return
			_line(_hp(0.0, 1.14), _hp(0.0, 0.5), h[L.SHADE], ol)
			_line(_hp(-0.1, 1.12), _hp(-0.72, 0.36), h[L.SHADE], ol)
			_disc(_hp(0.0, 1.15), m(0.016), h[L.LIGHT])
			if turn < 0.9:
				# The gap over the strap at the back.
				_poly(_smooth(_hps([[-0.3, 0.2], [0.0, 0.52], [0.3, 0.2]]), 3), s.hair[L.SHADE] if s.hair_style != "bald" else s.skin[L.SHADE])
				_line(_hp(-0.36, 0.22), _hp(0.36, 0.22), h[L.DEEP], m(0.018))
		"beanie", "toboggan", "tassel":
			var knit := s.hat_shape != "tassel"
			var dome := _dome(1.08, 0.1, 1.22, tip)
			if s.hat_shape == "toboggan":
				_puff(_hp(-0.05, 1.32), 0.3, b)
			_solid(dome, h, lit)
			if s.hat_shape == "tassel":
				var from := _hp(0.0, 1.2)
				var to := _hp(-0.95, 0.55) + Vector2(swing.x, -swing.y) * k * 0.9
				_line(from, _hp(-0.8, 1.05), b[L.OUTLINE], m(0.012) + ol)
				_line(_hp(-0.8, 1.05), to, b[L.OUTLINE], m(0.028) + ol)
				_line(from, _hp(-0.8, 1.05), b[L.LIGHT], m(0.012))
				_line(_hp(-0.8, 1.05), to, b[L.BASE], m(0.028))
			if ghost:
				return
			if knit:
				for i in 6:
					var x := -0.75 + i * 0.3
					_line(_hp(x * 0.5, 1.12), _hp(x, 0.42), h[L.SHADE], ol)
				var fold := _hps([[-1.12, 0.08], [0.0, -0.02], [1.1, 0.12 + tip], [1.08, 0.42 + tip], [0.0, 0.32], [-1.1, 0.4]])
				_solid(fold, b if s.hat_shape == "toboggan" else h, m(0.012))
				for i in 10:
					var x := -0.98 + i * 0.22
					_line(_hp(x, 0.08), _hp(x, 0.32), (b if s.hat_shape == "toboggan" else h)[L.SHADE], ol)
			else:
				_line(_hp(-1.04, 0.2), _hp(1.04, 0.24 + tip), b[L.BASE], m(0.022))
		"trapper":
			_solid(_dome(1.08, 0.2, 1.18, tip), h, lit)
			var fur := _smooth(_hps([[-1.16, 0.5], [0.0, 0.4], [1.12, 0.52], [1.14, 0.0], [1.02, -0.72], [0.62, -0.74], [0.5, -0.4], [0.0, -0.46], [-0.5, -0.42], [-0.72, -0.76], [-1.08, -0.7], [-1.18, 0.0]]), 3)
			_solid(fur, b, m(0.028))
			if ghost:
				return
			for i in 12:
				var p := _hp(-0.95 + (i % 6) * 0.38, 0.22 - 0.3 * (i / 6))
				_line(p, p - _hy * 0.1 + _hx * 0.04, b[L.SHADE], ol)
		"scarf":
			for side: float in [-1.0, 1.0]:
				var end := _hp(side * 0.28, -0.98) + Vector2(swing.x, -swing.y) * k * 0.6
				_line(_hp(0.0, -0.4), end, h[L.OUTLINE], m(0.036) + ol)
				_line(_hp(0.0, -0.4), end, h[L.SHADE], m(0.036))
			_solid(_smooth(_hps([[-1.1, 0.1], [-0.82, 0.86], [0.0, 1.16], [0.82, 0.88], [1.06, 0.3 + tip], [0.7, -0.02], [0.3, -0.42], [0.0, -0.5], [-0.4, -0.44], [-0.98, -0.24]]), 3), h, lit)
			if ghost:
				return
			_disc(_hp(0.0, -0.4), m(0.024) + ol, h[L.OUTLINE])
			_disc(_hp(0.0, -0.4), m(0.024), h[L.LIGHT])
			for i in 9:
				_disc(_hp(-0.7 + (i % 3) * 0.6 + 0.2 * (i / 3 % 2), 0.75 - (i / 3) * 0.32), 1.0, h[L.HI])
		"crown":
			var points := []
			for i in 9:
				points.append([-1.04 + i * 0.26, 1.02 if i % 2 == 0 else 0.62])
			points.append_array([[1.04, 0.14 + tip], [0.0, 0.06], [-1.04, 0.14]])
			_solid(_hps(points), h, m(0.02))
			if ghost:
				return
			_line(_hp(-1.0, 0.22), _hp(1.0, 0.24 + tip), b[L.BASE], m(0.018))
			for i in 4:
				_line(_hp(-0.8 + i * 0.5, 0.36), _hp(-0.6 + i * 0.5, 0.6), h[L.HI], ol)
		"helmet":
			_solid(_dome(1.14, 0.02, 1.24, tip), h, lit)
			if ghost:
				return
			for x: float in [-0.42, 0.0, 0.42]:
				_line(_hp(x * 0.8, 0.95), _hp(x, 0.62), h[L.OUTLINE], m(0.022))
			_line(_hp(-1.12, 0.12), _hp(1.12, 0.12 + tip * 0.5), h[L.SHADE], m(0.02))
			# The cradle and its dial at the back, a strap below the ear.
			_line(_hp(-0.5, 0.0), _hp(0.0, -0.34), s.rubber[L.BASE], m(0.016))
			_line(_hp(0.5, 0.0), _hp(0.0, -0.34), s.rubber[L.BASE], m(0.016))
			_disc(_hp(0.0, -0.34), m(0.02), s.rubber[L.LIGHT])
		"bucket":
			_solid(_hps([[-0.96, 0.3], [-0.78, 1.06], [0.0, 1.18], [0.78, 1.06], [0.96, 0.3]]), h, lit)
			_solid(_smooth(_hps([[-0.98, 0.42], [0.0, 0.36], [0.98, 0.42 + tip], [1.44, -0.04 + tip], [0.6, -0.18], [-0.6, -0.18], [-1.44, -0.04]]), 3), h, m(0.02))
			if not ghost:
				_line(_hp(-0.96, 0.44), _hp(0.96, 0.44 + tip * 0.5), b[L.BASE], m(0.026))
		_:
			_brimmed(tip, h, b)


## Brimmed hats: the work hat, the ranger's peaked one, the fedora. We see
## the crown rise behind the back of the brim, which tips with the head.
func _brimmed(tip: float, h: PackedColorArray, b: PackedColorArray) -> void:
	var shape := style.hat_shape
	var bw := {"campaign": 1.86, "fedora": 1.5}.get(shape, 1.72) as float
	var crown: PackedVector2Array
	match shape:
		"campaign":
			crown = _hps([[-0.98, 0.4], [-0.9, 0.8], [-0.5, 1.3], [-0.16, 1.56], [0.16, 1.56], [0.5, 1.3], [0.9, 0.8], [0.98, 0.4]])
		"fedora":
			crown = _hps([[-0.98, 0.4], [-0.92, 1.02], [-0.7, 1.34], [-0.2, 1.22], [0.2, 1.22], [0.7, 1.34], [0.92, 1.02], [0.98, 0.4]])
		_:
			crown = _smooth(_hps([[-1.0, 0.4], [-0.96, 0.92], [-0.7, 1.3], [0.0, 1.4], [0.7, 1.3], [0.96, 0.92], [1.0, 0.4]]), 3)
	_solid(crown, h, m(0.035))
	if not ghost:
		_line(_hp(-0.98, 0.62), _hp(0.98, 0.62), b[L.OUTLINE], m(0.036) + ol)
		_line(_hp(-0.98, 0.62), _hp(0.98, 0.62), b[L.BASE], m(0.036))
		if shape == "campaign":
			for x: float in [-0.3, 0.4]:
				_line(_hp(x * 0.5, 1.46), _hp(x * 1.5, 0.98), h[L.SHADE], ol)
		else:
			_line(_hp(-0.02, 1.26), _hp(0.04, 0.96), h[L.SHADE], ol)
	var brim := PackedVector2Array()
	var rise := 0.2 + 0.1 * tip
	for i in 24:
		var a := TAU * i / 24.0
		# The sides roll up a little.
		var x := cos(a) * bw
		brim.append(_hp(x, 0.33 + sin(a) * rise + 0.06 * absf(cos(a)) + tip * 0.5 * x / bw))
	_solid(brim, h, m(0.012))
	if not ghost:
		_line(_hp(-bw * 0.6, 0.17), _hp(bw * 0.6, 0.17 + tip * 0.3), h[L.DEEP], ol)


## A close cap's dome: [param wide] at its edge, from [param low] up to
## [param high].
func _dome(wide: float, low: float, high: float, tip: float) -> PackedVector2Array:
	var points := []
	for i in 13:
		var a := PI * i / 12.0
		points.append([-cos(a) * wide, low + 0.12 + sin(a) * (high - low - 0.12)])
	points.append_array([[wide, low + tip], [0.0, low - 0.08], [-wide, low]])
	return _hps(points)


func _puff(at: Vector2, size: float, ramp: PackedColorArray) -> void:
	var ball := PackedVector2Array()
	for i in 14:
		var a := TAU * i / 14.0
		ball.append(at + (_hx * cos(a) + _hy * sin(a)) * size * (1.0 if i % 2 == 0 else 0.86))
	_solid(ball, ramp, m(0.02))
