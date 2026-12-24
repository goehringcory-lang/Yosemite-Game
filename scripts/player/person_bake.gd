class_name PersonBake
extends RefCounted
## People modelled and lit in Blender (tools/blender/people/), colored in the
## game. A baked picture holds numbers instead of colors, one pixel to a game
## pixel: red is what the spot is (Part), green its tone (0 dark to 10 light,
## 5 the color itself, a step being half a step on the color's ramp) and blue
## how near it is. The colors come from a look, the same keys the painters
## always read (tools/npcgen/looks.gd), and stay on the people palette
## (PersonPass.RAMPS), so any baked shirt can be any color.
##
## A picture can also be put together from layers (a face, a hat, a shirt):
## at each pixel the nearest layer shows. Where a layer has part NONE, green
## is how many tones its shadow takes off whatever it falls on.

## In step with tools/blender/people/parts.py.
enum Part {NONE, SKIN, LIP, WHITE, IRIS, PUPIL, TEETH, MOUTH, BROW, LASH, HAIR, BEARD, TOP, TOP2, COLLAR, SLEEVE, FOREARM,
	HAT, BAND, GOLD, LEATHER, STEEL, BUTTON, PACK, APRON, BOTTOM, SHIN, SHOE, SOLE, BELT, HARNESS, BANDANA, PAD, TENT,
	ROPE, CHALK, PATCH, FLOWER, LENS, WIRE, GLOVE, INK, SHAWL, TIE, GREEN, DOT, SPOT, GLINT, TRIM, ROSE, THIGH, COUNT}
## Shirts worn with the sleeves rolled to the elbow.
const ROLLED := ["shirt", "plaid", "vest", "suspenders", "stripes"]
## The tone that is the color itself.
const BASE := 5
const TONES := 11
## Shadows leave a face this light at least.
const FACE_FLOOR := {Part.SKIN: 2, Part.LIP: 2, Part.ROSE: 2, Part.WHITE: 3, Part.IRIS: 3, Part.TEETH: 4}

## How much deeper rosy lips are on each skin ramp, light to deep (half steps).
const ROSE_DEEP := [0, 0, 1, 2, 3]

static var _cache := {}


## A baked picture's numbers, a pixel each: part | tone << 8 | near << 16, and
## negative (so that a clear pixel is simply 0 or more).
static func pixels(path: String) -> PackedInt32Array:
	if not _cache.has(path):
		_cache[path] = read((load(path) as Texture2D).get_image())
	return _cache[path]


static func read(image: Image) -> PackedInt32Array:
	if image.get_format() != Image.FORMAT_RGBA8:
		image.convert(Image.FORMAT_RGBA8)
	return image.get_data().to_int32_array()


## The colors of every part of [param look], TONES to a part, as RGBA8.
static func colors(look: Dictionary) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(Part.COUNT * TONES)
	var parts := palette(look)
	for part in Part.COUNT:
		var tone: Array = parts[part]
		for t in TONES:
			var c := _shade(tone[0], t - BASE + int(tone[1]))
			if part == Part.ROSE:
				c = half_way(c, _shade(PersonPass.exact(Color("b05068")), t - BASE - ROSE_DEEP[PersonPass._start[tone[0]] / 6]))
			out[part * TONES + t] = c.to_abgr32()
	return out


## The color [param half] half steps up (or down) the ramp from palette
## color [param i]. The ends hold: the ink at the bottom is kept for lines.
static func _shade(i: int, half: int) -> Color:
	var all := PersonPass.colors()
	var first := PersonPass._start[i]
	var at := clampi(PersonPass._step[i] * 2 + half, 2, (PersonPass._len[i] - 1) * 2)
	var c := all[first + at / 2]
	return c if at % 2 == 0 else half_way(c, all[first + at / 2 + 1])


static func half_way(a: Color, b: Color) -> Color:
	return Color8((a.r8 + b.r8) / 2, (a.g8 + b.g8) / 2, (a.b8 + b.b8) / 2)


## [palette color, half steps from it] of each part. The walking figure
## ([param small]) differs in a few: its forearms are bare only under rolled
## sleeves, and a hem shows where there's no belt.
static func palette(look: Dictionary, small := false) -> Array:
	var cloth := func(key: String, or_else: Variant) -> int: return FigurePainter32._base(look.get(key, or_else))
	var fixed := func(hex: String) -> int: return PersonPass.exact(Color(hex))
	var skin := FigurePainter32.skin_tone(look)
	var hair := FigurePainter32.hair_tone(look.get("hair", "4a3020"))
	var beard: int = FigurePainter32.hair_tone(look.beard_color) if look.has("beard_color") else hair
	var top: int = cloth.call("top", "6a6a6a")
	var style: String = look.get("top_style", "shirt")
	var top2: Array = [cloth.call("top2", "6a6a6a"), 0] if look.has("top2") else [top, -3]
	var collar: Array = [top, 2]
	if look.has("collar"):
		collar = [cloth.call("collar", ""), 0]
	elif style == "coat":
		collar = [cloth.call("", "e8e0d0"), 0]
	elif style in ["vneck", "jacket", "stripes", "sweater", "blouse", "puffy"]:
		collar = top2
	var sleeve: Array = [cloth.call("sleeve", ""), 0] if look.has("sleeve") else [top, 0]
	if look.has("sleeve") and _is_skin(look.sleeve, look):
		sleeve = [skin, 0]
	var hat: int = cloth.call("hat_color", "5a4a3a")
	var band: Array = [cloth.call("hat_band", ""), 0] if look.has("hat_band") else [hat, -3]
	if small and look.get("hat", "") == "cap" and not look.has("hat_band"):
		band = [hat, 1]
	var bottom: int = cloth.call("bottom", "4a4a52")
	if look.get("bottom_style", "pants") == "dress":
		bottom = top
	var shoe: int = cloth.call("shoes", "3a2a20")
	var out := []
	out.resize(Part.COUNT)
	out.fill([top, 0])
	out[Part.SKIN] = [skin, 0]
	out[Part.LIP] = [skin, -3]
	out[Part.ROSE] = [skin, -2]
	out[Part.WHITE] = [fixed.call("e2ded8"), 1]
	out[Part.IRIS] = [cloth.call("eyes", "5a3622"), 0]
	out[Part.PUPIL] = [fixed.call("1e1824"), -2]
	out[Part.TEETH] = [fixed.call("e2ded8"), 2]
	out[Part.MOUTH] = [fixed.call("5e1420"), 0]
	out[Part.BROW] = [hair, -2 if PersonPass._step[hair] > 1 else 0]
	out[Part.LASH] = [fixed.call("3a2218"), 0]
	out[Part.HAIR] = [hair, 0]
	out[Part.BEARD] = [beard, 0]
	out[Part.TOP2] = top2
	out[Part.COLLAR] = collar
	out[Part.SLEEVE] = sleeve
	out[Part.FOREARM] = [skin, 0]
	out[Part.HAT] = [hat, 0]
	out[Part.BAND] = band
	out[Part.GOLD] = [cloth.call("", str(look.badge)) if look.get("badge") is String else fixed.call("dc9e2a"), 0]
	out[Part.LEATHER] = [fixed.call("5a3622"), 0]
	out[Part.STEEL] = [fixed.call("8c8a96"), 0]
	out[Part.BUTTON] = [fixed.call("b8b6bc") if PersonPass._step[top] <= 3 else fixed.call("626070"), 0]
	out[Part.PACK] = [cloth.call("pack_color", "8a5a30"), 0]
	out[Part.APRON] = [cloth.call("apron", "e8e4d8"), 0]
	out[Part.BOTTOM] = [bottom, 0]
	out[Part.SHIN] = [cloth.call("socks", "8a7a6a"), 0] if look.get("bottom_style", "") == "knickers" else [bottom, 0]
	out[Part.SHOE] = [shoe, 0]
	out[Part.SOLE] = [shoe, -2]
	out[Part.BELT] = [cloth.call("belt", "3a2a20"), 0]
	out[Part.HARNESS] = [cloth.call("harness", "d9772a"), 0]
	out[Part.BANDANA] = [cloth.call("bandana", "3a86a8"), 0]
	if small:
		if look.has("sleeve") or not look.get("top_style", "shirt") in ROLLED:
			out[Part.FOREARM] = sleeve
		out[Part.GLOVE] = [cloth.call("gloves", ""), 0] if look.has("gloves") else [skin, 0]
		out[Part.BELT] = [cloth.call("harness", ""), 0] if look.has("harness") else ([cloth.call("belt", ""), 0] if look.has("belt") else [top, -2])
		if look.get("bottom_style", "") == "dress":
			out[Part.BELT] = [top, -2]
		out[Part.SKIN] = [skin, 1]
		out[Part.LIP] = [skin, -4]
		out[Part.TEETH] = out[Part.WHITE]
	out[Part.THIGH] = [bottom, 0]
	if look.has("chaps"):
		out[Part.THIGH] = [cloth.call("chaps", ""), 0]
		out[Part.SHIN] = out[Part.THIGH]
	out[Part.PAD] = [fixed.call("a08a58"), 0]
	out[Part.TENT] = [fixed.call("1e5a64"), 0]
	out[Part.ROPE] = [fixed.call("dc9e2a"), 0]
	out[Part.CHALK] = [fixed.call("3e5a94"), 0]
	out[Part.PATCH] = [cloth.call("patch", "235679"), 0]
	out[Part.FLOWER] = [cloth.call("corsage", "e8e0d0"), 0]
	out[Part.LENS] = [cloth.call("aviators", "") if look.has("aviators") else cloth.call("shades", "2b2a30"), 0]
	out[Part.WIRE] = [fixed.call("8c8a96") if look.has("aviators") else fixed.call("3e3c48"), 0]
	if not small:
		out[Part.GLOVE] = [cloth.call("gloves", "3a2a22"), 0]
	out[Part.INK] = [cloth.call("tattoos", "2a3550"), 0]
	out[Part.SHAWL] = [cloth.call("top2", "5c2650"), 0]
	out[Part.TIE] = [fixed.call("c03c30"), 0]
	out[Part.GREEN] = [fixed.call("347040"), 0]
	out[Part.DOT] = [fixed.call("fffaf0"), 0]
	out[Part.SPOT] = [top, -2]
	out[Part.GLINT] = [fixed.call("fffaf0"), 0]
	return out


static func _is_skin(c: Variant, look: Dictionary) -> bool:
	return str(c) == str(look.get("skin", "e0ac7e"))


## Puts layers together, back to front by how near each pixel is. Every layer
## is width x height numbers ([method pixels]); [param at] is where in each
## (its first pixel) the picture to use starts, for strips [param stride]
## wide. [param lift] brings a layer that many near steps forward (a hat
## holds down the hair it was baked without). The answer is numbers again,
## clear where there is nothing.
static func stack(layers: Array[PackedInt32Array], at: PackedInt32Array, strides: PackedInt32Array, w: int, h: int,
		lift := PackedInt32Array()) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(w * h)
	var dark := PackedByteArray()
	dark.resize(w * h)
	var owner := PackedByteArray()
	owner.resize(w * h)
	var near := PackedInt32Array()
	near.resize(w * h)
	for n in layers.size():
		var px := layers[n]
		var stride := strides[n]
		var up := 1 + (lift[n] if n < lift.size() else 0)
		for y in h:
			var from := at[n] + y * stride
			var to := y * w
			for x in w:
				var v := px[from + x]
				if v >= 0 or v & 0xff == 0:
					continue
				var i := to + x
				var z := ((v >> 16) & 0xff) + up
				if z > near[i]:
					near[i] = z
					out[i] = v
					owner[i] = n
	for n in layers.size():
		var px := layers[n]
		var stride := strides[n]
		for y in h:
			var from := at[n] + y * stride
			var to := y * w
			for x in w:
				var v := px[from + x]
				if v >= 0 or v & 0xff != 0:
					continue
				var i := to + x
				if out[i] < 0 and owner[i] != n:
					dark[i] = maxi(dark[i], (v >> 8) & 0xff)
	for i in out.size():
		if dark[i] > 0:
			var v := out[i]
			var tone := (v >> 8) & 0xff
			var least: int = mini(FACE_FLOOR.get(v & 0xff, 0), tone)
			out[i] = v & ~0xff00 | maxi(tone - dark[i], least) << 8
	return out


## The picture in a look's colors ([method colors]), with a line round it in
## the ink of what it goes round.
static func paint(px: PackedInt32Array, w: int, h: int, look: Dictionary, outline := true) -> Image:
	var tones := colors(look)
	var inks := PackedInt32Array()
	for tone: Array in palette(look):
		inks.append(PersonPass.colors()[PersonPass._start[tone[0]]].to_abgr32())
	var out := PackedInt32Array()
	out.resize(w * h)
	for i in out.size():
		var v := px[i]
		if v < 0:
			out[i] = tones[(v & 0xff) * TONES + ((v >> 8) & 0xff)]
	if outline:
		for y in h:
			for x in w:
				var i := y * w + x
				if px[i] < 0:
					continue
				var part := 0
				if y < h - 1 and px[i + w] < 0:
					part = px[i + w] & 0xff
				elif x < w - 1 and px[i + 1] < 0:
					part = px[i + 1] & 0xff
				elif y > 0 and px[i - w] < 0:
					part = px[i - w] & 0xff
				elif x > 0 and px[i - 1] < 0:
					part = px[i - 1] & 0xff
				if part > 0:
					out[i] = inks[part]
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, out.to_byte_array())
