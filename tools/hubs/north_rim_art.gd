extends "res://tools/hubs/glacier_art.gd"
## North Rim pixel art, in Glacier Point's look (glacier_art.gd): the
## south-facing granite of the Valley's north wall seen from above, Upper
## Yosemite Fall, the little fall where Yosemite Creek goes over the lip, the
## spray at the fall's foot, Lost Arrow Spire, and Indian Rock's arch. Drawn at
## 16px scale into assets/sprites/north_rim/; tools/hubs/rebuild_north_rim.sh
## moves them onto the 32px grid.
##
## The rim maps look south, toward the camera: past their south edge the
## ground falls away, so the cliff below the lip is a face we see (lit by the
## southern sun), dropping down the screen into blue haze, and far below it a
## small, hazy Valley floor of forest, meadow and the Merced. No skyline is
## painted there: Half Dome and Glacier Point are behind the camera, and the
## scenic viewers show them.

const NR_OUT := "res://assets/sprites/north_rim/"

const FACE := [Color("3a3a42"), Color("5a5a62"), Color("80807f"), Color("a7a39b"), Color("cbc5b8"), Color("e8e1cf")]
const STAIN := Color("4c4a4e")
const LICHEN := Color("6c7458")
const HAZE_NEAR := Color("b8c4cc")
const HAZE_FAR := Color("a2b2c0")
const FLOOR_GREENS := [Color("2e4a2c"), Color("3c5a34"), Color("4e6c3e"), Color("5e7a46")]
const MEADOW := Color("8e9c62")
const RIVER := Color("c4d6dc")
const WATER := [Color("6a9cb4"), Color("9cc8d8"), Color("cfe6ee"), Color("f4f8fa")]


func save_all() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(NR_OUT))
	for i in 6:
		_nr_write(fall(14, 30, 760, i, 2701), "upper_yosemite_fall_%d" % i)
		_nr_write(pour(i), "yosemite_creek_fall_%d" % i)
		_nr_write(mist(i), "upper_yosemite_mist_%d" % i)
	_nr_write(lost_arrow(), "lost_arrow")
	_nr_write(indian_arch(), "indian_rock_arch")


func _nr_write(im: Image, sprite_name: String) -> void:
	im.save_png(ProjectSettings.globalize_path(NR_OUT + sprite_name + ".png"))


# ---------------------------------------------------------------- the faces

## Pixel rows from each pixel up to the nearest land above it in its column
## (0 on land), and down to the nearest land below it, from a tile mask.
static func _runs(mask: PackedByteArray, tw: int, th: int, pw: int, ph: int, seed_value: int) -> Array:
	var solid := PackedByteArray()
	solid.resize(pw * ph)
	for py in ph:
		for px_ in pw:
			# Roughen the tile edges a little so the lip isn't a staircase.
			var j := (vnoise(px_ * 0.2, py * 0.2, seed_value) - 0.5) * 9.0
			var tx := clampi(floori((px_ + j) / 16.0), 0, tw - 1)
			var ty := clampi(floori((py + j * 0.6) / 16.0), 0, th - 1)
			solid[py * pw + px_] = mask[ty * tw + tx]
	var up := PackedInt32Array()
	up.resize(pw * ph)
	var down := PackedInt32Array()
	down.resize(pw * ph)
	for px_ in pw:
		var run := 9999
		for py in ph:
			var k := py * pw + px_
			run = run + 1 if solid[k] else 0
			up[k] = run
		run = 9999
		for py in range(ph - 1, -1, -1):
			var k := py * pw + px_
			run = run + 1 if solid[k] else 0
			down[k] = run
	return [solid, up, down]


## A south-facing granite face at (x, y), [param d] pixels below the lip.
func _granite(x: int, y: int, d: int, seed_value: int) -> Color:
	var n := vnoise(x * 0.05, y * 0.012, seed_value) * 0.6 + vnoise(x * 0.21, y * 0.07, seed_value + 9) * 0.4
	var shade := clampi(int(n * 4.6) + 1, 1, 4)
	var col: Color = FACE[shade]
	# Water and lichen streaks running down from the lip.
	var streak := K.hash2(x / 2, 0, seed_value + 31)
	if streak > 0.86 and vnoise(x * 0.5, y * 0.02, seed_value + 3) > 0.35:
		col = STAIN if streak > 0.93 else FACE[maxi(shade - 1, 1)]
	elif streak < 0.04 and d > 6:
		col = LICHEN
	# Vertical joints, shaded on their right.
	if K.hash2(x / 3, y / 40, seed_value + 57) > 0.96:
		col = FACE[1]
	# The lip: a lit edge with a dark line under it.
	if d <= 1:
		col = FACE[5]
	elif d <= 3:
		col = FACE[1]
	return col


## The drop past a rim map's south edge: wherever [param mask] is set, the
## face for [param face_h] pixels (varying a little), haze, then the floor.
## Between pixel columns [param wall_x0] and [param wall_x1] it is all face,
## where the map meets a map below it whose walls carry on down.
func drop_south(mask: PackedByteArray, tw: int, th: int, face_h: int, river_y: int, seed_value: int, wall_x0 := -1, wall_x1 := -1) -> Image:
	var pw := tw * 16
	var ph := th * 16
	var im := K.make(pw, ph)
	var runs := _runs(mask, tw, th, pw, ph, seed_value)
	var solid: PackedByteArray = runs[0]
	var up: PackedInt32Array = runs[1]
	for py in ph:
		for px_ in pw:
			var k := py * pw + px_
			if not solid[k]:
				continue
			var d := up[k]
			var fh := face_h + int((vnoise(px_ * 0.03, 0.0, seed_value + 5) - 0.5) * 28.0)
			if px_ >= wall_x0 and px_ < wall_x1:
				fh = 1 << 20
			var col: Color
			if d < fh:
				col = _granite(px_, py, d, seed_value)
				# The face's foot drowns in haze.
				var t := clampf((d - fh + 18.0) / 18.0, 0.0, 1.0)
				col = _mix(col, HAZE_NEAR, t, px_, py)
			else:
				# Far below: forest stipple, meadows and the river, in haze.
				var far := d - fh
				var g := vnoise(px_ * 0.15, py * 0.15, seed_value + 11)
				col = FLOOR_GREENS[clampi(int(g * 4.0), 0, 3)]
				if vnoise(px_ * 0.03, py * 0.05, seed_value + 17) > 0.68:
					col = MEADOW
				var ry := river_y + sin(px_ * 0.013) * 14.0 + sin(px_ * 0.047) * 5.0
				if absf(py - ry) < 1.6:
					col = RIVER
				var t := clampf(0.6 - far / 100.0, 0.25, 0.6)
				col = _mix(col, HAZE_NEAR if far < 30 else HAZE_FAR, t, px_, py)
			im.set_pixel(px_, py, col)
	return im


## Cliffs seen face-on (the walls either side of the falls gully): granite
## wherever [param mask] is set, with a lit lip where land is above and a
## dark foot where land is below.
func walls(mask: PackedByteArray, tw: int, th: int, seed_value: int) -> Image:
	var pw := tw * 16
	var ph := th * 16
	var im := K.make(pw, ph)
	var runs := _runs(mask, tw, th, pw, ph, seed_value)
	var solid: PackedByteArray = runs[0]
	var up: PackedInt32Array = runs[1]
	var down: PackedInt32Array = runs[2]
	for py in ph:
		for px_ in pw:
			var k := py * pw + px_
			if not solid[k]:
				continue
			var col := _granite(px_, py, up[k], seed_value)
			# Side edges against the gully: a dark rim on the right-hand
			# (shaded) side, light on the left.
			if px_ > 0 and not solid[k - 1]:
				col = FACE[4]
			elif px_ < pw - 1 and not solid[k + 1]:
				col = FACE[0]
			var foot := down[k]
			if foot <= 2:
				col = FACE[0]
			elif foot < 10:
				col = _mix(col, FACE[1], 1.0 - foot / 10.0, px_, py)
			im.set_pixel(px_, py, col)
	return im


# ---------------------------------------------------------------- water

## One frame of a free-falling fall [param top_w] wide at the lip and
## [param foot_w] at its foot, [param tall] pixels: streaks of white water
## sliding down, frayed edges, spray-thin where it's widest.
func fall(top_w: int, foot_w: int, tall: int, frame: int, seed_value: int) -> Image:
	var wmax := foot_w + 4
	var im := K.make(wmax, tall)
	var cx := wmax / 2.0
	for y in tall:
		var t := y / float(tall - 1)
		var half := lerpf(top_w, foot_w, pow(t, 0.8)) / 2.0
		# The plume sways a little with the wind as it falls.
		var sway := sin(t * 5.0 + seed_value) * t * 1.5
		for x in wmax:
			var dx := x + 0.5 - cx - sway
			var edge := absf(dx) / half
			if edge > 1.15:
				continue
			# Streaks slide down 6 pixels a frame.
			var s := K.hash2(x, (y - frame * 6) / 5, seed_value)
			var col: Color = WATER[2]
			if s > 0.7:
				col = WATER[3]
			elif s < 0.18:
				col = WATER[1]
			if edge > 0.8:
				col = WATER[1] if s > 0.5 else WATER[0]
			# Frayed, see-through edges.
			var a := 1.0 if edge < 0.8 else clampf((1.15 - edge) / 0.35, 0.0, 1.0)
			if edge > 0.8 and not _on(a, x + frame, y):
				continue
			col.a = 0.92 if edge < 0.8 else 0.7
			im.set_pixel(x, y, col)
	return im


## Sizes of Yosemite Creek going over the lip (16px scale): as wide as the
## creek where it meets the edge, the slick tongue of water before the lip,
## and the whole face below it down past the bottom of the map.
const POUR_TOP := 44
const POUR_FOOT := 34
const POUR_LIP := 7
const POUR_TALL := 184


## One frame of Yosemite Creek pouring over the lip at the top of the falls:
## a slick tongue of water that overlaps the end of the creek on the ground
## (so the creek runs into it, not into a bank), the white break at the lip,
## then the free fall down the face, frayed and thinning into the haze.
func pour(frame: int) -> Image:
	var wmax := maxi(POUR_TOP, POUR_FOOT) + 4
	var im := K.make(wmax, POUR_TALL)
	var cx := wmax / 2.0
	for y in POUR_TALL:
		var half: float
		var sway := 0.0
		if y < POUR_LIP:
			half = POUR_TOP / 2.0
		else:
			var t := (y - POUR_LIP) / float(POUR_TALL - POUR_LIP - 1)
			half = lerpf(POUR_TOP, POUR_FOOT, pow(t, 0.6)) / 2.0
			sway = sin(t * 5.0 + 2.0) * t * 1.5
		for x in wmax:
			var dx := x + 0.5 - cx - sway
			var edge := absf(dx) / half
			var col: Color
			var a := 1.0
			if y < POUR_LIP:
				# The tongue: smooth, quick water, ruffled in lanes that
				# slide toward the lip, its top fading into the creek.
				if edge > 1.0:
					continue
				var s := K.hash2(x, (y - frame * 2) / 3, 911)
				col = WATER[1] if s > 0.3 else WATER[0]
				if edge > 0.85:
					col = WATER[0]
				a = clampf((y + 1) / 4.0, 0.0, 1.0)
				if not _on(a, x + frame, y):
					continue
				col.a = 0.9
			else:
				if edge > 1.15:
					continue
				var s := K.hash2(x, (y - frame * 6) / 5, 2701)
				col = WATER[2]
				if s > 0.7:
					col = WATER[3]
				elif s < 0.18:
					col = WATER[1]
				# The break at the lip, all white.
				if y < POUR_LIP + 3:
					col = WATER[3] if s > 0.35 else WATER[2]
				if edge > 0.8:
					col = WATER[1] if s > 0.5 else WATER[0]
				a = 1.0 if edge < 0.8 else clampf((1.15 - edge) / 0.35, 0.0, 1.0)
				# Thinning into the haze toward the bottom.
				var low := (y - POUR_TALL * 0.78) / (POUR_TALL * 0.22)
				a *= 1.0 - clampf(low, 0.0, 1.0) * 0.6
				if (edge > 0.8 or low > 0.0) and not _on(a, x + frame, y):
					continue
				col.a = 0.92 if edge < 0.8 else 0.7
			im.set_pixel(x, y, col)
	return im


## The spray cloud at the foot of the fall, breathing.
func mist(frame: int) -> Image:
	var w := 64
	var h := 36
	var im := K.make(w, h)
	var grow := 1.0 + sin(frame / 6.0 * TAU) * 0.08
	for y in h:
		for x in w:
			var e := pow((x - w / 2.0) / (w / 2.0 * grow), 2.0) + pow((y - h * 0.62) / (h * 0.42 * grow), 2.0)
			if e > 1.0:
				continue
			var a := (1.0 - e) * 0.75
			a *= 0.6 + vnoise(x * 0.25 + frame * 0.7, y * 0.25, 4) * 0.6
			if not _on(a, x + frame, y):
				continue
			var col := Color("f2f6f8") if e < 0.4 else Color("d4e2ea")
			col.a = 0.75
			im.set_pixel(x, y, col)
	return im


# ---------------------------------------------------------------- rocks

## Lost Arrow Spire: a slender granite blade standing off the face just west
## of Yosemite Point, its tip below the rim, with the notch behind it.
func lost_arrow() -> Image:
	var w := 18
	var h := 110
	var im := K.make(w, h)
	for y in h:
		var t := y / float(h - 1)
		var half := lerpf(2.0, 7.5, pow(t, 0.7))
		for x in w:
			var dx := x + 0.5 - w / 2.0
			if absf(dx) > half:
				continue
			var col: Color = FACE[4] if dx < -half * 0.35 else (FACE[3] if dx < half * 0.4 else FACE[1])
			if K.hash2(x, y / 6, 8) > 0.88:
				col = FACE[2]
			if absf(dx) > half - 1.0:
				col = FACE[0]
			im.set_pixel(x, y, col)
	# The very tip, lit.
	K.px(im, w / 2, 0, FACE[5])
	K.px(im, w / 2 - 1, 1, FACE[5])
	return im


## Indian Rock: a natural granite arch on Indian Ridge, the only sizeable
## one in the park, with sky through the hole.
func indian_arch() -> Image:
	var w := 76
	var h := 50
	var im := K.make(w, h)
	var cx := w / 2.0
	for y in h:
		for x in w:
			var ox := (x + 0.5 - cx) / 36.0
			var oy := (y + 0.5 - 46.0) / 44.0
			var ix := (x + 0.5 - cx) / 20.0
			var iy := (y + 0.5 - 47.0) / 27.0
			var outer := ox * ox + oy * oy
			var inner := ix * ix + iy * iy
			if outer > 1.0 or (inner < 1.0 and y > 18):
				continue
			var shade := 3
			if ox < -0.35:
				shade = 4
			elif ox > 0.45:
				shade = 2
			if outer > 0.86:
				shade = 1 if ox > 0.0 else 4
			if inner < 1.18 and inner >= 1.0 and y > 18:
				shade = 1
			var col: Color = FACE[shade]
			if K.hash2(x / 2, y / 3, 61) > 0.9:
				col = FACE[maxi(shade - 1, 0)]
			im.set_pixel(x, y, col)
	# Outline the outside.
	K.outline(im, FACE[0])
	return im
