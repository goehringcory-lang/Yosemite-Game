class_name SlackPainter
extends RefCounted
## Paints a solved SlackRig skeleton (see slack_rig.gd) with hard-edged cel
## shading in the player's own look (ClimberStyle ramps), lit from the upper
## left like the rest of the game. Round limbs with a shade, a base and a
## light, no anti-aliasing so every edge lands on a whole texel of the bake.
##
## Back to front: far arm, far leg, near leg, torso (shirt over pants),
## head, near arm. Everything is drawn in texels: [member k] texels per
## figure pixel, [member origin] where the figure's (0,0) lands.

const L = preload("res://scripts/climb/v2/art/climber_style.gd")
const LIGHT_DIR := Vector2(-0.6, -0.8)

var k := 3.0
var origin := Vector2.ZERO
var style: ClimberStyle
var light_dir := LIGHT_DIR
var _c: CanvasItem
var _j: Dictionary


func t(p: Vector2) -> Vector2:
	return origin + p * k


func paint(canvas: CanvasItem, joints: Dictionary) -> void:
	_c = canvas
	_j = joints
	if style == null:
		style = ClimberStyle.current()
	var far_l: bool = _j.far_l
	var far_r: bool = _j.far_r
	# far side first
	for side in ["l", "r"]:
		if _j["far_" + side]:
			_arm(side, true)
			_leg(side, true)
	if not far_l and not far_r:
		_leg("l", false)
		_leg("r", false)
	else:
		for side in ["l", "r"]:
			if not _j["far_" + side]:
				_leg(side, false)
	_torso()
	if not _j.back:
		_head()
	else:
		_head()
	if not far_l and not far_r:
		_arm("l", false)
		_arm("r", false)
	else:
		for side in ["l", "r"]:
			if not _j["far_" + side]:
				_arm(side, false)
	_c = null


# ------------------------------------------------------------- primitives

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


## A round limb piece from figure-space [param a] to [param b] with radii in
## figure px: outline, shade, base toward the light, light strip.
func _limb(a: Vector2, b: Vector2, ra: float, rb: float, ramp: PackedColorArray, far := false) -> void:
	var r := L.far(ramp) if far else ramp
	var ta := t(a)
	var tb := t(b)
	var ol := 1.0
	var kra := ra * k
	var krb := rb * k
	_caps(ta, tb, kra + ol, krb + ol, r[L.OUTLINE])
	_caps(ta, tb, kra, krb, r[L.SHADE])
	var d := tb - ta
	var n := Vector2(-d.y, d.x).normalized() if d.length() > 0.1 else Vector2(-1, 0)
	if n.dot(light_dir) < 0.0:
		n = -n
	_caps(ta + n * kra * 0.22, tb + n * krb * 0.22, kra * 0.74, krb * 0.74, r[L.BASE])
	if kra >= 4.0:
		_caps(ta + n * kra * 0.55, tb + n * krb * 0.55, kra * 0.24, krb * 0.24, r[L.LIGHT])


func _poly(points: PackedVector2Array, col: Color) -> void:
	if points.size() < 3 or Geometry2D.triangulate_polygon(points).is_empty():
		return
	_c.draw_colored_polygon(points, col)


func _outlined(points: PackedVector2Array, ramp: PackedColorArray, far := false) -> void:
	var r := L.far(ramp) if far else ramp
	for grown in Geometry2D.offset_polygon(points, 1.0, Geometry2D.JOIN_ROUND):
		_poly(grown, r[L.OUTLINE])
	_poly(points, r[L.BASE])


# ------------------------------------------------------------- legs

func _leg(side: String, far: bool) -> void:
	var hip: Vector2 = _j["hip_" + side]
	var knee: Vector2 = _j["knee_" + side]
	var foot: Vector2 = _j["foot_" + side]
	var toe: Vector2 = _j["toe_" + side]
	var pants := style.pants
	_limb(hip, knee, 2.9, 2.3, pants, far)
	_limb(knee, foot + Vector2(0, -0.8), 2.2, 1.5, pants, far)
	# the shoe: toe to heel, a rubber sole
	var shoe := style.shoe
	var heel := foot + Vector2(-(toe.x - foot.x) * 0.3, 0.0)
	_limb(heel + Vector2(0, -0.6), toe + Vector2(0, -0.5), 1.5, 1.2, shoe, far)
	var sole := t(Vector2(minf(heel.x, toe.x) - 0.4, foot.y + 0.9))
	var sole_end := t(Vector2(maxf(heel.x, toe.x) + 0.4, foot.y + 0.9))
	_c.draw_line(sole, sole_end, style.rubber[L.BASE], k * 0.8)


# ------------------------------------------------------------- torso

func _torso() -> void:
	var j := _j
	var sl: Vector2 = j.shoulder_l
	var sr: Vector2 = j.shoulder_r
	var hl: Vector2 = j.hip_l
	var hr: Vector2 = j.hip_r
	var up: Vector2 = j.up
	var across := Vector2(up.y * -1.0, up.x)
	var ak: float = j.across_k
	var waist_w := 3.6 * (0.55 + 0.45 * ak)
	var pelvis: Vector2 = j.pelvis
	var waist := pelvis + up * 3.2
	var shirt := style.shirt
	# pants seat under the shirt
	var seat := PackedVector2Array([t(hl + across * -0.3 + up * 1.0), t(hr + across * 0.3 + up * 1.0),
		t(hr + across * 0.6 - up * 1.2), t(hl - across * 0.6 - up * 1.2)])
	var seat_hull := Geometry2D.convex_hull(seat)
	if seat_hull.size() > 3:
		seat_hull.remove_at(seat_hull.size() - 1)
	_outlined(seat_hull, style.pants)
	var neck_w := 1.7
	var chest_c: Vector2 = j.chest
	var shape := PackedVector2Array([
		t(sl + up * 0.3 + (sl - sr).normalized() * 0.7), t(chest_c + up * 1.2 + (sl - sr).normalized() * neck_w),
		t(chest_c + up * 1.2 - (sl - sr).normalized() * neck_w), t(sr + up * 0.3 - (sl - sr).normalized() * 0.7),
		t(waist - (sl - sr).normalized() * waist_w), t(waist + (sl - sr).normalized() * waist_w)])
	var hull := Geometry2D.convex_hull(shape)
	if hull.size() > 3:
		hull.remove_at(hull.size() - 1)
	_outlined(hull, shirt)
	# light side and shade side
	var lit := PackedVector2Array([t(sl.lerp(sr, 0.0)), t(chest_c), t(waist), t(waist + (sl - sr).normalized() * waist_w)])
	var side_a := (sl - sr).normalized()
	var toward_light := side_a if side_a.dot(light_dir) > 0.0 else -side_a
	# shade strip on the dark flank
	var dark_flank := -toward_light
	var f0 := chest_c + dark_flank * (SlackRig.SHOULDER_HALF * ak * 0.55) + up * 0.6
	var f1 := waist + dark_flank * waist_w
	var f2 := waist + dark_flank * (waist_w * 0.35)
	var f3 := chest_c + dark_flank * (SlackRig.SHOULDER_HALF * ak * 0.2) + up * 0.6
	_poly(PackedVector2Array([t(f0), t(f3), t(f2), t(f1)]), shirt[L.SHADE])
	# a belt, and the harness-free hem
	var belt_a := waist - side_a * waist_w
	var belt_b := waist + side_a * waist_w
	_c.draw_line(t(belt_a), t(belt_b), style.pants[L.OUTLINE], k * 0.9)
	if not _j.back:
		_c.draw_circle(t(waist), k * 0.5, style.steel[L.LIGHT])
	# collar / back of the neck
	var nk := _j.neck as Vector2
	_c.draw_circle(t(nk + up * 0.3), k * 1.2, style.skin[L.SHADE] if not _j.back else style.skin[L.BASE])


# ------------------------------------------------------------- arms

func _arm(side: String, far: bool) -> void:
	var sh: Vector2 = _j["shoulder_" + side]
	var el: Vector2 = _j["elbow_" + side]
	var wr: Vector2 = _j["wrist_" + side]
	_limb(sh, el, 2.1, 1.7, style.shirt, far)
	_limb(el, wr, 1.55, 1.15, style.skin, far)
	# the hand: a small mitt, a touch bigger when it grips (flex)
	var dir: Vector2 = _j["hand_dir_" + side]
	var hand_c := wr + dir * 0.9
	var r := 1.25 + 0.2 * float(_j.flex)
	_limb(wr, hand_c, 1.05, r, style.skin, far)
	# thumb
	var thumb := hand_c + Vector2(dir.y, -dir.x) * 0.8 + dir * 0.2
	_c.draw_circle(t(thumb), k * 0.55, (L.far(style.skin) if far else style.skin)[L.BASE])


# ------------------------------------------------------------- head

func _head() -> void:
	var j := _j
	var hc: Vector2 = j.head
	var a: float = j.head_a
	var up := Vector2(sin(a), -cos(a))
	var right := Vector2(cos(a), sin(a))
	var yaw: float = j.yaw
	var gaze: Vector2 = j.gaze
	var turn := clampf(yaw * 0.9 + float(gaze.x) * 0.25, -1.0, 1.0)
	var R := SlackRig.HEAD_R
	var skin := style.skin
	var back: bool = j.back
	var c := t(hc)
	var kr := R * k
	# the face on the screen: a tipped ellipse that slides toward the turn
	_c.draw_circle(c, kr + 1.0, skin[L.OUTLINE])
	_c.draw_circle(c, kr, skin[L.SHADE])
	_c.draw_circle(c + Vector2(-0.18, -0.2) * kr * (1.0 if true else 0.0), kr * 0.86, skin[L.BASE])
	_c.draw_circle(c + Vector2(-0.35, -0.4) * kr, kr * 0.3, skin[L.LIGHT])
	# ears
	if not back and absf(turn) < 0.85:
		for s in [-1.0, 1.0]:
			_c.draw_circle(c + right * s * kr * 0.96 * (1.0 - absf(turn) * 0.3) + Vector2(0, kr * 0.05), kr * 0.2, skin[L.BASE])
	# hair
	var hair := style.hair
	var hair_cover := 0.0 if style.hair_style == "bald" else 1.0
	var face_c := c + right * turn * kr * 0.42 + up * -0.0
	if not back and style.hair_style != "bald":
		# a cap of hair across the top and sides
		var top := c + up * kr * 0.1
		var pts := PackedVector2Array()
		for i in 13:
			var ang := PI + float(i) / 12.0 * PI
			var v := Vector2(cos(ang), sin(ang))
			var wp := top + (right * v.x + up * -v.y) * kr * 1.0
			pts.append(wp)
		# lower edge: the hairline, lifting at the brow
		for i in 5:
			var u := 1.0 - float(i) / 4.0
			pts.append(c + right * lerpf(-1.0, 1.0, u) * kr * 0.9 - up * kr * (0.34 + 0.12 * sin(u * PI)) * -1.0 + up * kr * 0.1)
		var hp := _sanitize(pts)
		if not hp.is_empty():
			_c.draw_colored_polygon(hp, hair[L.BASE])
	elif back and style.hair_style != "bald":
		_c.draw_circle(c + Vector2(0, -0.05) * kr, kr * 0.98, hair[L.BASE])
		_c.draw_circle(c + Vector2(-0.3, -0.35) * kr, kr * 0.3, hair[L.LIGHT])
	# face features
	if not back:
		var eye_y := c + up * kr * -0.05 + Vector2(0, 0)
		var ex := kr * 0.42
		var eye_col := skin[L.OUTLINE]
		for s in [-1.0, 1.0]:
			var ep: Vector2 = eye_y + right * (s * ex + turn * kr * 0.42)
			var vis := 1.0 - (0.9 if (s * turn) > 0.55 else 0.0)
			if vis > 0.5:
				_c.draw_rect(Rect2(ep - Vector2(0.7, 0.9), Vector2(1.4, 1.8) * (1.0 + float(j.flex) * 0.0)), eye_col)
		# brow worry when straining
		if float(j.flex) > 0.4:
			for s in [-1.0, 1.0]:
				var bp: Vector2 = eye_y + right * (s * ex + turn * kr * 0.42) + up * kr * 0.3
				_c.draw_line(bp - right * 1.2, bp + right * 1.2, skin[L.OUTLINE], 1.0)
		# nose bump toward the turn, and a mouth
		if absf(turn) > 0.3:
			_c.draw_circle(c + right * turn * kr * 0.95 + Vector2(0, kr * 0.12), kr * 0.18, skin[L.LIGHT])
		var mouth := c + right * turn * kr * 0.35 - up * kr * 0.42
		var open := float(j.flex) > 0.7
		_c.draw_rect(Rect2(mouth - Vector2(1.2 if not open else 0.9, 0.0), Vector2(2.4 if not open else 1.8, 1.0 if not open else 1.8)), skin[L.OUTLINE].lerp(Color("a5423a"), 0.5))
		# beard
		if style.beard != "none":
			var by := c - up * kr * 0.72
			_c.draw_circle(by + right * turn * kr * 0.3, kr * (0.42 if style.beard in ["short", "long"] else 0.25), hair[L.SHADE])
			if style.beard == "long":
				_c.draw_circle(by - up * kr * 0.45, kr * 0.4, hair[L.SHADE])
		if style.glasses:
			for s in [-1.0, 1.0]:
				var ep: Vector2 = eye_y + right * (s * ex + turn * kr * 0.42)
				_c.draw_arc(ep, 1.7, 0.0, TAU, 12, Color("2a1b14"), 1.0)
	# hats
	_hat(c, kr, up, right, turn)


func _hat(c: Vector2, kr: float, up: Vector2, right: Vector2, turn: float) -> void:
	var hat := style.hat
	match style.hat_kind:
		"none":
			return
		"headband":
			var a := c + up * kr * 0.35 - right * kr
			var b := c + up * kr * 0.35 + right * kr
			_c.draw_line(a, b, hat[L.BASE], kr * 0.28)
		"beanie":
			var top := c + up * kr * 0.15
			_c.draw_circle(top, kr * 1.08, hat[L.OUTLINE])
			_c.draw_circle(top, kr * 1.0, hat[L.BASE])
			_c.draw_rect(Rect2(top + Vector2(-kr * 1.0, kr * 0.4), Vector2(kr * 2.0, kr * 0.34)), hat[L.SHADE])
			_c.draw_circle(top + up * kr * 0.95, kr * 0.26, hat[L.LIGHT])
		"cap":
			var top := c + up * kr * 0.25
			_c.draw_circle(top, kr * 1.05, hat[L.OUTLINE])
			_c.draw_circle(top, kr * 0.98, hat[L.BASE])
			# the bill toward the turn
			var dir := signf(turn) if absf(turn) > 0.2 else 1.0
			var bill := PackedVector2Array([top + right * dir * kr * 0.4 + up * kr * -0.5 * -1.0,
				top + right * dir * kr * 1.7 + up * kr * -0.55 * -1.0,
				top + right * dir * kr * 1.6 + up * kr * -0.8 * -1.0,
				top + right * dir * kr * 0.4 + up * kr * -0.85 * -1.0])
			bill = _sanitize(bill)
			if not bill.is_empty():
				_c.draw_colored_polygon(bill, hat[L.SHADE])
		_:
			# the wide brim: an ellipse across the head with a crown on top
			var brim_c := c + up * kr * 0.78
			var rim := PackedVector2Array()
			for i in 20:
				var ang := float(i) / 20.0 * TAU
				rim.append(brim_c + right * cos(ang) * kr * 1.7 + up * sin(ang) * kr * 0.3)
			_poly(rim, hat[L.OUTLINE])
			var rim_in := PackedVector2Array()
			for i in 20:
				var ang := float(i) / 20.0 * TAU
				rim_in.append(brim_c + right * cos(ang) * kr * 1.62 + up * sin(ang) * kr * 0.22)
			_poly(rim_in, hat[L.SHADE])
			var crown_top := brim_c + up * kr * 0.95
			var crown := PackedVector2Array([brim_c + right * kr * 0.95, crown_top + right * kr * 0.62,
				crown_top - right * kr * 0.62, brim_c - right * kr * 0.95])
			_poly(crown, hat[L.BASE])
			_c.draw_line(brim_c + up * kr * 0.18 - right * kr * 0.95, brim_c + up * kr * 0.18 + right * kr * 0.95, hat[L.OUTLINE], 1.0)
			_c.draw_line(brim_c + up * kr * 0.5 - right * kr * 0.8, brim_c + up * kr * 0.5 + right * kr * 0.8, style.shirt2[L.LIGHT], k * 0.6)
			_poly(PackedVector2Array([brim_c - right * kr * 0.9, brim_c - right * kr * 0.2 + up * kr * 0.2, crown_top - right * kr * 0.1, crown_top - right * kr * 0.62]), hat[L.LIGHT])


func _sanitize(points: PackedVector2Array) -> PackedVector2Array:
	var clean := PackedVector2Array()
	for p in points:
		if clean.is_empty() or clean[clean.size() - 1].distance_squared_to(p) > 0.01:
			clean.append(p)
	if clean.size() < 3 or Geometry2D.triangulate_polygon(clean).is_empty():
		clean = Geometry2D.convex_hull(clean)
		if clean.size() > 1 and clean[0].distance_squared_to(clean[clean.size() - 1]) <= 0.01:
			clean.remove_at(clean.size() - 1)
		if clean.size() < 3 or Geometry2D.triangulate_polygon(clean).is_empty():
			return PackedVector2Array()
	return clean
