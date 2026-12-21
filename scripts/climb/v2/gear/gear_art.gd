class_name GearArt
extends RefCounted
## How climbing gear is drawn on the v2 climbing screen, in one place, so a
## red cam is the same red cam beside the crack, on your harness and in the
## rock below you. Everything draws straight onto the CanvasItem it is given,
## in whole-pixel shapes with no smoothing, and changes nothing.
##
##   GearArt.cam(self, at, half, lo, hi, color)   a cam with its lobes on the walls
##   GearArt.nut(self, at, width, color)          a nut on its wires
##   GearArt.carabiner(self, at, gate, color)     a carabiner, gate left or right
##
## The cam's lobes are real cam curves (a logarithmic spiral), so where a lobe
## meets the wall is worked out, not posed: shut tight they fold down along
## the stem, right they bite on the middle of the curve, and too small for the
## crack they stand wide open on their tips.

const METAL := Color("c9ccd2")
const METAL_HI := Color("f1f2ee")
const METAL_LO := Color("858a96")
const METAL_DK := Color("4d5160")
const INK := Color("22222c")
## How far round the axle a lobe's curve runs, radians.
const LOBE_SPAN := 1.2


## Sling and trigger colour, from a rack item's own colour.
static func item_color(item: Dictionary) -> Color:
	var c: Variant = item.get("color", null)
	if c is Color:
		return c
	return Color.html(str(c)) if c is String and str(c) != "" else Color("999999")


## A cam seen from the side, its axle at [param at]: lobes [param half] px out
## on either side, on a cam that runs from [param lo] px (shut) to
## [param hi] px (open), half-widths. [param o]: "tilt" radians (0 = stem
## straight down), "stem" px, "plain" true for small drawings, "alpha",
## "shade" 0..1 (darker, for gear behind other gear).
static func cam(c: CanvasItem, at: Vector2, half: float, lo: float, hi: float, color: Color, o := {}) -> void:
	var tilt := float(o.get("tilt", 0.0))
	var plain := bool(o.get("plain", false))
	var stem := float(o.get("stem", 58.0))
	var tint := Color.WHITE.darkened(float(o.get("shade", 0.0)))
	tint.a = float(o.get("alpha", 1.0))
	lo = maxf(lo, 1.0)
	hi = maxf(hi, lo * 1.2)
	half = clampf(half, lo, hi)
	var grow := log(hi / lo) / LOBE_SPAN
	var bite := atan(grow)
	var turned := log(half / lo) / grow
	var open := clampf(turned / LOBE_SPAN, 0.0, 1.0)
	c.draw_set_transform(at.round(), tilt, Vector2.ONE)
	# The trigger rides up the stem as the lobes open, always clear of their tips.
	var tip_ang := bite + LOBE_SPAN - turned
	var trig_y := clampf(maxf(sin(tip_ang) * hi / cos(bite) + 4.0, lerpf(stem * 0.62, stem * 0.42, open)), 0.0, stem - 5.0)
	var bar := clampf(hi * 0.5, 4.0, 17.0)
	# Stem: a cable, sheathed in the cam's colour below the trigger.
	var w := 2.0 if plain else 4.0
	_bar(c, Vector2(0, 0), Vector2(0, stem), w, METAL_LO * tint, METAL_HI * tint)
	_bar(c, Vector2(0, trig_y + 3), Vector2(0, stem), w + (0.0 if plain else 2.0), color.darkened(0.25) * tint, color.lightened(0.15) * tint)
	# The far pair of lobes, then the near pair.
	for near in ([1] if plain else [0, 1]):
		var r_scale := 1.0 / cos(bite)
		for side: float in [-1.0, 1.0]:
			var pts := PackedVector2Array()
			var steps := 7 if plain else 15
			for i in steps + 1:
				var turn := LOBE_SPAN * i / steps
				var r := lo * exp(grow * turn) * r_scale
				if near == 0:
					r *= 0.97
				elif not plain and i % 2 == 1:
					r *= 0.965 # teeth
				var ang := bite + turn - turned
				pts.append(Vector2(side * cos(ang) * r, sin(ang) * r + (-4.0 if near == 0 else 0.0)))
			var body := pts.duplicate()
			var tip := pts[pts.size() - 1]
			var heel := pts[0]
			body.append(tip * 0.62 + Vector2(-side * hi * 0.04, 0))
			body.append(Vector2(side * 1.0, 3.0 if near == 1 else -1.0))
			body.append(Vector2(-side * 2.0, -2.0 if near == 1 else -6.0))
			body.append(heel * 0.55)
			_poly(c, body, (METAL_DK if near == 0 else METAL) * tint)
			if near == 0:
				continue
			# Light along the curve that faces up, shade along the one that doesn't.
			for i in pts.size() - 1:
				var mid := (pts[i] + pts[i + 1]) * 0.5
				var lit := mid.y < 0.0
				c.draw_line(pts[i] * 0.94, pts[i + 1] * 0.94, (METAL_HI if lit else METAL_LO) * tint, 1.0 if plain else 2.0)
			if not plain and hi > 14.0:
				# The window milled out of each lobe.
				var a := bite + LOBE_SPAN * 0.52 - turned
				var q := Vector2(side * cos(a), sin(a)) * (lo * exp(grow * LOBE_SPAN * 0.52))
				c.draw_line(q * 0.42, q * 0.74, INK * tint, maxf(3.0, hi * 0.13))
				c.draw_line(q * 0.42 + Vector2(1, 1), q * 0.74 + Vector2(1, 1), METAL_DK * tint, maxf(1.0, hi * 0.13 - 2.0))
				# Where one lobe ends and the next begins.
				c.draw_line(Vector2(0, 2), tip * 0.9, METAL_LO * tint, 1.0)
			if not plain:
				# Trigger wire.
				c.draw_line(Vector2(side * (bar - 1.0), trig_y), tip * 0.66, METAL_DK * tint, 1.0)
	# Axle.
	if plain:
		c.draw_rect(Rect2(-1, -1, 3, 3), METAL_DK * tint)
	else:
		_disc(c, Vector2.ZERO, 4.0, METAL_DK * tint)
		_disc(c, Vector2(-0.5, -0.5), 2.0, METAL_HI * tint)
	# Trigger bar and thumb loop.
	c.draw_rect(Rect2(-bar, trig_y - 1, bar * 2.0, 2.0 if plain else 4.0), color.darkened(0.1) * tint)
	if not plain:
		c.draw_rect(Rect2(-bar, trig_y - 1, bar * 2.0, 1.0), color.lightened(0.35) * tint)
	var loop := 3.0 if plain else 8.0
	c.draw_arc(Vector2(0, stem + loop - 1.0), loop, 0.0, TAU, 16, color.darkened(0.3) * tint, 2.0 if plain else 4.0)
	if not plain:
		c.draw_arc(Vector2(0, stem + loop - 1.0), loop, PI * 0.9, PI * 1.7, 10, color.lightened(0.2) * tint, 2.0)
	c.draw_set_transform(Vector2.ZERO)


## A nut (a wedge on two wires), [param width] px across the top, centred on
## [param at]. [param o]: "tilt", "wire" px, "offset" bool (skewed faces),
## "alpha", "shade", "plain".
static func nut(c: CanvasItem, at: Vector2, width: float, color: Color, o := {}) -> void:
	var tint := Color.WHITE.darkened(float(o.get("shade", 0.0)))
	tint.a = float(o.get("alpha", 1.0))
	var plain := bool(o.get("plain", false))
	var wire := float(o.get("wire", 44.0))
	var top := maxf(width, 5.0) * 0.5
	var low := top * 0.72
	var h := clampf(width * 0.95, 7.0, 40.0) * 0.5
	var skew := top * 0.3 if bool(o.get("offset", false)) else 0.0
	c.draw_set_transform(at.round(), float(o.get("tilt", 0.0)), Vector2.ONE)
	var gap := maxf(1.0, low * 0.45)
	for side: float in [-1.0, 1.0]:
		c.draw_line(Vector2(side * gap, h - 1), Vector2(side * maxf(1.0, gap * 0.5), h + wire), METAL_LO * tint, 1.0 if plain else 2.0)
		if not plain:
			c.draw_line(Vector2(side * gap - 1, h - 1), Vector2(side * maxf(1.0, gap * 0.5) - 1, h + wire), METAL_HI * tint, 1.0)
	if not plain:
		c.draw_rect(Rect2(-gap - 2, h + wire * 0.55, gap * 2 + 4, 7), color.darkened(0.45) * tint)
	c.draw_arc(Vector2(0, h + wire), 2.0 if plain else 4.0, 0, PI, 8, METAL_LO * tint, 1.0 if plain else 2.0)
	# Curved cheeks: one bowed out, one bowed in, as a real nut's are.
	var body := PackedVector2Array([Vector2(-top, -h), Vector2(top + skew, -h), Vector2(top * 0.9 + skew * 0.6, 0),
		Vector2(low, h), Vector2(-low + skew, h), Vector2(-top * 0.94, 0)])
	_poly(c, body, color * tint)
	_poly(c, PackedVector2Array([Vector2(-top, -h), Vector2(top + skew, -h), Vector2(top + skew - 2, -h + maxf(2.0, h * 0.3)), Vector2(-top + 2, -h + maxf(2.0, h * 0.3))]), color.lightened(0.4) * tint)
	_poly(c, PackedVector2Array([Vector2(top * 0.45 + skew, -h * 0.6), Vector2(top + skew, -h), Vector2(top * 0.9 + skew * 0.6, 0), Vector2(low, h), Vector2(low * 0.45, h)]), color.darkened(0.28) * tint)
	if not plain:
		for side: float in [-1.0, 1.0]:
			_disc(c, Vector2(side * gap, -h + maxf(2.0, h * 0.15)), 1.5, INK * tint)
	c.draw_set_transform(Vector2.ZERO)


## A carabiner hanging from [param at] (its top bar), [param size] px tall,
## with the gate on side [param gate] (-1 left, 1 right). Returns where the
## rope runs in it. [param open] 0..1 swings the gate in.
static func carabiner(c: CanvasItem, at: Vector2, size: float, gate: int, color := METAL, open := 0.0) -> Vector2:
	var w := size * 0.3
	var spine := float(-gate)
	var pts := PackedVector2Array([Vector2(w * 0.7 * -spine, size * 0.24), Vector2(w * 0.55 * -spine, size * 0.05), Vector2(0, 0),
		Vector2(w * 0.8 * spine, size * 0.06), Vector2(w * spine, size * 0.2), Vector2(w * spine, size * 0.8),
		Vector2(w * 0.6 * spine, size * 0.96), Vector2(0, size), Vector2(w * -spine, size * 0.92), Vector2(w * 1.1 * -spine, size * 0.76)])
	for i in pts.size():
		pts[i] += at
	var thick := maxf(1.0, roundf(size * 0.1))
	c.draw_polyline(pts, color.darkened(0.45), thick + 2.0)
	c.draw_polyline(pts, color, thick)
	# The gate: a straight bar, hinged at the bottom, pale so its side reads.
	var hinge := pts[pts.size() - 1]
	var nose := pts[0]
	var swing := (nose - hinge).rotated(float(-gate) * 0.7 * open)
	c.draw_line(hinge, hinge + swing, INK, thick + 2.0)
	c.draw_line(hinge, hinge + swing, METAL_HI, thick)
	return at + Vector2(0, size - thick * 1.5)


## Webbing from [param a] to [param b]: two edges and a lit middle.
static func webbing(c: CanvasItem, a: Vector2, b: Vector2, width: float, color: Color) -> void:
	c.draw_line(a, b, color.darkened(0.45), width + 2.0)
	c.draw_line(a, b, color, width)
	if width >= 3.0:
		c.draw_line(a - Vector2(width * 0.25, 0), b - Vector2(width * 0.25, 0), color.lightened(0.25), 1.0)


static func _bar(c: CanvasItem, a: Vector2, b: Vector2, w: float, col: Color, hi: Color) -> void:
	c.draw_line(a, b, col, w)
	if w >= 3.0:
		c.draw_line(a - Vector2(1, 0), b - Vector2(1, 0), hi, 1.0)


static func _poly(c: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	# A sliver that folds over itself can't be filled: leave it out.
	if Geometry2D.triangulate_polygon(pts).is_empty():
		return
	c.draw_colored_polygon(pts, col)


static func _disc(c: CanvasItem, at: Vector2, r: float, col: Color) -> void:
	c.draw_circle(at, r, col)
