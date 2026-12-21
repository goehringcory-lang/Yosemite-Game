extends RefCounted
## The press book's drawing kit at game resolution. The drawings in
## plant_art.gd think in a 16 by 16 frame; this lays each stroke down on 32 by
## 32, one art pixel to one game pixel, with its own light: leaves are rounded,
## lit from the upper left and ribbed, needles and blades are single pixels and
## every outline is one pixel of the leaf's own shade.

const P = preload("res://tools/hubs/pixel_kit.gd")
const S := 2
const INK := Color("261e28")


## A colour as it is drawn: a little brighter and richer than it is written.
static func _rich(col: Color) -> Color:
	var out := Color.from_hsv(col.h, minf(col.s * 1.12, 1.0), minf(col.v * 1.04, 1.0))
	out.a = col.a
	return out


static func make(w: int, h: int) -> Image:
	return P.make(w * S, h * S)


static func hash2(x: int, y: int, seed_value := 0) -> float:
	return P.hash2(x, y, seed_value)


static func dot(im: Image, x: int, y: int, col: Color) -> void:
	P.px(im, x, y, col)


## One pixel of the drawing: a bead, lit above and shaded below.
static func px(im: Image, x: int, y: int, col: Color) -> void:
	var base := _rich(col)
	if col.a < 1.0:
		clear(im, x, y)
		return
	P.px(im, x * S, y * S, base.lightened(0.16))
	P.px(im, x * S + 1, y * S, base)
	P.px(im, x * S, y * S + 1, base)
	P.px(im, x * S + 1, y * S + 1, base.darkened(0.22))


static func clear(im: Image, x: int, y: int) -> void:
	for dy in S:
		for dx in S:
			if x * S + dx < im.get_width() and y * S + dy < im.get_height() and x >= 0 and y >= 0:
				im.set_pixel(x * S + dx, y * S + dy, Color(0, 0, 0, 0))


static func rect(im: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	var base := _rich(col)
	P.rect(im, x * S, y * S, w * S, h * S, base)
	P.rect(im, x * S, y * S, w * S, 1, base.lightened(0.14))
	P.rect(im, x * S + w * S - 1, y * S + 1, 1, h * S - 1, base.darkened(0.18))


static func hline(im: Image, x: int, y: int, w: int, col: Color) -> void:
	P.hline(im, x * S, y * S + 1, w * S, _rich(col))


## A leaf, petal or berry: a smooth ellipse lit from the upper left. A leaf
## big enough to show one carries its midrib.
static func ellipse(im: Image, cx: float, cy: float, rx: float, ry: float, col: Color) -> void:
	var base := _rich(col)
	var x0 := cx * S
	var y0 := cy * S
	var a := rx * S
	var b := ry * S
	var ribbed := a >= 3.4 and b >= 2.0 and base.h > 0.18 and base.h < 0.45
	for y in range(floori(y0 - b), ceili(y0 + b) + 1):
		for x in range(floori(x0 - a), ceili(x0 + a) + 1):
			var dx := (x + 0.5 - x0) / a
			var dy := (y + 0.5 - y0) / b
			var d := dx * dx + dy * dy
			if d > 1.0:
				continue
			var light := -(dx * 0.55 + dy * 0.83)
			var tone := base
			if light > 0.34:
				tone = base.lightened(0.18)
			elif light < -0.38:
				tone = base.darkened(0.2)
			if d < 0.2 and light > 0.1 and a < 3.4:
				tone = base.lightened(0.3)
			if ribbed and absf(dy + dx * 0.25) < 0.55 / b and absf(dx) < 0.75:
				tone = base.lightened(0.3)
			P.px(im, x, y, tone)


## A one-pixel line from (x0, y0) to (x1, y1), in the drawing's units.
static func line(im: Image, x0: float, y0: float, x1: float, y1: float, col: Color) -> void:
	var from := Vector2(x0, y0) * S + Vector2(0.5, 0.5)
	var to := Vector2(x1, y1) * S + Vector2(0.5, 0.5)
	var steps := int(maxf(absf(to.x - from.x), absf(to.y - from.y))) + 1
	var base := _rich(col)
	for i in steps + 1:
		var at := from.lerp(to, float(i) / steps)
		# brighter toward the tip, so a tuft of them reads stroke by stroke
		var t := float(i) / steps
		var tone := base.lightened(0.14) if t > 0.62 else (base.darkened(0.1) if t < 0.3 else base)
		P.px(im, int(at.x), int(at.y), tone)


## A stem or twig: two pixels thick, lit on its left.
static func stem(im: Image, x0: float, y0: float, x1: float, y1: float, col: Color) -> void:
	var across := Vector2(1, 0) if absf(y1 - y0) >= absf(x1 - x0) else Vector2(0, 1)
	line(im, x0, y0, x1, y1, col.lightened(0.1))
	line(im, x0 + across.x * 0.5, y0 + across.y * 0.5, x1 + across.x * 0.5, y1 + across.y * 0.5, col.darkened(0.2))


static func stamp(im: Image, src: Image, x: int, y: int) -> void:
	im.blend_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), Vector2i(x * S, y * S))


## One pixel of outline round the drawing, each in the shade of what it rims.
static func outline(im: Image) -> void:
	var was := im.duplicate() as Image
	var w := im.get_width()
	var h := im.get_height()
	for y in h:
		for x in w:
			if was.get_pixel(x, y).a > 0.0:
				continue
			for step: Vector2i in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
				var at := Vector2i(x, y) + step
				if at.x < 0 or at.y < 0 or at.x >= w or at.y >= h:
					continue
				var near := was.get_pixel(at.x, at.y)
				if near.a >= 1.0:
					im.set_pixel(x, y, near.lerp(INK, 0.68))
					break
