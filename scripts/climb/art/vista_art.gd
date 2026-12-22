class_name VistaArt
extends RefCounted
## The rich painters behind the vista sweeps, the coin-operated viewers and
## the story's view cutscenes (VistaView, BinocularView, StoryVista): a deep
## banded sky with a glowing sun, towering cumulus and cirrus; air that
## thickens toward the foot of every far ridge; a floor that is really
## something (a forest carpet of thousands of crowns round meadows and a
## shining river, Tuolumne's meadows, Hetch Hetchy's reservoir with its white
## ring, bare glaciated granite); and what stands right in front of you
## (Jeffrey pines and junipers on the lip, a railing, Tunnel View's stone
## wall, the dam's parapet).
##
## ClimbLandscape.build calls in here when its profile says "rich"; the
## climbing screen's own backdrop is left as it was. Everything is painted
## with whole-row fills and small stamps, so a panorama five screens wide
## still paints in about a second on a worker thread.

const P := preload("res://scripts/climb/art/climb_paint.gd")
## Room above the lip in the foreground picture, for the trees on it.
const HEAD := 100
const RIM_H := 170
## The floor's far edge in its picture (130 + ClimbLandscape.PAD).
const TOP := 240
## How far down the sky picture the horizon lies.
const HORIZON := 270
## Seasons, as GameClock.Season.
const SPRING := 0
const SUMMER := 1
const FALL := 2
const WINTER := 3


## [param pal] (ClimbSky.palette) for the rich painters: a deeper, more
## saturated sky, and the season for the meadows and the leaves.
static func enrich(pal: Dictionary, season := SUMMER) -> Dictionary:
	var out := pal.duplicate(true)
	out["rich"] = true
	out["season"] = season
	for key: String in ["top", "mid"]:
		var c: Color = out[key]
		c.s = minf(c.s * 1.22, 1.0)
		out[key] = c
	return out


# --------------------------------------------------------------------- sky

static func _sky_col(pal: Dictionary, t: float, warm: Color) -> Color:
	if t < 0.45:
		return (pal.top as Color).lerp(pal.mid, t / 0.45)
	if t < 0.86:
		return (pal.mid as Color).lerp(pal.low, (t - 0.45) / 0.41)
	return (pal.low as Color).lerp(warm, (t - 0.86) / 0.14)


## A soft round glow of [param col], [param w] by [param h].
static func _glow_image(col: Color, a: float, w: int, h: int) -> Image:
	var g := Image.create_empty(40, 40, false, Image.FORMAT_RGBA8)
	for y in 40:
		for x in 40:
			var k := clampf(1.0 - Vector2(x - 19.5, y - 19.5).length() / 19.5, 0.0, 1.0)
			g.set_pixel(x, y, Color(col.r, col.g, col.b, a * k * k))
	g.resize(maxi(w, 2), maxi(h, 2), Image.INTERPOLATE_BILINEAR)
	return g


static func _glow_at(im: Image, c: Vector2i, w: int, h: int, col: Color, a: float) -> void:
	var g := _glow_image(col, a, w, h)
	im.blend_rect(g, Rect2i(0, 0, w, h), c - Vector2i(w / 2, h / 2))


## The sky across a view [param width] wide: thirty dithered bands from a
## deep top to a warm horizon, the sun in its glow (or the moon, the stars
## and the Milky Way), cumulus standing along the horizon and cirrus high up.
## [param sun] and [param moon] are where they stand in the picture.
static func sky(pal: Dictionary, width: int, height: int, sun: Vector2i, moon: Vector2i, cover: float, seed_value: int, milky_x := -10000) -> Image:
	var im := Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	var strip := Image.create_empty(4, height, false, Image.FORMAT_RGBA8)
	var bands := 30
	var warm: Color = (pal.low as Color).lerp(pal.sun, 0.4)
	for y in height:
		var t := clampf((y - 96.0) / (HORIZON - 96.0), 0.0, 1.0)
		for x in 4:
			var q: float = t * bands + (P.BAYER[y & 3][x] / 16.0 - 0.5) * 0.9
			strip.set_pixel(x, y, _sky_col(pal, clampf(floorf(q) / bands, 0.0, 1.0), warm))
	for x in range(0, width, 4):
		im.blit_rect(strip, Rect2i(0, 0, 4, height), Vector2i(x, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var night: bool = pal.night
	var glow: float = pal.get("glow", 0.0)
	if night:
		_stars(im, width, rng)
		if milky_x > -480 and milky_x < width:
			var patch := im.get_region(Rect2i(milky_x, 0, 480, mini(height, 262)))
			NightSky.paint(patch, 1.0, 250, seed_value)
			im.blit_rect(patch, Rect2i(0, 0, patch.get_width(), patch.get_height()), Vector2i(milky_x, 0))
		_glow_at(im, moon, 90, 90, Color("d6f1ee"), 0.3)
		_disc(im, moon, 7, Color("eef6f2"), Color("bdc4c4"))
		# the seas of the moon
		for o: Vector2i in [Vector2i(-2, -2), Vector2i(1, -3), Vector2i(-3, 1), Vector2i(2, 2), Vector2i(0, 0)]:
			_px(im, moon.x + o.x, moon.y + o.y, Color("c2cccc"))
	else:
		# the whole horizon warms toward the sun, most at dawn and dusk
		_glow_at(im, Vector2i(sun.x, HORIZON - 8), 1100, 230, (pal.sun as Color).lerp(pal.low, 0.3), 0.3 + glow * 0.45)
		if glow > 0.05:
			var gc: Color = pal.get("glow_col", Color.WHITE)
			_glow_at(im, Vector2i(sun.x, HORIZON), 1500, 130, gc.lightened(0.2), glow * 0.5)
		_glow_at(im, sun, 240, 240, pal.sun, 0.55)
		_glow_at(im, sun, 70, 70, Color.WHITE.lerp(pal.sun, 0.5), 0.8)
		_disc(im, sun, 6, Color.WHITE.lerp(pal.sun, 0.6), (pal.sun as Color))
	var cols := cloud_cols(pal)
	# cirrus, high and thin
	for i in int(width / 420.0 * (1.0 + cover * 2.0)) + 1:
		_cirrus(im, rng.randi_range(0, width), rng.randi_range(100, 178), rng.randi_range(70, 220), cols, rng)
	# a far bank of small cumulus low on the horizon
	var far_cols: Array[Color] = []
	for c: Color in cols:
		far_cols.append(c.lerp(pal.low, 0.45))
	var x := rng.randi_range(-40, 160)
	while x < width + 40:
		if rng.randf() < 0.45 + cover * 0.5:
			_cumulus(im, x, HORIZON - rng.randi_range(22, 40), rng.randi_range(40, 96), rng.randi_range(9, 16), far_cols, rng)
		x += rng.randi_range(70, 190)
	# and a few towers standing nearer
	x = rng.randi_range(40, 400)
	while x < width:
		if rng.randf() < 0.5 + cover * 0.5:
			_cumulus(im, x, HORIZON - rng.randi_range(44, 78), rng.randi_range(110, 210), rng.randi_range(30, 56), cols, rng)
		x += rng.randi_range(320, 700)
	return im


static func _stars(im: Image, width: int, rng: RandomNumberGenerator) -> void:
	var h := mini(im.get_height(), HORIZON)
	for i in width / 3:
		var p := Vector2i(rng.randi_range(0, width - 1), rng.randi_range(0, h - 1))
		var mag := rng.randf()
		var col: Color = NightSky.STAR_COLS[rng.randi_range(0, 3)] if mag > 0.6 else Color(1, 1, 0.95)
		var a := (0.25 + mag * mag * 0.75) * clampf((h - p.y) / 60.0, 0.2, 1.0)
		im.set_pixelv(p, im.get_pixelv(p).lerp(col, a))
		if mag > 0.95 and p.x > 0 and p.y > 0 and p.x < width - 1 and p.y < h - 1:
			for o: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				im.set_pixelv(p + o, im.get_pixelv(p + o).lerp(col, 0.4))


static func _disc(im: Image, c: Vector2i, r: int, col: Color, shade: Color) -> void:
	for y in range(-r, r + 1):
		var half := int(sqrt(float(r * r - y * y)) + 0.5)
		im.fill_rect(Rect2i(c.x - half, c.y + y, half * 2 + 1, 1), col)
	for y in range(-r, r + 1):
		for x2 in range(-r, r + 1):
			if x2 * x2 + y * y <= r * r and x2 + y > r * 0.7:
				_px(im, c.x + x2, c.y + y, shade)


static func _px(im: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and y >= 0 and x < im.get_width() and y < im.get_height():
		im.set_pixel(x, y, col)


static func _mix(im: Image, x: int, y: int, col: Color, a: float) -> void:
	if x >= 0 and y >= 0 and x < im.get_width() and y < im.get_height():
		im.set_pixel(x, y, im.get_pixel(x, y).lerp(col, a))


## A filled ellipse, a row at a time, cut off below row [param max_y].
static func _ell(im: Image, cx: int, cy: int, rx: int, ry: int, col: Color, max_y := 100000) -> void:
	for dy in range(-ry, ry + 1):
		if cy + dy > max_y:
			break
		var k := 1.0 - (float(dy) * dy) / maxf(float(ry) * ry, 1.0)
		var half := int(rx * sqrt(maxf(k, 0.0)) + 0.5)
		im.fill_rect(Rect2i(cx - half, cy + dy, half * 2 + 1, 1), col)


## The clouds' four tones for the hour: sunlit tops, body, shaded base and
## the deep underside. Pink and gold at dusk, lavender at dawn, slate at night.
static func cloud_cols(pal: Dictionary) -> Array[Color]:
	var glow: float = pal.get("glow", 0.0)
	var hi := Color.WHITE.lerp(pal.sun, 0.3)
	var body := (pal.low as Color).lerp(Color.WHITE, 0.66)
	var shade := (pal.mid as Color).lerp(Color("a3a9d0"), 0.5).lerp(Color.WHITE, 0.2)
	var deep := (pal.mid as Color).lerp(Color("70749e"), 0.6)
	if glow > 0.0:
		var gc: Color = pal.get("glow_col", Color.WHITE)
		hi = hi.lerp(gc.lightened(0.5), glow * 0.65)
		body = body.lerp(gc.lightened(0.28), glow * 0.6)
		shade = shade.lerp(Color("8a5c94"), glow * 0.55)
		deep = deep.lerp(Color("5c4480"), glow * 0.55)
	var k := pow(clampf(pal.get("lum", 1.0), 0.4, 1.0), 2.2)
	var out: Array[Color] = []
	for c: Color in [hi, body, shade, deep]:
		out.append(Color(c.r * k, c.g * k, c.b * k).lerp(pal.mid, (1.0 - k) * 0.45))
	return out


## A cumulus [param w] wide and [param h] tall on a flat base at row
## [param base]: heaped puffs, lit from the upper left, shaded below.
static func _cumulus(im: Image, cx: int, base: int, w: int, h: int, cols: Array[Color], rng: RandomNumberGenerator) -> void:
	var puffs: Array[Vector3i] = []
	var n := maxi(w / 9, 4)
	for i in n:
		var u := rng.randf_range(-1.0, 1.0)
		var env := 1.0 - u * u
		var r := maxi(int(h * rng.randf_range(0.22, 0.42) * (0.45 + 0.55 * env)), 2)
		var rise := int((h - r) * env * rng.randf_range(0.35, 1.0))
		puffs.append(Vector3i(cx + int(u * w * 0.5), base - maxi(rise, r / 2), r))
	for p: Vector3i in puffs:
		_ell(im, p.x + 1, p.y + 2, int(p.z * 1.35) + 1, p.z + 1, cols[3], base)
	for p: Vector3i in puffs:
		_ell(im, p.x, p.y + 1, int(p.z * 1.3), p.z, cols[2], base - 1)
	for p: Vector3i in puffs:
		_ell(im, p.x - 1, p.y - 1, int(p.z * 1.15), maxi(p.z - 1, 1), cols[1], mini(p.y + p.z / 3, base - 2))
	for p: Vector3i in puffs:
		if p.z >= 3:
			_ell(im, p.x - p.z / 3 - 1, p.y - p.z / 3 - 1, maxi(int(p.z * 0.7), 1), maxi(p.z / 2, 1), cols[0], p.y - 1)
	# the flat, dark base
	im.fill_rect(Rect2i(cx - int(w * 0.36), base, int(w * 0.72), 1), cols[3])


static func _cirrus(im: Image, x0: int, y0: int, length: int, cols: Array[Color], rng: RandomNumberGenerator) -> void:
	var phase := rng.randf() * TAU
	var strands := rng.randi_range(2, 4)
	for s in strands:
		var off := rng.randi_range(0, 30)
		for j in range(off, length - rng.randi_range(0, 40)):
			var y := y0 + s * 3 - j / 14 + int(sin(j * 0.045 + phase + s) * 2.5)
			var n := P.noise(j / 5, s, 61 + x0)
			if n < 0.25:
				continue
			_mix(im, x0 + j, y, cols[1], 0.2 + n * 0.45)
			if n > 0.7:
				_mix(im, x0 + j, y - 1, cols[0], 0.35)


## A cloud to drift across the view: bigger and better heaped than the wall's.
static func cloud(pal: Dictionary, seed_value: int) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var w := rng.randi_range(64, 150)
	var h := rng.randi_range(22, 44)
	var im := Image.create_empty(w + 12, h + 8, false, Image.FORMAT_RGBA8)
	_cumulus(im, (w + 12) / 2, h + 3, w, h, cloud_cols(pal), rng)
	return im


# ---------------------------------------------------------------- the air

## Lays the air over a skyline layer: every far ridge pales toward its foot,
## where the valley's haze lies thickest, so the layers stand apart.
static func haze_layer(im: Image, l: int, pal: Dictionary) -> void:
	var w := im.get_width()
	var h := im.get_height()
	var base: int = ClimbLandscape.LAYER_BASE[l] + 10 + ClimbLandscape.PAD
	var reach: int = [120, 100, 70][l]
	var strength: float = [0.46, 0.3, 0.2][l]
	var haze: Color = ClimbLandscape._haze(pal)
	# a little of the sun's warmth in it when the light is low
	haze = haze.lerp(pal.sun, 0.12 + 0.2 * float(pal.get("glow", 0.0)))
	var g := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in range(base - reach, h, 2):
		var t := clampf(float(y - (base - reach)) / reach, 0.0, 1.0)
		g.fill_rect(Rect2i(0, y, w, 2), Color(haze.r, haze.g, haze.b, strength * t * t))
	var mask := im.duplicate() as Image
	im.blend_rect_mask(g, mask, Rect2i(0, 0, w, h), Vector2i.ZERO)


## A rolling, forested ridge for a skyline layer (the green and then blue
## country west of the crest), in place of the bare granite one.
static func forest_ridge(im: Image, l: int, pal: Dictionary, rng: RandomNumberGenerator) -> void:
	var w := im.get_width()
	var fade: float = [0.62, 0.38, 0.12][l]
	var body := ClimbLandscape._lit(Color("2c5c37"), pal, 0.1, fade)
	var dark := ClimbLandscape._lit(Color("1d3f2b"), pal, 0.06, fade)
	var lit := ClimbLandscape._lit(Color("4a8a4a"), pal, 0.2, fade)
	var base: int = ClimbLandscape.LAYER_BASE[l] + 6 + ClimbLandscape.PAD
	var amp: float = [26.0, 22.0, 18.0][l]
	var p1 := rng.randf() * TAU
	var p2 := rng.randf() * TAU
	var f: float = [0.009, 0.014, 0.021][l]
	var tops := PackedInt32Array()
	tops.resize(w)
	for x in w:
		var top := base - amp * (0.55 + 0.32 * sin(x * f + p1) + 0.2 * sin(x * f * 2.3 + p2) + 0.06 * sin(x * f * 7.1))
		tops[x] = int(top) + (8 if l == 2 else 0)
	var bottom := im.get_height()
	var tip := 2 + l
	for x in w:
		var top := tops[x] - int(P.noise(x / 2, l, 23) * tip)
		var d := tops[maxi(x - 3, 0)] - tops[mini(x + 3, w - 1)]
		# sunny slopes face the upper left
		var sunny := d > 0
		im.fill_rect(Rect2i(x, top, 1, bottom - top), body if sunny else dark)
		var band := 5 + int(P.noise(x / 5, 2, l) * 8.0)
		if sunny:
			im.fill_rect(Rect2i(x, top, 1, 2 + band / 3), lit)
			im.fill_rect(Rect2i(x, top + band + 8, 1, bottom - top - band - 8), dark)
	# the crowns: spires along the crest and down the slope, bigger when nearer
	var th := 3 + l
	var s_body := _spire(th, body, lit, dark)
	var s_dark := _spire(th, dark, body, dark.darkened(0.2))
	var s_lit := _spire(th + 1, body.lerp(lit, 0.5), lit.lightened(0.12), dark)
	for row in 9:
		var x := rng.randi_range(0, 3)
		while x < w:
			var n := P.noise(x, row, 31 + l)
			var y := tops[x] - th + 1 + row * (th - 1) + int(n * 3.0)
			var st: Image = s_lit if (n > 0.7 and tops[maxi(x - 3, 0)] >= tops[mini(x + 3, w - 1)]) else (s_dark if n < 0.35 else s_body)
			im.blend_rect(st, Rect2i(Vector2i.ZERO, st.get_size()), Vector2i(x - th / 2, y))
			x += rng.randi_range(th - 1, th + 2)


## The woods below a forested layer's feet, laid over the landmarks' footings
## so the slope reads as one forest when a view rises and shows it.
static func forest_apron(im: Image, l: int, pal: Dictionary, rng: RandomNumberGenerator) -> void:
	var w := im.get_width()
	var fade: float = [0.62, 0.38, 0.12][l]
	var body := ClimbLandscape._lit(Color("2c5c37"), pal, 0.1, fade)
	var dark := ClimbLandscape._lit(Color("1d3f2b"), pal, 0.06, fade)
	var lit := ClimbLandscape._lit(Color("4a8a4a"), pal, 0.2, fade)
	var top: int = ClimbLandscape.LAYER_BASE[l] + 13 + ClimbLandscape.PAD
	var bottom := im.get_height()
	im.fill_rect(Rect2i(0, top + 3, w, bottom - top - 3), dark.lerp(body, 0.4))
	var th := 3 + l
	var s_body := _spire(th, body, lit, dark)
	var s_dark := _spire(th, dark, body, dark.darkened(0.2))
	for row in 14:
		var x := rng.randi_range(0, 3)
		while x < w:
			var n := P.noise(x, row, 57 + l)
			var y := top - th + 2 + row * (th - 1) + int(n * 3.0)
			var st: Image = s_dark if n < 0.45 else s_body
			im.blend_rect(st, Rect2i(Vector2i.ZERO, st.get_size()), Vector2i(x - th / 2, y))
			x += rng.randi_range(th - 1, th + 2)


## How much snow lies on the high peaks, by the season.
static func snow_amount(pal: Dictionary) -> float:
	return [1.25, 0.5, 0.3, 1.7][clampi(int(pal.get("season", SUMMER)), 0, 3)]


const DOMES := ["half_dome", "north_dome", "basket_dome", "liberty_cap", "mt_broderick", "mt_starr_king", "mt_watkins",
	"clouds_rest", "hetch_hetchy_dome", "kolana_rock", "tenaya_peak", "lembert_dome", "fairview_dome", "wawona_dome",
	"pothole_dome", "sentinel_dome"]
const BALD := ["half_dome", "north_dome", "basket_dome", "liberty_cap", "mt_starr_king", "fairview_dome", "lembert_dome",
	"pothole_dome", "sentinel_dome", "leaning_tower"]


## The granite's finer marks, over ClimbLandscape's: the shells a dome sheds,
## joints down a wall, the forest that stands along a rim, and small trees
## holding on to ledges.
static func rock_details(im: Image, kind: String, info: Dictionary, x0: int, w: int, h: int, tops: PackedInt32Array, base: int, c: Dictionary, rng: RandomNumberGenerator) -> void:
	if w < 12:
		return
	var dome := kind in DOMES
	if dome:
		for k in 2 + h / 40:
			var off := int(h * rng.randf_range(0.07, 0.6))
			var i0 := rng.randi_range(w / 10, w * 7 / 10)
			var ln := rng.randi_range(w / 8, w / 3)
			for j in ln:
				var i := i0 + j
				if i >= w - 2:
					break
				if (j / 7) % 5 == 4:
					continue
				var y := tops[i] + off + int(off * 0.2 * sin(j * PI / ln))
				if y >= base - 4:
					continue
				ClimbLandscape._px(im, x0 + i, y, (c.body as Color).lerp(c.shade, 0.6))
				if i < w * 0.55:
					ClimbLandscape._px(im, x0 + i, y - 1, c.hi)
	elif h > 44:
		for k in 3 + w / 36:
			var i := rng.randi_range(4, w - 5)
			var y0 := tops[i] + rng.randi_range(4, maxi(h / 3, 6))
			var ln := rng.randi_range(h / 5, h / 2)
			var slant := rng.randf_range(-0.3, 0.3)
			var dark: Color = (c.shade as Color).lerp(c.deep, 0.5)
			for j in ln:
				var y := y0 + j
				if y >= base - 6:
					break
				if (j / 9) % 4 == 3:
					continue
				var xx := x0 + i + int(j * slant)
				ClimbLandscape._px(im, xx, y, dark)
				if j % 3 == 0:
					ClimbLandscape._px(im, xx - 1, y, (c.hi as Color).lerp(c.lit, 0.5))
	if not info.get("trees", false):
		return
	if kind not in BALD:
		# the rim's forest, where the skyline runs level
		for i in range(2, w - 2):
			if absi(tops[i - 2] - tops[i + 2]) > 2 or tops[i] > base - h * 0.4:
				continue
			if P.noise(i / 6, kind.length(), 7) < 0.3 or P.noise(i, 1, 3) < 0.35:
				continue
			var th := 2 + int(P.noise(i, 3, 9) * 3.0)
			im.fill_rect(Rect2i(x0 + i, tops[i] - th, 1, th), c.tree_dk if i % 3 else c.tree)
			if i % 4 == 0:
				ClimbLandscape._px(im, x0 + i - 1, tops[i] - th + 1, c.tree_lit)
	for k in w / 45:
		var i := rng.randi_range(3, w - 4)
		var y := base - int(h * rng.randf_range(0.12, 0.6))
		if y > tops[i] + 8:
			im.fill_rect(Rect2i(x0 + i - 2, y, 6, 1), (c.body as Color).lerp(c.shade, 0.6))
			ClimbLandscape._conifer(im, x0 + i, y - 4, 4, c, true)
			if k % 2 == 0:
				ClimbLandscape._conifer(im, x0 + i + 2, y - 3, 3, c, true)


## Gives a high peak its faces: every summit throws a ridge down toward
## you, the side toward the light bright and the side away from it in blue
## shade, in place of the wall's upright fluting.
static func alpine_faces(im: Image, x0: int, w: int, tops: PackedInt32Array, base: int, c: Dictionary) -> void:
	var ramp: Array[Color] = c.ramp
	var bottom := base + 26
	var peak := -1
	var peak_y := 0
	for i in w:
		var x := x0 + i
		var top := tops[i]
		# a summit: higher than everything a few columns either side
		var is_peak := i > 1 and i < w - 2 and top <= tops[i - 1] and top < tops[i + 1]
		if is_peak:
			for k in range(-7, 8):
				if tops[clampi(i + k, 0, w - 1)] < top:
					is_peak = false
		if is_peak:
			peak = i
			peak_y = top
		if x < 0 or x >= im.get_width() or top >= base:
			continue
		var depth := float(base - top)
		# the lit face, paler high up and warm lower down
		var t0 := 0.5 + (P.noise(i / 4, 2, 53) - 0.5) * 0.5
		ClimbLandscape._band_col(im, x, top, bottom, t0, t0 + 1.7, ramp)
		if peak >= 0 and i > peak:
			# right of the ridge that falls from the last summit: in shade
			var ridge := peak_y + int((i - peak) * 2.1 + (P.noise(i / 3, 1, 57) - 0.5) * 5.0)
			var to := mini(ridge, bottom)
			if to > top + 1:
				ClimbLandscape._band_col(im, x, top, to, 2.9, 3.5 + 0.6 * (to - top) / maxf(depth, 1.0), ramp)
				ClimbLandscape._px(im, x, to, ramp[1])
		ClimbLandscape._px(im, x, top, ramp[0] if (peak < 0 or i <= peak or tops[maxi(i - 1, 0)] > top) else ramp[2])


# --------------------------------------------------------------- the floor

## The floor's colours for the hour and the season.
static func _floor_cols(pal: Dictionary) -> Dictionary:
	var season: int = pal.get("season", SUMMER)
	var haze: Color = ClimbLandscape._haze(pal)
	var c := {
		"haze": haze,
		"pine_dk": ClimbLandscape._lit(Color("123a26"), pal, 0.06, 0.0),
		"pine": ClimbLandscape._lit(Color("1c5a34"), pal, 0.08, 0.0),
		"pine_lit": ClimbLandscape._lit(Color("3e8c46"), pal, 0.2, 0.0),
		"fir": ClimbLandscape._lit(Color("2a7a3e"), pal, 0.1, 0.0),
		"fir_lit": ClimbLandscape._lit(Color("5cac4c"), pal, 0.22, 0.0),
		"oak": ClimbLandscape._lit(Color("4f8a3c"), pal, 0.12, 0.0),
		"oak_lit": ClimbLandscape._lit(Color("8fc050"), pal, 0.25, 0.0),
		"shadow": ClimbLandscape._lit(Color("0f2419"), pal, 0.05, 0.0),
		"meadow": ClimbLandscape._lit(Color("a2bc58"), pal, 0.25, 0.0),
		"meadow_lit": ClimbLandscape._lit(Color("cfdc7e"), pal, 0.3, 0.0),
		"meadow_dk": ClimbLandscape._lit(Color("6c9440"), pal, 0.15, 0.0),
		"flower_a": ClimbLandscape._lit(Color("f1cf6a"), pal, 0.2, 0.0),
		"flower_b": ClimbLandscape._lit(Color("c070c8"), pal, 0.2, 0.0),
		"water": ClimbLandscape._lit(Color("2484b4"), pal, 0.2, 0.0).lerp(pal.mid, 0.2),
		"water_dk": ClimbLandscape._lit(Color("14507c"), pal, 0.1, 0.0),
		"water_lit": ClimbLandscape._lit(Color("7cc8e0"), pal, 0.3, 0.0).lerp(pal.low, 0.25),
		"spark": ClimbLandscape._lit(Color("f4fbf6"), pal, 0.3, 0.0),
		"sand": ClimbLandscape._lit(Color("e4d09c"), pal, 0.3, 0.0),
		"slab": ClimbLandscape._lit(Color("d9cdb4"), pal, 0.25, 0.0),
		"slab_lit": ClimbLandscape._lit(Color("f2e6c8"), pal, 0.3, 0.0),
		"slab_dk": ClimbLandscape._lit(Color("a79c92"), pal, 0.12, 0.0),
		"slab_shade": ClimbLandscape._lit(Color("7f7e9c"), pal, 0.08, 0.0),
		"road": ClimbLandscape._lit(Color("a5a09a"), pal, 0.25, 0.0),
	}
	match season:
		SPRING:
			c.meadow = ClimbLandscape._lit(Color("8fd058"), pal, 0.25, 0.0)
			c.meadow_lit = ClimbLandscape._lit(Color("c4ec7c"), pal, 0.3, 0.0)
			c.oak_lit = ClimbLandscape._lit(Color("a4d85c"), pal, 0.25, 0.0)
		FALL:
			c.meadow = ClimbLandscape._lit(Color("cfae5a"), pal, 0.25, 0.0)
			c.meadow_lit = ClimbLandscape._lit(Color("ecd27c"), pal, 0.3, 0.0)
			c.meadow_dk = ClimbLandscape._lit(Color("9c8040"), pal, 0.15, 0.0)
			c.oak = ClimbLandscape._lit(Color("d08a2c"), pal, 0.12, 0.0)
			c.oak_lit = ClimbLandscape._lit(Color("f4c040"), pal, 0.25, 0.0)
		WINTER:
			c.meadow = ClimbLandscape._lit(Color("e6ecf0"), pal, 0.3, 0.0)
			c.meadow_lit = ClimbLandscape._lit(Color("fbfdfd"), pal, 0.3, 0.0)
			c.meadow_dk = ClimbLandscape._lit(Color("b4c4d8"), pal, 0.15, 0.0)
			c.pine_lit = ClimbLandscape._lit(Color("dfe8ea"), pal, 0.3, 0.0)
			c.fir_lit = ClimbLandscape._lit(Color("eef2f2"), pal, 0.3, 0.0)
			c.oak = ClimbLandscape._lit(Color("6a5a4c"), pal, 0.12, 0.0)
			c.oak_lit = ClimbLandscape._lit(Color("d8dee0"), pal, 0.25, 0.0)
			c.slab_lit = ClimbLandscape._lit(Color("f6f8f8"), pal, 0.3, 0.0)
			c.flower_a = c.meadow_lit
			c.flower_b = c.meadow_lit
	return c


## A treetop seen from above, [param r] across: lit on the upper left, dark
## under its lower right.
static func _crown(r: int, body: Color, lit: Color, dark: Color) -> Image:
	var s := r * 2 + 3
	var im := Image.create_empty(s, s, false, Image.FORMAT_RGBA8)
	if r <= 1:
		im.fill_rect(Rect2i(0, 1, 2, 1), dark)
		im.fill_rect(Rect2i(0, 0, 2, 1), body)
		im.set_pixel(0, 0, lit)
		return im
	_ell(im, r + 1, r + 2, r, r - 1, dark)
	_ell(im, r, r, r, r - 1, body)
	_ell(im, r - r / 3, r - r / 3, maxi(r / 2, 1), maxi(r / 2 - 1, 0), lit)
	if r >= 4:
		im.set_pixel(r - r / 3 - 1, r - r / 3 - 1, lit.lightened(0.18))
	return im


## A conifer seen from the side and far off, [param th] rows tall.
static func _spire(th: int, body: Color, lit: Color, dark: Color) -> Image:
	var im := Image.create_empty(th + 1, th + 1, false, Image.FORMAT_RGBA8)
	var cx := th / 2
	for r in th:
		var half := (r + 1) / 2
		im.fill_rect(Rect2i(cx - half, r, half * 2 + 1, 1), body if r < th - 1 else dark)
		if r >= 1:
			im.set_pixel(cx - half, r, lit)
		if half >= 2:
			im.set_pixel(cx + half, r, dark)
	return im


## Crown and spire stamps in every size, tone and depth of haze:
## [kind 0 crown / 1 spire][size][tone][haze].
static func _tree_stamps(c: Dictionary) -> Array:
	var tones := [[c.pine, c.pine_lit, c.pine_dk], [c.fir, c.fir_lit, c.pine_dk], [c.oak, c.oak_lit, c.fir]]
	var out := [[], []]
	for kind in 2:
		for size in 6:
			var by_tone := []
			for t: Array in tones:
				var by_haze := []
				for hz in 4:
					var f := hz * 0.1
					var body: Color = (t[0] as Color).lerp(c.haze, f)
					var lit: Color = (t[1] as Color).lerp(c.haze, f)
					var dark: Color = (c.shadow as Color).lerp(t[2], 0.35).lerp(c.haze, f)
					by_haze.append(_crown(size + 1, body, lit, dark) if kind == 0 else _spire(size + 3, body, lit, dark))
				by_tone.append(by_haze)
			(out[kind] as Array).append(by_tone)
	return out


## Marks a box of the floor as open ground (no trees): 1 open, 2 a
## riverbank, where the broadleaf trees stand.
static func _mark(grid: PackedByteArray, gw: int, x0: int, y0: int, x1: int, y1: int, v: int) -> void:
	var gh := grid.size() / gw
	for gy in range(clampi(y0 / 4, 0, gh - 1), clampi(y1 / 4, 0, gh - 1) + 1):
		for gx in range(clampi(x0 / 4, 0, gw - 1), clampi(x1 / 4, 0, gw - 1) + 1):
			if v == 1 or grid[gy * gw + gx] == 0:
				grid[gy * gw + gx] = v


## The floor far below, painted richly: [param kind] is one of
## ClimbLandscape's grounds, or "reservoir" (Hetch Hetchy), "granite" (bare
## high country) or "wawona". [param marks] puts things at their bearings:
## {"k": "lake" | "meadow" | "tarn" | "hotel" | "dome", "x", "d" (depth, px
## below the far edge), "w", "h"}. [param peaks] are the landmarks standing
## over it, for a lake's reflections.
static func floor(im: Image, kind: String, pal: Dictionary, rng: RandomNumberGenerator, ox: int, marks: Array, peaks: Array) -> void:
	var w := im.get_width()
	var h := im.get_height()
	var c := _floor_cols(pal)
	var night: bool = pal.get("lum", 1.0) < 0.8
	var season: int = pal.get("season", SUMMER)
	var gw := w / 4 + 1
	var grid := PackedByteArray()
	grid.resize(gw * (h / 4 + 1))
	var style := "forest"
	if kind in ["tuolumne", "meadow"]:
		style = "meadow"
	elif kind in ["reservoir"]:
		style = "water"
	elif kind in ["granite"]:
		style = "granite"
	# the far edge, gently rolling
	var edges := PackedInt32Array()
	edges.resize(w)
	for x in w:
		edges[x] = TOP + int(sin(x * 0.013) * 5.0 + sin(x * 0.041 + 1.7) * 3.0)
	# the ground itself, in fine bands from the hazy far edge to the rich near
	var far: Color
	var mid: Color
	var near: Color
	match style:
		"meadow":
			far = (c.meadow_lit as Color).lerp(c.haze, 0.35)
			mid = c.meadow
			near = (c.meadow as Color).lerp(c.meadow_dk, 0.6)
		"water":
			far = c.water_lit
			mid = (c.water as Color).lerp(c.water_dk, 0.35)
			near = c.water_dk
		"granite":
			far = (c.slab as Color).lerp(c.haze, 0.45)
			mid = c.slab
			near = (c.slab as Color).lerp(c.slab_dk, 0.45)
		_:
			far = (c.pine as Color).lerp(c.haze, 0.3)
			mid = (c.pine_dk as Color).lerp(c.pine, 0.5)
			near = c.pine_dk
	for y in range(TOP - 10, h, 2):
		var d := clampf((y - TOP) / 300.0, 0.0, 1.0)
		var col := far.lerp(mid, clampf(d / 0.22, 0.0, 1.0)) if d < 0.22 else mid.lerp(near, (d - 0.22) / 0.78)
		im.fill_rect(Rect2i(0, y, w, 2), col)
	if style in ["granite", "meadow"]:
		_mottle(im, c, style, rng.randi_range(0, 9999))
	var clear := Color(0, 0, 0, 0)
	for x in w:
		im.fill_rect(Rect2i(x, TOP - 10, 1, edges[x] - TOP + 10), clear)
	match style:
		"water":
			_water(im, c, pal, rng, edges, peaks, grid, gw)
		"meadow":
			_tuolumne(im, c, pal, rng, grid, gw, night)
		"granite":
			_granite(im, c, pal, rng, grid, gw)
		_:
			_valley(im, kind, c, pal, rng, ox, grid, gw, night)
	for m: Dictionary in marks:
		var mx := int(m.x)
		var my := TOP + int(m.get("d", 60))
		var mw := int(m.get("w", 40))
		var mh := int(m.get("h", maxi(mw / 5, 3)))
		match str(m.k):
			"lake":
				_lake(im, mx, my, mw, mh, c, pal, rng, grid, gw)
			"tarn":
				_lake(im, mx, my, mw, mh, c, pal, rng, grid, gw, false)
			"meadow":
				_meadow(im, mx, my, mw, mh, c, rng, grid, gw, season)
			"hotel":
				_hotel(im, mx, my, c, pal, night, grid, gw)
			"dome":
				_domelet(im, mx, my, mw, mh, c, grid, gw)
	if style != "water":
		_trees(im, style, c, rng, edges, grid, gw)
	# the far edge melts into the valley's haze
	var g := Image.create_empty(w, 70, false, Image.FORMAT_RGBA8)
	var haze: Color = (c.haze as Color).lerp(pal.sun, 0.1 + 0.2 * float(pal.get("glow", 0.0)))
	for y in range(0, 70, 2):
		var t := 1.0 - y / 70.0
		g.fill_rect(Rect2i(0, y, w, 2), Color(haze.r, haze.g, haze.b, 0.32 * t * t))
	var mask := im.get_region(Rect2i(0, TOP - 10, w, 70))
	im.blend_rect_mask(g, mask, Rect2i(0, 0, w, 70), Vector2i(0, TOP - 10))
	# cloud shadows drifting over it, by day
	if not night and pal.get("lum", 1.0) > 0.9 and style != "water":
		var dark := Color(0.05, 0.12, 0.22, 0.2)
		var x := rng.randi_range(40, 300)
		while x < w - 100:
			var sw := rng.randi_range(90, 170)
			var sh := Image.create_empty(sw, sw / 4, false, Image.FORMAT_RGBA8)
			_ell(sh, sw / 2, sw / 8, sw / 2 - 1, sw / 8 - 1, dark)
			_ell(sh, sw / 3, sw / 8 - 2, sw / 4, sw / 10, dark)
			var at := Vector2i(x, TOP + rng.randi_range(24, 150))
			var sm := im.get_region(Rect2i(at, sh.get_size()))
			im.blend_rect_mask(sh, sm, Rect2i(Vector2i.ZERO, sh.get_size()), at)
			x += rng.randi_range(260, 520)


## Breaks a bare floor (granite, a meadow) into long swells of light and
## shade, stretched level as ground seen from a height is.
static func _mottle(im: Image, c: Dictionary, style: String, seed_n: int) -> void:
	var w := im.get_width()
	var h := im.get_height()
	var lit: Color = c.slab_lit if style == "granite" else c.meadow_lit
	var dk: Color = c.slab_dk if style == "granite" else c.meadow_dk
	var deep: Color = c.slab_shade if style == "granite" else (c.meadow_dk as Color).darkened(0.12)
	var y := TOP + 4
	while y < h:
		var d := (y - TOP) / 330.0
		var cw := 4 + int(d * 10.0)
		var ch := 1 + int(d * 3.0)
		var sx := 46.0 + d * 120.0
		var sy := 7.0 + d * 26.0
		for x in range(0, w, cw):
			var n := P.smooth_noise(x / sx, y / sy, seed_n) * 0.7 + P.smooth_noise(x / (sx * 0.3), y / (sy * 0.4), seed_n + 3) * 0.3
			if n > 0.6:
				im.fill_rect(Rect2i(x, y, cw, ch), lit if n < 0.72 else lit.lightened(0.12))
			elif n < 0.4:
				im.fill_rect(Rect2i(x, y, cw, ch), dk if n > 0.28 else deep)
		y += ch


## The Merced's row across the Valley floor at column [param x] (the
## viewers aim at it: BinocularView's "floor_river").
static func valley_river(x: int) -> int:
	return TOP + 52 + int(sin(x * 0.03 + 1.0) * 8.0 + sin(x * 0.011) * 12.0)


## Scatters the forest over the floor, back to front: far spires side on,
## then crowns from above that grow as the ground comes nearer, darker pines
## and lighter firs in drifts, broadleaf trees along the water.
static func _trees(im: Image, style: String, c: Dictionary, rng: RandomNumberGenerator, edges: PackedInt32Array, grid: PackedByteArray, gw: int) -> void:
	var w := im.get_width()
	var h := im.get_height()
	var stamps := _tree_stamps(c)
	var seed_n := rng.randi_range(0, 9999)
	var y := float(TOP - 2)
	while y < h + 4:
		var d := y - TOP
		var size := clampf(d / 46.0, 0.0, 5.0)
		var step := 2.4 + size * 1.7
		var hz := clampi(3 - int(d / 22.0), 0, 3)
		var x := rng.randf() * step
		while x < w:
			var xi := int(x)
			var yi := int(y + rng.randf_range(-1.0, 1.0) * (0.6 + size * 0.5))
			x += step * rng.randf_range(0.7, 1.35)
			if yi < edges[clampi(xi, 0, w - 1)] - 1:
				continue
			var cell := grid[clampi(yi / 4, 0, grid.size() / gw - 1) * gw + clampi(xi / 4, 0, gw - 1)]
			if cell == 1:
				continue
			var n := P.smooth_noise(xi / 70.0, yi / 26.0, seed_n)
			if style == "meadow":
				# lodgepole islands in the grass, and the forest at its far edge
				if n < 0.66 and d > 7.0 and cell != 2:
					continue
			elif style == "granite":
				if n < 0.6 and cell != 2 and rng.randf() > 0.015:
					continue
			var tone := 0 if n < 0.42 else (1 if n < 0.8 else 2)
			if cell == 2:
				tone = 2 if rng.randf() < 0.75 else 1
			elif rng.randf() < 0.12:
				tone = rng.randi_range(0, 1)
			var sz := clampi(int(size + rng.randf_range(-0.5, 0.9)), 0, 5)
			var st: Image = stamps[0 if d > 30.0 else 1][sz if d > 30.0 else clampi(int(d / 8.0), 0, 3)][tone][hz]
			im.blend_rect(st, Rect2i(Vector2i.ZERO, st.get_size()), Vector2i(xi - st.get_width() / 2, yi - st.get_height() / 2))
		y += maxf(1.6, 1.2 + size * 1.25)


## A meadow: sunlit grass in a ragged oval, paler toward its far side, with
## the forest's shadow along its far edge, tufts, and flowers in season.
static func _meadow(im: Image, cx: int, cy: int, rx: int, ry: int, c: Dictionary, rng: RandomNumberGenerator, grid: PackedByteArray, gw: int, season: int) -> void:
	for dy in range(-ry, ry + 1):
		var k := 1.0 - (float(dy) * dy) / maxf(float(ry) * ry, 1.0)
		var half := int(rx * sqrt(maxf(k, 0.0)))
		var l := cx - half + int((P.noise(dy, cx, 3) - 0.5) * rx * 0.3)
		var r := cx + half + int((P.noise(dy, cx, 4) - 0.5) * rx * 0.3)
		if r <= l:
			continue
		var t := float(dy + ry) / maxf(ry * 2.0, 1.0)
		var col: Color = (c.meadow_lit as Color).lerp(c.meadow, clampf(t * 1.6, 0.0, 1.0))
		im.fill_rect(Rect2i(l, cy + dy, r - l, 1), col)
		if dy < -ry + 2:
			im.fill_rect(Rect2i(l, cy + dy, r - l, 1), c.meadow_dk)
		_mark(grid, gw, l + 2, cy + dy, r - 2, cy + dy, 1)
	for i in rx * ry / 5:
		var gx := cx + int(rng.randf_range(-0.8, 0.8) * rx)
		var gy := cy + int(rng.randf_range(-0.75, 0.8) * ry)
		var n := rng.randf()
		if n < 0.5:
			im.fill_rect(Rect2i(gx, gy, rng.randi_range(2, 6), 1), c.meadow_lit)
		elif n < 0.82:
			_px(im, gx, gy, c.meadow_dk)
		elif season != FALL:
			_px(im, gx, gy, c.flower_a if n < 0.92 else c.flower_b)


## A lake (or a tarn): the sky's light on its far side, deep blue near, a
## pale shore, the dark of the trees along its far bank, and sparkle.
static func _lake(im: Image, cx: int, cy: int, rx: int, ry: int, c: Dictionary, pal: Dictionary, rng: RandomNumberGenerator, grid: PackedByteArray, gw: int, shore := true) -> void:
	for dy in range(-ry, ry + 1):
		var k := 1.0 - (float(dy) * dy) / maxf(float(ry) * ry, 1.0)
		var half := int(rx * sqrt(maxf(k, 0.0)))
		var l := cx - half + int((P.noise(dy, cx, 13) - 0.5) * rx * 0.2)
		var r := cx + half + int((P.noise(dy, cx, 14) - 0.5) * rx * 0.2)
		if r <= l:
			continue
		var t := float(dy + ry) / maxf(ry * 2.0, 1.0)
		var col: Color = (c.water_lit as Color).lerp(c.water, clampf(t * 2.0, 0.0, 1.0)).lerp(c.water_dk, clampf(t * 2.0 - 1.0, 0.0, 1.0))
		if shore:
			im.fill_rect(Rect2i(l - 1, cy + dy, r - l + 2, 1), c.sand)
		im.fill_rect(Rect2i(l, cy + dy, r - l, 1), col)
		if dy == -ry + 1 and ry > 2:
			im.fill_rect(Rect2i(l, cy + dy, r - l, 1), (c.pine_dk as Color).lerp(c.water_dk, 0.5))
		_mark(grid, gw, l - 1, cy + dy, r + 1, cy + dy, 1)
	for i in rx * ry / 6 + 2:
		var gx := cx + int(rng.randf_range(-0.7, 0.7) * rx)
		var gy := cy + int(rng.randf_range(-0.5, 0.7) * ry)
		im.fill_rect(Rect2i(gx, gy, rng.randi_range(1, 4), 1), c.water_lit if i % 3 else c.spark)


## A little glaciated dome standing out of the floor.
static func _domelet(im: Image, cx: int, cy: int, rx: int, ry: int, c: Dictionary, grid: PackedByteArray, gw: int) -> void:
	_ell(im, cx + 1, cy, rx, ry, c.slab_shade, cy)
	_ell(im, cx - 1, cy, rx - 1, ry, c.slab, cy)
	_ell(im, cx - rx / 3, cy - ry / 3, rx / 2, maxi(ry / 2, 1), c.slab_lit, cy - 1)
	im.fill_rect(Rect2i(cx - rx, cy + 1, rx * 2 + 1, 1), c.shadow)
	_mark(grid, gw, cx - rx, cy - ry, cx + rx, cy, 1)


## The Wawona Hotel: long white verandas under grey roofs on a lawn.
static func _hotel(im: Image, x: int, y: int, c: Dictionary, pal: Dictionary, night: bool, grid: PackedByteArray, gw: int) -> void:
	var white := ClimbLandscape._lit(Color("f4f0e4"), pal, 0.3, 0.0)
	var roof := ClimbLandscape._lit(Color("8a8f96"), pal, 0.2, 0.0)
	var win := Color("f1cf6a") if night else ClimbLandscape._lit(Color("3a5a78"), pal, 0.1, 0.0)
	_ell(im, x + 14, y + 8, 34, 6, c.meadow)
	_ell(im, x + 10, y + 7, 22, 3, c.meadow_lit)
	for b: Array in [[0, 0, 26], [30, 2, 14], [-18, 3, 12]]:
		var bx: int = x + b[0]
		var by: int = y + b[1]
		im.fill_rect(Rect2i(bx, by - 2, b[2], 2), roof)
		im.fill_rect(Rect2i(bx + 1, by - 3, b[2] - 2, 1), roof.lightened(0.15))
		im.fill_rect(Rect2i(bx, by, b[2], 4), white)
		im.fill_rect(Rect2i(bx, by + 4, b[2], 1), c.shadow)
		for k in range(2, b[2] - 1, 3):
			_px(im, bx + k, by + 1, win)
			_px(im, bx + k, by + 3, white.darkened(0.2))
	_mark(grid, gw, x - 22, y - 4, x + 50, y + 14, 1)


## A river across the floor: [param path] gives its row at each column.
## Sandbars on the inside of its bends, sky on the water, light on the riffles.
static func _river(im: Image, c: Dictionary, path: Callable, width: int, grid: PackedByteArray, gw: int, x0 := 0, x1 := -1) -> void:
	var w := im.get_width()
	if x1 < 0:
		x1 = w
	var last := int(path.call(x0))
	for x in range(x0, x1):
		var y := int(path.call(x))
		var dy := y - last
		var hh := width + mini(absi(dy), 3)
		var bar := P.noise(x / 14, 1, 5) > 0.55
		if bar:
			im.fill_rect(Rect2i(x, y - 1 if dy >= 0 else y + hh, 1, 1), c.sand)
		im.fill_rect(Rect2i(x, y, 1, hh), c.water)
		im.fill_rect(Rect2i(x, y, 1, 1), c.water_lit)
		im.fill_rect(Rect2i(x, y + hh - 1, 1, 1), c.water_dk)
		if P.noise(x, 2, 9) > 0.8:
			_px(im, x, y + 1, c.spark)
		if x % 4 == 0:
			_mark(grid, gw, x, y - 1, x + 3, y + hh, 1)
			_mark(grid, gw, x, y - 9, x + 3, y + hh + 9, 2)
		last = y


## Yosemite Valley's floor: the forest round its meadows, the Merced, the
## roads, and the village the view looks down on.
static func _valley(im: Image, kind: String, c: Dictionary, pal: Dictionary, rng: RandomNumberGenerator, ox: int, grid: PackedByteArray, gw: int, night: bool) -> void:
	var w := im.get_width()
	var season: int = pal.get("season", SUMMER)
	var meadows: Array[Vector3i] = []
	match kind:
		"el_cap_meadow":
			meadows = [Vector3i(250 + ox, TOP + 62, 150), Vector3i(400 + ox, TOP + 84, 100), Vector3i(330 + ox, TOP + 120, 90)]
		"curry", "camp4", "ahwahnee":
			meadows = [Vector3i(320 + ox, TOP + 90, 60), Vector3i(300 + ox, TOP + 52, 50), Vector3i(430 + ox, TOP + 100, 50), Vector3i(120 + ox, TOP + 70, 60)]
	# and more along the river, the length of the view
	var x := rng.randi_range(60, 240)
	while x < w - 60:
		var near := false
		for m: Vector3i in meadows:
			if absi(m.x - x) < m.z + 90:
				near = true
		if not near and kind not in ["mist_wall", "bridalveil_talus", "half_dome_forest", "wawona", "ridges"]:
			meadows.append(Vector3i(x, TOP + rng.randi_range(26, 120), rng.randi_range(36, 90)))
		x += rng.randi_range(170, 380)
	for m: Vector3i in meadows:
		var sc := 0.6 + float(m.y - TOP) / 140.0
		_meadow(im, m.x, m.y, m.z, maxi(int(m.z * 0.13 * sc) + 3, 4), c, rng, grid, gw, season)
	if kind not in ["ridges"]:
		var path := func(px_: int) -> int:
			return valley_river(px_)
		if kind == "el_cap_meadow":
			path = func(px_: int) -> int:
				return TOP + 100 + int(sin(px_ * 0.022 + 0.6) * 12.0)
		_river(im, c, path, 3, grid, gw)
	match kind:
		"curry":
			ClimbLandscape._roads(im, TOP + 38, pal, w)
			_mark(grid, gw, ox + 292, TOP + 42, ox + 446, TOP + 96, 1)
			_clearing(im, ox + 368, TOP + 70, 80, 28, c)
			ClimbLandscape._curry(im, TOP, pal, night, rng, ox)
		"camp4":
			ClimbLandscape._roads(im, TOP + 38, pal, w)
			_mark(grid, gw, ox + 300, TOP + 44, ox + 440, TOP + 80, 1)
			ClimbLandscape._camp4(im, TOP, pal, night, rng, ox)
		"ahwahnee":
			ClimbLandscape._roads(im, TOP + 40, pal, w)
			_mark(grid, gw, ox + 296, TOP + 40, ox + 400, TOP + 72, 1)
			ClimbLandscape._ahwahnee(im, TOP, pal, night, rng, ox)
		"el_cap_meadow":
			ClimbLandscape._roads(im, TOP + 48, pal, w)
			ClimbLandscape._el_cap_meadow(im, TOP, pal, rng, ox)
		"bridalveil_talus", "half_dome_forest":
			for i in w / 6:
				var tx := rng.randi_range(0, w - 5)
				var ty := rng.randi_range(TOP + 20, TOP + 200)
				var tz := rng.randi_range(2, 5)
				im.fill_rect(Rect2i(tx, ty, tz, tz - 1), c.slab)
				im.fill_rect(Rect2i(tx, ty, tz - 1, 1), c.slab_lit)
				im.fill_rect(Rect2i(tx + 1, ty + tz - 1, tz, 1), c.slab_shade)
		"mist_wall":
			for i in w / 20:
				_ell(im, rng.randi_range(0, w - 40), rng.randi_range(TOP + 20, TOP + 140), rng.randi_range(14, 30), 1, (c.spark as Color).lerp(c.fir, 0.5))
		_:
			if kind != "ridges" and kind != "wawona":
				ClimbLandscape._roads(im, TOP + 44, pal, w)


## The bare, swept ground a village stands on, under the pines.
static func _clearing(im: Image, cx: int, cy: int, rx: int, ry: int, c: Dictionary) -> void:
	var dirt: Color = (c.sand as Color).lerp(c.pine, 0.45)
	_ell(im, cx, cy, rx, ry, dirt)


## Tuolumne Meadows: the widest subalpine meadow in the Sierra, the river
## looping through it, snowmelt ponds, the road, a few low domes.
static func _tuolumne(im: Image, c: Dictionary, pal: Dictionary, rng: RandomNumberGenerator, grid: PackedByteArray, gw: int, night: bool) -> void:
	var w := im.get_width()
	var season: int = pal.get("season", SUMMER)
	# drifts of lighter and darker grass, and the flowers of July
	for i in w / 3:
		var gx := rng.randi_range(0, w - 8)
		var gy := rng.randi_range(TOP + 8, TOP + 330)
		var d := (gy - TOP) / 330.0
		var ln := rng.randi_range(3, 8) + int(d * 14.0)
		var n := rng.randf()
		im.fill_rect(Rect2i(gx, gy, ln, 1), c.meadow_lit if n < 0.5 else c.meadow_dk)
		if n > 0.9 and season != FALL and season != WINTER:
			_px(im, gx, gy - 1, c.flower_a if n < 0.95 else c.flower_b)
	# the Tioga Road along the meadow's far side, and a campground's tents
	for x in w:
		var y := TOP + 22 + int(sin(x * 0.012 + 0.5) * 4.0)
		_px(im, x, y, c.road)
		_px(im, x, y + 1, (c.road as Color).darkened(0.25))
	for i in w / 90:
		var tx := rng.randi_range(20, w - 20)
		if i % 3 == 0:
			ClimbLandscape._tent(im, tx, TOP + 27 + (i % 2) * 3, [Color("b3362b"), Color("d8a63b"), Color("6f5aa6"), Color("e4ddcc")][i % 4], pal, night)
	var path := func(px_: int) -> int:
		return TOP + 66 + int(sin(px_ * 0.017 + 1.0) * 20.0 + sin(px_ * 0.006) * 16.0 + sin(px_ * 0.05) * 4.0)
	_river(im, c, path, 4, grid, gw)
	# oxbows and snowmelt ponds
	for i in w / 160:
		var px_ := rng.randi_range(30, w - 30)
		var py := rng.randi_range(TOP + 36, TOP + 190)
		_lake(im, px_, py, rng.randi_range(7, 16) + (py - TOP) / 14, rng.randi_range(2, 3) + (py - TOP) / 60, c, pal, rng, grid, gw, false)
	for i in w / 320:
		var dx := rng.randi_range(40, w - 40)
		var dy := rng.randi_range(TOP + 30, TOP + 150)
		_domelet(im, dx, dy, rng.randi_range(10, 22), rng.randi_range(4, 7), c, grid, gw)


## Bare glaciated granite: pale slabs in long swells, their joints, polish
## catching the light, erratics left where the ice dropped them.
static func _granite(im: Image, c: Dictionary, pal: Dictionary, rng: RandomNumberGenerator, grid: PackedByteArray, gw: int) -> void:
	var w := im.get_width()
	var h := im.get_height()
	# swells: lit crests and shaded hollows, larger as they come nearer
	for i in w / 5:
		var sx := rng.randi_range(-20, w)
		var sy := rng.randi_range(TOP + 6, h - 4)
		var d := (sy - TOP) / 330.0
		var ln := int(rng.randi_range(14, 40) * (0.6 + d * 2.2))
		var n := rng.randf()
		var col: Color = c.slab_lit if n < 0.45 else (c.slab_dk if n < 0.85 else c.slab_shade)
		for j in ln:
			var yy := sy + int(sin(j * 3.1416 / ln) * -2.0 * (1.0 + d * 2.0))
			_px(im, sx + j, yy, col)
			if n >= 0.85 and d > 0.3:
				_px(im, sx + j, yy + 1, c.slab_dk)
	# joints, running across the grain
	for i in w / 60:
		var jx := rng.randi_range(0, w)
		var jy := rng.randi_range(TOP + 20, h - 30)
		var ln := rng.randi_range(20, 70)
		for j in ln:
			if (j / 5) % 4 != 3:
				_px(im, jx + j, jy + j / 3, c.slab_shade)
	# low domes standing out of the slabs
	for i in w / 240:
		var dx := rng.randi_range(40, w - 40)
		var dy := rng.randi_range(TOP + 24, TOP + 170)
		var dr := rng.randi_range(12, 22) + (dy - TOP) / 8
		_domelet(im, dx, dy, dr, dr / 3 + 2, c, grid, gw)
	# erratics, each with its shadow
	for i in w / 26:
		var bx := rng.randi_range(0, w - 6)
		var by := rng.randi_range(TOP + 16, h - 6)
		var bz := 1 + int((by - TOP) / 90.0) + rng.randi_range(0, 1)
		im.fill_rect(Rect2i(bx, by, bz + 1, bz), c.slab_dk)
		im.fill_rect(Rect2i(bx, by, bz, 1), c.slab_lit)
		im.fill_rect(Rect2i(bx + 1, by + bz, bz + 2, 1), c.slab_shade)


## Hetch Hetchy's reservoir: sky-pale far off and deep near, the walls'
## light lying down it under each cliff, wind lanes, and the white ring the
## drawdown leaves along the far shore.
static func _water(im: Image, c: Dictionary, pal: Dictionary, rng: RandomNumberGenerator, edges: PackedInt32Array, peaks: Array, grid: PackedByteArray, gw: int) -> void:
	var w := im.get_width()
	var h := im.get_height()
	var rock: Color = ClimbLandscape._body(pal, 2).lit
	# the cliffs' reflections: columns of warm light, broken by the ripples
	for p: Dictionary in peaks:
		if int(p.get("layer", 0)) < 1:
			continue
		var x0 := int(p.x0)
		var x1 := int(p.x1)
		var tall := clampi((ClimbLandscape.LAYER_BASE[int(p.layer)] + 10 + ClimbLandscape.PAD - int(p.y)) / 2, 10, 70)
		for x in range(maxi(x0, 0), mini(x1, w)):
			var f := 1.0 - absf((x - x0) / maxf(x1 - x0, 1.0) * 2.0 - 1.0)
			var ln := int(tall * (0.4 + 0.6 * f) * (0.7 + 0.3 * P.noise(x / 3, 1, 77)))
			for j in ln:
				var y := edges[x] + 2 + j
				if (j + int(P.noise(x / 2, j / 2, 5) * 3.0)) % 3 == 0:
					continue
				_mix(im, x, y, rock, 0.6 * (1.0 - float(j) / ln))
	# wind lanes and glitter
	for i in w / 2:
		var x := rng.randi_range(0, w - 10)
		var y := rng.randi_range(TOP + 4, h - 2)
		var d := (y - TOP) / 330.0
		var ln := rng.randi_range(3, 10) + int(d * 26.0)
		var n := rng.randf()
		im.fill_rect(Rect2i(x, y, ln, 1), c.water if n < 0.45 else (c.water_dk if n < 0.8 else (c.water_lit if n < 0.94 else c.spark)))
	# the bathtub ring
	var ring := ClimbLandscape._lit(Color("f0e8d4"), pal, 0.3, 0.1)
	for x in w:
		im.fill_rect(Rect2i(x, edges[x], 1, 2), ring)
		_px(im, x, edges[x] + 2, c.water_lit)


# ------------------------------------------------------- the foreground

## The near colours: granite, bark and needles right in front of you.
static func _near_cols(pal: Dictionary) -> Dictionary:
	var ramp: Array[Color] = []
	for k in 5:
		ramp.append(ClimbLandscape._lit(Color(ClimbLandscape.GRANITE[k]), pal, ClimbLandscape.GRANITE_TINT[k], 0.0))
	var winter: bool = int(pal.get("season", SUMMER)) == WINTER
	return {
		"ramp": ramp,
		"needle_dk": ClimbLandscape._lit(Color("10281c"), pal, 0.05, 0.0),
		"needle": ClimbLandscape._lit(Color("1f4a30"), pal, 0.08, 0.0),
		"needle_lit": ClimbLandscape._lit(Color("f0f4f4") if winter else Color("4c8c44"), pal, 0.2, 0.0),
		"needle_hi": ClimbLandscape._lit(Color("ffffff") if winter else Color("8cc058"), pal, 0.3, 0.0),
		"bark": ClimbLandscape._lit(Color("6a3c26"), pal, 0.1, 0.0),
		"bark_lit": ClimbLandscape._lit(Color("b06a3c"), pal, 0.25, 0.0),
		"bark_dk": ClimbLandscape._lit(Color("3a2018"), pal, 0.05, 0.0),
		"snag": ClimbLandscape._lit(Color("c8c0b4"), pal, 0.25, 0.0),
		"bush": ClimbLandscape._lit(Color("3c6a34"), pal, 0.1, 0.0),
		"bush_lit": ClimbLandscape._lit(Color("7aa84c"), pal, 0.25, 0.0),
		"stem": ClimbLandscape._lit(Color("8a3a2c"), pal, 0.1, 0.0),
		"bloom_a": ClimbLandscape._lit(Color("e8507a"), pal, 0.2, 0.0),
		"bloom_b": ClimbLandscape._lit(Color("f4c040"), pal, 0.2, 0.0),
		"bloom_c": ClimbLandscape._lit(Color("9a7ae0"), pal, 0.2, 0.0),
		"lichen": ClimbLandscape._lit(Color("b8c040"), pal, 0.2, 0.0),
		"iron": ClimbLandscape._lit(Color("2c2c38"), pal, 0.05, 0.0),
		"iron_lit": ClimbLandscape._lit(Color("6a6c80"), pal, 0.2, 0.0),
		"concrete": ClimbLandscape._lit(Color("cfcabc"), pal, 0.25, 0.0),
		"concrete_dk": ClimbLandscape._lit(Color("8e8a86"), pal, 0.12, 0.0),
		"wood": ClimbLandscape._lit(Color("8a623c"), pal, 0.15, 0.0),
		"wood_lit": ClimbLandscape._lit(Color("c49a5c"), pal, 0.25, 0.0),
	}


## What stands right in front of you, across a view [param width] wide: the
## granite lip, and on it, by [param kind]:
##   "pines"    Jeffrey pines, firs and manzanita (the Valley's rims)
##   "rail"     the same behind Glacier Point's iron railing
##   "wall"     Tunnel View's low stone wall, oaks and pines at its ends
##   "slab"     bare granite, erratics and a wind-bent juniper
##   "sentinel" the same, and Sentinel Dome's wind-thrown Jeffrey pine
##   "alpine"   slabs and whitebark pine, low and flagged by the wind
##   "dam"      O'Shaughnessy Dam's parapet and its lamps
##   "catwalk"  a fire lookout's plank rail
## [param avoid] are the columns the landmarks stand at: no tree in front.
static func rim(pal: Dictionary, width: int, kind: String, seed_value: int, avoid: PackedFloat32Array) -> Image:
	var im := Image.create_empty(width, HEAD + RIM_H, false, Image.FORMAT_RGBA8)
	var c := _near_cols(pal)
	var ramp: Array[Color] = c.ramp
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var flat := kind in ["dam", "catwalk"]
	var tops := PackedInt32Array()
	tops.resize(width)
	for x in width:
		if flat:
			tops[x] = HEAD + 18
		else:
			tops[x] = HEAD + 12 + int(P.smooth_noise(x / 31.0, 0.0, 41) * 16.0 + P.smooth_noise(x / 7.0, 3.0, 9) * 5.0)
	var bottom := HEAD + RIM_H
	if kind == "dam":
		_dam(im, c, width, tops[0], bottom, rng)
		return im
	if kind == "catwalk":
		_catwalk(im, c, width, tops[0], bottom)
		return im
	for x in width:
		var top := tops[x]
		var d := tops[maxi(x - 2, 0)] - tops[mini(x + 2, width - 1)]
		var t0 := 0.7 + (P.noise(x / 3, 0, 19) - 0.5) * 0.8 - clampf(d * 0.15, -0.6, 0.6) + (P.smooth_noise(x / 40.0, 1.0, 5) - 0.5) * 0.9
		ClimbLandscape._band_col(im, x, top, bottom, t0, t0 + 3.4, ramp)
		im.set_pixel(x, top, ramp[0] if d >= 0 else ramp[1])
	# exfoliation shells and joints in the lip, stains down the face
	for i in width / 40:
		var x := rng.randi_range(0, width - 30)
		var ln := rng.randi_range(12, 40)
		var off := rng.randi_range(4, 12)
		for j in ln:
			if (j / 6) % 5 == 4:
				continue
			var xx := mini(x + j, width - 1)
			_px(im, xx, tops[xx] + off + j / 9, ramp[3])
			_px(im, xx, tops[xx] + off + j / 9 - 1, ramp[0])
	for i in width / 16:
		var x := rng.randi_range(0, width - 1)
		var y := tops[x] + rng.randi_range(6, 34)
		var col: Color = ramp[4] if i % 3 else ramp[3]
		while y < bottom:
			_px(im, x, y, col)
			y += 1
			if rng.randf() < 0.12:
				x = clampi(x + rng.randi_range(-1, 1), 0, width - 1)
	# lichen, and flowers in the cracks
	for i in width / 9:
		var x := rng.randi_range(1, width - 2)
		var y := tops[x] + rng.randi_range(2, 14)
		var n := rng.randf()
		if n < 0.5:
			_px(im, x, y, c.lichen if n < 0.3 else ramp[2])
		elif int(pal.get("season", SUMMER)) in [SPRING, SUMMER]:
			_px(im, x, tops[x] - 1, [c.bloom_a, c.bloom_b, c.bloom_c][i % 3])
			_px(im, x, tops[x], c.bush)
	if kind == "wall":
		_stone_wall(im, c, tops, width, rng)
	# brush along the lip
	var brushy := kind in ["pines", "rail", "wall"]
	for i in width / (14 if brushy else 60):
		var x := rng.randi_range(6, width - 7)
		_bush(im, x, tops[x] + 1, rng.randi_range(4, 9), rng.randi_range(3, 5), c, rng)
	if kind == "sentinel":
		# the pine Ansel Adams photographed, on the bare crown of the dome
		var px_ := width * 2 / 5
		for a: float in avoid:
			if absf(a - px_) < 60.0:
				px_ += 130
		_windswept(im, px_, tops[clampi(px_, 0, width - 1)] + 3, 44, c, rng)
		kind = "slab"
	if kind in ["slab", "alpine"]:
		for i in width / 70:
			var x := rng.randi_range(10, width - 12)
			_erratic(im, x, tops[x] + 2, rng.randi_range(5, 12), c)
	if kind == "rail":
		_railing(im, c, tops, width)
	# the trees, in stands with open view between them (one at each end, to
	# frame where the sweep begins and ends)
	var x := rng.randi_range(26, 60)
	var last_stand := false
	while x < width - 20:
		var blocked := false
		for a: float in avoid:
			if absf(a - x) < 46.0:
				blocked = true
		if not blocked:
			match kind:
				"slab":
					_juniper(im, x, tops[x] + 3, rng.randi_range(30, 46), c, rng)
				"alpine":
					for k in rng.randi_range(2, 4):
						var xx := clampi(x + k * rng.randi_range(8, 14), 0, width - 1)
						_whitebark(im, xx, tops[xx] + 2, rng.randi_range(14, 30), c, rng)
				"wall":
					if rng.randf() < 0.5:
						_oak(im, x, tops[x] + 2, rng.randi_range(44, 64), c, rng, pal)
					else:
						_jeffrey(im, x, tops[x] + 3, rng.randi_range(64, 94), c, rng)
				_:
					var count := rng.randi_range(1, 3)
					for k in count:
						var xx := clampi(x + k * rng.randi_range(16, 30) - 12, 0, width - 1)
						if rng.randf() < 0.55:
							_jeffrey(im, xx, tops[xx] + 3, rng.randi_range(56, 96), c, rng)
						else:
							_fir(im, xx, tops[xx] + 3, rng.randi_range(48, 90), c, rng)
		x += rng.randi_range(240, 460)
		if x >= width - 60 and not last_stand:
			x = width - rng.randi_range(40, 70)
			last_stand = true
		elif last_stand:
			break
	return im


static func _bush(im: Image, x: int, y: int, rx: int, ry: int, c: Dictionary, rng: RandomNumberGenerator) -> void:
	_ell(im, x, y, rx, ry, c.needle_dk, y + 1)
	_ell(im, x - 1, y - 1, rx - 1, ry - 1, c.bush, y)
	for k in rx:
		_px(im, x - rx + 1 + rng.randi_range(0, rx), y - ry + rng.randi_range(0, 2), c.bush_lit)
	# manzanita's red stems
	_px(im, x, y + 1, c.stem)
	_px(im, x + rx / 2, y, c.stem)


static func _erratic(im: Image, x: int, y: int, r: int, c: Dictionary) -> void:
	var ramp: Array[Color] = c.ramp
	_ell(im, x, y - r / 2, r, r / 2 + 1, ramp[3], y)
	_ell(im, x - 1, y - r / 2 - 1, r - 1, r / 2, ramp[1], y - 1)
	_ell(im, x - r / 3, y - r / 2 - r / 4, r / 2, maxi(r / 4, 1), ramp[0], y - 2)
	im.fill_rect(Rect2i(x - r + 1, y + 1, r * 2, 1), ramp[4])


## A fir: tiers of drooping boughs to a sharp tip, lit down the left.
static func _fir(im: Image, x: int, base: int, th: int, c: Dictionary, rng: RandomNumberGenerator) -> void:
	var top := base - th
	var half_max := th / 5.0 + 3.0
	im.fill_rect(Rect2i(x - 1, base - 9, 3, 10), c.bark_dk)
	im.fill_rect(Rect2i(x - 1, base - 9, 1, 10), c.bark)
	var tier := 6
	for r in th - 5:
		var f := float(r) / (th - 5)
		var saw := 0.7 + 0.3 * float(r % tier) / tier
		var half := int(pow(f, 0.85) * half_max * saw + 0.5)
		var y := top + r
		var jl := int(P.noise(r, x, 3) * 2.0)
		var jr := int(P.noise(r, x, 4) * 2.0)
		im.fill_rect(Rect2i(x - half - jl, y, half * 2 + 1 + jl + jr, 1), c.needle if r % tier != tier - 1 else c.needle_dk)
		if half >= 1:
			# the light catches the top of each bough on the sunny side
			if r % tier < 2:
				im.fill_rect(Rect2i(x - half - jl, y, maxi(half * 2 / 3, 1), 1), c.needle_lit)
				_px(im, x - half - jl, y, c.needle_hi)
			im.fill_rect(Rect2i(x + half / 2 + 1, y, half - half / 2 + jr, 1), c.needle_dk)


## A Jeffrey pine: a tall red-barked trunk bare for its lower third, then
## level boughs, each carrying flat sprays of needles lit along the top.
static func _jeffrey(im: Image, x: int, base: int, th: int, c: Dictionary, rng: RandomNumberGenerator) -> void:
	var lean := rng.randf_range(-0.05, 0.05)
	for r in th - 4:
		var y := base - r
		var tx := x + int(r * lean)
		var wd := 4 if r < th * 0.3 else (3 if r < th * 0.65 else 2)
		im.fill_rect(Rect2i(tx - wd / 2, y, wd, 1), c.bark)
		_px(im, tx - wd / 2, y, c.bark_lit)
		if wd >= 3:
			_px(im, tx - wd / 2 + wd - 1, y, c.bark_dk)
		# the plates of its bark
		if (r + int(P.noise(r / 4, x, 5) * 3.0)) % 6 == 0:
			_px(im, tx, y, c.bark_dk)
	var r := int(th * rng.randf_range(0.3, 0.4))
	var side := 1 if rng.randf() < 0.5 else -1
	while r < th - 3:
		var f := float(r) / th
		var reach := (0.3 + 0.7 * sin(clampf((f - 0.25) / 0.75, 0.0, 1.0) * PI * 0.85)) * th * 0.26 * rng.randf_range(0.45, 1.0)
		reach = maxf(reach * (1.0 - 0.6 * smoothstep(0.75, 1.0, f)), 3.0)
		var tx := x + int(r * lean)
		var y := base - r
		var tipx := tx + side * int(reach)
		var tipy := y - int(reach * rng.randf_range(-0.12, 0.3))
		P.line(im, Vector2(tx, y), Vector2(tipx, tipy), c.bark_dk)
		# sprays of needles along the bough, biggest at its end
		var n := maxi(int(reach / 6.0), 1)
		for k in n + 1:
			var t := float(k + 1) / (n + 1)
			var sx := int(lerpf(tx + side * 2, tipx, t))
			var sy := int(lerpf(y, tipy, t)) - 1
			var rx := maxi(int(3.0 + reach * 0.16 * t + rng.randf() * 2.0), 3)
			var ry := maxi(rx * 2 / 3, 2)
			sy += rng.randi_range(-1, 1)
			_ell(im, sx, sy + 1, rx, ry, c.needle_dk)
			_ell(im, sx, sy, rx, ry - 1, c.needle, sy)
			_ell(im, sx - 1, sy - 1, rx - 1, maxi(ry - 2, 0), c.needle_lit, sy - 1)
			_px(im, sx - rx / 2, sy - ry + 1, c.needle_hi)
			if rx > 4:
				_px(im, sx + 1, sy - ry + 1, c.needle_hi)
		side = -side
		r += rng.randi_range(2, 4)
	# the leader
	var topx := x + int(th * lean)
	_ell(im, topx, base - th + 2, 4, 3, c.needle_dk)
	_ell(im, topx, base - th + 1, 3, 2, c.needle)
	_ell(im, topx - 1, base - th, 2, 1, c.needle_lit)


## Sentinel Dome's Jeffrey pine: thrown almost flat by a century of wind,
## its trunk a slow curve and every bough streaming the same way.
static func _windswept(im: Image, x: int, base: int, th: int, c: Dictionary, rng: RandomNumberGenerator) -> void:
	var pts: Array[Vector2] = []
	for k in 13:
		var t := k / 12.0
		pts.append(Vector2(x + t * t * th * 1.25, base - sin(t * PI * 0.5) * th * 0.62))
	for k in pts.size() - 1:
		var wd := 4 if k < 4 else (3 if k < 8 else 2)
		P.line(im, pts[k], pts[k + 1], c.bark, wd)
		P.line(im, pts[k] + Vector2(-1, -1), pts[k + 1] + Vector2(-1, -1), c.bark_lit)
	# roots gripping the granite
	P.line(im, Vector2(x, base), Vector2(x - 7, base + 2), c.bark_dk, 2)
	P.line(im, Vector2(x + 2, base), Vector2(x + 9, base + 2), c.bark_dk, 2)
	for k in range(5, 13):
		var p := pts[k]
		var ln := th * rng.randf_range(0.3, 0.6) * (0.5 + (k - 5) / 14.0)
		var tip := p + Vector2(ln, -ln * rng.randf_range(0.05, 0.3))
		P.line(im, p, tip, c.bark_dk)
		for j in 3:
			var s_ := p.lerp(tip, (j + 1) / 3.0)
			var rx := rng.randi_range(4, 7)
			_ell(im, int(s_.x), int(s_.y), rx, 3, c.needle_dk)
			_ell(im, int(s_.x), int(s_.y) - 1, rx, 2, c.needle, int(s_.y) - 1)
			_ell(im, int(s_.x) - 1, int(s_.y) - 2, rx - 2, 1, c.needle_lit, int(s_.y) - 2)
			_px(im, int(s_.x) - rx / 2, int(s_.y) - 3, c.needle_hi)
	# a bare silver limb left standing
	P.line(im, pts[3], pts[3] + Vector2(-th * 0.18, -th * 0.4), c.snag)
	P.line(im, pts[3] + Vector2(-th * 0.1, -th * 0.22), pts[3] + Vector2(-th * 0.26, -th * 0.3), c.snag)


## A Sierra juniper: a thick, twisted cinnamon trunk, a silver dead spar,
## and a low dense crown the wind has pushed to one side.
static func _juniper(im: Image, x: int, base: int, th: int, c: Dictionary, rng: RandomNumberGenerator) -> void:
	var lean := 1 if rng.randf() < 0.5 else -1
	for r in th * 2 / 3:
		var wd := maxi(6 - r / 6, 2)
		var tx := x + int(sin(r * 0.22) * 2.0) + lean * r / 6
		im.fill_rect(Rect2i(tx - wd / 2, base - r, wd, 1), c.bark)
		_px(im, tx - wd / 2, base - r, c.bark_lit)
		_px(im, tx + wd / 2 - 1, base - r, c.bark_dk)
		if r % 4 == 1:
			_px(im, tx, base - r, c.bark_lit)
	var top := base - th * 2 / 3
	var cx := x + lean * th / 6
	# the dead spar
	P.line(im, Vector2(cx, top + 4), Vector2(cx - lean * th / 3, top - th / 4), c.snag)
	P.line(im, Vector2(cx - lean * th / 6, top - th / 10), Vector2(cx - lean * th / 2, top - th / 9), c.snag)
	for k in 5:
		var px_ := cx + lean * (k * th / 9) + rng.randi_range(-3, 3)
		var py := top - rng.randi_range(0, th / 4) + k
		var rx := rng.randi_range(th / 6, th / 4)
		_ell(im, px_ + 1, py + 1, rx, rx * 2 / 3, c.needle_dk)
		_ell(im, px_, py, rx - 1, rx * 2 / 3 - 1, c.needle)
		_ell(im, px_ - rx / 3, py - rx / 4, rx / 2, maxi(rx / 4, 1), c.needle_lit, py)
		_px(im, px_ - rx / 2, py - rx / 3, c.needle_hi)


## Whitebark pine at treeline: short, many-stemmed, its crown flagged
## downwind.
static func _whitebark(im: Image, x: int, base: int, th: int, c: Dictionary, rng: RandomNumberGenerator) -> void:
	for r in th * 3 / 5:
		im.fill_rect(Rect2i(x + r / 5, base - r, 2, 1), c.snag if r % 3 else c.bark)
	for k in 4:
		var px_ := x + th / 8 + k * th / 7 + rng.randi_range(-2, 2)
		var py := base - th * 3 / 5 - rng.randi_range(0, th / 3) + k * 2
		var rx := maxi(th / 4 - k, 3)
		_ell(im, px_ + 1, py + 1, rx, maxi(rx / 2, 2), c.needle_dk)
		_ell(im, px_, py, rx - 1, maxi(rx / 2 - 1, 1), c.needle)
		_ell(im, px_ - rx / 3, py - 1, maxi(rx / 2, 1), 1, c.needle_lit, py)


## A black oak: a dark forked trunk under a broad, lumpy crown; gold in fall.
static func _oak(im: Image, x: int, base: int, th: int, c: Dictionary, rng: RandomNumberGenerator, pal: Dictionary) -> void:
	var season: int = pal.get("season", SUMMER)
	var leaf: Color = c.bush
	var leaf_lit: Color = c.bush_lit
	var leaf_hi: Color = c.needle_hi
	if season == FALL:
		leaf = ClimbLandscape._lit(Color("c8802c"), pal, 0.12, 0.0)
		leaf_lit = ClimbLandscape._lit(Color("f0b83c"), pal, 0.25, 0.0)
		leaf_hi = ClimbLandscape._lit(Color("fbe07a"), pal, 0.3, 0.0)
	for r in th / 2:
		im.fill_rect(Rect2i(x - 2 + r / 12, base - r, 4 - r / 10, 1), c.bark_dk)
		_px(im, x - 2 + r / 12, base - r, c.bark)
	P.line(im, Vector2(x, base - th / 3), Vector2(x - th / 4, base - th * 2 / 3), c.bark_dk, 2)
	P.line(im, Vector2(x, base - th / 3), Vector2(x + th / 4, base - th * 3 / 5), c.bark_dk, 2)
	if season == WINTER:
		for k in 9:
			P.line(im, Vector2(x + rng.randi_range(-th / 4, th / 4), base - th * 3 / 5), Vector2(x + rng.randi_range(-th / 2, th / 2), base - th + rng.randi_range(0, th / 4)), c.bark_dk)
		return
	var puffs: Array[Vector3i] = []
	for k in 9:
		var u := rng.randf_range(-1.0, 1.0)
		var r := int(th * rng.randf_range(0.14, 0.22))
		puffs.append(Vector3i(x + int(u * th * 0.38), base - th * 2 / 3 - int((1.0 - u * u) * th * 0.24 * rng.randf()), r))
	for p: Vector3i in puffs:
		_ell(im, p.x + 1, p.y + 2, p.z + 1, p.z, c.needle_dk)
	for p: Vector3i in puffs:
		_ell(im, p.x, p.y, p.z, p.z - 1, leaf)
	for p: Vector3i in puffs:
		_ell(im, p.x - p.z / 3, p.y - p.z / 3, p.z * 2 / 3, p.z / 2, leaf_lit, p.y)
		_px(im, p.x - p.z / 2, p.y - p.z / 2, leaf_hi)
		_px(im, p.x - p.z / 4, p.y - p.z * 2 / 3, leaf_hi)


## Glacier Point's railing: iron posts and two pipes along the lip.
static func _railing(im: Image, c: Dictionary, tops: PackedInt32Array, width: int) -> void:
	for x in width:
		var y := tops[x]
		_px(im, x, y - 11, c.iron_lit)
		_px(im, x, y - 10, c.iron)
		_px(im, x, y - 6, c.iron)
		if x % 22 == 0:
			im.fill_rect(Rect2i(x, y - 12, 2, 13), c.iron)
			_px(im, x, y - 12, c.iron_lit)


## Tunnel View's wall: two courses of rough granite blocks along the lip.
static func _stone_wall(im: Image, c: Dictionary, tops: PackedInt32Array, width: int, rng: RandomNumberGenerator) -> void:
	var ramp: Array[Color] = c.ramp
	var x := 0
	while x < width:
		var bw := rng.randi_range(5, 9)
		var y := tops[mini(x + bw / 2, width - 1)]
		for course in 2:
			var by := y - 4 - course * 4
			var off := 3 if course == 1 else 0
			var tone := rng.randi_range(0, 2)
			im.fill_rect(Rect2i(x + off, by, bw - 1, 3), ramp[tone + 1])
			im.fill_rect(Rect2i(x + off, by, bw - 1, 1), ramp[tone])
			im.fill_rect(Rect2i(x + off + bw - 1, by, 1, 4), ramp[4])
			im.fill_rect(Rect2i(x + off, by + 3, bw, 1), ramp[4])
		im.fill_rect(Rect2i(x, y - 1, bw, 2), ramp[3])
		x += bw


## The top of O'Shaughnessy Dam: a concrete parapet with its lamp standards,
## and the curved face falling away below, streaked where the water runs.
static func _dam(im: Image, c: Dictionary, width: int, top: int, bottom: int, rng: RandomNumberGenerator) -> void:
	var conc: Color = c.concrete
	var dk: Color = c.concrete_dk
	im.fill_rect(Rect2i(0, top, width, bottom - top), conc.lerp(dk, 0.35))
	for y in range(top + 10, bottom, 3):
		var t := float(y - top) / (bottom - top)
		im.fill_rect(Rect2i(0, y, width, 3), conc.lerp(dk, 0.35).lerp((c.ramp as Array)[4], t * 0.8))
	# the parapet: a lit cap, a face, a shadow at its foot
	im.fill_rect(Rect2i(0, top - 9, width, 9), conc)
	im.fill_rect(Rect2i(0, top - 10, width, 2), conc.lightened(0.25))
	im.fill_rect(Rect2i(0, top - 1, width, 2), dk)
	for x in range(0, width, 26):
		im.fill_rect(Rect2i(x, top - 9, 1, 8), dk)
		im.fill_rect(Rect2i(x + 9, top - 6, 8, 3), conc.lerp(dk, 0.5))
	# lamp standards
	for x in range(60, width, 210):
		im.fill_rect(Rect2i(x, top - 34, 2, 25), c.iron)
		_px(im, x, top - 34, c.iron_lit)
		im.fill_rect(Rect2i(x - 2, top - 39, 6, 5), Color("f4e4a4"))
		im.fill_rect(Rect2i(x - 3, top - 40, 8, 1), c.iron)
		im.fill_rect(Rect2i(x - 1, top - 9, 4, 2), c.iron)
	# stains down the face
	for i in width / 12:
		var x := rng.randi_range(0, width - 1)
		var ln := rng.randi_range(20, 120)
		im.fill_rect(Rect2i(x, top + 4, 1, ln), dk.darkened(0.15) if i % 2 else conc)


## A fire lookout's catwalk: a plank rail on posts, the deck under it.
static func _catwalk(im: Image, c: Dictionary, width: int, top: int, bottom: int) -> void:
	var wood: Color = c.wood
	im.fill_rect(Rect2i(0, top, width, bottom - top), wood.darkened(0.45))
	for y in range(top, bottom, 6):
		im.fill_rect(Rect2i(0, y, width, 1), wood.darkened(0.6))
	im.fill_rect(Rect2i(0, top - 2, width, 3), wood)
	im.fill_rect(Rect2i(0, top - 2, width, 1), c.wood_lit)
	im.fill_rect(Rect2i(0, top - 16, width, 3), wood)
	im.fill_rect(Rect2i(0, top - 16, width, 1), c.wood_lit)
	im.fill_rect(Rect2i(0, top - 13, width, 1), wood.darkened(0.4))
	im.fill_rect(Rect2i(0, top - 9, width, 2), wood.darkened(0.15))
	for x in range(0, width, 34):
		im.fill_rect(Rect2i(x, top - 18, 3, 18), wood)
		im.fill_rect(Rect2i(x, top - 18, 1, 18), c.wood_lit)
		im.fill_rect(Rect2i(x + 2, top - 18, 1, 18), wood.darkened(0.4))
