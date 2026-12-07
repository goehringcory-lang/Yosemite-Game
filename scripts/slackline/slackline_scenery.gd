class_name SlacklineScenery
extends RefCounted
## What stands behind and around a slackline, for every place the game lets you
## walk one: Camp 4's three lines and your own line rigged between two trees
## anywhere in the park (TravelSlackline). Each area gets its true setting from
## data/slackline/scenery.json (tools/slackline/make_scenery.py writes it): the
## skyline you would really see there (ClimbLandscape landmarks), a terrain
## (which trees, which ground, a lake or river) and the season and the hour.
##
## It is painted in layers that SlacklineMinigame slides against each other a
## few pixels as the walker crosses, so the clearing has depth: three skyline
## layers, a hazy far treeline (with the lake or river in front of it), the
## nearer woods, the ground the line stands on, and a foreground of grass,
## ferns or reeds drawn over the walker. SlacklineLife adds what moves.

const P := preload("res://scripts/climb/art/climb_paint.gd")
const ART := preload("res://scripts/slackline/slackline_art.gd")
const DATA_PATH := "res://data/slackline/scenery.json"
## Pixels every layer carries past each screen edge so it can slide.
const MARGIN := 24
const WIDE := 480 + MARGIN * 2
const SCREEN := Vector2i(480, 270)
const GROUND_Y := 232
## How far each layer slides across the walk, as a share of MARGIN (negative:
## nearer than the line, so it slides the other way).
const PARALLAX := {"far0": 0.1, "far1": 0.2, "far2": 0.32, "back": 0.5, "mid": 0.8, "front": -1.0}
const DARK := Color("2a1b14")

static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(DATA_PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(f.get_as_text()) if f else null
		_data = parsed if parsed is Dictionary else {"terrains": {}, "regions": {}}
	return _data


## The setting for [param region_id] ("" is Camp 4): {"region", "terrain", "view"}.
## An area the data doesn't know gets the terrain of its height.
static func profile_for(region_id := "", hub_id := "") -> Dictionary:
	var d := data()
	var rid := region_id if region_id != "" else "yosemite_village"
	var entry: Dictionary = d.get("regions", {}).get(rid, {})
	var tid: String = entry.get("terrain", "")
	if tid == "":
		tid = {"foothill": "foothill", "valley": "valley_forest", "montane": "montane_fir", "subalpine": "subalpine"}[Climate.zone(region_id, hub_id)]
	var terrains: Dictionary = d.get("terrains", {})
	var terrain: Dictionary = (terrains.get(tid, terrains.get("valley_forest", {})) as Dictionary).duplicate(true)
	terrain["id"] = tid
	return {"region": rid, "terrain": terrain, "view": entry.get("view", [])}


# ---------------------------------------------------------------- the build

## Everything painted for [param prof] (see [method profile_for]) at [param pal]
## (a ClimbSky palette). [param camp] adds Camp 4's tents, fire and boulder.
## Returns {"sky": texture, "layers": [{"tex", "par"}] drawn behind the line's
## trees, "front": {"tex", "par"}, "water": Rect2 (or empty) of the lake/river
## band in screen pixels, "horizon"}.
static func build(pal: Dictionary, prof: Dictionary, seed_value: int, camp := false, snow := 0.0) -> Dictionary:
	var t: Dictionary = prof.terrain
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var open: float = t.get("open", 0.2)
	var season := GameClock.season
	var water: String = t.get("water", "none")
	var hz := int(lerpf(206.0, 190.0, open))
	var sky := ClimbSky.sky(pal)
	var out := {"sky": ImageTexture.create_from_image(sky), "layers": [], "water": Rect2(), "horizon": hz}
	# the skyline, three depths
	var land := ClimbLandscape.build({"view": _shifted(prof.view)}, pal, seed_value, WIDE)
	var far: Array[Image] = []
	for i in 3:
		var layer: Dictionary = land.layers[i]
		var src: Image = layer.image
		var im := P.make(WIDE, SCREEN.y)
		im.blend_rect(src, Rect2i(0, 0, src.get_width(), src.get_height()), Vector2i(0, -int(layer.pad) - 40))
		far.append(im)
	# the far woods, hazed, with the lake or river in front of them
	var back := P.make(WIDE, SCREEN.y)
	_far_woods(back, pal, rng, t, hz, season, snow)
	var shore := hz
	if water != "none":
		var band := Vector2i(hz + 1, hz + (24 if water == "lake" else 15))
		_water(back, far, sky, pal, band, water == "lake", rng)
		out["water"] = Rect2(MARGIN + 6, band.x, 480 - 12, band.y - band.x)
		shore = band.y
	var mid := P.make(WIDE, SCREEN.y)
	_field(mid, pal, rng, t, shore, season, snow)
	_near_woods(mid, pal, rng, t, season, snow)
	for i in 3:
		out.layers.append({"tex": ImageTexture.create_from_image(far[i]), "par": PARALLAX["far%d" % i]})
	out.layers.append({"tex": ImageTexture.create_from_image(back), "par": PARALLAX.back})
	out.layers.append({"tex": ImageTexture.create_from_image(mid), "par": PARALLAX.mid})
	var ground := P.make(SCREEN.x, SCREEN.y)
	_ground(ground, pal, rng, t, season, snow)
	if camp:
		_camp(ground, pal, rng)
	out.layers.append({"tex": ImageTexture.create_from_image(ground), "par": 0.0})
	var front := P.make(WIDE, SCREEN.y)
	_foreground(front, pal, rng, t, season, snow)
	out["front"] = {"tex": ImageTexture.create_from_image(front), "par": PARALLAX.front}
	return out


## The view's landmark positions moved over by the margin.
static func _shifted(view: Array) -> Array:
	var out: Array = []
	for spec: Dictionary in view:
		var s := spec.duplicate()
		s["x"] = int(spec.x) + MARGIN
		if spec.k in ["sierra_crest", "high_sierra"]:
			s["x"] = WIDE / 2
		out.append(s)
	return out


static func _tint(pal: Dictionary, mult: Color) -> Dictionary:
	var out := pal.duplicate()
	var base: Color = pal.get("tint", Color.WHITE)
	out["tint"] = Color(base.r * mult.r, base.g * mult.g, base.b * mult.b)
	return out


static func _haze_color(pal: Dictionary) -> Color:
	return (pal.low as Color).lerp(pal.mid, 0.45)


## Lays [param col] at [param amount] over the pixels of [param im] inside
## [param r] that already have something on them.
static func _haze_over(im: Image, r: Rect2i, col: Color, amount: float) -> void:
	var rr := r.intersection(Rect2i(Vector2i.ZERO, im.get_size()))
	for y in range(rr.position.y, rr.end.y):
		for x in range(rr.position.x, rr.end.x):
			var c := im.get_pixel(x, y)
			if c.a > 0.5:
				im.set_pixel(x, y, c.lerp(col, amount))


static func _pick(weights: Dictionary, rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for k: String in weights:
		total += float(weights[k])
	var r := rng.randf() * total
	for k: String in weights:
		r -= float(weights[k])
		if r <= 0.0:
			return k
	return weights.keys()[0]


# ---------------------------------------------------------------- the trees

## One tree, base at ([param x], [param y]), [param h] pixels tall.
static func plant_tree(im: Image, sp: String, x: int, y: int, h: int, rng: RandomNumberGenerator, pal: Dictionary, season: int, snow: float) -> void:
	var snowy := snow > 0.2
	match sp:
		"ponderosa":
			ClimbProps.pine(im, x, y, h, rng, _tint(pal, Color(1.06, 1.0, 0.82)), snowy)
		"jeffrey":
			ClimbProps.pine(im, x, y, h, rng, _tint(pal, Color(0.96, 1.02, 0.92)), snowy)
		"cedar":
			ClimbProps.pine(im, x, y, int(h * 0.92), rng, _tint(pal, Color(0.82, 0.98, 0.74)), snowy)
		"fir":
			ClimbProps.pine(im, x, y, int(h * 1.05), rng, _tint(pal, Color(0.8, 1.0, 1.12)), snowy)
		"hemlock":
			ClimbProps.pine(im, x, y, int(h * 0.8), rng, _tint(pal, Color(0.78, 1.0, 1.02)), snowy)
		"lodgepole":
			ClimbProps.lodgepole(im, x, y, h, rng, pal)
		"whitebark", "juniper":
			ClimbProps.gnarled(im, x, y, maxi(h / 2, 8), rng, _tint(pal, Color(0.9, 1.0, 1.0)))
		"graypine":
			ClimbProps.gnarled(im, x, y, maxi(h * 6 / 10, 8), rng, _tint(pal, Color(0.82, 0.98, 1.0)))
		"sequoia":
			_sequoia(im, x, y, h, rng, pal)
		"aspen":
			_aspen(im, x, y, h, rng, pal, season)
		"oak", "cottonwood":
			_broadleaf(im, sp, x, y, int(h * 0.55), rng, pal, season)
		_:
			ClimbProps.pine(im, x, y, h, rng, pal, snowy)


## The leaves' tint for the season (broadleaves go gold in fall).
static func _leaf_pal(pal: Dictionary, sp: String, season: int) -> Dictionary:
	if season == GameClock.Season.FALL:
		return _tint(pal, Color(1.85, 1.05, 0.38) if sp != "cottonwood" else Color(1.7, 1.25, 0.45))
	if sp == "cottonwood":
		return _tint(pal, Color(1.05, 1.18, 0.7))
	if sp == "aspen":
		return _tint(pal, Color(1.1, 1.22, 0.72))
	return pal


static func _broadleaf(im: Image, sp: String, x: int, y: int, h: int, rng: RandomNumberGenerator, pal: Dictionary, season: int) -> void:
	if season == GameClock.Season.WINTER:
		_bare(im, x, y, h, rng, pal)
		return
	_leafy(im, x, y, int(h * (1.1 if sp == "cottonwood" else 1.0)), rng, _leaf_pal(pal, sp, season), sp == "cottonwood")


## A broadleaf crown built from many small leaf clumps: a dark mass behind,
## lit clumps toward the upper left, limbs showing through the gaps.
static func _leafy(im: Image, x: int, y: int, h: int, rng: RandomNumberGenerator, pal: Dictionary, tall: bool) -> void:
	var g := ClimbProps._ramp(ClimbProps.OAK, pal)
	var bark := ClimbProps._lit(Color("4a3a30"), pal)
	var bark_l := ClimbProps._lit(Color("7a6656"), pal)
	var th := maxi(h * 2 / 5, 6)
	var cy := y - h * (0.62 if not tall else 0.66)
	var rx := h * (0.44 if not tall else 0.34)
	var ry := h * 0.32
	P.rect(im, x - 2, y - th, 4, th, bark)
	P.vline(im, x - 2, y - th, th, bark_l)
	P.rect(im, x - 3, y - 2, 6, 2, bark)
	for side in [-1, 1]:
		P.line(im, Vector2(x, y - th), Vector2(x + side * rx * 0.5, cy + ry * 0.2), bark, 2)
	var n := int(h * 1.1)
	for i in n:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf())
		P.blob(im, int(x + cos(a) * d * rx), int(cy + sin(a) * d * ry), rng.randi_range(3, 5), g[0], rng, 3)
	for i in n:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * 0.85
		var px := x + cos(a) * d * rx
		var py := cy + sin(a) * d * ry
		# lit from the upper left
		var lit := clampf(0.5 - (cos(a) + sin(a)) * d * 0.35, 0.0, 1.0)
		P.blob(im, int(px), int(py) - 1, rng.randi_range(2, 4), g[2] if lit > 0.55 else g[1], rng, 3)
	for i in int(h * 0.5):
		var a := rng.randf_range(PI, 1.75 * PI)
		var d := rng.randf_range(0.55, 0.95)
		P.px(im, int(x + cos(a) * d * rx), int(cy + sin(a) * d * ry), g[3])
	# limbs through the gaps low in the crown
	for k in 3:
		var lx := x + rng.randi_range(-int(rx * 0.6), int(rx * 0.6))
		P.vline(im, lx, int(cy + ry * 0.3), rng.randi_range(2, 4), bark)


## A bare winter tree: trunk and forked twigs.
static func _bare(im: Image, x: int, y: int, h: int, rng: RandomNumberGenerator, pal: Dictionary) -> void:
	var bark := ClimbProps._lit(Color("5a4636"), pal)
	var hi := bark.lightened(0.2)
	var th := h * 2 / 5
	P.rect(im, x - 1, y - th, 3, th, bark)
	P.vline(im, x - 1, y - th, th, hi)
	var tips: Array[Vector2] = []
	for i in 6:
		var a := -PI / 2.0 + (i - 2.5) * 0.42 + rng.randf_range(-0.1, 0.1)
		var len := h * rng.randf_range(0.42, 0.62)
		var from := Vector2(x, y - th + rng.randi_range(0, 4))
		var to := from + Vector2(cos(a), sin(a)) * len
		P.line(im, from, to, bark if i % 2 == 0 else hi, 1)
		tips.append(to)
	for tip in tips:
		for k in 3:
			var a := -PI / 2.0 + rng.randf_range(-1.1, 1.1)
			P.line(im, tip - Vector2(cos(a), sin(a)) * 3.0, tip + Vector2(cos(a), sin(a)) * 4.0, bark, 1)


## A quaking aspen: slim white trunk with dark scars and a crown of small round
## leaf clusters.
static func _aspen(im: Image, x: int, y: int, h: int, rng: RandomNumberGenerator, pal: Dictionary, season: int) -> void:
	var white := ClimbProps._lit(Color("e8e4d4"), pal)
	var shade := ClimbProps._lit(Color("a8a898"), pal)
	var scar := ClimbProps._lit(Color("3a342c"), pal)
	var th := int(h * 0.7)
	P.rect(im, x - 1, y - th, 3, th, white)
	P.vline(im, x + 1, y - th, th, shade)
	for k in range(4, th, 5):
		P.rect(im, x - 1, y - k, rng.randi_range(1, 2), 1, scar)
	if season == GameClock.Season.WINTER:
		_bare(im, x, y, h, rng, pal)
		return
	var g := ClimbProps._ramp(ClimbProps.OAK, _leaf_pal(pal, "aspen", season))
	for i in 9:
		var cx := x + rng.randi_range(-int(h * 0.2), int(h * 0.2))
		var cy := y - int(h * 0.55) - rng.randi_range(0, int(h * 0.4))
		var r := rng.randf_range(3.0, 5.5)
		P.ellipse(im, cx, cy, r + 0.8, r * 0.9 + 0.8, g[0])
		P.ellipse(im, cx, cy, r, r * 0.9, g[2])
		P.ellipse(im, cx - r * 0.3, cy - r * 0.3, r * 0.45, r * 0.35, g[3])


## A giant sequoia: a huge fluted red trunk, the crown above the picture.
static func _sequoia(im: Image, x: int, y: int, h: int, rng: RandomNumberGenerator, pal: Dictionary) -> void:
	var w := clampi(int(h * 0.12), 6, 17)
	var base := ClimbProps._lit(Color("744630"), pal)
	var lit := ClimbProps._lit(Color("a06a48"), pal)
	var dark := ClimbProps._lit(Color("3a2418"), pal)
	var top := maxi(y - h, 0)
	P.rect(im, x - w / 2 - 1, top, w + 2, y - top + 1, DARK)
	for xx in w:
		var u := float(xx) / float(w - 1)
		var col := lit.lerp(base, clampf(u * 1.5, 0.0, 1.0)).lerp(dark, clampf(u - 0.6, 0.0, 1.0) * 1.2)
		P.rect(im, x - w / 2 + xx, top, 1, y - top, col)
	for k in maxi(w / 3, 2):
		var fx := x - w / 2 + 1 + rng.randi_range(0, w - 2)
		for yy in range(top, y, 3):
			if rng.randf() < 0.75:
				P.px(im, fx, yy, dark)
	P.rect(im, x - w / 2 - 2, y - 4, w + 4, 4, dark)
	P.rect(im, x - w / 2 - 1, y - 4, w + 2, 3, base)
	P.rect(im, x - w / 2 - 1, y - 4, 2, 3, lit)
	if y - h > 4:
		var g := ClimbProps._ramp(ClimbProps.PINE, pal)
		P.ellipse(im, x, y - h + 2, w * 0.9, 4, g[0])
		P.ellipse(im, x - 1, y - h + 1, w * 0.7, 3, g[1])


# ---------------------------------------------------------------- the woods

## The far treeline, hazed into the distance, and for dense woods a dark floor
## with trunks going back into it.
static func _far_woods(im: Image, pal: Dictionary, rng: RandomNumberGenerator, t: Dictionary, hz: int, season: int, snow: float) -> void:
	var open: float = t.get("open", 0.2)
	var trees: Dictionary = t.get("trees", {"ponderosa": 1})
	var lo := int(lerpf(70.0, 26.0, open))
	var hi := int(lerpf(104.0, 46.0, open))
	var x := -4
	while x < WIDE + 8:
		var sp := _pick(trees, rng)
		var h := rng.randi_range(lo, hi)
		if sp == "sequoia":
			h = rng.randi_range(150, 230)
		plant_tree(im, sp, x, hz + rng.randi_range(-3, 3), h, rng, pal, season, snow)
		x += 17 + rng.randi_range(-6, 6)
	_haze_over(im, Rect2i(0, 0, WIDE, hz + 6), _haze_color(pal), 0.2 + open * 0.05)
	var dense := 1.0 - open
	if dense > 0.3:
		var floor_dk := ClimbProps._lit(Color("1d3326"), pal)
		var floor_md := ClimbProps._lit(Color("2c4a30"), pal)
		if snow > 0.3:
			floor_dk = ClimbProps._lit(Color("5a6e88"), pal)
			floor_md = ClimbProps._lit(Color("8aa0b8"), pal)
		for y in range(hz, GROUND_Y):
			var tt := float(y - hz) / float(GROUND_Y - hz)
			for xx in WIDE:
				if tt > 0.2 or P.dither(xx, y, tt * 5.0):
					im.set_pixel(xx, y, floor_dk if tt > 0.5 else floor_md)
		for i in int(40.0 * dense):
			var tx := rng.randi_range(0, WIDE - 2)
			var top := GROUND_Y - rng.randi_range(26, 44)
			P.rect(im, tx, top, 2, GROUND_Y - top, ClimbProps._lit(Color("47301f"), pal).lerp(floor_dk, 0.4))


## The lake or river between the far woods and you, mirroring what is across
## it (the sky, the skyline, the treeline), rippled.
static func _water(back: Image, far: Array[Image], sky: Image, pal: Dictionary, band: Vector2i, lake: bool, rng: RandomNumberGenerator) -> void:
	var comp := P.make(WIDE, SCREEN.y)
	comp.blit_rect(sky, Rect2i(0, 0, 480, SCREEN.y), Vector2i(MARGIN, 0))
	for im in far:
		comp.blend_rect(im, Rect2i(0, 0, WIDE, SCREEN.y), Vector2i.ZERO)
	comp.blend_rect(back, Rect2i(0, 0, WIDE, SCREEN.y), Vector2i.ZERO)
	var base := ClimbProps._lit(Color("5aa6c8"), pal).lerp(pal.low, 0.18)
	var deep := ClimbProps._lit(Color("2c6c8c"), pal)
	for y in range(band.x, band.y):
		var t := float(y - band.x) / float(maxi(band.y - band.x - 1, 1))
		for x in WIDE:
			var wob := int(round(sin(float(y) * 1.7 + x * 0.05) * (1.0 + t * 1.5)))
			var src_y := clampi(2 * band.x - y + 1, 0, SCREEN.y - 1)
			var r := comp.get_pixel(clampi(x + wob, 0, WIDE - 1), src_y)
			var col := base.lerp(deep, t)
			if r.a > 0.3:
				col = col.lerp(r, clampf(0.5 - t * 0.3, 0.12, 0.5))
			if (y + x / 9) % 5 == 0 and P.noise(x / 3, y, 7) > 0.55:
				col = col.lightened(0.14)
			back.set_pixel(x, y, col)
	for x in WIDE:
		var wob2 := int(P.noise(x / 2, 3, 5) * 2.0)
		P.px(back, x, band.x, ClimbProps._lit(Color("1d3326"), pal))
		P.px(back, x, band.y - 1 - wob2, ClimbProps._lit(Color("8c8068"), pal))
		P.px(back, x, band.y - wob2, ClimbProps._lit(Color("6a6050"), pal))
	if not lake:
		for i in 26:
			P.ellipse(back, rng.randi_range(0, WIDE - 4), band.x + rng.randi_range(-1, 1), rng.randf_range(2.0, 4.0), 1.5, ClimbProps._lit(Color("8c8068"), pal))


## The open ground between the far woods and the clearing: a meadow's grass,
## dry golden grass, ferns under sequoias, or the shore, painted so it deepens
## toward you.
static func _field(im: Image, pal: Dictionary, rng: RandomNumberGenerator, t: Dictionary, from_y: int, season: int, snow: float) -> void:
	var open: float = t.get("open", 0.2)
	var kind: String = t.get("ground", "duff")
	if open < 0.3 and kind != "fern":
		return
	var cols := _field_colors(kind, pal, season, snow)
	for y in range(from_y, GROUND_Y + 2):
		var depth := float(y - from_y) / float(maxi(GROUND_Y - from_y, 1))
		for x in WIDE:
			var n := P.smooth_noise(x * 0.04, y * 0.18, 21)
			var v := 0.6 + depth * 1.9 + (n - 0.5) * 1.3
			var k := clampi(int(v + (P.BAYER[y % 4][x % 4] / 16.0 - 0.5) * 0.9), 0, 3)
			im.set_pixel(x, y, cols[k])
	_haze_over(im, Rect2i(0, from_y, WIDE, 5), _haze_color(pal), 0.25)
	for i in int(160.0 * (0.4 + open)):
		var depth := pow(rng.randf(), 1.6)
		var y := from_y + 2 + int(depth * float(GROUND_Y - from_y - 3))
		_tuft(im, rng.randi_range(0, WIDE - 1), y, 1 + int(depth * 3.0), kind, pal, rng, season, snow)


static func _field_colors(kind: String, pal: Dictionary, season: int, snow: float) -> Array[Color]:
	var hexes: Array = ["2a4a24", "3e6a2e", "5a8a3a", "84b04e"]
	match kind:
		"dry":
			hexes = ["7a6040", "a08850", "c8aa68", "e8cf88"]
		"granite":
			hexes = ["4a5a38", "6a7a4a", "8a9468", "a8aa88"]
		"gravel":
			hexes = ["3e6a2e", "5a8a3a", "84b04e", "a4c868"]
		"fern":
			hexes = ["1d3326", "2c4a30", "3e6a38", "5a8a46"]
		"duff":
			hexes = ["2c4a30", "3e6a38", "5a8a46", "6aa050"]
	if season == GameClock.Season.FALL and kind in ["meadow", "gravel", "granite"]:
		hexes = ["6a5a30", "9a8040", "c8a458", "e8cf88"]
	if snow > 0.3:
		hexes = ["8aa0b8", "aec0d4", "d8e4ee", "f4f8fc"]
	var out: Array[Color] = []
	for hx: String in hexes:
		out.append(ClimbProps._lit(Color(hx), pal))
	out.reverse()
	return out


static func _tuft(im: Image, x: int, y: int, size: int, kind: String, pal: Dictionary, rng: RandomNumberGenerator, season: int, snow: float) -> void:
	if snow > 0.3:
		if rng.randf() < 0.6:
			P.rect(im, x - size, y, size * 2 + 1, 1, ClimbProps._lit(Color("c4d4e4"), pal))
		return
	var dry := kind == "dry" or season == GameClock.Season.FALL
	var base := ClimbProps._lit(Color("b0925f") if dry else Color("5c8f3c"), pal)
	var tip := ClimbProps._lit(Color("ffd48a") if dry else Color("84b04a"), pal)
	for k in size + 1:
		P.px(im, x + rng.randi_range(-size, size), y - rng.randi_range(0, size + 1), base if k % 2 == 0 else tip)
	if season in [GameClock.Season.SPRING, GameClock.Season.SUMMER] and kind in ["meadow", "granite", "gravel"] and rng.randf() < 0.3:
		var cols := ["d9772a", "d8a63b", "6f5aa6", "f5eee0", "b3362b"]
		P.px(im, x, y - size - 1, ClimbProps._lit(Color(cols[rng.randi() % cols.size()]), pal))


## The nearer woods: bigger trees (or, in open country, a few scattered ones
## with shrubs and rocks).
static func _near_woods(im: Image, pal: Dictionary, rng: RandomNumberGenerator, t: Dictionary, season: int, snow: float) -> void:
	var open: float = t.get("open", 0.2)
	var trees: Dictionary = t.get("trees", {"ponderosa": 1})
	var lo := int(lerpf(84.0, 42.0, open))
	var hi := int(lerpf(120.0, 70.0, open))
	var step := int(lerpf(38.0, 120.0, open))
	var x := rng.randi_range(-6, 12)
	while x < WIDE + 12:
		var sp := _pick(trees, rng)
		var h := rng.randi_range(lo, hi)
		if sp == "sequoia":
			h = rng.randi_range(190, 260)
		plant_tree(im, sp, x, GROUND_Y - 5 + rng.randi_range(-2, 1), h, rng, pal, season, snow)
		if open > 0.5 and rng.randf() < 0.7:
			ClimbProps.shrub(im, x + rng.randi_range(-18, 18), GROUND_Y - 1, rng.randi_range(4, 7), rng, _tint(pal, Color(1.0, 1.0, 0.9)), rng.randf() < 0.3)
		x += step + rng.randi_range(-int(step * 0.3), int(step * 0.3))
	var rc := ClimbRock.colors("apron", pal)
	for k in int(2.0 + open * 5.0):
		ClimbProps.boulder(im, rng.randi_range(0, WIDE - 1), GROUND_Y + rng.randi_range(-2, 3), rng.randf_range(4, 9), rng.randf_range(3, 5), rc, rng, rng.randf() < 0.5)


# ---------------------------------------------------------------- the ground

static func _ground_colors(kind: String, pal: Dictionary, season: int, snow: float) -> Array[Color]:
	var hexes: Array = ["3a3224", "5a4c34", "7a6a46", "9c8a5c"]
	match kind:
		"meadow":
			hexes = ["2a4a24", "3e6a2e", "5a8a3a", "84b04e"]
			if season == GameClock.Season.FALL:
				hexes = ["5a4a2a", "7a6a3a", "a08850", "c8aa68"]
		"granite":
			hexes = ["6a6470", "8c8590", "b4aaa2", "d8ccb8"]
		"gravel":
			hexes = ["5a4c3c", "7a6a52", "a08e6c", "c8b68c"]
		"dry":
			hexes = ["6a5030", "8a7040", "b09858", "d4bc78"]
		"fern":
			hexes = ["1d3326", "3a3224", "4a5a38", "6a7a4a"]
	if snow > 0.3:
		hexes = ["8aa0b8", "aec0d4", "d8e4ee", "f4f8fc"]
	var out: Array[Color] = []
	for hx: String in hexes:
		out.append(ClimbProps._lit(Color(hx), pal))
	return out


## The clearing floor, with a worn path along the line.
static func _ground(im: Image, pal: Dictionary, rng: RandomNumberGenerator, t: Dictionary, season: int, snow: float) -> void:
	var kind: String = t.get("ground", "duff")
	var cols := _ground_colors(kind, pal, season, snow)
	var h := SCREEN.y - GROUND_Y
	for y in h:
		var tt := float(y) / h
		for x in SCREEN.x:
			var v := 1.6 + tt * 0.9 + (P.smooth_noise(x * 0.07, y * 0.3, 11) - 0.5) * 1.1
			if kind == "granite":
				v = 1.8 + tt * 0.6 + (P.smooth_noise(x * 0.03, y * 0.12, 13) - 0.5) * 1.6
			if y > 12 and y < 22 and kind not in ["granite", "gravel"]:
				v += 0.6
			var k := clampi(int(v + (P.BAYER[y % 4][x % 4] / 16.0 - 0.5) * 0.8), 0, 3)
			im.set_pixel(x, GROUND_Y + y, cols[3 - k])
	P.rect(im, 0, GROUND_Y, SCREEN.x, 1, cols[0])
	match kind:
		"granite":
			for i in 16:
				var cx := rng.randi_range(0, SCREEN.x)
				var cy := GROUND_Y + rng.randi_range(3, h - 3)
				for j in rng.randi_range(14, 40):
					cx += rng.randi_range(-1, 3)
					cy += rng.randi_range(-1, 1)
					P.px(im, cx, cy, cols[0])
			for i in 40:
				P.px(im, rng.randi_range(0, SCREEN.x - 1), rng.randi_range(GROUND_Y + 2, SCREEN.y - 1), ClimbProps._lit(Color("c8d890") if snow < 0.3 else Color("ffffff"), pal))
		"gravel":
			for i in 90:
				var sx := rng.randi_range(2, SCREEN.x - 3)
				var sy := rng.randi_range(GROUND_Y + 2, SCREEN.y - 2)
				P.ellipse(im, sx, sy, rng.randf_range(1.2, 3.0), 1.2, cols[rng.randi_range(0, 1)])
				P.px(im, sx - 1, sy - 1, cols[3])
		_:
			for i in 220:
				P.rect(im, rng.randi_range(0, SCREEN.x - 3), rng.randi_range(GROUND_Y + 2, SCREEN.y - 1), rng.randi_range(2, 3), 1, cols[rng.randi_range(0, 1)])
			if kind in ["duff", "fern"] and snow < 0.3:
				for i in 9:
					var x := rng.randi_range(4, SCREEN.x - 6)
					var y := rng.randi_range(GROUND_Y + 4, SCREEN.y - 4)
					P.rect(im, x, y, 3, 2, ClimbProps._lit(Color("6b4829"), pal))
					P.px(im, x, y, ClimbProps._lit(Color("92693d"), pal))
	if snow > 0.3:
		ClimbProps.grass_row(im, 0, SCREEN.x, GROUND_Y + 1, rng, _tint(pal, Color(0.9, 0.9, 1.1)), 9, true, 2)
	else:
		var tall := kind in ["meadow", "dry"]
		ClimbProps.grass_row(im, 0, SCREEN.x, GROUND_Y + 1, rng, pal, 5 if tall else 6, kind == "dry" or season == GameClock.Season.FALL, 4 if tall else 2)


## Camp 4's boulder, tents, picnic table, fire ring and crash pads on [param im].
static func _camp(im: Image, pal: Dictionary, rng: RandomNumberGenerator) -> void:
	var rc := ClimbRock.colors("apron", pal)
	ART._big_boulder(im, 92, GROUND_Y + 4, rc, pal, rng)
	ClimbProps.boulder(im, 30, GROUND_Y + 8, 16, 9, rc, rng, true)
	ClimbProps.boulder(im, 148, GROUND_Y + 10, 9, 6, rc, rng, false)
	ClimbProps.boulder(im, 430, GROUND_Y + 6, 12, 7, rc, rng, true)
	ClimbProps.dome_tent(im, 318, GROUND_Y + 2, 34, 20, Color("d9772a"), pal)
	ClimbProps.ridge_tent(im, 360, GROUND_Y + 4, 30, 18, Color("bdb8ae"), pal)
	ClimbProps.dome_tent(im, 268, GROUND_Y + 6, 26, 15, Color("6f5aa6"), pal)
	ClimbProps.picnic_table(im, 222, GROUND_Y + 8, 28, pal)
	ART._fire_ring(im, int(ART.FIRE.x), int(ART.FIRE.y), pal, rc)
	ClimbProps.log_pile(im, 182, GROUND_Y + 18, 14, pal)
	ClimbProps.log_pile(im, 186, GROUND_Y + 14, 12, pal)
	P.rect(im, 118, GROUND_Y - 6, 14, 12, DARK)
	P.rect(im, 119, GROUND_Y - 5, 12, 10, ClimbProps._lit(Color("b3362b"), pal))
	P.rect(im, 119, GROUND_Y - 5, 12, 1, ClimbProps._lit(Color("d9772a"), pal))
	P.rect(im, 64, GROUND_Y - 2, 12, 9, DARK)
	P.rect(im, 65, GROUND_Y - 1, 10, 7, ClimbProps._lit(Color("3a5a8a"), pal))


# ---------------------------------------------------------------- foreground

## Plants and stones close to you, in the near corners, drawn over the walker.
## They are darker and bigger than anything on the line's plane.
static func _foreground(im: Image, pal: Dictionary, rng: RandomNumberGenerator, t: Dictionary, season: int, snow: float) -> void:
	var kind: String = t.get("ground", "duff")
	var water: String = t.get("water", "none")
	var near := _tint(pal, Color(0.78, 0.82, 0.8))
	var dry := kind == "dry" or season == GameClock.Season.FALL
	var spots: Array[int] = [rng.randi_range(8, 40), rng.randi_range(60, 110), WIDE - rng.randi_range(40, 80), WIDE - rng.randi_range(6, 36)]
	for sx in spots:
		match kind:
			"meadow", "dry":
				_tall_grass(im, sx, SCREEN.y + 2, rng.randi_range(20, 36), rng, near, dry, snow, season)
			"granite":
				if rng.randf() < 0.5:
					ClimbProps.boulder(im, sx, SCREEN.y - 2, rng.randf_range(10, 17), rng.randf_range(7, 11), ClimbRock.colors("apron", near), rng, snow < 0.3)
				else:
					_tall_grass(im, sx, SCREEN.y + 2, rng.randi_range(12, 20), rng, near, true, snow, season)
			"gravel":
				if water != "none" and snow < 0.3:
					_reeds(im, sx, SCREEN.y + 2, rng.randi_range(26, 44), rng, near)
				else:
					_tall_grass(im, sx, SCREEN.y + 2, rng.randi_range(14, 24), rng, near, false, snow, season)
			"fern":
				for k in 3:
					ClimbProps.fern(im, sx + rng.randi_range(-14, 14), SCREEN.y + 1 - rng.randi_range(0, 8), rng.randi_range(14, 22), near)
			_:
				for k in 2:
					ClimbProps.fern(im, sx + rng.randi_range(-12, 12), SCREEN.y + 1 - rng.randi_range(0, 6), rng.randi_range(11, 18), near)
				_tall_grass(im, sx, SCREEN.y + 2, rng.randi_range(12, 18), rng, near, dry, snow, season)
	ClimbProps.grass_row(im, 0, WIDE, SCREEN.y - 1, rng, near, 3, dry, 6)


## A fan of long curved blades with seed heads and (in season) wildflowers.
static func _tall_grass(im: Image, x: int, y: int, h: int, rng: RandomNumberGenerator, pal: Dictionary, dry: bool, snow: float, season: int) -> void:
	var cols: Array[Color] = [ClimbProps._lit(Color("2c5c37"), pal), ClimbProps._lit(Color("437f45"), pal), ClimbProps._lit(Color("84b04a"), pal)]
	if dry:
		cols = [ClimbProps._lit(Color("7a5a30"), pal), ClimbProps._lit(Color("b0925f"), pal), ClimbProps._lit(Color("ffd48a"), pal)]
	if snow > 0.3:
		cols = [ClimbProps._lit(Color("8aa0b8"), pal), ClimbProps._lit(Color("b8c8d8"), pal), ClimbProps._lit(Color("f4f8fc"), pal)]
	for i in rng.randi_range(9, 15):
		var bx := x + rng.randi_range(-12, 12)
		var bh := rng.randi_range(h / 2, h)
		var lean := rng.randf_range(-0.5, 0.5)
		for k in bh:
			var u := float(k) / bh
			var px := bx + int(lean * k * 0.45 + u * u * lean * 5.0)
			P.px(im, px, y - k, cols[0] if k < bh / 3 else cols[1])
			if k > bh * 0.7 and k % 2 == 0:
				P.px(im, px + 1, y - k, cols[2])
		if dry or rng.randf() < 0.3:
			P.px(im, bx + int(lean * bh * 0.45 + lean * 5.0), y - bh - 1, cols[2])
	if snow < 0.3 and season in [GameClock.Season.SPRING, GameClock.Season.SUMMER] and not dry:
		var heads := ["d9772a", "d8a63b", "6f5aa6", "f5eee0", "b3362b"]
		for i in rng.randi_range(2, 4):
			var fx := x + rng.randi_range(-12, 12)
			var fh := rng.randi_range(h / 2, int(h * 0.9))
			P.rect(im, fx, y - fh, 1, fh, cols[0])
			var hc := ClimbProps._lit(Color(heads[rng.randi() % heads.size()]), pal)
			P.rect(im, fx - 1, y - fh - 2, 3, 3, hc)
			P.px(im, fx, y - fh - 3, hc.lightened(0.2))


## Cattails and reeds.
static func _reeds(im: Image, x: int, y: int, h: int, rng: RandomNumberGenerator, pal: Dictionary) -> void:
	var stem := ClimbProps._lit(Color("4a6a30"), pal)
	var brown := ClimbProps._lit(Color("5a3a22"), pal)
	for i in rng.randi_range(6, 10):
		var bx := x + rng.randi_range(-10, 10)
		var bh := rng.randi_range(h / 2, h)
		P.rect(im, bx, y - bh, 1, bh, stem)
		P.px(im, bx + 1, y - bh * 2 / 3, stem)
		if rng.randf() < 0.6:
			P.rect(im, bx, y - bh - 4, 2, 6, brown)
			P.px(im, bx, y - bh - 5, stem)


# ---------------------------------------------------------------- the line's trees

## The species id ("lodgepole", "oak"...) for a tree's name as TravelSlackline
## gives it ("lodgepole pine"), or "ponderosa" if it's unknown (Camp 4's).
static func species_of(kind: String) -> String:
	var k := kind.to_lower()
	for pair: Array in [["sequoia", "sequoia"], ["lodgepole", "lodgepole"], ["whitebark", "whitebark"], ["white fir", "fir"], ["red fir", "fir"],
			["douglas", "fir"], ["hemlock", "hemlock"], ["cedar", "cedar"], ["jeffrey", "jeffrey"], ["sugar", "jeffrey"], ["western white", "jeffrey"],
			["gray pine", "graypine"], ["juniper", "juniper"], ["aspen", "aspen"], ["cottonwood", "cottonwood"], ["maple", "cottonwood"],
			["oak", "oak"], ["ponderosa", "ponderosa"]]:
		if k.contains(pair[0]):
			return pair[1]
	return "ponderosa"


## One of the two trees a line is strung between, as {"image", "foot", "half"}:
## "foot" is where the trunk meets the ground, "half" half the trunk's width
## (where the webbing ties on). [param kind] is the tree's name; Camp 4's pines
## and the ponderosa-like ones keep SlacklineArt's own pictures.
static func tree(pal: Dictionary, kind: String, young: bool, seed_value: int, season := 1, snow := 0.0) -> Dictionary:
	var sp := species_of(kind)
	var broad := sp in ["oak", "cottonwood", "aspen"]
	if young:
		if not broad:
			var t := ART.tree(_tint(pal, _conifer_tint(sp)), true, seed_value)
			t["half"] = 5
			return t
		return _young_broadleaf(pal, sp, seed_value, season)
	if sp in ["ponderosa", "jeffrey", "graypine", "juniper", "whitebark"]:
		var t2 := ART.tree(_tint(pal, _conifer_tint(sp)), false, seed_value)
		t2["half"] = 10
		return t2
	return _big_tree(pal, sp, seed_value, season, snow)


static func _conifer_tint(sp: String) -> Color:
	match sp:
		"jeffrey":
			return Color(0.95, 0.97, 0.95)
		"graypine":
			return Color(0.9, 0.98, 1.0)
		"juniper", "whitebark":
			return Color(0.92, 0.96, 0.96)
		"fir":
			return Color(0.85, 1.0, 1.1)
		"cedar":
			return Color(0.85, 1.0, 0.8)
		"hemlock":
			return Color(0.8, 1.0, 1.0)
		"lodgepole":
			return Color(1.05, 1.0, 0.85)
	return Color.WHITE


## A slim young broadleaf with its whole crown in view (the short line's).
static func _young_broadleaf(pal: Dictionary, sp: String, seed_value: int, season: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var im := P.make(90, 170)
	var bark := ClimbProps._lit(Color("e8e4d4") if sp == "aspen" else Color("6a5a48"), pal)
	var lit := bark.lightened(0.18)
	var shade := bark.darkened(0.3)
	ClimbProps.shadow(im, 45, 167, 14, 2.0, 0.35)
	P.rect(im, 40, 56, 10, 111, DARK)
	P.rect(im, 41, 56, 8, 111, bark)
	P.rect(im, 41, 56, 2, 111, lit)
	P.rect(im, 47, 56, 2, 111, shade)
	if sp == "aspen":
		for y in range(60, 164, 8):
			P.rect(im, 41 + (y / 8) % 2 * 3, y, rng.randi_range(2, 4), 1, ClimbProps._lit(Color("3a342c"), pal))
	if season == GameClock.Season.WINTER:
		_bare(im, 45, 167, 150, rng, pal)
	else:
		var g := ClimbProps._ramp(ClimbProps.OAK, _leaf_pal(pal, sp, season))
		for i in 13:
			var cx := 45 + rng.randi_range(-26, 26)
			var cy := 54 - rng.randi_range(-10, 38)
			var r := rng.randf_range(7.0, 12.0)
			P.ellipse(im, cx, cy, r + 1.0, r * 0.9 + 1.0, DARK)
			P.shaded_ellipse(im, cx, cy, r, r * 0.9, g[1], g[2], g[0])
			P.ellipse(im, cx - r * 0.3, cy - r * 0.35, r * 0.4, r * 0.3, g[3])
	P.outline(im, DARK)
	return {"image": im, "foot": Vector2(45, 166), "half": 5}


## A full-height trunk with its boughs reaching out of the top of the screen.
static func _big_tree(pal: Dictionary, sp: String, seed_value: int, season: int, snow: float) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var w := 20
	var style := "furrow"
	var cols := ["6a4a38", "9a7254", "3e2a20"]
	var crown := "needles"
	match sp:
		"sequoia":
			w = 26
			cols = ["744630", "a06a48", "3a2418"]
			crown = "high"
		"lodgepole":
			w = 12
			style = "scaly"
			cols = ["8a6a4a", "b4946a", "4a3a2a"]
		"fir":
			w = 18
			cols = ["6a625a", "948a80", "3a342e"]
		"cedar":
			w = 20
			cols = ["7a4a32", "a86c48", "40281c"]
		"hemlock":
			w = 14
			cols = ["5a4a42", "7e6a5c", "322822"]
		"oak":
			w = 24
			cols = ["5a4c44", "826e5e", "2e2620"]
			crown = "leaves"
		"cottonwood":
			w = 22
			cols = ["7a6a56", "a8967a", "3e362c"]
			crown = "leaves"
		"aspen":
			w = 10
			style = "smooth"
			cols = ["e8e4d4", "ffffff", "a8a898"]
			crown = "leaves"
	var base := ClimbProps._lit(Color(cols[0]), pal)
	var lit := ClimbProps._lit(Color(cols[1]), pal)
	var dark := ClimbProps._lit(Color(cols[2]), pal)
	var gy := GROUND_Y
	var im := P.make(140, gy + 10)
	var cx := 70
	var x0 := cx - w / 2
	ClimbProps.shadow(im, cx, gy + 1, w * 0.9, 2.5, 0.4)
	# boughs first, so the trunk is in front of their roots
	var bough_set: Array = [[-1, 18, 46], [1, 34, 44], [-1, 58, 36], [1, 76, 30]]
	match crown:
		"needles":
			var gp := _tint(pal, _conifer_tint(sp))
			for b in bough_set:
				ART._bough(im, cx, int(b[1]), int(b[0]), int(b[2]) if sp != "lodgepole" else int(b[2]) * 2 / 3, gp, rng)
		"leaves":
			if season != GameClock.Season.WINTER:
				var g := ClimbProps._ramp(ClimbProps.OAK, _leaf_pal(pal, sp, season))
				for b in bough_set:
					var dir: int = b[0]
					P.line(im, Vector2(cx, int(b[1]) + 6), Vector2(cx + dir * int(b[2]), int(b[1])), dark, 2)
					for k in 4:
						var px := cx + dir * (10 + k * int(b[2]) / 4)
						var py := int(b[1]) - 2 - rng.randi_range(0, 4)
						var r := rng.randf_range(6.0, 9.0) if sp != "aspen" else rng.randf_range(4.0, 6.0)
						P.ellipse(im, px, py, r + 1.0, r * 0.85 + 1.0, DARK)
						P.shaded_ellipse(im, px, py, r, r * 0.85, g[1], g[2], g[0])
						P.ellipse(im, px - r * 0.3, py - r * 0.35, r * 0.4, r * 0.3, g[3])
			else:
				for b in bough_set:
					var dir2: int = b[0]
					P.line(im, Vector2(cx, int(b[1]) + 6), Vector2(cx + dir2 * int(b[2]), int(b[1])), dark, 2)
					for k in 3:
						var px2 := cx + dir2 * (14 + k * int(b[2]) / 4)
						P.line(im, Vector2(px2, int(b[1]) + 2), Vector2(px2 + dir2 * 6, int(b[1]) - 8), dark, 1)
		"high":
			var g2 := ClimbProps._ramp(ClimbProps.PINE, pal)
			for k in 7:
				var px3 := cx + rng.randi_range(-30, 30)
				P.ellipse(im, px3, rng.randi_range(0, 7), rng.randf_range(8, 15), 5, g2[0])
				P.ellipse(im, px3 - 1, rng.randi_range(0, 5), rng.randf_range(6, 11), 3.5, g2[1])
	# the trunk
	P.rect(im, x0 - 1, 0, w + 2, gy, DARK)
	for xx in w:
		var u := float(xx) / float(w - 1)
		var col := lit.lerp(base, clampf(u * 1.7, 0.0, 1.0))
		if u > 0.72:
			col = base.lerp(dark, clampf((u - 0.72) * 3.0, 0.0, 0.85))
		P.rect(im, x0 + xx, 0, 1, gy, col)
	match style:
		"furrow":
			for k in maxi(w / 4, 3):
				var fx := x0 + 2 + rng.randi_range(0, w - 4)
				var y := rng.randi_range(-10, 0)
				while y < gy:
					var run := rng.randi_range(8, 22)
					P.rect(im, fx, y, 1, run, dark)
					if rng.randf() < 0.5:
						P.rect(im, fx - 1, y + run / 2, 1, run / 3, lit)
					fx += rng.randi_range(-1, 1)
					y += run + rng.randi_range(2, 7)
		"scaly":
			for y in range(rng.randi_range(0, 4), gy, 5):
				for xx in range(0, w, 3):
					if rng.randf() < 0.7:
						P.rect(im, x0 + xx + (y / 5) % 2, y, 2, 1, dark)
		"smooth":
			for y in range(rng.randi_range(2, 8), gy, rng.randi_range(9, 14)):
				P.rect(im, x0 + rng.randi_range(0, w / 2), y, rng.randi_range(2, 5), 2, ClimbProps._lit(Color("3a342c"), pal))
	P.rect(im, x0, 0, 1, gy, lit.lightened(0.1))
	# roots flaring into the dirt
	var flare := w / 2 + 6
	P.rect(im, cx - flare, gy - 6, flare * 2, 8, DARK)
	P.rect(im, cx - flare + 1, gy - 5, flare * 2 - 2, 6, base)
	P.rect(im, cx - flare + 1, gy - 5, flare - 2, 2, lit)
	P.rect(im, cx + 2, gy - 4, flare - 3, 5, dark)
	P.outline(im, DARK)
	return {"image": im, "foot": Vector2(cx, gy), "half": maxi(w / 2 - 1, 5)}
