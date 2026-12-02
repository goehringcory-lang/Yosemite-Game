extends "res://tools/hubs/tuolumne_art.gd"
## Merced Lake High Sierra Camp pixel art, from the camp's 2004 National
## Register nomination: a wood-frame cookhouse (about 18 x 36 ft) with a
## shake roof, the canvas dining tent hung off one end of it and a frame
## crew tent off the other; canvas guest tents (about 12 x 10 ft) pitched on
## concrete slabs; two canvas bathhouses (the only hot showers in the camps
## in 1928); an icehouse of local logs and a stock-feed barn with shingle
## siding, both since roofed in galvanized iron; and up the river the
## Merced Lake Ranger Station. Drawn in the Ahwahnee style (valley_art.gd)
## at 16px scale to assets/sprites/merced_lake/; tools/hubs/rebuild_merced_lake.sh
## moves them onto the 32px grid.

const ML_OUT := "res://assets/sprites/merced_lake/"
## The guest tents, cream canvas weathered toward the eaves.
const TENT_SIZE := Vector2i(40, 38)
const GUEST_TENTS := 4
## The guest tents' door, tall enough to read as a door beside a person.
const GUEST_DOOR := 12
## Galvanized iron: cold blue-greys, a lit crest on each standing seam.
const GALV := ["2e343a", "454d55", "5c656d", "737c83", "89929a", "a0a8ae"]
## White canvas, its shade going grey-blue rather than tan.
const WHITE_CANVAS := ["585c66", "787e88", "9ca2aa", "bec2c6", "dadcdc", "ececea", "faf9f5"]
const SHAKE := ["2a2622", "3e3832", "564e44", "6e6456", "887c6a", "a49882"]


func save_all() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ML_OUT))
	# The cookhouse: stained board walls, a shake roof, a stovepipe and a
	# cook's chimney, the kitchen door on its front.
	_ml_pair("cookhouse", building("", {"size": Vector2i(58, 40), "wall": "board", "tone": 2, "seed": 1916,
		"roof": SHAKE, "windows": [12, 44], "chimney": 46, "dark": true}))
	_ml_pair("dining_tent", guest_tent(1928, 76, 46, false, 3))
	_ml_pair("crew_tent", guest_tent(1929, 38, 34, true))
	_ml_pair("bathhouse", guest_tent(1994, 50, 40, false, 2))
	_ml_pair("icehouse", _shored(_galvanized(building("", {"size": Vector2i(34, 32), "wall": "timber", "seed": 1917,
		"roof": GALV, "windows": [], "dark": true}), 34, 32), 34, 32))
	_ml_pair("barn", _galvanized(building("", {"size": Vector2i(64, 42), "wall": "board", "tone": 1, "seed": 1922,
		"roof": GALV, "windows": [14, 50], "dark": true}), 64, 42))
	_ml_pair("ranger_station", building("", {"size": Vector2i(58, 42), "wall": "timber", "seed": 1925,
		"roof": SHAKE, "windows": [12, 44], "chimney": 44, "dark": true}))
	for i in GUEST_TENTS:
		_ml_pair("guest_tent_%d" % i, guest(i))
	_ml_write(hitch_rail(), "hitch_rail")
	_ml_write(cattle_gate(), "cattle_gate")
	_ml_write(camp_bell(), "camp_bell")
	_ml_write(pole_fence(), "pole_fence")
	_ml_write(trail_sign(), "trail_sign")
	_ml_write(clothesline(), "clothesline")
	_ml_pair("restroom", building("", {"size": Vector2i(30, 30), "wall": "board", "tone": 2, "seed": 1960,
		"roof": SHAKE, "windows": [], "dark": true}))


func _ml_pair(sprite_name: String, built: Array) -> void:
	_ml_write(built[0], sprite_name)
	_ml_write(built[1], sprite_name + "_glow")


func _ml_write(im: Image, sprite_name: String) -> void:
	im.save_png(ProjectSettings.globalize_path(ML_OUT + sprite_name + ".png"))


## Lays standing seams over a building's roof (drawn in the galvanized ramp)
## so it reads as metal sheets, not shingles: a lit crest every 4 px down
## the slope, with a little rust bloom near the eave.
func _galvanized(built: Array, w: int, h: int) -> Array:
	var im: Image = built[0]
	var galv := _ramp(GALV)
	var wall_top := h - int(round(h * 0.42))
	for yy in range(2, wall_top - 2):
		for xx in range(1, w - 1):
			var c := im.get_pixel(xx, yy)
			if c.a < 0.9:
				continue
			var lum := c.r * 0.3 + c.g * 0.5 + c.b * 0.2
			var idx := clampi(roundi(lum * 7.0), 0, 5)
			var col := galv[idx]
			var idx2 := clampi(idx - 1, 0, 4)
			col = galv[idx2 + 1] if xx % 2 == 0 else galv[idx2]
			if xx % 8 == 0:
				col = galv[mini(5, idx2 + 2)]
			if yy > wall_top - 6 and K.hash2(xx, yy, 77) < 0.08:
				col = col.lerp(Color("8a5a3a"), 0.4)
			K.px(im, xx, yy, col)
	K.outline(im, Color("2a2420"))
	return [im, built[1]]


## Guest tent [param i] of GUEST_TENTS, at the camp's guest tent size.
func guest(i: int) -> Array:
	return guest_tent(1930 + i * 17, TENT_SIZE.x, TENT_SIZE.y, false, 1, GUEST_DOOR)


## A High Sierra Camp guest tent: white canvas on a wood frame, the roof
## seen from above and the front wall below the eave with a plank door and a
## rolled-up window flap, standing on its concrete slab at ground level.
## Merced Lake is the low, warm camp: its guest tents have no woodstoves
## (the crew tent off the kitchen gets one).
func guest_tent(sd: int, w := TENT_SIZE.x, h := TENT_SIZE.y, stove := false, panes := 1, door_h := 9) -> Array:
	windows.clear()
	glass_snap = null
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, w / 2.0, 2.4, 0.3)
	var canvas := _ramp(WHITE_CANVAS)
	var slab := _ramp(["6a6a68", "8a8986", "a6a4a0", "c2bfb8"])
	# the concrete slab, a little wider than the tent
	K.rect(im, 0, h - 5, w, 4, slab[2])
	K.hline(im, 0, h - 5, w, slab[3])
	K.hline(im, 0, h - 2, w, slab[0])
	for xx in range(0, w, 7):
		K.px(im, xx + int(K.hash2(xx, sd, 3) * 3.0), h - 3, slab[1])
	var wall_top := h / 2
	# the roof: two canvas slopes, the ridge running across, lit from the upper left
	for yy in range(2, wall_top):
		var t := float(yy - 2) / (wall_top - 2)
		var inset := int((1.0 - t) * 3.0)
		for xx in range(1 + inset, w - 1 - inset):
			var lv := 0.86 - t * 0.38 - float(xx) / w * 0.14
			lv += (K.hash2(xx / 2, yy / 2, sd) - 0.5) * 0.06
			if (yy - 2) % 5 == 4:
				lv -= 0.06
			var col := FloraArt.shade(canvas, clampf(lv, 0.0, 1.0), xx, yy)
			if t > 0.6 and K.hash2(xx, yy / 2, sd + 5) < (t - 0.55) * 0.5:
				col = col.lerp(Color("6e5e44"), 0.2)
			K.px(im, xx, yy, col)
	K.hline(im, 4, 2, w - 8, canvas[6])
	K.hline(im, 4, 3, w - 8, canvas[4])
	# the front wall: canvas on a wood frame
	for yy in range(wall_top, h - 5):
		for xx in range(2, w - 2):
			var lv := 0.7 - float(xx) / w * 0.2 - float(yy - wall_top) / 14.0 * 0.12
			K.px(im, xx, yy, FloraArt.shade(canvas, clampf(lv, 0.0, 1.0), xx, yy))
	# eave shadow, the frame's corner posts and sill
	K.hline(im, 2, wall_top, w - 4, canvas[1])
	K.hline(im, 2, wall_top + 1, w - 4, canvas[3])
	K.vline(im, 2, wall_top, h - 5 - wall_top, timber[2])
	K.vline(im, w - 3, wall_top, h - 5 - wall_top, timber[1])
	K.hline(im, 2, h - 6, w - 4, timber[2])
	# a plank door, a little right of center, and the window flap rolled up
	plank_door(im, w / 2 + 3, h - 5, door_h, sd + 500, 7 if door_h < 11 else 8)
	# window flaps rolled up, spread along the wall away from the door
	for p in panes:
		var wx := 5 + p * (w - 14) / maxi(1, panes)
		if panes > 1 and absi(wx + 3 - (w / 2 + 3)) < 8:
			wx = w / 2 + 3 + 8 if wx > w / 2 else w / 2 + 3 - 15
		K.rect(im, wx, wall_top + 3, 7, 5, Color("3a3a48"))
		K.rect(im, wx + 1, wall_top + 4, 5, 3, Color("4a5060"))
		_register(im, Rect2i(wx + 1, wall_top + 4, 5, 3), 0.7)
		K.hline(im, wx - 1, wall_top + 2, 9, canvas[5])
		K.hline(im, wx - 1, wall_top + 3, 9, canvas[2])
	if stove:
		_stovepipe(im, w - 7, 0, 8)
	K.outline(im, Color("2a2420"))
	var glow := _glow_image(im, w, h)
	return [im, glow]


## The packers' hitch rail: a peeled lodgepole on two posts, a rope or two
## left tied to it, hoof-worn dirt below.
func hitch_rail() -> Image:
	var im := K.make(56, 18)
	K.shadow(im, 28, 16.5, 27, 1.4, 0.3)
	for x in [3, 26, 50]:
		post(im, x, 4, 12, 1990 + x, 3)
	for xx in range(1, 55):
		K.px(im, xx, 4, Color("c8a272") if K.hash2(xx / 5, 1, 3) > 0.3 else Color("b08a5a"))
		K.px(im, xx, 5, Color("8a6440"))
		K.px(im, xx, 6, Color("5a3e26"))
	# a lead rope hanging in a loop
	for i in 5:
		K.px(im, 14 + i, 7 + mini(i, 4 - i), Color("c8b070"))
	K.outline(im, Color("231a16"))
	return im


## The cattle gate on the trail at the camp's west end: a split-rail
## fence with a swinging pole gate. Keep it shut behind you for the mules.
func cattle_gate() -> Image:
	var im := K.make(64, 22)
	K.shadow(im, 32, 20.5, 31, 1.4, 0.3)
	for x in [2, 20, 42, 60]:
		post(im, x, 3, 17, 2010 + x, 3)
	for yy in [6, 12]:
		for xx in range(2, 22):
			K.px(im, xx, yy, timber[4])
			K.px(im, xx, yy + 1, timber[1])
		for xx in range(42, 62):
			K.px(im, xx, yy, timber[4])
			K.px(im, xx, yy + 1, timber[1])
	# the gate: three poles and a brace, swung shut, a chain on its latch
	for yy in [5, 10, 15]:
		for xx in range(23, 42):
			K.px(im, xx, yy, Color("c8a272"))
			K.px(im, xx, yy + 1, Color("7a5a3a"))
	for i in 17:
		K.px(im, 24 + i, 15 - int(i * 10.0 / 17.0), Color("a8845a"))
	K.rect(im, 40, 8, 2, 3, iron[3])
	K.outline(im, Color("231a16"))
	return im


## The camp's iron triangle that the cook rings for supper, hung from a
## crossbar on two posts.
func camp_bell() -> Image:
	var im := K.make(20, 30)
	K.shadow(im, 10, 28.5, 9, 1.2, 0.3)
	post(im, 2, 3, 25, 2020, 2)
	post(im, 16, 3, 25, 2021, 2)
	K.hline(im, 2, 3, 16, timber[4])
	K.hline(im, 2, 4, 16, timber[1])
	K.vline(im, 10, 5, 3, Color("c8b070"))
	# the triangle
	for i in 9:
		K.px(im, 10 - i / 2, 8 + i, iron[3])
		K.px(im, 10 + i / 2, 8 + i, iron[2])
	K.hline(im, 6, 16, 9, iron[1])
	K.outline(im, Color("231a16"))
	return im


## The icehouse's east wall leans: in the 1990s it was propped from outside
## with two raking timbers. Drawn over the finished building.
func _shored(built: Array, w: int, h: int) -> Array:
	var im: Image = built[0]
	var wall_top := h - int(round(h * 0.42))
	for k in 2:
		var x0 := w - 3 - k * 6
		for i in range(0, h - wall_top - 2):
			var xx := x0 + i / 3
			var yy := wall_top + 1 + i
			if xx < w - 1 and yy < h - 1:
				K.px(im, xx, yy, timber[4])
				K.px(im, xx - 1, yy, timber[1])
	return [im, built[1]]


## A two-pole rail fence, like the one in front of the ranger station and
## round the stock pasture.
func pole_fence() -> Image:
	var im := K.make(48, 18)
	K.shadow(im, 24, 16.5, 23, 1.2, 0.25)
	for x in [2, 24, 45]:
		post(im, x, 3, 13, 2030 + x, 2)
	for yy in [5, 10]:
		for xx in range(1, 47):
			K.px(im, xx, yy, Color("c8a272") if K.hash2(xx / 6, yy, 4) > 0.3 else Color("b08a5a"))
			K.px(im, xx, yy + 1, Color("6a4a2e"))
	K.outline(im, Color("231a16"))
	return im


## A park trail sign: a stamped metal plate, rust running from its bolts,
## on a peeled post. The mileages are read by interacting.
func trail_sign() -> Image:
	var im := K.make(22, 30)
	K.shadow(im, 11, 28.5, 8, 1.2, 0.3)
	post(im, 9, 10, 18, 2040, 3)
	var plate := _ramp(["4a4e52", "6a6e72", "8e9294", "b2b4b4"])
	K.rect(im, 1, 2, 20, 11, plate[2])
	K.hline(im, 1, 2, 20, plate[3])
	K.hline(im, 1, 12, 20, plate[0])
	for row in 3:
		for xx in range(3, 19, 2):
			if K.hash2(xx, row, 9) > 0.25:
				K.px(im, xx, 4 + row * 3, plate[0])
	for bx in [2, 19]:
		K.px(im, bx, 3, Color("6a3a22"))
		K.px(im, bx, 4, Color("8a5a3a"))
		K.px(im, bx, 5, Color("8a5a3a").lerp(plate[2], 0.5))
	K.outline(im, Color("231a16"))
	return im


## A line strung between two pines' worth of poles, wool socks and a
## bandana drying on it.
func clothesline() -> Image:
	var im := K.make(40, 24)
	K.shadow(im, 20, 22.5, 19, 1.0, 0.2)
	post(im, 2, 3, 19, 2050, 2)
	post(im, 36, 3, 19, 2051, 2)
	for xx in range(3, 37):
		K.px(im, xx, 5 + int(sin(float(xx - 3) / 34.0 * PI) * 2.0), Color("d8d0b8"))
	var cols := [Color("8a3a2e"), Color("c8c2b4"), Color("3a5a8a"), Color("8a7a52"), Color("c8c2b4")]
	for i in cols.size():
		var cx := 8 + i * 6
		var top := 6 + int(sin(float(cx - 3) / 34.0 * PI) * 2.0)
		K.rect(im, cx, top, 3, 5 + (i % 2) * 2, cols[i])
		K.px(im, cx, top, cols[i].lightened(0.3))
	K.outline(im, Color("231a16"))
	return im
