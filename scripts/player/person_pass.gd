class_name PersonPass
extends RefCounted
## The people palette, and what everyone in the game is matched to it with:
## ramps with a dark "ink" for lines, then four or five tones that warm toward
## the light and cool into shadow (richer than the landscape palette, which
## people would look washed out in). FigurePainter32 paints every walking
## sheet from these ramps and outlines it in their inks; portraits are painted
## freely, then moved onto them by [method snap].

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
	["160e2a", "33245a", "523c86", "6f5aa6", "937ec4", "bcacdf"], # lupine purple
]
## Colors are matched a little more saturated than painted, so clothes
## land on the richer ramps.
const VIBRANCE := 1.2
## Colors closer to gray than this (Lab chroma) stay as gray as painted:
## white hair and beards, steel, chalk.
const GRAY_CHROMA := 12.0

static var _colors: PackedColorArray = PackedColorArray()
static var _lum: PackedFloat32Array = PackedFloat32Array()
static var _labs: Array[Vector3] = []
## Palette index -> index of its ramp's ink, its step and its ramp's length.
static var _start: PackedInt32Array = PackedInt32Array()
static var _step: PackedInt32Array = PackedInt32Array()
static var _len: PackedInt32Array = PackedInt32Array()
static var _lut: Dictionary = {}
## The palette's own colors (RGBA8) -> their index.
static var _own: Dictionary = {}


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


## The palette index [param c] already is, or -1.
static func exact(c: Color) -> int:
	_build()
	if _own.is_empty():
		for i in _colors.size():
			_own[_colors[i].to_rgba32()] = i
	return _own.get(c.to_rgba32(), -1)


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
			if exact(c) >= 0:
				out.set_pixel(x, y, c)
				continue
			var p := _colors[index_of(c)]
			out.set_pixel(x, y, Color(p.r, p.g, p.b, 1.0))
	return out


## The people-palette color nearest [param c].
static func nearest(c: Color) -> Color:
	return _colors[index_of(c)]
