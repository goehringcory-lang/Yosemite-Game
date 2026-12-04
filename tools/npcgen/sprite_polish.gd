extends RefCounted
## The last pass every animal sheet gets before it's saved (wildlife_art,
## deer_art, bear_art, pack_string_art, critter_art): it gives the flat
## painted shapes the rich, rounded look of a hand-shaded sprite.
##
## - Colour: fills get a little more saturation and contrast, so a coat reads
##   as a colour rather than a gray-brown, and grays stay gray.
## - Hue-shifted light: tones lighter than a pixel's neighbours lean warm
##   (toward sunlit yellow), darker ones lean cool (toward a violet shade),
##   the way a painter's ramp does, instead of only getting lighter and
##   darker.
## - Form light: a fill's top row (just under the outline) catches a warm
##   rim of light; its bottom rows sink into a cool shade, so a body reads
##   round and lit from above.
## - Inner lines: an outline pixel with no clear pixel beside it (the line
##   between a leg and the belly, a wing and the back) takes the dark of the
##   colours round it, so only the silhouette keeps the near-black rim.
##
## Pixels in [param keep] (eyes, noses, outline colours) are never changed,
## except an inner line taking its neighbours' dark (outline only), so
## EyeShine can still find the eyes by their colour.

## How much more saturated a fill gets (1.0 = unchanged).
const SATURATE := 1.22
## Contrast round the middle value.
const CONTRAST := 1.08
## The warm hue light leans to, and the cool hue shade leans to (0-1).
const WARM_HUE := 0.12
const COOL_HUE := 0.72
const WARM_TINT := Color(1.0, 0.9, 0.7)
const COOL_TINT := Color(0.72, 0.74, 0.95)


## Polishes [param im] in place. [param outlines] are the colours used for
## the dark rim; [param keep] are colours left exactly as painted. Only pixels
## inside [param area] are touched (the whole image when it's empty).
static func polish(im: Image, outlines: Array, keep: Array, area := Rect2i()) -> void:
	if area.size == Vector2i.ZERO:
		area = Rect2i(Vector2i.ZERO, im.get_size())
	var src := im.duplicate() as Image
	var w := im.get_width()
	var h := im.get_height()
	var outline_set := {}
	for c: Color in outlines:
		outline_set[c.to_html(false)] = true
	var keep_set := {}
	for c: Color in keep:
		keep_set[c.to_html(false)] = true

	var solid := func(x: int, y: int) -> bool:
		return x >= 0 and y >= 0 and x < w and y < h and src.get_pixel(x, y).a > 0.5
	var is_line := func(x: int, y: int) -> bool:
		if not solid.call(x, y):
			return true
		return outline_set.has(src.get_pixel(x, y).to_html(false))

	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var c := src.get_pixel(x, y)
			if c.a <= 0.5:
				continue
			var key := c.to_html(false)
			if outline_set.has(key):
				_inner_line(im, src, x, y, solid, is_line, outline_set, keep_set)
				continue
			if keep_set.has(key):
				continue
			# how far the fill runs up and down from here before a line
			var up := 0
			while up < 6 and not is_line.call(x, y - up - 1):
				up += 1
			var down := 0
			while down < 6 and not is_line.call(x, y + down + 1):
				down += 1
			var tall := up + down + 1
			var col := _grade(c)
			# hue shift by how this pixel sits against its neighbours: the
			# painted highlights and shades become warm and cool
			var around := _neighbour_value(src, x, y, solid, is_line)
			if around >= 0.0:
				var dv := c.v - around
				if dv > 0.03:
					col = _lean(col, WARM_HUE, clampf(dv * 2.2, 0.0, 0.35))
				elif dv < -0.03:
					col = _lean(col, COOL_HUE, clampf(-dv * 1.8, 0.0, 0.3))
			if tall >= 4:
				if up == 0:
					# a warm rim of light along the top
					col = _lean(col, WARM_HUE, 0.35)
					col = Color.from_hsv(col.h, col.s * 0.9, minf(col.v * 1.16 + 0.04, 1.0), col.a)
				elif up == 1 and tall >= 6:
					col = _lean(col, WARM_HUE, 0.18)
					col = Color.from_hsv(col.h, col.s, minf(col.v * 1.06 + 0.01, 1.0), col.a)
				elif down == 0:
					col = _shade(col, 0.26)
				elif down == 1 and tall >= 6:
					col = _shade(col, 0.14)
				elif down == 2 and tall >= 9:
					col = _shade(col, 0.06)
			im.set_pixel(x, y, col)


## More saturated and contrasty, grays left gray.
static func _grade(c: Color) -> Color:
	var s := c.s
	if s > 0.08:
		# more for a dull colour than one already bright
		s = clampf(s + (1.0 - s) * s * (SATURATE - 1.0) * 2.0, 0.0, 1.0)
	var v := clampf(0.5 + (c.v - 0.5) * CONTRAST, 0.0, 1.0)
	return Color.from_hsv(c.h, s, v, c.a)


## Tints [param c] toward warm sunlight ([param hue] WARM_HUE) or a cool
## sky-blue shade (COOL_HUE) by [param amount]: a multiply in RGB, so a brown
## shades toward umber-violet rather than spinning round to red.
static func _lean(c: Color, hue: float, amount: float) -> Color:
	var tint := WARM_TINT if hue == WARM_HUE else COOL_TINT
	var t := Color(lerpf(1.0, tint.r, amount), lerpf(1.0, tint.g, amount), lerpf(1.0, tint.b, amount))
	var out := Color(c.r * t.r, c.g * t.g, c.b * t.b, c.a)
	if hue == WARM_HUE:
		# keep the value: light is warmer, not darker
		var gain := c.v / maxf(out.v, 0.001)
		out = Color(minf(out.r * gain, 1.0), minf(out.g * gain, 1.0), minf(out.b * gain, 1.0), c.a)
	return out


## Darker and cooler.
static func _shade(c: Color, amount: float) -> Color:
	var col := _lean(c, COOL_HUE, amount * 2.0)
	return Color(col.r * (1.0 - amount * 0.5), col.g * (1.0 - amount * 0.5), col.b * (1.0 - amount * 0.5), col.a)


## The mean value of the fill pixels round (x, y), or -1 with none.
static func _neighbour_value(src: Image, x: int, y: int, solid: Callable, is_line: Callable) -> float:
	var total := 0.0
	var n := 0
	for d: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1),
			Vector2i(-1, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1)]:
		if is_line.call(x + d.x, y + d.y):
			continue
		total += src.get_pixel(x + d.x, y + d.y).v
		n += 1
	return total / n if n >= 3 else -1.0


## An outline pixel inside the shape (no clear pixel beside it) takes the
## dark of the fills round it.
static func _inner_line(im: Image, src: Image, x: int, y: int, solid: Callable, is_line: Callable,
		outline_set: Dictionary, keep_set: Dictionary) -> void:
	var r := 0.0
	var g := 0.0
	var b := 0.0
	var n := 0
	for d: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
		if not solid.call(x + d.x, y + d.y):
			return
		var c := src.get_pixel(x + d.x, y + d.y)
		var key := c.to_html(false)
		if outline_set.has(key) or keep_set.has(key):
			continue
		r += c.r
		g += c.g
		b += c.b
		n += 1
	if n < 2:
		return
	var mean := Color(r / n, g / n, b / n)
	var dark := _lean(mean, COOL_HUE, 0.5)
	dark = Color(dark.r * 0.42, dark.g * 0.42, dark.b * 0.42)
	if dark.v < src.get_pixel(x, y).v:
		dark = src.get_pixel(x, y)
	im.set_pixel(x, y, dark)
