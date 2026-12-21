class_name LookWoods
extends RefCounted
## What stands behind a boulder problem: Camp 4's forest at eye level, not
## the view from a cliff. Ranks of pines going back into the haze, the big
## cinnamon trunks of ponderosas close by, a floor of needles with patches of
## sun, other boulders and a tent or two. Painted on ClimbLandscape's grid as
## layers for LookBackdrop, far to near.

## Where the forest floor meets the farthest trees.
const FLOOR := 176
const H := 270 + 150


static func _shade(col: Color, pal: Dictionary, haze := 0.0) -> Color:
	return ClimbLandscape._lit(col, pal, 0.14, 0.0).lerp(ClimbLandscape._haze(pal), haze)


## [{"image", "sink", "pad"}], as ClimbLandscape.build's layers.
static func build(pal: Dictionary, seed_value: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var pad := ClimbLandscape.PAD
	var layers: Array[Dictionary] = []
	var night: bool = pal.get("night", false)
	# Two hazy ranks of whole trees, so close together they shut out the sky
	# but for the gaps between their tips.
	for rank in 2:
		var im := _blank()
		var haze := 0.42 - rank * 0.2
		var body := _shade(Color("24492f"), pal, haze)
		var lit := _shade(Color("3f7442"), pal, haze)
		var dark := _shade(Color("173323"), pal, haze)
		var hi := _shade(Color("6f9a4c"), pal, haze)
		var foot := pad + FLOOR + rank * 5
		im.fill_rect(Rect2i(0, foot - 30, 480, 34), dark)
		var x := -rng.randi_range(0, 10)
		while x < 490:
			var tall := rng.randi_range(95, 165) + rank * 30
			ClimbLandscape._pine(im, x, foot - tall, foot, tall * 0.17, body, lit, dark, hi, false)
			x += rng.randi_range(12, 26) + rank * 12
		layers.append({"image": im, "sink": 20.0 + rank * 25.0, "pad": pad})
	# The floor, with the boulders and the tents of camp on it.
	var near := _blank()
	var top := pad + FLOOR
	var duff: Array[Color] = [_shade(Color("8a6a42"), pal, 0.22), _shade(Color("7a5a38"), pal, 0.08), _shade(Color("634830"), pal), _shade(Color("4e3a28"), pal)]
	for y in range(top, near.get_height()):
		# From one tone to the next in a few even steps, not a hard line.
		var f := clampf((y - top) / 26.0, 0.0, 2.99)
		near.fill_rect(Rect2i(0, y, 480, 1), duff[int(f)].lerp(duff[int(f) + 1], floorf(fmod(f, 1.0) * 5.0) / 5.0))
	var sun := _shade(Color("c79f5c"), pal, 0.05)
	var shade := _shade(Color("3b3024"), pal, 0.06)
	for i in 260:
		var y := top + 2 + int(pow(rng.randf(), 1.4) * 120.0)
		var long := 6 + (y - top) / 4 + rng.randi_range(0, 10)
		var col := shade if rng.randf() < 0.6 or night else sun
		var x := rng.randi_range(-10, 480)
		near.fill_rect(Rect2i(x, y, long, 1), col)
		near.fill_rect(Rect2i(x + long / 4, y + 1, long / 2, 1), col)
	for spot: Array in [[300, 10, 13], [356, 7, 9], [408, 14, 19], [470, 9, 12], [140, 12, 16], [60, 9, 11]]:
		_boulder(near, spot[0], top + spot[1], spot[2], pal)
	_tent(near, 440, top + 12, Color("d8843a"), pal, night)
	_tent(near, 388, top + 6, Color("4a86b8"), pal, night)
	_tent(near, 220, top + 8, Color("c8b04a"), pal, night)
	# The big trunks nearest you, running up out of the picture.
	for spot: Array in [[424, 34, 13], [478, 22, 9], [342, 26, 10], [196, 32, 12], [84, 24, 9]]:
		_trunk(near, spot[0], top + spot[1], spot[2], pal, rng)
	# The tents' doors, for the lantern light LookBackdrop puts in them at night.
	var doors: Array[Vector2] = [Vector2(440, top + 12), Vector2(388, top + 6), Vector2(220, top + 8)]
	layers.append({"image": near, "sink": 90.0, "pad": pad, "doors": doors})
	return layers


static func _blank() -> Image:
	return Image.create_empty(480, H + ClimbLandscape.PAD, false, Image.FORMAT_RGBA8)


## A ponderosa's trunk: plates of orange bark between black furrows, lit down
## its left side, flaring at the root.
static func _trunk(im: Image, cx: int, foot: int, wide: int, pal: Dictionary, rng: RandomNumberGenerator) -> void:
	var deep := _shade(Color("3a2620"), pal)
	var dark := _shade(Color("6e4530"), pal)
	var body := _shade(Color("9a6240"), pal)
	var lit := _shade(Color("c58a56"), pal)
	for y in range(0, foot + 1):
		var flare := maxi(0, 5 - (foot - y)) / 2
		var x0 := cx - wide / 2 - flare
		var w := wide + flare * 2
		im.fill_rect(Rect2i(x0, y, w, 1), body)
		im.fill_rect(Rect2i(x0, y, maxi(w / 4, 1), 1), lit)
		im.fill_rect(Rect2i(x0 + w - w / 3, y, w / 3, 1), dark)
	# Furrows: short upright cracks, joined here and there.
	for i in foot * wide / 34:
		var x := cx - wide / 2 + rng.randi_range(1, wide - 2)
		var y := rng.randi_range(0, foot - 6)
		im.fill_rect(Rect2i(x, y, 1, rng.randi_range(3, 9)), deep)
		if rng.randf() < 0.3:
			im.fill_rect(Rect2i(x, y, 2, 1), deep)
	im.fill_rect(Rect2i(cx - wide, foot + 1, wide * 2 + 8, 2), _shade(Color("33281e"), pal))


static func _boulder(im: Image, cx: int, foot: int, r: int, pal: Dictionary) -> void:
	var dark := _shade(Color("5c5a64"), pal, 0.12)
	var body := _shade(Color("8c8a8c"), pal, 0.12)
	var lit := _shade(Color("c2beb4"), pal, 0.12)
	var tall := int(r * 1.15)
	for k in tall:
		var f := float(k) / tall
		var half := int(r * sqrt(1.0 - pow(1.0 - f, 2.4)))
		var y := foot - tall + k
		im.fill_rect(Rect2i(cx - half, y, half * 2 + 1, 1), body)
		im.fill_rect(Rect2i(cx + half / 4, y, half - half / 4 + 1, 1), dark)
		if f < 0.55:
			im.fill_rect(Rect2i(cx - half, y, maxi(int(half * (0.95 - f)), 1), 1), lit)
	im.fill_rect(Rect2i(cx - r - 1, foot, r * 2 + 5, 2), _shade(Color("33281e"), pal))


## A small dome tent, its door toward you, lit from inside at night.
static func _tent(im: Image, cx: int, foot: int, col: Color, pal: Dictionary, night: bool) -> void:
	var body := _shade(col, pal, 0.1)
	for k in 9:
		var half := int(11.0 * sqrt(1.0 - pow(1.0 - (k + 1) / 9.0, 2.2)))
		var y := foot - 9 + k
		im.fill_rect(Rect2i(cx - half, y, half * 2 + 1, 1), body)
		im.fill_rect(Rect2i(cx - half, y, half / 2 + 1, 1), body.lightened(0.18))
		im.fill_rect(Rect2i(cx + half / 2, y, half - half / 2 + 1, 1), body.darkened(0.25))
		if k > 2:
			im.fill_rect(Rect2i(cx - (k - 2) / 2, y, k - 2, 1), Color("f1cf6a") if night else body.darkened(0.5))
	im.fill_rect(Rect2i(cx - 12, foot, 26, 1), _shade(Color("33281e"), pal))
