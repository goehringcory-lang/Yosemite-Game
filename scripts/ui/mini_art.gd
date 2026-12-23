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
## - [method far_view] is the real park behind a game, painted from its terrain;
##   [method sky] and [method skyline] paint a backdrop where there's none, and
##   [method stamp] puts the park's own sprites (trees, rocks, tents) on it;
## - [method panel], [method bar] and [method box] draw cream-paper cards and
##   gauges with one-pixel lines (half a menu unit).

const P := preload("res://scripts/climb/art/climb_paint.gd")
## The full-size painting of the whole screen.
const FULL := Vector2i(960, 540)
## One game pixel, in menu units.
const PX := 0.5
## How many flat steps the sky takes down to the horizon, and how far down the
## picture that is.
const SKY_STEPS := 26
const SKY_FOOT := 0.72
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

## The light of [param hour] (ClimbSky.palette) under today's weather: a storm
## greys the sky and takes the warmth, and some of the brightness, off
## everything that stands under it.
static func palette(hour: float) -> Dictionary:
	var pal := ClimbSky.palette(hour)
	var today := Weather.today()
	var gloom := clampf(maxf(today.get("rain", 0.0), today.get("snow", 0.0)), 0.0, 1.0)
	if gloom > 0.0:
		pal.lum = float(pal.lum) * (1.0 - 0.14 * gloom)
		pal.tint = (pal.tint as Color).lerp(Color("c4cddc"), 0.7 * gloom)
		pal.glow = float(pal.glow) * (1.0 - gloom)
		for key: String in ["top", "mid", "low"]:
			var c: Color = pal[key]
			var grey := c.get_luminance()
			pal[key] = c.lerp(Color(grey * 0.92, grey * 0.98, grey * 1.08), 0.75 * gloom)
	return pal


## The view from where a mini-game is played, painted from the park's real
## terrain (tools/vistas/bake.py, the "game" views) and lit for [param hour],
## the season and today's weather. [param level] is the menu row its level line
## stands on. Add it under the screen's own canvas, whose picture leaves the sky
## clear ([method SlacklineArt.clearing]).
static func far_view(id: String, level: float, hour: float, season := -1) -> VistaPicture:
	var pic := VistaPicture.new()
	pic.name = "FarView"
	UiScale.fit(pic)
	pic.size = Vector2(FULL) * PX
	if pic.show_view(id):
		pic.set_light(hour, GameClock.season if season < 0 else season, Weather.today())
		pic.set_camera(Vector2(0.0, roundf((level - VistaPicture.horizon_of(pic.meta)) * 2.0) * PX), 1.0)
	return pic


## The sky at full size: flat steps from a deep top to the horizon, the stars,
## and the sun in a soft glow of its own light, or the moon.
static func sky(pal: Dictionary, size := FULL) -> Image:
	var im := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var warm: Color = (pal.low as Color).lerp(pal.sun, 0.3)
	var horizon := size.y * SKY_FOOT
	for y in size.y:
		var step := floorf(clampf(y / horizon, 0.0, 1.0) * (SKY_STEPS - 1) + 0.5) / (SKY_STEPS - 1)
		im.fill_rect(Rect2i(0, y, size.x, 1), VistaArt._sky_col(pal, step, warm))
	NightSky.paint(im, ClimbSky.stars(pal), 400)
	var k := size.x / 960.0
	if pal.night:
		var moon := Vector2i(Vector2(820, 92) * k)
		_glow(im, moon, 70, Color("d6f1ee"), 0.16)
		VistaArt._disc(im, moon, 14, Color("eef6f2"), Color("bdc4c4"))
		# its seas
		for o: Vector3i in [Vector3i(-4, -4, 3), Vector3i(3, -6, 2), Vector3i(-6, 3, 2), Vector3i(4, 4, 3), Vector3i(0, 1, 1)]:
			VistaArt._ell(im, moon.x + o.x, moon.y + o.y, o.z, o.z - 1, Color("c2cccc"))
	else:
		var day := clampf((float(pal.hour) - 5.5) / 15.0, 0.0, 1.0)
		var sun := Vector2i(Vector2(lerpf(880.0, 660.0, day), 300.0 - sin(day * PI) * 240.0) * k)
		_glow(im, sun, 150, (pal.sun as Color).lerp(Color.WHITE, 0.3), 0.55)
		VistaArt._ell(im, sun.x, sun.y, 12, 12, Color.WHITE.lerp(pal.sun, 0.4))
	return im


## A soft round glow of [param col] on the sky, [param r] px out, [param a]
## strong at the middle.
static func _glow(im: Image, at: Vector2i, r: int, col: Color, a: float) -> void:
	for y in range(maxi(at.y - r, 0), mini(at.y + r, im.get_height())):
		for x in range(maxi(at.x - r, 0), mini(at.x + r, im.get_width())):
			var d := 1.0 - Vector2(x - at.x, y - at.y).length() / r
			if d > 0.0:
				im.set_pixel(x, y, im.get_pixel(x, y).lerp(col, a * d * d * d))


# ------------------------------------------------------------- playing fields

## A raked yard of decomposed granite on [param im] (960 x 540) from row
## [param top] down, [param far] its (left, right) ends at the top and [param
## near] at the bottom, all in game pixels. Seen low from the side: the rake's
## lines draw together toward the far edge, and the grass comes in raggedly
## along the sides.
static func yard(im: Image, pal: Dictionary, top: int, far: Vector2i, near: Vector2i, seed_value: int) -> void:
	var sand := ClimbProps._lit(Color("cdb88c"), pal)
	var sand_dk := ClimbProps._lit(Color("bfa87a"), pal)
	var sand_lt := ClimbProps._lit(Color("dac9a0"), pal)
	var groove := ClimbProps._lit(Color("b39b6c"), pal)
	var h := im.get_height()
	for y in range(top, h):
		var t := float(y - top) / (h - top)
		# how far back this row lies: 1 at the near edge, more toward the far one
		var back := 1.0 / (0.3 + t * 0.7)
		var ragged := P.smooth_noise(y * 0.09, 0.0, seed_value) * 16.0 + P.noise(y / 3, 1, seed_value) * 5.0
		var x0 := int(lerpf(far.x, near.x, t) + ragged)
		var x1 := int(lerpf(far.y, near.y, t) - P.smooth_noise(y * 0.08, 5.0, seed_value) * 16.0 - P.noise(y / 3, 2, seed_value) * 5.0)
		for x in range(maxi(x0, 0), mini(x1, im.get_width())):
			var u := (x - 480.0) * back
			var v := back * 150.0
			var n := P.smooth_noise(u * 0.011, v * 0.05, 5)
			im.set_pixel(x, y, sand_dk if n < 0.3 else (sand_lt if n > 0.72 else sand))
	# the rake's lines, a tine apart, broken where feet have crossed them
	for k in 26:
		var back := 1.0 / (0.3 + 0.7 * pow((k + 0.5) / 26.0, 1.5))
		var y := top + int((1.0 / back - 0.3) / 0.7 * (h - top))
		var t := float(y - top) / (h - top)
		for x in range(maxi(int(lerpf(far.x, near.x, t)) + 24, 0), mini(int(lerpf(far.y, near.y, t)) - 24, im.get_width())):
			if P.smooth_noise((x - 480.0) * back * 0.02, k * 1.7, 8) > 0.56:
				im.set_pixel(x, clampi(y + int(P.smooth_noise(x * 0.01, k, 12) * 3.0), 0, h - 1), groove)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in 240:
		var t := pow(rng.randf(), 0.7)
		var y := top + 3 + int(t * (h - top - 8))
		var x := rng.randi_range(int(lerpf(far.x, near.x, t)) + 22, int(lerpf(far.y, near.y, t)) - 24)
		if i % 6 == 0:
			P.ellipse(im, x, y + 1, 1.4 + t * 1.8, 0.9 + t * 1.1, groove.darkened(0.22))
			P.rect(im, x - 1, y, 2 + int(t), 1, sand_lt)
		else:
			P.rect(im, x, y, 1 + int(t + 0.5), 1, groove)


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
