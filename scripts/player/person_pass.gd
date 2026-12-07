class_name PersonPass
extends RefCounted
## The 32px finishing pass for people: turns a walking sheet FigurePainter
## painted bare at 16px (no edge shading, no outline; see
## FigurePainter.bare) into the 32x48 sheet the game shows. Every person
## goes through it: the cast's shipped sheets (tools/npcgen/npcgen.gd), the
## player's own look (PlayerLook) and anyone painted while the game runs.
##
##   var sheet := FigurePainter.paint(look)    # = PersonPass.sheet(bare, parts)
##
## What it does, after doubling the picture with Scale2x:
## - maps every color onto the people palette below: ramps with a dark "ink"
##   for lines, then four or five tones that warm toward the light and cool
##   into shadow (richer than the landscape palette, which people would look
##   washed out in);
## - lights each figure from the upper left at one-pixel scale: a lit rim on
##   top and left edges, a shaded one on the bottom and right, and a shadow
##   under a hat brim, a fringe, a chin;
## - draws a thin dark line where one part of the figure crosses another (an
##   arm over the body, the hair against the face, the body against the
##   legs), using the parts FigurePainter keeps;
## - gives every open eye a dark iris with a one-pixel glint; and
## - rims each frame with a one-pixel outline in the ink of the ramp it
##   borders, never spilling into the next frame.

## Ramps, ink first, then dark to light.
const RAMPS := [
	["5e2c26", "a05e4c", "cc8468", "e6a888", "f0c8a0", "fde6c8"], # skin, light
	["56261e", "94503c", "bc7456", "d49468", "e0ac7e", "f4cc9c"], # skin, fair
	["4a2016", "7c4028", "a4643c", "b87a4c", "c8905e", "e2b07c"], # skin, tan
	["36180e", "5e3018", "824a26", "965c30", "a8703f", "c48e58"], # skin, brown
	["240e08", "42200e", "5e3218", "6e3e20", "7e4c2a", "9a6840"], # skin, deep
	["0e0a12", "1e1824", "342c3a", "4c4454"], # black
	["1e100c", "3a2218", "5a3622", "7e5030", "a4703e", "c89a5e"], # brown
	["2a0e0c", "5a2014", "8a361e", "b85428", "dc7a3a"], # auburn
	["4a3214", "8a6428", "b48e3c", "d8b85a", "f0dc8c", "fff4c4"], # blonde
	["1a1820", "3e3c48", "626070", "8c8a96", "b8b6bc", "e2ded8", "fffaf0"], # gray to white
	["10121e", "222838", "343e56", "4a5876", "6a7c9a", "96a8c0"], # slate
	["2a0a14", "5e1420", "902428", "c03c30", "e8644a", "ff9a6a"], # red
	["0c1026", "1a2448", "2a3c6c", "3e5a94", "5a80bc", "8cb0dc"], # blue
	["0a1e30", "143a58", "1e5a80", "2e7ea6", "4ea6c8", "86ccdc"], # sky
	["081a20", "123a44", "1e5a64", "2e7e84", "50a8a4", "86d0c4"], # teal
	["081810", "163420", "22502e", "347040", "4e9452", "7ab868"], # green
	["141a0a", "2c3a18", "445826", "5e7834", "7e9a44", "a6c06a"], # olive
	["2e2414", "54442a", "7a6640", "a08a58", "c4ae78", "e2d2a0"], # khaki
	["1c0c1c", "3a1834", "5c2650", "82386a", "aa5888", "d080a8"], # plum
	["3a1e08", "7a4410", "b0701a", "dc9e2a", "f6cc50", "fff08a"], # gold
	["3a1420", "7a3048", "b05068", "d87a8a", "f4a8a8", "ffd0c8"], # pink
]
const CELL := Vector2i(32, 48)
## Parts whose lower edge casts a one-pixel shadow on what is under it.
const CASTERS := [FigurePainter.Part.HAT, FigurePainter.Part.HEAD, FigurePainter.Part.HAIR,
	FigurePainter.Part.BEARD]
## Front to back, for a line between two parts of the same lightness: it
## goes on the one behind.
const DEPTH := {
	FigurePainter.Part.NONE: 0, FigurePainter.Part.BACK: 1, FigurePainter.Part.LEG_FAR: 2,
	FigurePainter.Part.LEGS: 3, FigurePainter.Part.TORSO: 4, FigurePainter.Part.ARMS: 5,
	FigurePainter.Part.HEAD: 6, FigurePainter.Part.HAIR: 7, FigurePainter.Part.BEARD: 8,
	FigurePainter.Part.HAT: 9, FigurePainter.Part.HELD: 10, FigurePainter.Part.FACE: 11,
}
## Colors are matched a little more saturated than painted, so clothes
## land on the richer ramps.
const VIBRANCE := 1.2
## Colors closer to gray than this (Lab chroma) stay as gray as painted:
## white hair and beards, steel, chalk.
const GRAY_CHROMA := 12.0
## How much darker (Lab lightness) one side of a part boundary must be to
## take the line; closer than this, the part behind takes it.
const LINE_DARKER := 4.0

static var _colors: PackedColorArray = PackedColorArray()
static var _lum: PackedFloat32Array = PackedFloat32Array()
static var _labs: Array[Vector3] = []
## Palette index -> index of its ramp's ink, its step and its ramp's length.
static var _start: PackedInt32Array = PackedInt32Array()
static var _step: PackedInt32Array = PackedInt32Array()
static var _len: PackedInt32Array = PackedInt32Array()
static var _lut: Dictionary = {}


static func _build() -> void:
	if not _colors.is_empty():
		return
	for ramp: Array in RAMPS:
		var first := _colors.size()
		for i in ramp.size():
			var c := Color(ramp[i])
			var lab := Palette32._lab(c.r8, c.g8, c.b8)
			_colors.append(c)
			_labs.append(lab)
			_lum.append(lab.x)
			_start.append(first)
			_step.append(i)
			_len.append(ramp.size())


## Every color of the people palette, ramp by ramp.
static func colors() -> PackedColorArray:
	_build()
	return _colors


## The people-palette index nearest [param c] (Lab, lightness weighted a
## little more, color pushed by VIBRANCE), after rounding to five bits a
## channel.
static func index_of(c: Color) -> int:
	_build()
	var qr := (c.r8 * 31 + 127) / 255
	var qg := (c.g8 * 31 + 127) / 255
	var qb := (c.b8 * 31 + 127) / 255
	var key := qr * 1024 + qg * 32 + qb
	if _lut.has(key):
		return _lut[key]
	var lab := Palette32._lab(qr * 255 / 31, qg * 255 / 31, qb * 255 / 31)
	if Vector2(lab.y, lab.z).length() > GRAY_CHROMA:
		lab.y *= VIBRANCE
		lab.z *= VIBRANCE
	var best := 0
	var best_d := INF
	for i in _labs.size():
		var p := _labs[i]
		var d := (lab.x - p.x) * (lab.x - p.x) * 1.2 + (lab.y - p.y) * (lab.y - p.y) + (lab.z - p.z) * (lab.z - p.z)
		if d < best_d:
			best = i
			best_d = d
	_lut[key] = best
	return best


## A portrait strip (PortraitPainter) with every color moved onto the
## people palette: the same rich skin, hair and cloth ramps the walking
## sprites use, so a face in the conversation box matches the person in the
## world (the landscape palette turned light skin khaki).
static func snap(image: Image) -> Image:
	_build()
	var out := Image.create_empty(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			var c := image.get_pixel(x, y)
			if c.a8 < 128:
				continue
			var p := _colors[index_of(c)]
			out.set_pixel(x, y, Color(p.r, p.g, p.b, 1.0))
	return out


## The people-palette color nearest [param c].
static func nearest(c: Color) -> Color:
	return _colors[index_of(c)]


## The finished 32px sheet from a bare 16px one and its [param parts]
## (FigurePainter.parts, same size). Cells are 32x48.
static func sheet(bare: Image, parts: Image) -> Image:
	_build()
	var big := Palette32.scale2x(bare)
	var w := big.get_width()
	var h := big.get_height()
	var pw := parts.get_width()
	var src := big.get_data()
	var pdata := parts.get_data()
	var idx := PackedInt32Array()
	idx.resize(w * h)
	var prt := PackedByteArray()
	prt.resize(w * h)
	for y in h:
		for x in w:
			var o := (y * w + x) * 4
			var i := y * w + x
			if src[o + 3] < 128:
				idx[i] = -1
				continue
			idx[i] = index_of(Color8(src[o], src[o + 1], src[o + 2]))
			prt[i] = pdata[(y >> 1) * pw + (x >> 1)]
	# Scale2x can round a corner out into an empty pixel: give it a part
	for i in w * h:
		if idx[i] >= 0 and prt[i] == 0:
			var x := i % w
			for j: int in [i - w, i - 1, i + 1, i + w]:
				if j >= 0 and j < w * h and absi(j % w - x) <= 1 and idx[j] >= 0 and prt[j] != 0:
					prt[i] = prt[j]
					break
	_round(idx, prt, w, h)
	var out := _light(idx, prt, w, h)
	_eyes(bare, parts, out, w)
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var data := PackedByteArray()
	data.resize(w * h * 4)
	for i in w * h:
		var k := out[i]
		if k < 0:
			continue
		var c := _colors[k]
		data[i * 4] = c.r8
		data[i * 4 + 1] = c.g8
		data[i * 4 + 2] = c.b8
		data[i * 4 + 3] = 255
	_outline(out, w, h, data)
	img.set_data(w, h, false, Image.FORMAT_RGBA8, data)
	return img


## The palette index at (x, y) and its part, or -1 outside the cell the
## pixel (cx, cy) is in.
static func _at(idx: PackedInt32Array, w: int, h: int, x: int, y: int, cx: int, cy: int) -> int:
	if x < cx or y < cy or x >= cx + CELL.x or y >= cy + CELL.y or x >= w or y >= h:
		return -1
	return idx[y * w + x]


static func _light(idx: PackedInt32Array, prt: PackedByteArray, w: int, h: int) -> PackedInt32Array:
	var out := idx.duplicate()
	const FACE := FigurePainter.Part.FACE
	const HAIR := FigurePainter.Part.HAIR
	for y in h:
		var cy := y - y % CELL.y
		for x in w:
			var i := y * w + x
			var c := idx[i]
			if c < 0:
				continue
			var s := _step[c]
			var p := prt[i]
			if s == 0 or p == FACE:
				continue
			var cx := x - x % CELL.x
			var up := _at(idx, w, h, x, y - 1, cx, cy)
			var left := _at(idx, w, h, x - 1, y, cx, cy)
			var down := _at(idx, w, h, x, y + 1, cx, cy)
			var right := _at(idx, w, h, x + 1, y, cx, cy)
			var k := s
			if up < 0 or left < 0:
				k += 1
			if down < 0 or right < 0:
				k -= 1
			if up >= 0 and prt[i - w] != p and prt[i - w] in CASTERS:
				k -= 1
			# a sheen across the hair, two pixels under its lit top edge
			if p == HAIR and y - cy >= 3 and prt[i - w] == HAIR and prt[i - 2 * w] == HAIR \
					and (idx[i - 3 * w] < 0 or prt[i - 3 * w] != HAIR):
				k += 1
			# a line on the darker side of a boundary between two parts
			var n := 0
			for q: int in [up, left, down, right]:
				var j: int = [i - w, i - 1, i + w, i + 1][n]
				n += 1
				if q < 0 or prt[j] == p or prt[j] == FACE or _step[q] == 0:
					continue
				var dl := _lum[q] - _lum[c]
				if dl > LINE_DARKER or (dl > -LINE_DARKER and DEPTH[p] < DEPTH[prt[j]]):
					k = mini(k, s - 2)
					break
			out[i] = _start[c] + clampi(k, 1, _len[c] - 1)
	return out


## Rounds off the square corners of the silhouette by a pixel (a shoulder,
## the top of a head, a boot), where the shape runs on at least three
## pixels both ways, so small things (a hand, a buckle) keep their corners.
static func _round(idx: PackedInt32Array, prt: PackedByteArray, w: int, h: int) -> void:
	var cut: Array[int] = []
	for y in h:
		var cy := y - y % CELL.y
		for x in w:
			var i := y * w + x
			if idx[i] < 0 or prt[i] == FigurePainter.Part.FACE:
				continue
			var cx := x - x % CELL.x
			for sx: int in [-1, 1]:
				for sy: int in [-1, 1]:
					if _at(idx, w, h, x + sx, y, cx, cy) >= 0 or _at(idx, w, h, x, y + sy, cx, cy) >= 0:
						continue
					var solid := true
					for n in range(1, 3):
						if _at(idx, w, h, x - sx * n, y, cx, cy) < 0 or _at(idx, w, h, x, y - sy * n, cx, cy) < 0 \
								or _at(idx, w, h, x - sx * n, y - sy * n, cx, cy) < 0:
							solid = false
					if solid:
						cut.append(i)
	for i in cut:
		idx[i] = -1


## Open eyes: FigurePainter paints a glint over a dark pixel; at 32px that
## is a 2x2 glint over a 2x2 eye. Make it a 2x3 eye with a one-pixel glint
## in its top corner, under a row of skin.
static func _eyes(bare: Image, parts: Image, out: PackedInt32Array, w: int) -> void:
	var glint := FigurePainter.GLINT
	for y in range(1, bare.get_height() - 1):
		for x in bare.get_width():
			if parts.get_pixel(x, y).r8 != FigurePainter.Part.FACE or not bare.get_pixel(x, y).is_equal_approx(glint):
				continue
			var below := bare.get_pixel(x, y + 1)
			if below.a < 0.5 or below.get_luminance() > 0.35:
				continue
			var bx := x * 2
			var by := y * 2
			var skin := out[(by - 1) * w + bx]
			var eye := out[(by + 2) * w + bx]
			var shine := out[by * w + bx]
			if skin < 0 or eye < 0:
				continue
			for xx in 2:
				out[by * w + bx + xx] = skin
				out[(by + 1) * w + bx + xx] = eye
			out[(by + 1) * w + bx] = shine


## The one-pixel outline: each empty pixel touching the figure (below and
## right first) takes the ink of the ramp it touches.
static func _outline(out: PackedInt32Array, w: int, h: int, data: PackedByteArray) -> void:
	for y in h:
		var cy := y - y % CELL.y
		for x in w:
			if out[y * w + x] >= 0:
				continue
			var cx := x - x % CELL.x
			for d: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]:
				var q := _at(out, w, h, x + d.x, y + d.y, cx, cy)
				if q >= 0:
					var c := _colors[_start[q]]
					var o := (y * w + x) * 4
					data[o] = c.r8
					data[o + 1] = c.g8
					data[o + 2] = c.b8
					data[o + 3] = 255
					break
