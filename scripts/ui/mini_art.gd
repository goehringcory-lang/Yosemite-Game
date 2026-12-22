class_name MiniArt
extends RefCounted
## The full-size painting kit for the mini-game screens. Those screens are
## laid out on the 480 x 270 menu grid (UiScale), which is doubled on its way
## to the 960 x 540 view, so anything painted on the menu grid comes out in
## 2 px blocks. Everything here is painted at twice the grid, one art pixel to
## one game pixel like the park itself:
##
## - [method texture] hands a picture painted at full size to code that lays
##   it out on the menu grid;
## - [method sky], [method skyline] and [method woods] paint a backdrop, and
##   [method stamp] puts the park's own sprites (trees, rocks, tents) on it;
## - [method panel], [method bar] and [method box] draw cream-paper cards and
##   gauges with one-pixel lines (half a menu unit).

const P := preload("res://scripts/climb/art/climb_paint.gd")
## The full-size painting of the whole screen.
const FULL := Vector2i(960, 540)
## One game pixel, in menu units.
const PX := 0.5
const SPRITES := "res://assets/sprites/"

static var _sprites := {}
static var _lit_cache := {}


## [param im], painted at full size, as a texture that takes half its size on
## the menu grid, so every texel lands on one game pixel.
static func texture(im: Image) -> ImageTexture:
	var tex := ImageTexture.create_from_image(im)
	tex.set_size_override(im.get_size() / 2)
	return tex


# ------------------------------------------------------------------ sprites

## The picture at assets/sprites/[param path], as an RGBA image (kept).
static func sprite(path: String) -> Image:
	if not _sprites.has(path):
		var tex: Texture2D = load(SPRITES + path)
		var im := tex.get_image()
		if im.is_compressed():
			im.decompress()
		if im.get_format() != Image.FORMAT_RGBA8:
			im.convert(Image.FORMAT_RGBA8)
		_sprites[path] = im
	return _sprites[path]


## [param src] in the light of [param pal] (a ClimbSky palette), mixed
## [param haze] of the way toward the air's colour.
static func lit(src: Image, pal: Dictionary, haze := 0.0) -> Image:
	var air := (pal.low as Color).lerp(pal.mid, 0.45)
	var tint: Color = pal.get("tint", Color.WHITE)
	var key := "%d|%s|%.2f|%.2f|%s" % [src.get_instance_id(), tint.to_html(), float(pal.get("lum", 1.0)), haze, air.to_html()]
	if _lit_cache.has(key):
		return _lit_cache[key]
	var data := src.get_data()
	var made := {}
	for i in range(0, data.size(), 4):
		if data[i + 3] == 0:
			continue
		var rgb := data[i] << 16 | data[i + 1] << 8 | data[i + 2]
		if not made.has(rgb):
			var c := ClimbProps._lit(Color8(data[i], data[i + 1], data[i + 2]), pal).lerp(air, haze)
			made[rgb] = c.r8 << 16 | c.g8 << 8 | c.b8
		var to: int = made[rgb]
		data[i] = to >> 16 & 255
		data[i + 1] = to >> 8 & 255
		data[i + 2] = to & 255
	var out := Image.create_from_data(src.get_width(), src.get_height(), false, Image.FORMAT_RGBA8, data)
	_lit_cache[key] = out
	return out


## Puts the sprite at [param path] on [param im] with the middle of its foot
## at ([param x], [param y]), lit by [param pal] and hazed by [param haze].
static func stamp(im: Image, path: String, x: int, y: int, pal: Dictionary, haze := 0.0, flip := false) -> void:
	var src := lit(sprite(path), pal, haze)
	if flip:
		src = src.duplicate()
		src.flip_x()
	var used := src.get_used_rect()
	var at := Vector2i(x - used.position.x - used.size.x / 2, y - used.end.y)
	im.blend_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), at)


## "ahwahnee/[param name].png", or its fall, winter or spring picture when
## there is one and the season (or the snow) calls for it.
static func plant_path(name: String, season: int, snow := 0.0) -> String:
	var when := ""
	if snow > 0.2 or season == GameClock.Season.WINTER:
		when = "winter"
	elif season == GameClock.Season.FALL:
		when = "fall"
	if when != "":
		var other := "ahwahnee/seasons/%s_%s.png" % [name, when]
		if ResourceLoader.exists(SPRITES + other):
			return other
	return "ahwahnee/%s.png" % name


## Where the trunk of [param src] stands on row [param up] px above its foot:
## {"x": the middle of it, "w": how wide it is, "foot": the foot's row}.
static func trunk(src: Image, up: int) -> Dictionary:
	var used := src.get_used_rect()
	var y := maxi(used.end.y - 1 - up, used.position.y)
	var mid := used.position.x + used.size.x / 2
	# the run of opaque pixels nearest the middle of the picture
	var best := {"x": mid, "w": 8, "foot": used.end.y}
	var near := 1.0e9
	var from := -1
	for x in range(used.position.x, used.end.x + 1):
		var on := x < used.end.x and src.get_pixel(x, y).a > 0.5
		if on and from < 0:
			from = x
		elif not on and from >= 0:
			var d := absf((from + x) / 2.0 - mid)
			if x - from >= 3 and d < near:
				near = d
				best = {"x": (from + x) / 2, "w": x - from, "foot": used.end.y}
			from = -1
	return best


## A far conifer painted straight onto [param im]: foot at ([param x],
## [param y]), [param h] px tall, ragged boughs stepping out as they come down,
## lit from the left, mixed [param haze] of the way into the air.
static func far_pine(im: Image, x: int, y: int, h: int, rng: RandomNumberGenerator, pal: Dictionary, haze := 0.3, snowy := false) -> void:
	var air := (pal.low as Color).lerp(pal.mid, 0.45)
	var cols: Array[Color] = []
	for hex: String in ["1f4a2c", "2e6a3a", "428a48"]:
		cols.append(ClimbProps._lit(Color(hex), pal).lerp(air, haze))
	var snow := ClimbProps._lit(Color("d6f1ee"), pal).lerp(air, haze)
	P.rect(im, x - 1, y - h / 6, 3, h / 6, ClimbProps._lit(Color("47301f"), pal).lerp(air, haze))
	var top := y - h
	var tier := maxi(h / 11, 5)
	var row := 0
	var next := tier
	var droop := 0
	for k in h - h / 10:
		if k >= next:
			next += maxi(tier + rng.randi_range(-2, 2), 4)
			row = 0
			droop = rng.randi_range(0, 2)
		var base := 1.0 + k * 0.24
		var half_l := int(base * (0.55 + 0.6 * row / tier)) + rng.randi_range(-1, 1) + droop
		var half_r := int(base * (0.55 + 0.6 * row / tier)) + rng.randi_range(-1, 1)
		half_l = maxi(half_l, 0)
		half_r = maxi(half_r, 0)
		var yy := top + k
		P.rect(im, x - half_l, yy, half_l + half_r + 1, 1, cols[1])
		P.rect(im, x + half_r / 3, yy, half_r - half_r / 3 + 1, 1, cols[0])
		if row < tier / 2 + 1:
			P.rect(im, x - half_l, yy, maxi(half_l / 2, 1), 1, cols[2])
			if snowy and row < 2:
				P.rect(im, x - half_l, yy, half_l + half_r / 2, 1, snow)
		row += 1


# ------------------------------------------------------------------- the sky

## The sky at full size: ClimbSky's flat bands with one-pixel dithered seams,
## the stars, and the sun or moon.
static func sky(pal: Dictionary, size := FULL) -> Image:
	var im := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var strip := Image.create_empty(4, size.y, false, Image.FORMAT_RGBA8)
	var colors := ClimbSky.band_colors(pal)
	var bands := colors.size() - 1
	for y in size.y:
		var t := y / float(size.y - 1)
		for x in 4:
			var q: float = t * bands + (P.BAYER[y % 4][x] / 16.0 - 0.5) * 0.7
			strip.set_pixel(x, y, colors[clampi(int(floorf(q)), 0, bands)])
	for x in range(0, size.x, 4):
		im.blit_rect(strip, Rect2i(0, 0, 4, size.y), Vector2i(x, 0))
	NightSky.paint(im, ClimbSky.stars(pal), 400)
	var k := size.x / 960.0
	if pal.night:
		_disc(im, Vector2(820, 92) * k, 14.0, Color("d6f1ee"), Color("bdb8ae"))
	else:
		var day := clampf((float(pal.hour) - 5.5) / 15.0, 0.0, 1.0)
		var sun := Vector2(lerpf(880.0, 660.0, day), 300.0 - sin(day * PI) * 240.0) * k
		var glow: Color = pal.sun
		for r: Array in [[52.0, 0.12], [34.0, 0.16], [22.0, 0.22]]:
			for y in range(int(-r[0]), int(r[0]) + 1):
				for x in range(int(-r[0]), int(r[0]) + 1):
					var p := Vector2i(sun) + Vector2i(x, y)
					if x * x + y * y <= r[0] * r[0] and Rect2i(Vector2i.ZERO, size).has_point(p):
						im.set_pixelv(p, im.get_pixelv(p).lerp(glow, r[1]))
		_disc(im, sun, 12.0, pal.sun, (pal.sun as Color).darkened(0.08))
	return im


static func _disc(im: Image, c: Vector2, r: float, col: Color, shade: Color) -> void:
	for y in range(int(-r), int(r) + 1):
		for x in range(int(-r), int(r) + 1):
			var p := Vector2i(c) + Vector2i(x, y)
			if x * x + y * y <= r * r and Rect2i(Vector2i.ZERO, im.get_size()).has_point(p):
				im.set_pixelv(p, shade if x + y > r / 2.0 else col)


## A small puffy cloud, three tones with a flat shaded underside.
static func cloud(pal: Dictionary, seed_value: int) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var w := rng.randi_range(96, 160)
	var im := Image.create_empty(w, 44, false, Image.FORMAT_RGBA8)
	var base := ClimbProps._lit(Color("f4f8fc"), pal)
	var shade := base.lerp(pal.mid, 0.45)
	var puffs: Array[Vector3] = []
	for i in 9:
		var x := rng.randf_range(18.0, w - 18.0)
		var r := rng.randf_range(8.0, 15.0) * (1.0 - absf(x / w - 0.5) * 0.7)
		puffs.append(Vector3(x, 36.0 - r * 0.8, r))
	for p in puffs:
		P.ellipse(im, p.x, p.y + 2.0, p.z + 1.0, p.z + 1.0, shade)
	for p in puffs:
		P.ellipse(im, p.x, p.y, p.z, p.z, base.lerp(shade, 0.25))
		P.ellipse(im, p.x - 2.0, p.y - 2.0, p.z * 0.72, p.z * 0.72, base)
	im.fill_rect(Rect2i(0, 36, w, 8), Color(0, 0, 0, 0))
	for x in w:
		for y in [34, 35]:
			if im.get_pixel(x, y).a > 0.5:
				im.set_pixel(x, y, shade)
	return im


# ------------------------------------------------------------- playing fields

## A raked yard of decomposed granite on [param im] (960 x 540) from row
## [param top] down, [param far] its (left, right) ends at the top and [param
## near] at the bottom, all in game pixels, with ragged dithered sides.
static func yard(im: Image, pal: Dictionary, top: int, far: Vector2i, near: Vector2i, seed_value: int) -> void:
	var sand := ClimbProps._lit(Color("c9b48a"), pal)
	var sand_dk := ClimbProps._lit(Color("a8946a"), pal)
	var sand_lt := ClimbProps._lit(Color("d9c8a0"), pal)
	var h := im.get_height()
	for y in range(top, h):
		var t := float(y - top) / (h - top)
		var x0 := int(lerpf(far.x, near.x, t))
		var x1 := int(lerpf(far.y, near.y, t))
		for x in range(x0, x1):
			var edge := mini(x - x0, x1 - x)
			if edge < 10 and not P.dither(x, y, edge / 10.0):
				continue
			var n := P.smooth_noise(x * 0.04, y * 0.09, 5) + (P.noise(x, y, 4) - 0.5) * 0.22
			# the rake's lines, broken here and there
			var rake := (y + int(P.smooth_noise(x * 0.02, 0.0, 8) * 6.0)) % 11 == 0 and P.noise(x / 9, y, 3) > 0.45
			im.set_pixel(x, y, sand_dk if n < 0.3 or rake else (sand_lt if n > 0.74 else sand))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in 700:
		var t := rng.randf()
		var y := top + int(t * (h - top - 3))
		var x := rng.randi_range(int(lerpf(far.x, near.x, t)) + 6, int(lerpf(far.y, near.y, t)) - 8)
		if i % 9 == 0:
			P.ellipse(im, x, y + 1, 3.2, 2.0, sand_dk.darkened(0.25))
			P.rect(im, x - 1, y - 1, 3, 1, sand_lt)
		else:
			P.rect(im, x, y, 1 + i % 2, 1, sand_dk.darkened(0.15) if i % 3 != 0 else sand_lt)


## A laid rope from [param a] to [param b] (game pixels): three px thick, its
## strands twisting, a shade under it.
static func rope(im: Image, pal: Dictionary, a: Vector2, b: Vector2) -> void:
	var col := ClimbProps._lit(Color("efe6cc"), pal)
	var dk := col.darkened(0.25)
	var under := ClimbProps._lit(Color("6a5a40"), pal)
	var n := maxi(int(a.distance_to(b)), 1)
	for i in n + 1:
		var at := a.lerp(b, float(i) / n).round()
		P.rect(im, int(at.x), int(at.y) + 3, 1, 1, under)
		P.rect(im, int(at.x), int(at.y), 1, 3, col)
		P.px(im, int(at.x), int(at.y) + (i / 3) % 3, dk)


# --------------------------------------------------------------- the skyline

## The three skyline layers for [param view] (ClimbLandscape landmarks, laid
## out on the menu grid), painted at full size, [param width] px wide, far to
## near. Each stands [param lift] px higher than the slackline screen has it.
static func skyline(pal: Dictionary, view: Array, seed_value: int, width := 960, lift := 0) -> Array[Image]:
	var wide: Array = []
	for spec: Dictionary in view:
		var s := spec.duplicate()
		s["x"] = int(spec.x) * 2
		s["s"] = float(spec.get("s", 1.0)) * 2.0
		wide.append(s)
	var land := ClimbLandscape.build({"view": wide}, pal, seed_value, width)
	var out: Array[Image] = []
	for i in 3:
		var src: Image = land.layers[i].image
		var im := Image.create_empty(width, FULL.y, false, Image.FORMAT_RGBA8)
		var foot: int = ClimbLandscape.LAYER_BASE[i] + 10 + int(land.layers[i].pad)
		var want: int = (ClimbLandscape.LAYER_BASE[i] - 30) * 2 - lift
		im.blend_rect(src, Rect2i(0, 0, src.get_width(), src.get_height()), Vector2i(0, want - foot))
		# the layer runs on to the bottom of the screen
		var last := want - foot + src.get_height()
		if last < FULL.y:
			for x in width:
				var c := im.get_pixel(x, last - 1)
				if c.a > 0.5:
					im.fill_rect(Rect2i(x, last, 1, FULL.y - last), c)
		out.append(im)
	return out


# --------------------------------------------------------- cards and gauges

## A rect of the menu grid snapped to whole game pixels.
static func snap(r: Rect2) -> Rect2:
	return Rect2((r.position * 2.0).round() * PX, (r.size * 2.0).round() * PX)


## A filled rect with a one-game-pixel outline round it.
static func box(ci: CanvasItem, r: Rect2, fill: Color, edge := UiInk.OUTLINE) -> void:
	r = snap(r)
	ci.draw_rect(r.grow(PX), edge)
	ci.draw_rect(r, fill)


## A cream card in a honey-oak rim, as the menus wear, in one-pixel lines.
static func panel(ci: CanvasItem, r: Rect2, alpha := 1.0) -> void:
	r = snap(r)
	var a := Color(1, 1, 1, alpha)
	ci.draw_rect(Rect2(r.position + Vector2(1.5, 1.5), r.size), Color(0.08, 0.06, 0.09, 0.3 * alpha))
	_round(ci, r, UiInk.OUTLINE * a)
	_round(ci, r.grow(-PX), UiInk.OAK * a)
	# the rim lit along the top and left, shaded along the bottom and right
	ci.draw_rect(Rect2(r.position + Vector2(1.5, 0.5), Vector2(r.size.x - 3, PX)), UiInk.OAK_LIT * a)
	ci.draw_rect(Rect2(r.position + Vector2(0.5, 1.5), Vector2(PX, r.size.y - 3)), UiInk.OAK_LIT * a)
	ci.draw_rect(Rect2(r.position + Vector2(1.5, r.size.y - 1), Vector2(r.size.x - 3, PX)), UiInk.OAK_SHADE * a)
	ci.draw_rect(Rect2(r.position + Vector2(r.size.x - 1, 1.5), Vector2(PX, r.size.y - 3)), UiInk.OAK_SHADE * a)
	var lip := r.grow(-2.0)
	ci.draw_rect(lip, Color("dfc594") * a)
	ci.draw_rect(Rect2(lip.position + Vector2(PX, PX), lip.size - Vector2(PX, PX)), Color("fff8e4") * a)
	ci.draw_rect(lip.grow(-PX), UiInk.PAPER * a)


## A rect with its corner pixels left off.
static func _round(ci: CanvasItem, r: Rect2, color: Color) -> void:
	ci.draw_rect(Rect2(r.position + Vector2(PX, 0), Vector2(r.size.x - 2 * PX, PX)), color)
	ci.draw_rect(Rect2(r.position + Vector2(PX, r.size.y - PX), Vector2(r.size.x - 2 * PX, PX)), color)
	ci.draw_rect(Rect2(r.position + Vector2(0, PX), Vector2(r.size.x, r.size.y - 2 * PX)), color)


## A gauge's trough: a shallow well in the paper.
static func trough(ci: CanvasItem, r: Rect2) -> void:
	r = snap(r)
	box(ci, r, UiInk.WELL)
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x, PX)), Color("a87a42"))
	ci.draw_rect(Rect2(r.position, Vector2(PX, r.size.y)), Color("a87a42"))
	ci.draw_rect(Rect2(r.position + Vector2(0, r.size.y - PX), Vector2(r.size.x, PX)), Color("efdcae"))


## A trough filled [param frac] of the way from the left.
static func bar(ci: CanvasItem, r: Rect2, frac: float, fill: Color) -> void:
	trough(ci, r)
	var inner := snap(Rect2(r.position + Vector2(PX, PX), Vector2((r.size.x - 2 * PX) * clampf(frac, 0.0, 1.0), r.size.y - 2 * PX)))
	if inner.size.x <= 0.0:
		return
	ci.draw_rect(inner, fill)
	ci.draw_rect(Rect2(inner.position, Vector2(inner.size.x, PX)), fill.lightened(0.35))
	ci.draw_rect(Rect2(inner.position + Vector2(0, inner.size.y - PX), Vector2(inner.size.x, PX)), fill.darkened(0.2))


## The stop-it-in-the-green meter that casting, the cables and heaving a
## stone share: a trough, the good zone ([param center] and [param win] as
## shares of the bar), its bright perfect middle and the marker at [param pos].
static func timing(ci: CanvasItem, r: Rect2, center: float, win: float, perfect_share: float, pos: float) -> void:
	r = snap(r)
	trough(ci, r)
	var good := snap(Rect2(r.position.x + r.size.x * (center - win / 2.0), r.position.y, r.size.x * win, r.size.y))
	_zone(ci, good, ClimbUI.GOOD_DARK)
	var w := win * perfect_share
	_zone(ci, snap(Rect2(r.position.x + r.size.x * (center - w / 2.0), r.position.y, r.size.x * w, r.size.y)), ClimbUI.GOOD)
	ci.draw_rect(Rect2(good.position, Vector2(PX, good.size.y)), UiInk.OUTLINE)
	ci.draw_rect(Rect2(good.position + Vector2(good.size.x - PX, 0), Vector2(PX, good.size.y)), UiInk.OUTLINE)
	var x: float = snap(Rect2(r.position.x + r.size.x * pos, 0, 0, 0)).position.x
	box(ci, Rect2(x - 1, r.position.y - 3, 2, r.size.y + 6), UiInk.PAPER)
	ci.draw_rect(Rect2(x - PX, r.position.y - 2, 2 * PX, r.size.y + 4), Color("b3362b"))


static func _zone(ci: CanvasItem, r: Rect2, fill: Color) -> void:
	ci.draw_rect(r, fill)
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), fill.lightened(0.3))
	ci.draw_rect(Rect2(r.position + Vector2(0, r.size.y - 1), Vector2(r.size.x, 1)), fill.darkened(0.25))


## A short label on a small cream chip, centred on [param at] (its baseline).
static func chip(ci: CanvasItem, at: Vector2, text: String, size := 8, color := UiInk.TEXT) -> void:
	var w := ClimbUI.text_width(text, size)
	panel(ci, Rect2(at.x - w / 2.0 - 5, at.y - size - 3, w + 10, size + 8))
	ClimbUI.ink(ci, at, text, color, size, -1.0, HORIZONTAL_ALIGNMENT_CENTER)


## Something said aloud: a cream bubble with a tail, its bottom near [param at].
static func bubble(ci: CanvasItem, at: Vector2, text: String, wide: float, least_y := 4.0) -> void:
	var w := minf(ClimbUI.text_width(text, 8) + 14.0, 190.0)
	var r := snap(Rect2(clampf(at.x - w / 2.0, 4.0, wide - w - 4.0), maxf(at.y - 22.0, least_y), w, 16))
	panel(ci, r)
	var tip := clampf(at.x, r.position.x + 8.0, r.end.x - 8.0)
	for k in 8:
		var half := 4.0 - k * 0.5
		ci.draw_rect(snap(Rect2(tip - half - PX, r.end.y - 0.5 + k * PX, half * 2 + 2 * PX, PX)), UiInk.OUTLINE)
		ci.draw_rect(snap(Rect2(tip - half, r.end.y - 1.0 + k * PX, half * 2, PX)), UiInk.PAPER)
	ClimbUI.ink(ci, Vector2(r.get_center().x, r.position.y + 11), text, UiInk.TEXT, 8, w - 6.0, HORIZONTAL_ALIGNMENT_CENTER)


## The keys hint on a cream strip, centred on [param at] (its top middle).
static func hint(ci: CanvasItem, at: Vector2, text: String, size := 8) -> void:
	var w := ClimbUI.keys_width(text, size)
	var from := Vector2(at.x - w / 2.0, at.y).round()
	panel(ci, Rect2(from - Vector2(6, 3), Vector2(w + 12, size + 9)))
	ButtonHints.draw_hint(ci, ClimbUI.font(), size, text, from, UiInk.TEXT)
