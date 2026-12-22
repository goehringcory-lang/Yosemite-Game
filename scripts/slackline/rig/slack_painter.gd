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
## Half widths of the limbs, in figure px.
const THIGH_R := [3.0, 2.3]
const SHIN_R := [2.3, 1.7]
const UPPER_R := [2.4, 1.9]
const FORE_R := [1.8, 1.4]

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

## A tapered round limb between figure-space points with radii in figure px.
func _limb(a: Vector2, b: Vector2, ra: float, rb: float, ramp: PackedColorArray, far := false, seam := true) -> void:
	_parts.append({"kind": "limb", "a": t(a), "b": t(b), "ra": ra * k, "rb": rb * k,
		"ramp": L.far(ramp) if far else ramp, "seam": seam})


## A filled outline in texels. [param shade] false leaves it flat.
func _shape(points: PackedVector2Array, ramp: PackedColorArray, shade := true, far := false) -> void:
	var clean := _sanitize(points)
	if clean.is_empty():
		return
	_parts.append({"kind": "shape", "points": clean, "ramp": L.far(ramp) if far else ramp, "shade": shade})


## Small flat marks (eyes, a belt, a band), drawn in order with the parts.
func _mark(r: Rect2, color: Color) -> void:
	_parts.append({"kind": "mark", "rect": Rect2(r.position.round(), r.size.round().max(Vector2.ONE)), "color": color})


func _stroke(a: Vector2, b: Vector2, color: Color, width := 1.0) -> void:
	_parts.append({"kind": "stroke", "a": a, "b": b, "color": color, "width": width})


func _ink(p: Dictionary) -> void:
	match p.kind:
		"limb":
			_caps(p.a, p.b, p.ra + 1.0, p.rb + 1.0, p.ramp[L.OUTLINE])
		"shape":
			for grown in Geometry2D.offset_polygon(p.points, 1.0, Geometry2D.JOIN_ROUND):
				_poly(grown, p.ramp[L.OUTLINE])


func _fill(p: Dictionary) -> void:
	match p.kind:
		"limb":
			var r: PackedColorArray = p.ramp
			var a: Vector2 = p.a
			var b: Vector2 = p.b
			var ra: float = p.ra
			var rb: float = p.rb
			if p.seam:
				_caps(a, b, ra + 0.8, rb + 0.8, r[L.DEEP])
			_caps(a, b, ra, rb, r[L.SHADE])
			var d := b - a
			var n := Vector2(-d.y, d.x).normalized() if d.length() > 0.1 else Vector2(-1, 0)
			if n.dot(light_dir) < 0.0:
				n = -n
			_caps(a + n * ra * 0.2, b + n * rb * 0.2, ra * 0.76, rb * 0.76, r[L.BASE])
			if ra >= 3.0:
				_caps(a + n * ra * 0.52, b + n * rb * 0.52, ra * 0.22, rb * 0.22, r[L.LIGHT])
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
			for part in Geometry2D.clip_polygons(pts, Transform2D(0.0, -light_dir * 2.0) * pts):
				if not Geometry2D.is_polygon_clockwise(part):
					_poly(part, r[L.LIGHT])
		"mark":
			_c.draw_rect(p.rect, p.color)
		"stroke":
			_c.draw_line(p.a, p.b, p.color, p.width)


func _caps(a: Vector2, b: Vector2, ra: float, rb: float, col: Color) -> void:
	var d := b - a
	var len := d.length()
	if len < 0.5:
		_c.draw_circle(a, maxf(ra, rb), col)
		return
	var n := Vector2(-d.y, d.x) / len
	_c.draw_colored_polygon(PackedVector2Array([a + n * ra, b + n * rb, b - n * rb, a - n * ra]), col)
	_c.draw_circle(a, ra, col)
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
	_limb(hip, knee, THIGH_R[0], THIGH_R[1], style.pants, far)
	_limb(knee, foot + Vector2(0, -1.0), SHIN_R[0], SHIN_R[1], style.skin if bare else style.pants, far, false)
	# the shoe: a chunky toe and heel on a pale sole
	var heel := foot + Vector2(-(toe.x - foot.x) * 0.3, 0.0)
	_limb(heel + Vector2(0, -1.0), toe + Vector2(0, -0.8), 1.9, 1.7, style.shoe, far)
	var x0 := minf(heel.x, toe.x) - 1.4
	var x1 := maxf(heel.x, toe.x) + 1.4
	var at := t(Vector2(x0, foot.y + 0.3))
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
	# the belt and buckle, and the collar
	_stroke(t(waist - side * waist_w * 0.95 - up * 0.4), t(waist + side * waist_w * 0.95 - up * 0.4), style.pants[L.OUTLINE], 2.0 * m)
	if not j.back:
		_mark(Rect2(t(waist - up * 0.4) - Vector2(2, 1) * m, Vector2(4, 3) * m), style.steel[L.LIGHT])
	var nk := j.neck as Vector2
	_limb(nk + up * 0.2, nk + up * 2.0, 2.0, 2.0, style.skin, false, false)
	var v := t(nk + up * 0.6)
	if j.back:
		_back(waist, up, side, ak)
		return
	_stroke(v + Vector2(-5, -1) * m, v + Vector2(0, 4) * m, style.shirt[L.DEEP], 2.0 * m)
	_stroke(v + Vector2(5, -1) * m, v + Vector2(0, 4) * m, style.shirt[L.DEEP], 2.0 * m)


## The back of the shirt and shorts: a yoke across the shoulders, two pockets,
## and the chalk bag if there's one on the belt.
func _back(waist: Vector2, up: Vector2, side: Vector2, ak: float) -> void:
	var sl: Vector2 = _j.shoulder_l
	var sr: Vector2 = _j.shoulder_r
	_stroke(t(sl - up * 1.6 - side * 0.6), t(sr - up * 1.6 + side * 0.6), style.shirt[L.SHADE], m)
	_stroke(t(sl + up * 1.8 - side * 3.0 * ak), t(sr + up * 1.8 + side * 3.0 * ak), style.shirt[L.DEEP], 2.0 * m)
	if ak < 0.5:
		return
	for s in [-1.0, 1.0]:
		var at := t(waist - up * 2.6 + side * s * 1.9)
		_mark(Rect2(at - Vector2(2, 1) * m, Vector2(4, 1) * m), style.pants[L.DEEP])
		_mark(Rect2(at - Vector2(2, 0) * m, Vector2(1, 3) * m), style.pants[L.SHADE])
	if kit.get("chalk", false):
		var bag := t(waist - up * 1.6)
		_shape(PackedVector2Array([bag + Vector2(-2.6, -2) * m, bag + Vector2(2.6, -2) * m, bag + Vector2(2.2, 4.4) * m, bag + Vector2(-2.2, 4.4) * m]), style.shirt2)
		_mark(Rect2(bag + Vector2(-2.6, -3) * m, Vector2(5.2, 1.4) * m), Color("f5eee0"))


# ------------------------------------------------------------- arms

func _arm(side: String, far: bool) -> void:
	var sh: Vector2 = _j["shoulder_" + side]
	var el: Vector2 = _j["elbow_" + side]
	var wr: Vector2 = _j["wrist_" + side]
	var long: bool = style.top_cut in ["sweater", "jacket", "puffy"]
	_limb(el, wr, FORE_R[0], FORE_R[1], style.shirt if long else style.skin, far)
	_limb(sh, el, UPPER_R[0], UPPER_R[1], style.shirt, far, false)
	# the hand: a mitt with a thumb, fuller when it grips (flex)
	var dir: Vector2 = _j["hand_dir_" + side]
	var hand := wr + dir * 1.0
	var r := 1.7 + 0.25 * float(_j.flex)
	_limb(wr + dir * 0.3, hand, 1.4, r, style.skin, far, false)
	var thumb := hand + Vector2(dir.y, -dir.x) * 1.4
	_limb(thumb, thumb, 0.8, 0.8, style.skin, far, false)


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
	if not back and absf(turn) < 0.85:
		for s in [-1.0, 1.0]:
			var ear: Vector2 = c + right * s * kr * 0.95 * (1.0 - absf(turn) * 0.3) - up * kr * 0.1
			_shape(_oval(ear, 3.0 * m, 3.6 * m, a), skin, false)
	_shape(face, skin)
	if style.hair_style != "bald":
		# the hair: a cap down to the fringe, or the whole back of the head
		var line := -0.95 if back else 0.34
		var lean := right * turn * kr * -0.16
		var cap := _oval(c + up * kr * 0.1 + lean, kr * 1.08, kr * 1.02, a)
		var keep := PackedVector2Array([c + up * kr * line - right * kr * 1.6, c + up * kr * (line + 0.12),
			c + up * kr * line + right * kr * 1.6, c + up * kr * 2.0 + right * kr * 1.6, c + up * kr * 2.0 - right * kr * 1.6])
		for part in Geometry2D.intersect_polygons(cap, keep):
			_shape(part, hair)
		if not back:
			for s in [-1.0, 1.0]:
				var lock: Vector2 = c + right * s * kr * 0.84 + up * kr * 0.2 + lean
				_shape(_oval(lock, kr * 0.22, kr * 0.42, a), hair, false)
	if not back:
		_face(c, kr, up, right, turn)
	_hat(c, kr, up, right, turn)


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
			# the wide brim: an ellipse across the head with a crown on top
			var brim := c + up * kr * 0.62
			_shape(_oval(brim, kr * 1.72, kr * 0.34, a), hat)
			var crown_top := brim + up * kr * 0.92
			_shape(PackedVector2Array([brim + right * kr * 0.96, crown_top + right * kr * 0.68, crown_top + up * 2.0 * m,
				crown_top - right * kr * 0.68, brim - right * kr * 0.96]), hat)
			_stroke(brim + up * 4.0 * m - right * kr * 0.9, brim + up * 4.0 * m + right * kr * 0.9, style.shirt2[L.LIGHT], 3.0 * m)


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
