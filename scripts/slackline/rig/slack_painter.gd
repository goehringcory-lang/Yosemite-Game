class_name SlackPainter
extends RefCounted
## Paints a solved SlackRig skeleton (see slack_rig.gd) the way the game's
## people are painted (FigurePainter32): big head and sturdy limbs, the ramps
## of the walking sheets (ClimberStyle), one dark ink outline round the whole
## person, a shade away from the sun, a base and a light toward it, and a
## darker line where one part lies over another, so there are no joints to
## see. Nothing is anti-aliased: every edge lands on a whole texel of the bake,
## and one texel is one game pixel (SlackFigure.DENSITY).
##
## The figure is built as a list of parts, back to front: far arm, far leg,
## near leg, hips, shirt, head, hat, near arm. Each part is inked first (all
## of them, so the outline runs round the person and not round each piece),
## then filled in order.

const L = preload("res://scripts/climb/v2/art/climber_style.gd")
const LIGHT_DIR := Vector2(-0.6, -0.8)
## Half widths of the limbs in figure px, evenly spaced down each: a thigh
## that thins to the knee, a calf, a loose sleeve, a forearm that thins to
## the wrist.
const THIGH_R := [3.1, 3.05, 2.35]
const SHIN_R := [2.2, 2.4, 1.95, 1.75]
const SLEEVE_R := [2.3, 2.1, 2.15]
const UPPER_R := [1.75, 1.6]
const FORE_R := [1.6, 1.7, 1.35, 1.05]
## How far down the upper arm a short sleeve comes.
const SLEEVE := 0.66
## From this many texels to a pixel there's room for fingers, folds and seams.
const FINE := 2.6
## A limb this many texels to a side has room for a fourth tone round its back.
const ROUNDED := 3.6

var k := 2.0
## How big a mark (an eye, a belt) is against the usual two texels to a pixel.
var m := 1.0
## Hung on the back of the belt: {"chalk": true} for a chalk bag.
var kit := {}
var origin := Vector2.ZERO
var style: ClimberStyle
var light_dir := LIGHT_DIR
var _c: CanvasItem
var _j: Dictionary
## Parts to paint, back to front: {"kind", ...}.
var _parts: Array[Dictionary] = []


func t(p: Vector2) -> Vector2:
	return origin + p * k


func paint(canvas: CanvasItem, joints: Dictionary) -> void:
	_c = canvas
	_j = joints
	m = maxf(k / 2.0, 0.5)
	if style == null:
		style = ClimberStyle.current()
	_parts.clear()
	var far: Array[String] = []
	var near: Array[String] = []
	for side in ["l", "r"]:
		if _j["far_" + side]:
			far.append(side)
		else:
			near.append(side)
	for side in far:
		_arm(side, true)
		_leg(side, true)
	for side in near:
		_leg(side, false)
	_torso()
	_head()
	for side in near:
		_arm(side, false)
	# the outline first, under everything, then each part over the last
	for p in _parts:
		_ink(p)
	for p in _parts:
		_fill(p)
	_c = null


# ------------------------------------------------------------------ parts

## A round limb between figure-space points, its half widths (figure px) spaced
## evenly along it. [param cut] ends it square, as a sleeve does.
func _limb(a: Vector2, b: Vector2, radii: Array, ramp: PackedColorArray, far := false, seam := true, cut := false) -> void:
	_parts.append({"kind": "limb", "a": t(a), "b": t(b), "radii": radii.map(func(r: float) -> float: return r * k),
		"ramp": L.far(ramp) if far else ramp, "seam": seam, "cut": cut})


## A filled outline in texels. [param shade] false leaves it flat.
func _shape(points: PackedVector2Array, ramp: PackedColorArray, shade := true, far := false) -> void:
	var clean := _sanitize(points)
	if clean.is_empty():
		return
	_parts.append({"kind": "shape", "points": clean, "ramp": L.far(ramp) if far else ramp, "shade": shade})


## A flat patch of one colour, with no line round it.
func _shape_flat(points: PackedVector2Array, color: Color) -> void:
	_parts.append({"kind": "flat", "points": points, "color": color})


## Small flat marks (eyes, a belt, a band), drawn in order with the parts.
func _mark(r: Rect2, color: Color) -> void:
	_parts.append({"kind": "mark", "rect": Rect2(r.position.round(), r.size.round().max(Vector2.ONE)), "color": color})


func _stroke(a: Vector2, b: Vector2, color: Color, width := 1.0) -> void:
	_parts.append({"kind": "stroke", "a": a, "b": b, "color": color, "width": width})


func _ink(p: Dictionary) -> void:
	match p.kind:
		"limb":
			_chain(p.a, p.b, p.radii, 1.0, 1.0, Vector2.ZERO, p.ramp[L.OUTLINE], p.cut)
		"shape":
			for grown in Geometry2D.offset_polygon(p.points, 1.0, Geometry2D.JOIN_ROUND):
				_poly(grown, p.ramp[L.OUTLINE])


func _fill(p: Dictionary) -> void:
	match p.kind:
		"limb":
			var r: PackedColorArray = p.ramp
			var a: Vector2 = p.a
			var b: Vector2 = p.b
			var radii: Array = p.radii
			if p.seam:
				_chain(a, b, radii, 1.0, 0.8, Vector2.ZERO, r[L.DEEP], p.cut)
			var big := float(radii.max()) >= ROUNDED
			_chain(a, b, radii, 1.0, 0.0, Vector2.ZERO, _core(r) if big else r[L.SHADE], p.cut)
			var d := b - a
			var n := Vector2(-d.y, d.x).normalized() if d.length() > 0.1 else Vector2(-1, 0)
			if n.dot(light_dir) < 0.0:
				n = -n
			if big:
				_chain(a, b, radii, 0.86, 0.0, n * 0.14, r[L.SHADE], p.cut)
			_chain(a, b, radii, 0.66 if big else 0.74, 0.0, n * (0.32 if big else 0.24), r[L.BASE], p.cut)
			if float(radii.max()) >= 3.0:
				_chain(a, b, radii, 0.24, 0.0, n * 0.54, r[L.LIGHT], p.cut)
		"shape":
			var r: PackedColorArray = p.ramp
			var pts: PackedVector2Array = p.points
			for grown in Geometry2D.offset_polygon(pts, 0.8, Geometry2D.JOIN_ROUND):
				_poly(grown, r[L.DEEP])
			if not p.shade:
				_poly(pts, r[L.BASE])
				return
			_poly(pts, r[L.SHADE])
			var lit := Transform2D(0.0, light_dir * 3.0) * pts
			for part in Geometry2D.intersect_polygons(pts, lit):
				_poly(part, r[L.BASE])
			# the side turned right away goes a step darker
			for part in Geometry2D.clip_polygons(pts, Transform2D(0.0, light_dir * 1.5 * m) * pts):
				if not Geometry2D.is_polygon_clockwise(part):
					_poly(part, _core(r))
			for part in Geometry2D.clip_polygons(pts, Transform2D(0.0, -light_dir * 2.0) * pts):
				if not Geometry2D.is_polygon_clockwise(part):
					_poly(part, r[L.LIGHT])
		"flat":
			_poly(p.points, p.color)
		"mark":
			_c.draw_rect(p.rect, p.color)
		"stroke":
			_c.draw_line(p.a, p.b, p.color, p.width)


## The tone where a rounded form turns right away from the sun.
static func _core(ramp: PackedColorArray) -> Color:
	return ramp[L.SHADE].lerp(ramp[L.DEEP], 0.5)


## A shadow falling on part of what's already painted: [param points] clipped
## to [param on], in one flat [param color].
func _cast(points: PackedVector2Array, on: PackedVector2Array, color: Color) -> void:
	for part in Geometry2D.intersect_polygons(points, on):
		if not Geometry2D.is_polygon_clockwise(part):
			_shape_flat(part, color)


## A limb's outline in [param col]: its half widths times [param by] and grown
## by [param grow], moved over by [param off] of the width.
func _chain(a: Vector2, b: Vector2, radii: Array, by: float, grow: float, off: Vector2, col: Color, cut := false) -> void:
	var n := radii.size() - 1
	for i in n:
		_caps(a.lerp(b, float(i) / n) + off * float(radii[i]), a.lerp(b, float(i + 1) / n) + off * float(radii[i + 1]),
			float(radii[i]) * by + grow, float(radii[i + 1]) * by + grow, col, cut and i == n - 1)


func _caps(a: Vector2, b: Vector2, ra: float, rb: float, col: Color, cut := false) -> void:
	var d := b - a
	var len := d.length()
	if len < 0.5:
		_c.draw_circle(a, maxf(ra, rb), col)
		return
	var n := Vector2(-d.y, d.x) / len
	_c.draw_colored_polygon(PackedVector2Array([a + n * ra, b + n * rb, b - n * rb, a - n * ra]), col)
	_c.draw_circle(a, ra, col)
	if not cut:
		_c.draw_circle(b, rb, col)


func _poly(points: PackedVector2Array, col: Color) -> void:
	if points.size() < 3 or Geometry2D.triangulate_polygon(points).is_empty():
		return
	_c.draw_colored_polygon(points, col)


# ------------------------------------------------------------- legs

func _leg(side: String, far: bool) -> void:
	var hip: Vector2 = _j["hip_" + side]
	var knee: Vector2 = _j["knee_" + side]
	var foot: Vector2 = _j["foot_" + side]
	var toe: Vector2 = _j["toe_" + side]
	var bare: bool = style.bottom_style in ["shorts", "skirt", "dress"]
	var cloth := L.far(style.pants) if far else style.pants
	var ankle := foot + (knee - foot).normalized() * 2.6
	_shoe(foot, toe, far)
	_limb(knee, ankle, [2.0, 2.2, 1.7, 1.3] if bare else SHIN_R, style.skin if bare else style.pants, far)
	_limb(hip, knee, THIGH_R, style.pants, far, false)
	if k < FINE:
		return
	# the seam down the outside, the folds where the knee bends, and the cuff
	var down := (knee - hip).normalized()
	var out := Vector2(-down.y, down.x)
	var shin := (ankle - knee).normalized()
	var over := Vector2(-shin.y, shin.x)
	var bend := absf(down.angle_to(shin))
	var inner := out * (-1.0 if down.cross(shin) < 0.0 else 1.0)
	if bend > 0.25:
		for i in 2:
			var from := knee - down * (0.9 - i * 1.7) + inner * 1.9
			_stroke(t(from), t(from - inner * (2.2 - i * 0.5) + down * 0.5), cloth[L.DEEP], m * 0.6)
	_stroke(t(hip + down * 2.4 - out * 0.4), t(hip + down * 5.2 + out * 0.3), cloth[L.SHADE], m * 0.6)
	if bare:
		_stroke(t(knee - down * 0.6 - out * 2.3), t(knee - down * 0.6 + out * 2.3), cloth[L.DEEP], m * 0.6)
	else:
		_stroke(t(ankle - over * 1.7 - shin * 0.3), t(ankle + over * 1.7 - shin * 0.3), cloth[L.DEEP], m * 0.6)
		_stroke(t(ankle - over * 1.6 + shin * 0.4), t(ankle + over * 1.6 + shin * 0.4), cloth[L.LIGHT], m * 0.6)


## An approach shoe, from the heel when it points away down the line, or from
## the side: a pale line of rand over a dark sole.
func _shoe(foot: Vector2, toe: Vector2, far: bool) -> void:
	var ramp := L.far(style.shoe) if far else style.shoe
	var ahead := toe.x - foot.x
	# upside down, the sole is on top
	var down := Vector2(1.0, -1.0 if (_j.up as Vector2).y > 0.3 else 1.0)
	if absf(ahead) < 1.5 and k >= FINE:
		var c := foot + Vector2(ahead * 0.35, 0.0)
		var pts := PackedVector2Array()
		for q: Vector2 in [Vector2(-1.5, -3.3), Vector2(1.5, -3.3), Vector2(1.75, -1.9), Vector2(2.15, -0.4), Vector2(1.9, 0.5), Vector2(-1.9, 0.5), Vector2(-2.15, -0.4), Vector2(-1.75, -1.9)]:
			pts.append(t(c + q * down))
		_shape(pts, ramp)
		_mark(Rect2(t(c + Vector2(-0.45, -3.4) * down), Vector2(0.9, 2.0) * k * down).abs(), ramp[L.DEEP])
		_mark(Rect2(t(c + Vector2(-1.95, -0.55) * down), Vector2(3.9 * k, m * 0.6)), style.tape[L.BASE])
		_mark(Rect2(t(c + Vector2(-2.0, -0.1) * down), Vector2(4.0, 0.75) * k * down).abs(), style.rubber[L.BASE])
		return
	var heel := foot + Vector2(-ahead * 0.3, 0.0)
	_limb(heel + Vector2(0, -1.0), toe + Vector2(0, -0.8), [1.9, 2.0, 1.6], style.shoe, far)
	var x0 := minf(heel.x, toe.x) - 1.4
	var x1 := maxf(heel.x, toe.x) + 1.4
	var at := t(Vector2(x0, foot.y + 0.3))
	if k >= FINE:
		var dir := signf(ahead)
		for i in 2:
			_mark(Rect2(t(foot + Vector2(dir * (0.9 + i * 1.0), -2.5 + i * 0.4)), Vector2(0.9 * k, m * 0.6)), style.tape[L.BASE])
		_mark(Rect2(at - Vector2(0, m * 0.6), Vector2((x1 - x0) * k, m * 0.6)), style.tape[L.BASE])
	_mark(Rect2(at, Vector2((x1 - x0) * k, 2.0 * m)), style.rubber[L.BASE])


# ------------------------------------------------------------- torso

func _torso() -> void:
	var j := _j
	var sl: Vector2 = j.shoulder_l
	var sr: Vector2 = j.shoulder_r
	var hl: Vector2 = j.hip_l
	var hr: Vector2 = j.hip_r
	var up: Vector2 = j.up
	var across := Vector2(-up.y, up.x)
	var ak: float = j.across_k
	var waist_w := 4.0 * (0.6 + 0.4 * ak)
	var pelvis: Vector2 = j.pelvis
	var waist := pelvis + up * 3.0
	var chest: Vector2 = j.chest
	var side := (sl - sr).normalized() if sl.distance_to(sr) > 0.1 else across
	# the hips
	var seat := PackedVector2Array([t(hl - across * 2.0 + up * 3.4), t(hr + across * 2.0 + up * 3.4),
		t(hr + across * 1.8 - up * 1.4), t(pelvis - up * 1.8), t(hl - across * 1.8 - up * 1.4)])
	_shape(Geometry2D.convex_hull(seat), style.pants, false)
	# the shirt: broad at the shoulders, in to the waist
	var shirt := PackedVector2Array([
		t(sl + up * 1.2 + side * 1.4), t(chest + up * 2.0 + side * 1.6), t(chest + up * 2.0 - side * 1.6),
		t(sr + up * 1.2 - side * 1.4), t(sr - up * 1.4 - side * 1.0), t(waist - side * waist_w),
		t(waist + side * waist_w), t(sl - up * 1.4 + side * 1.0)])
	_shape(shirt, style.shirt)
	# the head's shadow on the shoulders, away from the sun
	var under := t((j.head as Vector2) - up * SlackRig.HEAD_R * 0.95) - light_dir * k * 0.8
	_cast(_oval(under, SlackRig.HEAD_R * k * 0.8, SlackRig.HEAD_R * k * 0.42, j.head_a), shirt, style.shirt[L.SHADE])
	_cast(_oval(under + up * k * 0.5, SlackRig.HEAD_R * k * 0.55, SlackRig.HEAD_R * k * 0.28, j.head_a), shirt, _core(style.shirt))
	# the belt and buckle, and the collar
	_stroke(t(waist - side * waist_w * 0.95 - up * 0.4), t(waist + side * waist_w * 0.95 - up * 0.4), style.pants[L.OUTLINE], 2.0 * m)
	if not j.back:
		_mark(Rect2(t(waist - up * 0.4) - Vector2(2, 1) * m, Vector2(4, 3) * m), style.steel[L.LIGHT])
	var nk := j.neck as Vector2
	_limb(nk + up * (1.7 if _j.back else 0.2), nk + up * 2.4, [2.0, 1.9], style.skin, false, false)
	var v := t(nk + up * 0.6)
	if j.back:
		_back(waist, up, side, ak)
		return
	_stroke(v + Vector2(-5, -1) * m, v + Vector2(0, 4) * m, style.shirt[L.DEEP], 2.0 * m)
	_stroke(v + Vector2(5, -1) * m, v + Vector2(0, 4) * m, style.shirt[L.DEEP], 2.0 * m)


## The back of the shirt and trousers: a collar and a yoke, the cloth pulled
## into folds from the arms to the small of the back, two pockets, and the
## chalk bag if there's one on the belt.
func _back(waist: Vector2, up: Vector2, side: Vector2, ak: float) -> void:
	var sl: Vector2 = _j.shoulder_l
	var sr: Vector2 = _j.shoulder_r
	var nk: Vector2 = _j.neck
	var chest: Vector2 = _j.chest
	var shirt := style.shirt
	var thin := m * 0.6 if k >= FINE else m
	_stroke(t(sl - up * 1.6 - side * 0.6), t(sr - up * 1.6 + side * 0.6), shirt[L.SHADE], thin)
	if k >= FINE:
		var collar := PackedVector2Array([t(nk + side * 2.5 * ak - up * 0.2), t(nk + side * 2.15 * ak + up * 1.5),
			t(nk - side * 2.15 * ak + up * 1.5), t(nk - side * 2.5 * ak - up * 0.2), t(nk - up * 0.75)])
		_shape(collar, shirt, false)
		_stroke(t(nk + side * 2.1 * ak + up * 1.4), t(nk - side * 2.1 * ak + up * 1.4), shirt[L.LIGHT], thin)
	else:
		_stroke(t(sl + up * 1.8 - side * 3.0 * ak), t(sr + up * 1.8 + side * 3.0 * ak), shirt[L.DEEP], 2.0 * m)
	if ak < 0.5:
		return
	if k >= FINE:
		# the raised arm pulls the shirt up its own side
		for s in [-1.0, 1.0]:
			var arm: String = "l" if s > 0.0 else "r"
			var pull := clampf(((_j["elbow_" + arm] as Vector2) - (_j["shoulder_" + arm] as Vector2)).normalized().dot(up) * 0.5 + 0.5, 0.0, 1.0)
			var pit: Vector2 = chest - up * 1.9 + side * s * 4.2
			for i in 2:
				var to: Vector2 = waist + up * (2.4 + pull * 1.6 - i * 1.5) + side * s * (1.4 - i * 0.3)
				_stroke(t(pit - up * i * 1.7), t(pit.lerp(to, 0.62 + 0.2 * pull) - up * i * 0.6), shirt[L.SHADE if i else L.DEEP], thin)
			# a shoulder blade catching the light
			if side.dot(light_dir) * s > 0.0:
				_stroke(t(chest - up * 1.0 + side * s * 1.5), t(chest - up * 3.0 + side * s * 2.7), shirt[L.LIGHT], m)
		_stroke(t(chest - up * 2.6), t(waist + up * 1.4), shirt[L.SHADE], thin)
		for x in [-2.6, -0.9, 1.2, 2.9]:
			_stroke(t(waist + side * x + up * 0.3), t(waist + side * (x * 0.86) + up * (1.2 + 0.5 * absf(sin(x * 3.0)))), shirt[L.DEEP], thin)
		# the seat seam, and the belt's loops
		_stroke(t(waist - up * 0.8), t(waist - up * 4.4), style.pants[L.DEEP], thin)
		for x in [-2.9, 2.9]:
			_mark(Rect2(t(waist + side * x + up * 0.1), Vector2(m * 0.7, 1.4 * k)), style.pants[L.LIGHT])
	for s in [-1.0, 1.0]:
		var at := t(waist - up * 2.6 + side * s * 1.9)
		if k >= FINE:
			var pocket := PackedVector2Array([at + Vector2(-1.35, -0.7) * k, at + Vector2(1.35, -0.7) * k, at + Vector2(1.3, 0.9) * k, at + Vector2(0, 1.6) * k, at + Vector2(-1.3, 0.9) * k])
			for i in pocket.size():
				_stroke(pocket[i], pocket[(i + 1) % pocket.size()], style.pants[L.DEEP], thin)
			_stroke(pocket[0] + Vector2(1, m), pocket[1] + Vector2(-1, m), style.pants[L.LIGHT], thin)
			continue
		_mark(Rect2(at - Vector2(2, 1) * m, Vector2(4, 1) * m), style.pants[L.DEEP])
		_mark(Rect2(at - Vector2(2, 0) * m, Vector2(1, 3) * m), style.pants[L.SHADE])
	if kit.get("chalk", false):
		var bag := t(waist - up * 1.6)
		_shape(PackedVector2Array([bag + Vector2(-2.6, -2) * m, bag + Vector2(2.6, -2) * m, bag + Vector2(2.9, 3.0) * m, bag + Vector2(1.8, 4.8) * m, bag + Vector2(-1.8, 4.8) * m, bag + Vector2(-2.9, 3.0) * m]), style.chalk_bag)
		_mark(Rect2(bag + Vector2(-2.6, -3) * m, Vector2(5.2, 1.4) * m), Color("f5eee0"))
		if k >= FINE:
			_stroke(bag + Vector2(-2.4, 1.2) * m, bag + Vector2(2.4, 1.2) * m, style.chalk_bag[L.DEEP], thin)


# ------------------------------------------------------------- arms

func _arm(side: String, far: bool) -> void:
	var sh: Vector2 = _j["shoulder_" + side]
	var el: Vector2 = _j["elbow_" + side]
	var wr: Vector2 = _j["wrist_" + side]
	var long: bool = style.top_cut in ["sweater", "jacket", "puffy"]
	_hand(side, far)
	if long:
		_limb(el, wr, [1.95, 1.9, 1.6], style.shirt, far)
		_limb(sh, el, [2.35, 2.2, 2.05], style.shirt, far, false)
		return
	_limb(el, wr, FORE_R, style.skin, far)
	_limb(sh, el, UPPER_R, style.skin, far, false)
	var hem := sh.lerp(el, SLEEVE)
	_limb(sh, hem, SLEEVE_R, style.shirt, far, false, true)
	if k >= FINE:
		var cloth := L.far(style.shirt) if far else style.shirt
		var d := (el - sh).normalized()
		var n := Vector2(-d.y, d.x)
		# the hem over the arm, the seam it's set in at, and creases in the crook
		var low := n * (1.0 if n.y > 0.0 else -1.0)
		_stroke(t(hem - n * 2.2), t(hem + n * 2.2), cloth[L.OUTLINE], m * 0.6)
		_stroke(t(hem - n * 2.0 - d * 0.55), t(hem + n * 2.0 - d * 0.55), cloth[L.SHADE], m * 0.6)
		_stroke(t(sh + low * 2.2 - d * 0.4), t(sh - low * 0.2 - d * 1.2), cloth[L.DEEP], m * 0.6)
		for i in 2:
			_stroke(t(sh + d * (0.8 + i * 1.3) + low * 2.0), t(sh + d * (1.4 + i * 1.3) + low * 0.4), cloth[L.DEEP if i == 0 else L.SHADE], m * 0.6)


## The hand: a mitt with a thumb when it's small; close to, a palm and four
## fingers, spread to feel for balance and closing as the body tenses (flex).
func _hand(side: String, far: bool) -> void:
	var wr: Vector2 = _j["wrist_" + side]
	var dir: Vector2 = _j["hand_dir_" + side]
	var flex := float(_j.flex)
	var across := Vector2(dir.y, -dir.x)
	if across.y > 0.0:
		across = -across
	if k < FINE:
		var hand := wr + dir * 1.0
		_limb(wr + dir * 0.3, hand, [1.4, 1.7 + 0.25 * flex], style.skin, far, false)
		var thumb := hand + across * 1.4
		_limb(thumb, thumb, [0.8, 0.8], style.skin, far, false)
		return
	var palm := wr + dir * 1.5
	var long := lerpf(1.75, 0.7, clampf(flex, 0.0, 1.0))
	var fan := lerpf(0.2, 0.08, clampf(flex, 0.0, 1.0))
	for i in 4:
		var f := i - 1.5
		var from := palm + dir * 0.55 + across * f * 0.66
		var way := dir.rotated(f * fan * signf(dir.cross(across)))
		_limb(from, from + way * long * (1.0 - 0.09 * absf(f - 0.3)), [0.5, 0.38], style.skin, far, true)
	var root := wr + dir * 0.9 + across * 0.9
	_limb(root, root + (dir * 0.75 + across).normalized() * 1.5, [0.6, 0.45], style.skin, far, true)
	_limb(wr + dir * 0.2, palm, [1.05, 1.35, 1.4], style.skin, far, false)


# ------------------------------------------------------------- head

func _head() -> void:
	var j := _j
	var hc: Vector2 = j.head
	var a: float = j.head_a
	var up := Vector2(sin(a), -cos(a))
	var right := Vector2(cos(a), sin(a))
	var turn := clampf(float(j.yaw) * 0.9 + float((j.gaze as Vector2).x) * 0.25, -1.0, 1.0)
	var skin := style.skin
	var hair := style.hair
	var back: bool = j.back
	var c := t(hc)
	var kr := SlackRig.HEAD_R * k
	var face := _oval(c, kr, kr * 0.96, a)
	# long hair hangs behind the neck
	if style.hair_style == "long" and not back:
		_shape(_oval(c - up * kr * 0.5 - right * turn * kr * 0.3, kr * 1.05, kr * 0.95, a), hair)
	# ears
	if absf(turn) < 0.85:
		for s in [-1.0, 1.0]:
			var ear: Vector2 = c + right * s * kr * 0.95 * (1.0 - absf(turn) * 0.3) - up * kr * 0.1
			_shape(_oval(ear, 3.0 * m, 3.6 * m, a), skin, false)
	_shape(face, skin)
	if back and style.hair_style != "bald":
		_hair_behind(c, kr, up, right)
	elif style.hair_style != "bald":
		# the hair: a cap down to the fringe
		var lean := right * turn * kr * -0.16
		var cap := _oval(c + up * kr * 0.1 + lean, kr * 1.08, kr * 1.02, a)
		var keep := PackedVector2Array([c + up * kr * 0.34 - right * kr * 1.6, c + up * kr * 0.46,
			c + up * kr * 0.34 + right * kr * 1.6, c + up * kr * 2.0 + right * kr * 1.6, c + up * kr * 2.0 - right * kr * 1.6])
		for part in Geometry2D.intersect_polygons(cap, keep):
			_shape(part, hair)
		for s in [-1.0, 1.0]:
			var lock: Vector2 = c + right * s * kr * 0.84 + up * kr * 0.2 + lean
			_shape(_oval(lock, kr * 0.22, kr * 0.42, a), hair, false)
	if not back:
		if style.hat_kind not in ["none", "headband", "beanie"]:
			# the brim's shadow over the brow
			_cast(PackedVector2Array([c + up * kr * 0.7 - right * kr * 1.2, c + up * kr * 0.7 + right * kr * 1.2,
				c + up * kr * 0.12 + right * kr * 1.2, c + up * kr * 0.2, c + up * kr * 0.12 - right * kr * 1.2]), face, skin[L.SHADE])
		_face(c, kr, up, right, turn)
	_hat(c, kr, up, right, turn)


## The back of the head: hair to the nape in locks, combed down from under the
## hat, and whatever hangs below it.
func _hair_behind(c: Vector2, kr: float, up: Vector2, right: Vector2) -> void:
	var hair := style.hair
	var kind := style.hair_style
	var thin := m * 0.6 if k >= FINE else m
	var at := func(x: float, y: float) -> Vector2: return c + right * x * kr + up * y * kr
	# how far down it comes, and how ragged its end is
	var low: float = {"long": -2.0, "wild": -1.05}.get(kind, -0.82)
	var wide: float = {"long": 1.1, "wild": 1.24}.get(kind, 1.03)
	var pts := PackedVector2Array()
	for i in 13:
		var turn := PI * i / 12.0
		var burst := 1.0 + (0.12 * (i % 2) if kind == "wild" else 0.0)
		pts.append(at.call(cos(turn) * wide * burst, sin(turn) * 1.08 * burst))
	pts.append(at.call(-wide * 0.97, -0.3))
	var locks := 7
	for i in locks + 1:
		var u := float(i) / locks
		var x := lerpf(-0.8, 0.8, u) * (1.12 if kind == "long" else 1.0)
		var round_off := 0.3 * absf(u - 0.5) * 2.0 * absf(u - 0.5) * 2.0
		pts.append(at.call(x, low + round_off))
		if i < locks:
			pts.append(at.call(x + 0.8 / locks, low + 0.17 + round_off))
	pts.append(at.call(wide * 0.97, -0.3))
	_shape(pts, hair)
	# the locks: darker partings, and a sheen across them on the bright side
	var lit := signf(right.dot(light_dir))
	for i in 8:
		var u := (i + 0.5) / 8.0 * 2.0 - 1.0
		var top: Vector2 = at.call(u * 0.66, 0.42)
		var mid: Vector2 = at.call(u * 0.9, -0.12)
		var end: Vector2 = at.call(u * 0.78, low + 0.24 + 0.2 * absf(u))
		_stroke(top, mid, hair[L.DEEP], thin)
		_stroke(mid, end, hair[L.DEEP], thin)
		if k >= FINE and u * lit > -0.35:
			var q: Vector2 = at.call(u * 0.86 + 0.07, 0.12 - 0.2 * absf(u))
			_stroke(q, q - up * kr * (0.34 if u * lit > 0.2 else 0.18), hair[L.LIGHT] if u * lit > 0.2 else hair[L.BASE].lerp(hair[L.LIGHT], 0.5), m)
	match kind:
		"braid":
			for i in 5:
				_shape(_oval(at.call(0.05 * (1 if i % 2 else -1), low - 0.12 - i * 0.3), kr * (0.27 - 0.025 * i), kr * 0.2, _j.head_a), hair)
			_shape(_oval(at.call(0.0, low - 1.62), kr * 0.13, kr * 0.12, _j.head_a), style.shirt, false)
			_shape(_oval(at.call(0.0, low - 1.86), kr * 0.13, kr * 0.2, _j.head_a), hair, false)
		"bun":
			_shape(_oval(at.call(0.0, -0.42), kr * 0.46, kr * 0.4, _j.head_a), hair)
			_stroke(at.call(-0.24, -0.34), at.call(0.24, -0.5), hair[L.DEEP], thin)


## The face, to the walking sheets' pattern: tall dark eyes with a glint,
## brows, a nose in shade, a mouth, and a touch of colour on the cheeks.
func _face(c: Vector2, kr: float, up: Vector2, right: Vector2, turn: float) -> void:
	var skin := style.skin
	var ink := Color("0e0a12")
	var flex := float(_j.flex)
	var shift := right * turn * kr * 0.42
	for s in [-1.0, 1.0]:
		if s * turn > 0.55:
			continue
		var eye: Vector2 = c + right * s * kr * 0.4 + shift - up * kr * 0.08
		_mark(Rect2(eye - Vector2(1.5, 2.5) * m, Vector2(3, 5) * m), ink)
		_mark(Rect2(eye - Vector2(1.5, 2.5) * m, Vector2(1, 2) * m), Color("fffaf0"))
		var brow: Vector2 = eye + up * 5.0 * m
		var tilt: float = s * (2.0 if flex > 0.4 else 0.0)
		_stroke(brow + Vector2(-2.5, tilt * 0.5) * m, brow + Vector2(2.5, -tilt * 0.5) * m, style.hair[L.SHADE], m)
		var cheek: Vector2 = eye - (up * 5.0 - right * s * 2.0) * m
		_mark(Rect2(cheek - Vector2(2, 1) * m, Vector2(4, 2) * m), skin[L.BASE].lerp(Color("e8786c"), 0.55))
	var nose := c + right * turn * kr * 0.62 - up * kr * 0.3
	_mark(Rect2(nose - Vector2(1, 0) * m, Vector2(2, 2) * m), skin[L.SHADE])
	var mouth := c + right * turn * kr * 0.36 - up * kr * 0.56
	if flex > 0.7:
		_mark(Rect2(mouth - Vector2(2, 1) * m, Vector2(4, 4) * m), Color("5e1420"))
	else:
		_mark(Rect2(mouth - Vector2(3, 0) * m, Vector2(6, 2) * m), Color("a04a44"))
	if style.beard != "none":
		var chin := c - up * kr * (0.78 if style.beard == "short" else 0.95) + right * turn * kr * 0.3
		_shape(_oval(chin, kr * 0.5, kr * (0.26 if style.beard == "short" else 0.55), _j.head_a), style.hair, false)
		_mark(Rect2(mouth - Vector2(2, 0) * m, Vector2(4, 1) * m), Color("5e1420"))
	if style.glasses or style.shades:
		var last := Vector2.INF
		for s in [-1.0, 1.0]:
			var eye: Vector2 = c + right * s * kr * 0.4 + shift - up * kr * 0.08
			if style.shades:
				_mark(Rect2(eye - Vector2(3, 2) * m, Vector2(6, 4) * m), Color("1e1824"))
			else:
				for e: Array in [[Vector2(-3, -3), Vector2(6, 1)], [Vector2(-3, 3), Vector2(6, 1)], [Vector2(-3, -3), Vector2(1, 6)], [Vector2(3, -3), Vector2(1, 6)]]:
					_mark(Rect2(eye + e[0] * m, e[1] * m), Color("2a1b14"))
			if last != Vector2.INF:
				_stroke(last, eye, Color("2a1b14"), m)
			last = eye


func _hat(c: Vector2, kr: float, up: Vector2, right: Vector2, turn: float) -> void:
	var hat := style.hat
	var a: float = _j.head_a
	match style.hat_kind:
		"none":
			return
		"headband":
			_stroke(c + up * kr * 0.45 - right * kr, c + up * kr * 0.45 + right * kr, hat[L.BASE], 5.0 * m)
		"beanie", "cap":
			var top := c + up * kr * 0.42
			var keep := PackedVector2Array([top - right * kr * 1.6, top + right * kr * 1.6,
				top + right * kr * 1.6 + up * kr * 2.0, top - right * kr * 1.6 + up * kr * 2.0])
			for part in Geometry2D.intersect_polygons(_oval(c + up * kr * 0.2, kr * 1.12, kr * 1.1, a), keep):
				_shape(part, hat)
			if style.hat_kind == "beanie":
				_stroke(top - right * kr * 1.05, top + right * kr * 1.05, hat[L.SHADE], 5.0 * m)
				_shape(_oval(c + up * kr * 1.36, 4.0 * m, 4.0 * m, a), hat, false)
			elif not _j.back:
				var dir := signf(turn) if absf(turn) > 0.2 else 1.0
				_shape(PackedVector2Array([top + right * dir * kr * 0.3 + up * 3.0 * m, top + right * dir * kr * 1.7 + up * m,
					top + right * dir * kr * 1.65 - up * 3.0 * m, top + right * dir * kr * 0.3 - up * 2.0 * m]), hat, false)
		_:
			_wide_hat(c, kr, up, right, a)


## The wide-brimmed hat: the brim dips fore and aft and curls up at the sides,
## its underside in shade, under a crown pinched along the top.
func _wide_hat(c: Vector2, kr: float, up: Vector2, right: Vector2, a: float) -> void:
	var hat := style.hat
	var fine := k >= FINE
	var brim := c + up * kr * 0.62
	if fine and _j.back:
		# the shadow it throws on the hair
		_shape_flat(PackedVector2Array([brim - right * kr * 1.0, brim + right * kr * 1.0, brim + right * kr * 0.94 - up * kr * 0.46,
			brim - up * kr * 0.62, brim - right * kr * 0.94 - up * kr * 0.46]), style.hair[L.SHADE].lerp(style.hair[L.DEEP], 0.5))
	var pts := PackedVector2Array()
	var under := PackedVector2Array()
	for i in 28:
		var turn := TAU * i / 28.0
		var x := cos(turn)
		var curl := 0.2 * x * x * absf(x)
		pts.append(brim + right * x * kr * 1.76 - up * kr * (sin(turn) * 0.36 - curl))
		if sin(turn) > -0.02:
			under.append(brim + right * x * kr * 1.7 - up * kr * (sin(turn) * 0.33 - curl))
	_shape(pts, hat)
	if fine:
		# the near edge: a lit rolled rim with the shaded underside below it
		for i in range(under.size() - 1, -1, -1):
			under.append(under[i] + up * kr * 0.13)
		_shape_flat(under, hat[L.SHADE])
		for i in under.size() / 2 - 1:
			_stroke(under[i], under[i + 1], hat[L.DEEP], m * 0.6)
	var top := brim + up * kr * 0.95
	var crown := PackedVector2Array([brim + right * kr * 0.98 - up * kr * 0.04, brim + right * kr * 0.9 + up * kr * 0.5, top + right * kr * 0.7,
		top + right * kr * 0.36 + up * kr * 0.13, top - up * kr * 0.03, top - right * kr * 0.36 + up * kr * 0.13, top - right * kr * 0.7,
		brim - right * kr * 0.9 + up * kr * 0.5, brim - right * kr * 0.98 - up * kr * 0.04, brim - up * kr * 0.14])
	_shape(crown, hat)
	if not fine:
		_stroke(brim + up * 4.0 * m - right * kr * 0.9, brim + up * 4.0 * m + right * kr * 0.9, style.shirt2[L.LIGHT], 3.0 * m)
		return
	# the pinch, and a crease down each side of it
	_stroke(top + up * kr * 0.02, top - up * kr * 0.36, hat[L.DEEP], m)
	for s in [-1.0, 1.0]:
		_stroke(top + right * s * kr * 0.42, top + right * s * kr * 0.56 - up * kr * 0.34, hat[L.SHADE], m * 0.6)
	# the band follows the crown round, knotted at one side
	var band := PackedVector2Array()
	for i in 9:
		var x := i / 4.0 - 1.0
		band.append(brim + right * x * kr * 0.99 + up * kr * (0.02 - 0.12 * (1.0 - x * x)))
	for i in range(8, -1, -1):
		var x := i / 4.0 - 1.0
		band.append(brim + right * x * kr * 0.95 + up * kr * (0.27 - 0.12 * (1.0 - x * x)))
	_shape(band, style.shirt2)
	var knot := brim - right * kr * 0.62 + up * kr * 0.1
	_mark(Rect2(knot - Vector2(1.6, 1.8) * m, Vector2(3.0, 3.4) * m), style.shirt2[L.DEEP])
	_mark(Rect2(knot - Vector2(1.0, 1.2) * m, Vector2(1.8, 1.8) * m), style.shirt2[L.LIGHT])


## An ellipse as a polygon, turned by [param a].
static func _oval(c: Vector2, rx: float, ry: float, a := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := 20 if rx > 6.0 else 10
	for i in n:
		var t_ := TAU * i / n
		out.append(c + Vector2(cos(t_) * rx, sin(t_) * ry).rotated(a))
	return out


func _sanitize(points: PackedVector2Array) -> PackedVector2Array:
	var clean := PackedVector2Array()
	for p in points:
		if clean.is_empty() or clean[clean.size() - 1].distance_squared_to(p) > 0.01:
			clean.append(p)
	if clean.size() >= 2 and clean[0].distance_squared_to(clean[clean.size() - 1]) <= 0.01:
		clean.remove_at(clean.size() - 1)
	if clean.size() < 3 or Geometry2D.triangulate_polygon(clean).is_empty():
		clean = Geometry2D.convex_hull(clean)
		if clean.size() > 1 and clean[0].distance_squared_to(clean[clean.size() - 1]) <= 0.01:
			clean.remove_at(clean.size() - 1)
		if clean.size() < 3 or Geometry2D.triangulate_polygon(clean).is_empty():
			return PackedVector2Array()
	return clean
