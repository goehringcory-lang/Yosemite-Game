class_name ClimbVista
extends RefCounted
## The view past the climbing wall at full size: one painted pixel is one
## pixel of the 960x540 screen, the same grain as the wall, the climber and
## the world outside. The sky is ClimbVista's own; the far walls are
## ClimbLandscape's landmarks painted twice as large with VistaArt's finer
## rock, and the valley floor is VistaArt's (thousands of crowns round the
## meadows and the river). Plain Image work, safe on a worker thread.
##
## build() answers like ClimbLandscape.build: positions ("sink", "pad",
## "edge", the falls) are on the 480x270 menu grid, the pictures twice that.

const P := preload("res://scripts/climb/art/climb_paint.gd")
const SCREEN := Vector2i(960, 540)
## Room above the screen in each picture.
const PAD := 220
## How many flat bands the sky steps through, and the row the lowest stands on.
const BANDS := 16
const HORIZON := 372
## How far right the villages and their meadows move from where the painters
## put them, so they lie in the open beside the wall.
const FLOOR_X := 420


## [param pal] (ClimbSky.palette) for these painters, with the season's leaves
## and meadows.
static func palette(pal: Dictionary, season: int) -> Dictionary:
	return VistaArt.enrich(pal, season)


static func build(profile: Dictionary, pal: Dictionary, seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var alpine: bool = profile.get("alpine", profile.get("weather", "") == "alpine")
	var layers: Array[Dictionary] = []
	var falls: Array[Dictionary] = []
	var images: Array[Image] = []
	for l in 3:
		var im := P.make(SCREEN.x, SCREEN.y + 300 + PAD)
		_ridge(im, l, pal, rng, alpine)
		images.append(im)
	# The far crest first, so nearer landmarks stand in front of it.
	var specs: Array = profile.get("view", []).duplicate()
	var far := func(spec: Dictionary) -> bool: return spec.k in ["sierra_crest", "high_sierra"]
	for spec: Dictionary in specs.filter(far) + specs.filter(func(s: Dictionary) -> bool: return not far.call(s)):
		var info: Dictionary = ClimbLandscape.LANDMARKS.get(spec.k, {})
		if info.is_empty():
			continue
		var l := int(spec.get("l", 1))
		var into := 0 if far.call(spec) else l
		var shape := ClimbLandscape.shape_of(spec.k, profile.get("vantage", ""), false)
		for f: Dictionary in ClimbLandscape._paint_landmark(images[into], spec.k, info, int(spec.x) * 2, float(spec.get("s", 1.0)) * 2.0, l, into, pal, rng, {}, shape, base_of(l) + 20):
			falls.append({"x": f.x / 2.0, "y0": f.y0 / 2.0, "y1": f.y1 / 2.0, "layer": into})
	for l in 3:
		_haze(images[l], l, pal)
		layers.append({"image": images[l], "sink": ClimbLandscape.CLIMB_SINKS[l], "pad": PAD / 2})
	# The valley floor. VistaArt paints its far edge at VistaArt.TOP.
	var kind: String = profile.get("ground", "valley_forest")
	var ground := P.make(SCREEN.x, VistaArt.TOP + 460)
	VistaArt.floor(ground, "granite" if kind == "moraine" else kind, pal, rng, FLOOR_X, [], [])
	layers.append({"image": ground, "sink": ClimbLandscape.CLIMB_FLOOR_SINK, "pad": VistaArt.TOP / 2 - ClimbLandscape.FLOOR_TOP, "edge": VistaArt.TOP / 2})
	for layer in layers:
		_moonlight(layer.image, pal)
	return {"layers": layers, "falls": falls}


## By night the country goes blue under the moon, as the wall does.
static func _moonlight(im: Image, pal: Dictionary) -> void:
	var night := ClimbProps.night_amount(pal)
	if night <= 0.0 or not pal.night:
		return
	var over := P.make(im.get_width(), im.get_height())
	over.fill(Color(0.1, 0.14, 0.34, 0.42 * night))
	im.blend_rect_mask(over, im.duplicate() as Image, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i.ZERO)


## Where a layer's picture goes (its top, on the menu grid) at view
## [param height] 0..1: it slides down by its sink, a screen pixel at a time.
static func layer_y(layer: Dictionary, height: float) -> float:
	return snappedf(height * float(layer.sink), MiniArt.PX) - float(layer.pad)


## The row layer [param l]'s country stands on.
static func base_of(l: int) -> int:
	return ClimbLandscape.LAYER_BASE[l] * 2 + PAD


## The view from the wall as a small picture (108x61 on the menu grid).
static func postcard(sky_image: Image, layers: Array) -> Image:
	var frame := Rect2i(528, 170, 432, 244)
	var im := sky_image.get_region(frame)
	for layer: Dictionary in layers:
		if not layer.get("foreground", false):
			im.blend_rect(layer.image, Rect2i(frame.position + Vector2i(0, int(layer.pad) * 2), frame.size), Vector2i.ZERO)
	im.resize(frame.size.x / 2, frame.size.y / 2, Image.INTERPOLATE_LANCZOS)
	return im


# ---------------------------------------------------------------- the sky

## The sky: flat bands with a thin dithered seam, deep overhead and warm at
## the horizon, the sun in rings of its own light (or the moon and the stars)
## and small cumulus along the skyline.
static func sky(pal: Dictionary, seed_value: int) -> Image:
	var im := Image.create_empty(SCREEN.x, SCREEN.y, false, Image.FORMAT_RGBA8)
	var bands := band_colors(pal)
	var strip := Image.create_empty(4, SCREEN.y, false, Image.FORMAT_RGBA8)
	for y in SCREEN.y:
		for x in 4:
			strip.set_pixel(x, y, bands[_band(x, y)])
	for x in range(0, SCREEN.x, 4):
		im.blit_rect(strip, Rect2i(0, 0, 4, SCREEN.y), Vector2i(x, 0))
	var stars := ClimbSky.stars(pal)
	if stars > 0.02:
		# the Milky Way stands in the open sky beside the wall
		var open := Rect2i(480, 0, 480, HORIZON)
		var patch := im.get_region(open)
		NightSky.paint(patch, stars, 330, seed_value)
		im.blit_rect(patch, Rect2i(Vector2i.ZERO, open.size), open.position)
	var hour: float = pal.hour
	if pal.night:
		var moon := Vector2i(820, 92)
		_rings(im, moon, 60, bands, Color("d6f1ee"))
		VistaArt._disc(im, moon, 14, Color("eef6f2"), Color("bdc4c4"))
		for o: Vector3i in [Vector3i(-4, -4, 3), Vector3i(3, -6, 2), Vector3i(-6, 3, 2), Vector3i(4, 4, 3), Vector3i(0, 1, 1)]:
			VistaArt._ell(im, moon.x + o.x, moon.y + o.y, o.z, o.z - 1, Color("c2cccc"))
	else:
		var day_t := clampf((hour - 5.5) / 15.0, 0.0, 1.0)
		var sun := Vector2i(int(lerpf(880, 660, day_t)), int(300 - sin(day_t * PI) * 240))
		_rings(im, sun, 84, bands, pal.sun)
		VistaArt._disc(im, sun, 12, Color.WHITE.lerp(pal.sun, 0.5), pal.sun)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var cols: Array[Color] = []
	for c in VistaArt.cloud_cols(pal):
		cols.append(c.lerp(pal.low, 0.4))
	var x := rng.randi_range(560, 640)
	while x < SCREEN.x + 40:
		VistaArt._cumulus(im, x, HORIZON - rng.randi_range(40, 110), rng.randi_range(50, 110), rng.randi_range(12, 26), cols, rng)
		x += rng.randi_range(80, 210)
	return im


static func band_colors(pal: Dictionary) -> PackedColorArray:
	var out := PackedColorArray()
	var warm: Color = (pal.low as Color).lerp(pal.sun, 0.35)
	for i in BANDS:
		out.append(VistaArt._sky_col(pal, float(i) / (BANDS - 1), warm))
	return out


static func _band(x: int, y: int) -> int:
	var t := pow(clampf(float(y) / HORIZON, 0.0, 1.0), 1.15) * BANDS
	return clampi(int(t + (ClimbSky.BAYER[y & 3][x & 3] / 16.0 - 0.5) * 0.4), 0, BANDS - 1)


## Rings of light round the sun or the moon: each lifts the sky's own band a
## step toward [param col], with the same thin seam between them.
static func _rings(im: Image, at: Vector2i, r: int, bands: PackedColorArray, col: Color) -> void:
	var tones: Array[PackedColorArray] = []
	for k in 5:
		var row := PackedColorArray()
		for b in bands:
			row.append(b.lerp(col, 0.07 * k))
		tones.append(row)
	for y in range(maxi(at.y - r, 0), mini(at.y + r, SCREEN.y)):
		for x in range(maxi(at.x - r, 0), mini(at.x + r, SCREEN.x)):
			var d := 1.0 - Vector2(x - at.x, y - at.y).length() / r
			if d <= 0.0:
				continue
			var k := clampi(int(d * d * 7.0 + 0.6 + (ClimbSky.BAYER[y & 3][x & 3] / 16.0 - 0.5) * 0.4), 0, 4)
			if k > 0:
				im.set_pixel(x, y, tones[k][_band(x, y)])


# --------------------------------------------------------------- the ridges

## The country between the landmarks: forested ridges with bare granite
## showing through high up, or, in the high country, all granite and snow.
static func _ridge(im: Image, l: int, pal: Dictionary, rng: RandomNumberGenerator, alpine: bool) -> void:
	var c := ClimbLandscape._body(pal, l)
	var ramp: Array[Color] = c.ramp
	var w := im.get_width()
	var base := base_of(l) + 12
	var amp: float = [60.0, 44.0, 28.0][l]
	var f: float = [0.0055, 0.009, 0.014][l]
	var p1 := rng.randf() * TAU
	var p2 := rng.randf() * TAU
	var tops := PackedInt32Array()
	tops.resize(w)
	for x in w:
		var top := base - amp * (0.55 + 0.3 * sin(x * f + p1) + 0.18 * sin(x * f * 2.7 + p2) + 0.06 * sin(x * f * 6.3))
		tops[x] = int(top + P.smooth_noise(x * 0.09, l, 5) * 5.0) + (16 if l == 2 else 0)
	for x in w:
		var d := tops[maxi(x - 4, 0)] - tops[mini(x + 4, w - 1)]
		var t0 := 1.9 - clampf(d * 0.2, -1.0, 1.0) + (P.smooth_noise(x * 0.14, l, 5) - 0.5) * 1.2
		ClimbLandscape._band_col(im, x, tops[x], base + 24, t0, t0 + 0.9, ramp)
		im.fill_rect(Rect2i(x, base + 24, 1, im.get_height() - base - 24), ramp[3])
		im.set_pixel(x, tops[x], ramp[0] if d > 0 else ramp[1])
	if alpine:
		for x in w:
			var n := P.smooth_noise(x * 0.06, l, 71)
			if n > 0.6:
				im.fill_rect(Rect2i(x, tops[x] + 2 + int(P.smooth_noise(x * 0.05, 3.0, 9) * 8.0), 1, int((n - 0.6) * 18.0) + 1), c.snow)
		return
	var line := PackedInt32Array()
	line.resize(w)
	for x in w:
		line[x] = tops[x] + 4 + int(P.smooth_noise(x * 0.05, 9.0, l) * (14.0 + l * 4.0))
	ClimbLandscape._forest(im, 0, tops, line, base + 8, c, 5 + l * 2, rng)


## The air in front of each layer: it pales toward its foot in flat steps.
static func _haze(im: Image, l: int, pal: Dictionary) -> void:
	var base := base_of(l) + 20
	var reach: int = [200, 160, 110][l]
	var strength: float = [0.5, 0.32, 0.2][l]
	var haze := ClimbLandscape._haze(pal).lerp(pal.sun, 0.12 + 0.2 * float(pal.get("glow", 0.0)))
	var over := P.make(im.get_width(), im.get_height())
	const STEPS := 6
	for k in STEPS:
		var t := float(k + 1) / STEPS
		var y := base - reach + reach * k / STEPS
		over.fill_rect(Rect2i(0, y, im.get_width(), im.get_height() - y), Color(haze, strength * t * t))
	im.blend_rect_mask(over, im.duplicate() as Image, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i.ZERO)


# ------------------------------------------------------- among the trees

## The rows of trees round the foot of the climb, back to front: how far
## below the skyline they stand, how much air is in front of them, how far
## apart, and which of the park's trees they are.
const RANKS := [
	{"foot": 412, "haze": 0.4, "gap": 34, "trees": ["tree_red_fir_c", "tree_incense_cedar_c", "tree_white_fir_b", "tree_lodgepole_e"]},
	{"foot": 470, "haze": 0.2, "gap": 58, "trees": ["tree_incense_cedar_a", "tree_white_fir", "tree_ponderosa_c", "tree_red_fir_b", "tree_douglas_fir_b"]},
	{"foot": 560, "haze": 0.0, "gap": 96, "trees": ["tree_douglas_fir_a", "tree_ponderosa_a", "tree_incense_cedar_b", "tree_white_fir_c", "tree_jeffrey_a", "tree_sugar_pine_a"]},
]
const ALPINE_RANKS := [
	{"foot": 408, "haze": 0.36, "gap": 40, "trees": ["tree_lodgepole_sapling_1", "tree_lodgepole_e", "tree_lodgepole_sapling_2", "tree_whitebark"]},
	{"foot": 470, "haze": 0.18, "gap": 70, "trees": ["tree_lodgepole_a", "tree_lodgepole_d", "tree_hemlock_a", "tree_whitebark_c"]},
	{"foot": 556, "haze": 0.0, "gap": 130, "trees": ["tree_lodgepole_b", "tree_lodgepole_c", "tree_whitebark_b"]},
]


## The layer of trees you start among (on a moraine, boulders): it sinks out
## of sight as you climb. These are the park's own sprites, so this one is
## painted on the main thread. [param air] thins the haze between the rows: in
## front of the real view, whose woods are a deep green, little is wanted.
static func near_trees(kind: String, pal: Dictionary, seed_value: int, air := 1.0) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 3
	var im := P.make(SCREEN.x, SCREEN.y + 40)
	var w := im.get_width()
	var h := im.get_height()
	var stone := kind == "moraine"
	for rank: Dictionary in ALPINE_RANKS if kind in ["tuolumne", "moraine"] else RANKS:
		var haze: float = rank.haze * air
		var floor_col := ClimbProps._lit(Color("7c7c8e") if stone else Color("1d3f2b"), pal).lerp((pal.low as Color).lerp(pal.mid, 0.45), haze)
		for x in w:
			var y := int(rank.foot) - 14 + int(P.smooth_noise(x * 0.03, rank.gap, 3) * 12.0)
			im.fill_rect(Rect2i(x, y, 1, h - y), floor_col)
		var x := -rng.randi_range(0, 30)
		while x < w + 40:
			var piece: String = rank.trees[rng.randi_range(0, rank.trees.size() - 1)]
			if stone:
				piece = ["rock_granite_a", "rock_granite_b", "rock_granite_c"][rng.randi_range(0, 2)]
			MiniArt.stamp(im, ClimbGround.path_of(piece), x, int(rank.foot) + rng.randi_range(-8, 8), pal, haze, rng.randf() < 0.5)
			x += int(rank.gap * rng.randf_range(0.6, 1.4))
	return {"image": im, "sink": ClimbLandscape.CLIMB_TREES_SINK, "pad": 0, "foreground": true}
