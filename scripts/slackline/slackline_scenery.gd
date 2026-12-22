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
##
## Every layer is painted at the full 960 x 540, one art pixel to one game
## pixel (MiniArt), out of the park's own trees, rocks and plants. The sizes
## here are in menu units (the textures take half their size there), except
## inside the painters, which work in game pixels.

const P := preload("res://scripts/climb/art/climb_paint.gd")
const ART := preload("res://scripts/slackline/slackline_art.gd")
const M := preload("res://scripts/ui/mini_art.gd")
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
## The painted width and the ground's row, in game pixels.
const W2 := WIDE * 2
const G2 := GROUND_Y * 2
## The park sprites each kind of tree is drawn with.
const TREES := {
	"ponderosa": ["tree_ponderosa_a", "tree_ponderosa_b", "tree_ponderosa_c"],
	"jeffrey": ["tree_jeffrey_a", "tree_jeffrey_b", "tree_jeffrey_c"],
	"cedar": ["tree_incense_cedar_a", "tree_incense_cedar_b"],
	"fir": ["tree_red_fir_a", "tree_red_fir_b", "tree_white_fir", "tree_white_fir_b"],
	"hemlock": ["tree_hemlock_a", "tree_hemlock_b", "tree_hemlock_c"],
	"lodgepole": ["tree_lodgepole_a", "tree_lodgepole_b", "tree_lodgepole_c", "tree_lodgepole_d"],
	"whitebark": ["tree_whitebark", "tree_whitebark_b", "tree_whitebark_c"],
	"juniper": ["tree_juniper_a", "tree_juniper_b"],
	"graypine": ["tree_gray_pine_a", "tree_gray_pine_b"],
	"sequoia": ["tree_sequoia_giant_a", "tree_sequoia_giant_b", "tree_sequoia_giant_c"],
	"aspen": ["tree_aspen_a", "tree_aspen_b", "tree_aspen_c"],
	"oak": ["tree_black_oak_a", "tree_black_oak_b", "tree_black_oak_c"],
	"cottonwood": ["tree_cottonwood_a", "tree_cottonwood_b"],
}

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
	var sky := M.sky(pal)
	var out := {"sky": M.texture(sky), "layers": [], "water": Rect2(), "horizon": hz}
	# the skyline, three depths
	var far := M.skyline(pal, _shifted(prof.view), seed_value, W2)
	# the far woods, hazed, with the lake or river in front of them
	var back := P.make(W2, M.FULL.y)
	_far_woods(back, pal, rng, t, hz * 2, season, snow)
	var shore := hz * 2
	if water != "none":
		var band := Vector2i(hz + 1, hz + (24 if water == "lake" else 15))
		_water(back, far, sky, pal, band * 2, water == "lake", rng)
		out["water"] = Rect2(MARGIN + 6, band.x, 480 - 12, band.y - band.x)
		shore = band.y * 2
	var mid := P.make(W2, M.FULL.y)
	_field(mid, pal, rng, t, shore, season, snow)
	_near_woods(mid, pal, rng, t, season, snow)
	for i in 3:
		out.layers.append({"tex": M.texture(far[i]), "par": PARALLAX["far%d" % i]})
	out.layers.append({"tex": M.texture(back), "par": PARALLAX.back})
	out.layers.append({"tex": M.texture(mid), "par": PARALLAX.mid})
	var ground := P.make(M.FULL.x, M.FULL.y)
	paint_ground(ground, pal, rng, t, season, snow)
	if camp:
		paint_camp(ground, pal)
	out.layers.append({"tex": M.texture(ground), "par": 0.0})
	var front := P.make(W2, M.FULL.y)
	_foreground(front, pal, rng, t, season, snow)
	out["front"] = {"tex": M.texture(front), "par": PARALLAX.front}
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


static func _haze_color(pal: Dictionary) -> Color:
	return (pal.low as Color).lerp(pal.mid, 0.45)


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


# ---------------------------------------------------------------- the woods

## The sprite for one tree of species [param sp].
static func tree_path(sp: String, rng: RandomNumberGenerator, season: int, snow: float) -> String:
	var names: Array = TREES.get(sp, TREES.ponderosa)
	return M.plant_path(names[rng.randi() % names.size()], season, snow)


## One of the park's trees, its foot at ([param x], [param y]) in game pixels.
static func plant_tree(im: Image, sp: String, x: int, y: int, rng: RandomNumberGenerator, pal: Dictionary, season: int, snow: float, haze := 0.0) -> void:
	M.stamp(im, tree_path(sp, rng, season, snow), x, y, pal, haze, rng.randf() < 0.5)


## The far treeline, hazed into the distance, and for dense woods a dark floor
## with trunks going back into it. These are too far off for whole sprites:
## small pines painted here (and the park's own giants among the sequoias).
static func _far_woods(im: Image, pal: Dictionary, rng: RandomNumberGenerator, t: Dictionary, hz: int, season: int, snow: float) -> void:
	var open: float = t.get("open", 0.2)
	var trees: Dictionary = t.get("trees", {"ponderosa": 1})
	var haze := 0.3
	var lo := int(lerpf(104.0, 48.0, open))
	var hi := int(lerpf(176.0, 90.0, open))
	var x := -8
	while x < W2 + 16:
		var sp := _pick(trees, rng)
		if sp == "sequoia":
			plant_tree(im, sp, x, hz + rng.randi_range(-6, 6), rng, pal, season, snow, haze)
		else:
			M.far_pine(im, x, hz + rng.randi_range(-6, 6), rng.randi_range(lo, hi), rng, pal, haze, snow > 0.2)
		x += 24 + rng.randi_range(-9, 9)
	var dense := 1.0 - open
	if dense > 0.3:
		var floor_dk := ClimbProps._lit(Color("1d3326"), pal)
		var floor_md := ClimbProps._lit(Color("2c4a30"), pal)
		if snow > 0.3:
			floor_dk = ClimbProps._lit(Color("5a6e88"), pal)
			floor_md = ClimbProps._lit(Color("8aa0b8"), pal)
		for y in range(hz - 6, G2):
			var tt := float(y - hz + 6) / float(G2 - hz + 6)
			im.fill_rect(Rect2i(0, y, W2, 1), floor_dk if tt > 0.5 else floor_md)
			if tt < 0.2:
				for xx in W2:
					if not P.dither(xx, y, tt * 5.0):
						im.set_pixel(xx, y, floor_dk.darkened(0.12))
		var trunk := ClimbProps._lit(Color("47301f"), pal).lerp(floor_dk, 0.4)
		for i in int(46.0 * dense):
			var tx := rng.randi_range(0, W2 - 4)
			var top := G2 - rng.randi_range(22, 54)
			P.rect(im, tx, top, 3, G2 - top, trunk)
			P.vline(im, tx, top, G2 - top, trunk.lightened(0.14))


## The lake or river between the far woods and you, mirroring what is across
## it (the sky, the skyline, the treeline), rippled. [param band] is in game
## pixels.
static func _water(back: Image, far: Array[Image], sky: Image, pal: Dictionary, band: Vector2i, lake: bool, rng: RandomNumberGenerator) -> void:
	var comp := P.make(W2, M.FULL.y)
	comp.blit_rect(sky, Rect2i(0, 0, M.FULL.x, M.FULL.y), Vector2i(MARGIN * 2, 0))
	for im in far:
		comp.blend_rect(im, Rect2i(0, 0, W2, M.FULL.y), Vector2i.ZERO)
	comp.blend_rect(back, Rect2i(0, 0, W2, M.FULL.y), Vector2i.ZERO)
	var base := ClimbProps._lit(Color("5aa6c8"), pal).lerp(pal.low, 0.18)
	var deep := ClimbProps._lit(Color("2c6c8c"), pal)
	for y in range(band.x, band.y):
		var t := float(y - band.x) / float(maxi(band.y - band.x - 1, 1))
		for x in W2:
			var wob := int(round(sin(float(y) * 1.1 + x * 0.025) * (1.5 + t * 3.0)))
			var src_y := clampi(2 * band.x - y + 1, 0, M.FULL.y - 1)
			var r := comp.get_pixel(clampi(x + wob, 0, W2 - 1), src_y)
			var col := base.lerp(deep, t)
			if r.a > 0.3:
				col = col.lerp(r, clampf(0.5 - t * 0.3, 0.12, 0.5))
			if (y + x / 17) % 7 == 0 and P.noise(x / 7, y, 7) > 0.55:
				col = col.lightened(0.16)
			back.set_pixel(x, y, col)
	var bank := ClimbProps._lit(Color("1d3326"), pal)
	var sand := ClimbProps._lit(Color("8c8068"), pal)
	var wet := ClimbProps._lit(Color("6a6050"), pal)
	for x in W2:
		var wob2 := int(P.noise(x / 5, 3, 5) * 4.0)
		P.rect(back, x, band.x, 1, 2, bank)
		P.rect(back, x, band.y - 2 - wob2, 1, 3, sand)
		P.rect(back, x, band.y - wob2, 1, 1 + wob2, wet)
	if not lake:
		for i in 26:
			M.stamp(back, "ahwahnee/rock_river_%s.png" % ["a", "b", "c"][i % 3], rng.randi_range(0, W2 - 8), band.x + rng.randi_range(0, 8), pal, 0.3)


## The open ground between the far woods and the clearing: a meadow's grass,
## dry golden grass, ferns under sequoias, or the shore, painted so it deepens
## toward you.
static func _field(im: Image, pal: Dictionary, rng: RandomNumberGenerator, t: Dictionary, from_y: int, season: int, snow: float) -> void:
	var open: float = t.get("open", 0.2)
	var kind: String = t.get("ground", "duff")
	if open < 0.3 and kind != "fern":
		return
	var cols := _field_colors(kind, pal, season, snow)
	var air := _haze_color(pal)
	for y in range(from_y, G2 + 4):
		var depth := float(y - from_y) / float(maxi(G2 - from_y, 1))
		for x in W2:
			var n := P.smooth_noise(x * 0.02, y * 0.09, 21)
			var v := 0.6 + depth * 1.9 + (n - 0.5) * 1.3
			var k := clampi(int(v + (P.BAYER[y % 4][x % 4] / 16.0 - 0.5) * 0.7), 0, 3)
			var c := cols[k]
			if y < from_y + 10:
				c = c.lerp(air, 0.25)
			im.set_pixel(x, y, c)
	for i in int(1100.0 * (0.4 + open)):
		var depth := pow(rng.randf(), 1.6)
		var y := from_y + 3 + int(depth * float(G2 - from_y - 5))
		_tuft(im, rng.randi_range(0, W2 - 1), y, 2 + int(depth * 5.0), kind, pal, rng, season, snow)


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


## A few blades of grass, [param size] game pixels tall.
static func _tuft(im: Image, x: int, y: int, size: int, kind: String, pal: Dictionary, rng: RandomNumberGenerator, season: int, snow: float) -> void:
	if snow > 0.3:
		if rng.randf() < 0.6:
			P.rect(im, x - size, y, size * 2 + 1, 1, ClimbProps._lit(Color("c4d4e4"), pal))
		return
	var dry := kind == "dry" or season == GameClock.Season.FALL
	var base := ClimbProps._lit(Color("b0925f") if dry else Color("5c8f3c"), pal)
	var tip := ClimbProps._lit(Color("ffd48a") if dry else Color("84b04a"), pal)
	for k in range(-2, 3):
		var h := maxi(size - absi(k) + rng.randi_range(-1, 1), 1)
		var bx := x + k * 2
		P.vline(im, bx, y - h, h, base)
		P.px(im, bx + signi(k), y - h - 1, tip)
	if season in [GameClock.Season.SPRING, GameClock.Season.SUMMER] and kind in ["meadow", "granite", "gravel"] and rng.randf() < 0.22:
		var cols := ["d9772a", "d8a63b", "6f5aa6", "f5eee0", "b3362b"]
		var c := ClimbProps._lit(Color(cols[rng.randi() % cols.size()]), pal)
		P.rect(im, x - 1, y - size - 3, 3, 1, c)
		P.vline(im, x, y - size - 4, 3, c)
		P.px(im, x, y - size - 3, ClimbProps._lit(Color("ffd48a"), pal))


## The nearer woods: whole trees framing the two sides (the middle is left
## open behind the walker, so the walls and the line read clearly), with
## shrubs in open country.
static func _near_woods(im: Image, pal: Dictionary, rng: RandomNumberGenerator, t: Dictionary, season: int, snow: float) -> void:
	var open: float = t.get("open", 0.2)
	var trees: Dictionary = t.get("trees", {"ponderosa": 1})
	var step := int(lerpf(78.0, 190.0, open))
	var x := rng.randi_range(-12, 24)
	while x < W2 + 24:
		var sp := _pick(trees, rng)
		if absf(x - W2 / 2.0) > 250.0 - open * 60.0:
			plant_tree(im, sp, x, G2 - 8 + rng.randi_range(-5, 2), rng, pal, season, snow, 0.14)
		if open > 0.5 and rng.randf() < 0.7:
			var bush: String = ["plant_manzanita", "plant_shrub_a", "plant_huckleberry_oak_a"][rng.randi() % 3]
			M.stamp(im, M.plant_path(bush, season, snow), x + rng.randi_range(-40, 40), G2 - 1, pal)
		x += step + rng.randi_range(-int(step * 0.3), int(step * 0.3))
	for k in int(1.0 + open * 3.0):
		M.stamp(im, M.plant_path("rock_granite_%s" % ["b", "c", "d"][k % 3], season, snow), rng.randi_range(0, W2 - 1), G2 + rng.randi_range(-2, 6), pal, 0.12)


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


## The clearing floor at full size, with a worn path along the line.
static func paint_ground(im: Image, pal: Dictionary, rng: RandomNumberGenerator, t: Dictionary, season: int, snow: float) -> void:
	var kind: String = t.get("ground", "duff")
	var cols := _ground_colors(kind, pal, season, snow)
	var h := M.FULL.y - G2
	var w := M.FULL.x
	for y in h:
		var tt := float(y) / h
		for x in w:
			var v := 1.6 + tt * 0.9 + (P.smooth_noise(x * 0.035, y * 0.15, 11) - 0.5) * 1.1
			if kind == "granite":
				v = 1.8 + tt * 0.6 + (P.smooth_noise(x * 0.015, y * 0.06, 13) - 0.5) * 1.6
			var path := 34.0 + (P.smooth_noise(x * 0.02, 0.0, 5) - 0.5) * 8.0
			if absf(y - path) < 10.0 and kind not in ["granite", "gravel"]:
				v += 0.6
			var k := clampi(int(v + (P.BAYER[y % 4][x % 4] / 16.0 - 0.5) * 0.7), 0, 3)
			im.set_pixel(x, G2 + y, cols[3 - k])
	P.rect(im, 0, G2, w, 2, cols[0])
	match kind:
		"granite":
			for i in 22:
				var cx := rng.randi_range(0, w)
				var cy := G2 + rng.randi_range(6, h - 6)
				for j in rng.randi_range(30, 90):
					cx += rng.randi_range(0, 2)
					cy += rng.randi_range(-1, 1)
					P.px(im, cx, cy, cols[0])
					P.px(im, cx, cy + 1, cols[3])
			var fleck := ClimbProps._lit(Color("c8d890") if snow < 0.3 else Color("ffffff"), pal)
			for i in 500:
				var fx := rng.randi_range(0, w - 2)
				var fy := rng.randi_range(G2 + 3, M.FULL.y - 2)
				P.rect(im, fx, fy, 1 + i % 2, 1, fleck if i % 5 == 0 else cols[i % 2 * 3])
		"gravel":
			for i in 420:
				var sx := rng.randi_range(4, w - 6)
				var sy := rng.randi_range(G2 + 5, M.FULL.y - 4)
				var r := rng.randf_range(2.0, 5.0)
				P.ellipse(im, sx, sy + 1, r + 0.6, r * 0.6 + 0.6, cols[0])
				P.ellipse(im, sx, sy, r, r * 0.6, cols[rng.randi_range(1, 2)])
				P.rect(im, sx - int(r * 0.5), sy - int(r * 0.4), int(r * 0.8), 1, cols[3])
		_:
			# needles, twigs and pebbles
			for i in 1300:
				var nx := rng.randi_range(0, w - 8)
				var ny := rng.randi_range(G2 + 4, M.FULL.y - 2)
				var dir := rng.randi_range(-1, 1)
				var col := cols[rng.randi_range(0, 1)] if i % 3 != 0 else cols[3]
				for j in rng.randi_range(3, 6):
					P.px(im, nx + j, ny + dir * (j / 2), col)
			if kind in ["duff", "fern"] and snow < 0.3:
				var cone := ClimbProps._lit(Color("6b4829"), pal)
				var cone_l := ClimbProps._lit(Color("92693d"), pal)
				for i in 16:
					var x := rng.randi_range(8, w - 12)
					var y := rng.randi_range(G2 + 10, M.FULL.y - 8)
					P.ellipse(im, x, y, 4.2, 3.2, cols[0])
					P.ellipse(im, x, y - 0.5, 3.2, 2.4, cone)
					for k in 3:
						P.rect(im, x - 2 + k, y - 2 + k, 2, 1, cone_l)
	if snow > 0.3:
		var drift := ClimbProps._lit(Color("f4f8fc"), pal)
		for x in w:
			P.rect(im, x, G2 - 2 - int(P.smooth_noise(x * 0.05, 1.0, 9) * 4.0), 1, 4, drift)
	else:
		for i in 420:
			_tuft(im, rng.randi_range(0, w - 1), G2 + rng.randi_range(0, 3), rng.randi_range(2, 7), "dry" if kind == "dry" else kind, pal, rng, season, 0.0)


## Camp 4's boulder, tents, picnic table, fire ring and crash pads on
## [param im] (960 x 540), the park's own.
static func paint_camp(im: Image, pal: Dictionary) -> void:
	var g := G2
	M.stamp(im, "ahwahnee/rock_granite_a.png", 196, g + 12, pal)
	M.stamp(im, "ahwahnee/rock_granite_b.png", 62, g + 22, pal)
	M.stamp(im, "ahwahnee/rock_granite_c.png", 296, g + 24, pal)
	M.stamp(im, "ahwahnee/rock_granite_d.png", 866, g + 16, pal)
	M.stamp(im, "buildings/camp4_tent_dome_0.png", 640, g + 8, pal)
	M.stamp(im, "buildings/camp4_tent_canvas.png", 742, g + 12, pal)
	M.stamp(im, "buildings/camp4_tent_dome_2.png", 544, g + 16, pal)
	M.stamp(im, "clutter/picnic_table.png", 470, g + 24, pal)
	M.stamp(im, "buildings/camp4_fire_ring.png", int(ART.FIRE.x) * 2, int(ART.FIRE.y) * 2 + 14, pal)
	M.stamp(im, "curry/woodpile.png", 368, g + 40, pal)
	M.stamp(im, "clutter/camp_crashpad.png", 244, g + 18, pal)
	M.stamp(im, "clutter/camp_crashpad.png", 134, g + 14, pal, 0.0, true)
	M.stamp(im, "clutter/camp_cooler.png", 520, g + 30, pal)


# ---------------------------------------------------------------- foreground

## Plants and stones close to you, in the near corners, drawn over the walker.
## They are a shade darker than anything on the line's plane.
static func _foreground(im: Image, pal: Dictionary, rng: RandomNumberGenerator, t: Dictionary, season: int, snow: float) -> void:
	var kind: String = t.get("ground", "duff")
	var water: String = t.get("water", "none")
	var near := pal.duplicate()
	near["tint"] = (pal.get("tint", Color.WHITE) as Color) * Color(0.78, 0.82, 0.8)
	near["lum"] = float(pal.get("lum", 1.0)) * 0.9
	var spots: Array[int] = [rng.randi_range(16, 80), rng.randi_range(120, 220), W2 - rng.randi_range(80, 160), W2 - rng.randi_range(12, 72)]
	for sx in spots:
		var plants: Array = ["plant_fern_a", "plant_fern_b", "plant_tall_grass_a"]
		match kind:
			"meadow", "dry":
				plants = ["plant_tall_grass_a", "plant_tall_grass_b", "plant_wildflowers_a", "plant_wildflowers_b"]
			"granite":
				plants = ["rock_granite_b", "plant_tall_grass_b", "plant_pinemat_a"]
			"gravel":
				plants = ["plant_cattails", "plant_sedge", "plant_willow_low_a"] if water != "none" and snow < 0.3 else ["plant_tall_grass_a", "plant_sedge", "rock_river_a"]
			"fern":
				plants = ["plant_fern_a", "plant_fern_b", "plant_bracken"]
		for k in 5:
			var name: String = plants[rng.randi() % plants.size()]
			M.stamp(im, M.plant_path(name, season, snow), sx + rng.randi_range(-44, 44), M.FULL.y + 4 + rng.randi_range(-6, 8) + k, near, 0.0, rng.randf() < 0.5)
	for i in 320:
		_tuft(im, rng.randi_range(0, W2 - 1), M.FULL.y - 1, rng.randi_range(4, 12), kind, near, rng, season, snow)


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
## "image" is painted at full size; "foot" is where the trunk meets the ground
## and "half" half the trunk's width (where the webbing ties on), both in menu
## units. [param kind] is the tree's name. [param young] is a whole tree in
## view (the short line's); otherwise a big trunk whose crown is above the
## screen.
static func tree(pal: Dictionary, kind: String, young: bool, seed_value: int, season := 1, snow := 0.0) -> Dictionary:
	var sp := species_of(kind)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	if young and sp in ["oak", "cottonwood", "aspen", "juniper", "whitebark"]:
		return _young_broadleaf(pal, sp, rng, season)
	if young:
		var src := M.lit(M.sprite(tree_path("ponderosa" if sp == "sequoia" else sp, rng, season, snow)), pal)
		var at := M.trunk(src, 72)
		var foot := Vector2(int(at.x) / 2, int(at.foot) / 2)
		return {"image": src, "foot": foot, "half": clampi(ceili(float(at.w) / 4.0), 3, 12)}
	return _big_tree(pal, sp, rng, season, snow)


## A slim young broadleaf (or a short, twisted high-country conifer, whose
## sprite is too low to tie to) with its whole crown in view (the short line's):
## a clean trunk up past the webbing, and small leaf clumps above.
static func _young_broadleaf(pal: Dictionary, sp: String, rng: RandomNumberGenerator, season: int) -> Dictionary:
	var im := P.make(180, 340)
	var bark := ClimbProps._lit(Color({"aspen": "e8e4d4", "juniper": "92603a", "whitebark": "a8988a"}.get(sp, "6a5a48")), pal)
	var lit := bark.lightened(0.18)
	var shade := bark.darkened(0.3)
	var scar := ClimbProps._lit(Color("3a342c"), pal)
	ClimbProps.shadow(im, 90, 334, 28, 4.0, 0.35)
	P.rect(im, 81, 110, 18, 223, DARK)
	P.rect(im, 82, 110, 16, 222, bark)
	P.rect(im, 82, 110, 4, 222, lit)
	P.rect(im, 93, 110, 5, 222, shade)
	P.rect(im, 78, 328, 24, 6, DARK)
	P.rect(im, 79, 328, 22, 5, bark)
	var y := 124
	while y < 322:
		if sp == "aspen":
			var sx := 82 + rng.randi_range(0, 8)
			P.rect(im, sx, y, rng.randi_range(4, 8), 2, scar)
		else:
			var fx := 84 + rng.randi_range(0, 10)
			P.vline(im, fx, y, rng.randi_range(8, 18), shade.darkened(0.25))
			P.vline(im, fx - 1, y, rng.randi_range(5, 10), lit)
		y += rng.randi_range(8, 18)
	if sp in ["juniper", "whitebark"]:
		var pine := ClimbProps._ramp(ClimbProps.PINE, pal)
		for i in 26:
			var at := Vector2i(90 + rng.randi_range(-48, 48) * (100 - i) / 100, 130 - rng.randi_range(-6, 78))
			_needles(im, at.x, at.y, rng.randi_range(11, 16), pine, rng)
			if snow_on(season):
				P.ellipse(im, at.x - 2, at.y - 8, 7.0, 2.4, Color("d6f1ee"))
	elif season == GameClock.Season.WINTER:
		for i in 7:
			var a := -PI / 2.0 + (i - 3) * 0.36 + rng.randf_range(-0.1, 0.1)
			var from := Vector2(90, 130 + rng.randi_range(0, 30))
			var to := from + Vector2.from_angle(a) * rng.randf_range(60.0, 100.0)
			P.line(im, from, to, bark, 4)
			for k in 4:
				var b := a + rng.randf_range(-1.0, 1.0)
				var mid := from.lerp(to, 0.35 + k * 0.2)
				P.line(im, mid, mid + Vector2.from_angle(b) * 22.0, bark, 2)
	else:
		var g := ClimbProps._ramp(["1f4a2c", "3e6a2e", "5a8a3a", "84b04e"], pal)
		if season == GameClock.Season.FALL:
			g = ClimbProps._ramp(["7a4a22", "b0742a", "d8a63b", "ffd48a"], pal)
		var r := 13 if sp == "aspen" else 18
		for i in 30:
			_leaf_clump(im, 90 + rng.randi_range(-52, 52) * (100 - i) / 100, 138 - rng.randi_range(-4, 104), r + rng.randi_range(-3, 3), g, rng)
	P.outline(im, DARK)
	return {"image": im, "foot": Vector2(45, 166), "half": 4}


## A full-height trunk with its boughs reaching out of the top of the screen.
static func _big_tree(pal: Dictionary, sp: String, rng: RandomNumberGenerator, season: int, snow: float) -> Dictionary:
	var w := 40
	var style := "plates"
	var cols := ["ad7a22", "d8a63b", "47301f", "6b4829"]
	var crown := "needles"
	match sp:
		"jeffrey":
			cols = ["92693d", "b0925f", "3a2418", "6b4829"]
		"graypine", "juniper", "whitebark":
			cols = ["7a6a5a", "a8988a", "3a342e", "5a4c44"]
			w = 32
		"sequoia":
			w = 56
			style = "furrow"
			cols = ["a0522d", "d9772a", "3a2418", "744630"]
			crown = "high"
		"lodgepole":
			w = 24
			style = "scaly"
			cols = ["8a6a4a", "b4946a", "4a3a2a", "6a503a"]
		"fir":
			w = 36
			style = "furrow"
			cols = ["6a625a", "948a80", "3a342e", "524a44"]
		"cedar":
			w = 40
			style = "furrow"
			cols = ["a0623c", "c4845a", "40281c", "7a4a32"]
		"hemlock":
			w = 28
			style = "furrow"
			cols = ["5a4a42", "7e6a5c", "322822", "463a34"]
		"oak":
			w = 46
			style = "furrow"
			cols = ["5a4c44", "826e5e", "2e2620", "463a34"]
			crown = "leaves"
		"cottonwood":
			w = 44
			style = "furrow"
			cols = ["8a7a64", "a8967a", "3e362c", "6a5c4a"]
			crown = "leaves"
		"aspen":
			w = 20
			style = "smooth"
			cols = ["e8e4d4", "ffffff", "a8a898", "c8c4b4"]
			crown = "leaves"
	var base := ClimbProps._lit(Color(cols[0]), pal)
	var lit := ClimbProps._lit(Color(cols[1]), pal)
	var dark := ClimbProps._lit(Color(cols[2]), pal)
	var shade := ClimbProps._lit(Color(cols[3]), pal)
	var gy := G2
	var im := P.make(280, gy + 20)
	var cx := 140
	var x0 := cx - w / 2
	ClimbProps.shadow(im, cx, gy + 4, w * 0.9, 6.0, 0.4)
	# boughs first, so the trunk is in front of their roots
	var bough_set: Array = [[-1, 36, 92], [1, 68, 88], [-1, 116, 72], [1, 152, 60]]
	match crown:
		"needles":
			for b in bough_set:
				_bough(im, cx, int(b[1]), int(b[0]), int(b[2]) if sp != "lodgepole" else int(b[2]) * 2 / 3, pal, rng, snow > 0.2)
		"leaves":
			var g := ClimbProps._ramp(["1f4a2c", "3e6a2e", "5a8a3a", "84b04e"], pal)
			if season == GameClock.Season.FALL:
				g = ClimbProps._ramp(["7a4a22", "b0742a", "d8a63b", "ffd48a"], pal)
			for b in bough_set:
				var dir: int = b[0]
				P.line(im, Vector2(cx, int(b[1]) + 16), Vector2(cx + dir * int(b[2]), int(b[1])), dark, 4)
				if season == GameClock.Season.WINTER:
					for k in 4:
						var px := cx + dir * (24 + k * int(b[2]) / 5)
						P.line(im, Vector2(px, int(b[1]) + 6), Vector2(px + dir * 12, int(b[1]) - 18), dark, 2)
					continue
				for k in 5:
					_leaf_clump(im, cx + dir * (18 + k * int(b[2]) / 5), int(b[1]) - 4 - rng.randi_range(0, 10), 14 if sp != "aspen" else 10, g, rng)
		"high":
			var g2 := ClimbProps._ramp(ClimbProps.PINE, pal)
			for k in 11:
				_leaf_clump(im, cx + rng.randi_range(-70, 70), rng.randi_range(2, 18), 16, g2, rng)
	# the trunk, rounded: lit from the left, into shade on the right
	P.rect(im, x0 - 1, 0, w + 2, gy, DARK)
	for xx in w:
		var u := float(xx) / float(w - 1)
		var col := base
		if u < 0.24:
			col = lit
		elif u > 0.84:
			col = dark.lerp(shade, 0.35)
		elif u > 0.62:
			col = shade
		P.rect(im, x0 + xx, 0, 1, gy, col)
	match style:
		"plates":
			# puzzle-piece plates of bark between dark furrows
			var y := -20
			while y < gy:
				var x := x0 - rng.randi_range(0, 6)
				while x < x0 + w:
					var pw := rng.randi_range(9, 16)
					var ph := rng.randi_range(18, 34)
					var py := y + rng.randi_range(-5, 5)
					var a := maxi(x + 2, x0)
					var z := mini(x + pw, x0 + w)
					if z - a > 2:
						var u := float((a + z) / 2 - x0) / w
						var col := lit if u < 0.24 else (base if u < 0.62 else shade)
						P.rect(im, a, py, z - a, ph, col)
						P.rect(im, a, py, z - a, 1, col.lightened(0.22))
						P.rect(im, a, py, 1, ph, col.lightened(0.12))
						P.rect(im, a, py + ph - 2, z - a, 2, col.darkened(0.2))
						P.rect(im, a - 2, py - 2, 2, ph + 2, dark)
						P.rect(im, a, py + ph, z - a, 2, dark)
						for k in 3:
							P.rect(im, a + rng.randi_range(1, maxi(z - a - 4, 1)), py + rng.randi_range(3, ph - 4), rng.randi_range(2, 4), 1, col.darkened(0.14))
					x += pw
				y += rng.randi_range(20, 28)
		"furrow":
			for k in maxi(w / 5, 4):
				var fx := x0 + 3 + k * (w - 6) / maxi(w / 5 - 1, 3) + rng.randi_range(-2, 2)
				var y := rng.randi_range(-20, 0)
				while y < gy:
					var run := rng.randi_range(18, 48)
					for j in run:
						var wx := fx + int(sin((y + j) * 0.05 + k) * 1.6)
						if wx > x0 and wx < x0 + w - 2:
							P.px(im, wx, y + j, dark)
							P.px(im, wx + 1, y + j, dark if j > 3 and j < run - 3 else shade)
							P.px(im, wx - 1, y + j, lit if wx - x0 < w / 2 else base)
					fx += rng.randi_range(-3, 3)
					fx = clampi(fx, x0 + 2, x0 + w - 4)
					y += run + rng.randi_range(2, 9)
		"scaly":
			for y in range(0, gy, 8):
				for xx in range(1, w - 4, 6):
					if rng.randf() < 0.75:
						var sx := x0 + xx + (y / 8) % 2 * 3
						var sy := y + rng.randi_range(-2, 2)
						P.rect(im, sx, sy, 4, 2, dark)
						P.rect(im, sx, sy - 1, 3, 1, lit)
		"smooth":
			var scar := ClimbProps._lit(Color("3a342c"), pal)
			var y := rng.randi_range(8, 24)
			while y < gy - 12:
				var sx := x0 + rng.randi_range(0, w / 2)
				var len := rng.randi_range(5, 12)
				P.rect(im, sx, y, len, 2, scar)
				P.rect(im, sx + 2, y + 2, len - 4, 2, scar)
				for k in 4:
					P.rect(im, x0 + rng.randi_range(1, w - 6), y + rng.randi_range(6, 22), rng.randi_range(2, 4), 1, shade)
				y += rng.randi_range(22, 40)
	P.rect(im, x0, 0, 2, gy, lit.lightened(0.1))
	# roots flaring into the dirt
	var flare := w / 2 + 14
	for y in 18:
		var half := int(lerpf(w / 2.0 + 1.0, flare, pow(y / 17.0, 2.0)))
		P.rect(im, cx - half - 1, gy - 14 + y, half * 2 + 2, 1, DARK)
		P.rect(im, cx - half, gy - 14 + y, half * 2, 1, base)
		P.rect(im, cx - half, gy - 14 + y, half / 2, 1, lit)
		P.rect(im, cx + half / 3, gy - 14 + y, half - half / 3, 1, shade)
	for k in range(-2, 3):
		P.line(im, Vector2(cx + k * w / 6, gy - 8), Vector2(cx + k * flare / 2, gy + 3), dark, 2)
	P.outline(im, DARK)
	return {"image": im, "foot": Vector2(cx / 2, GROUND_Y), "half": maxi(w / 4 - 1, 5)}


static func snow_on(season: int) -> bool:
	return season == GameClock.Season.WINTER


## A conifer bough: a dark limb with fans of needles, sunlit on top.
static func _bough(im: Image, x: int, y: int, dir: int, length: int, pal: Dictionary, rng: RandomNumberGenerator, snowy: bool) -> void:
	var g := ClimbProps._ramp(ClimbProps.PINE, pal)
	var wood := ClimbProps._lit(Color("47301f"), pal)
	P.line(im, Vector2(x, y + 10), Vector2(x + dir * length, y), wood, 4)
	for k in 6:
		var tx := x + dir * (24 + k * (length - 20) / 6)
		var ty := y + 3 - k + rng.randi_range(-4, 4)
		_needles(im, tx, ty, 13, g, rng)
		if snowy:
			P.ellipse(im, tx - 2, ty - 8, 8.0, 2.6, Color("d6f1ee"))


## A tuft of long needles: a dark heart and one-pixel needles round it.
static func _needles(im: Image, x: int, y: int, r: int, g: Array[Color], rng: RandomNumberGenerator) -> void:
	P.ellipse(im, x, y, r * 0.9, r * 0.62, g[0])
	for i in r * 9:
		var a := rng.randf() * TAU
		var from := Vector2(x, y) + Vector2(cos(a), sin(a) * 0.6) * rng.randf_range(0.0, r * 0.7)
		var up := -sin(a) - cos(a) * 0.5
		var col := g[3] if up > 0.8 and i % 3 == 0 else (g[2] if up > 0.2 else (g[1] if up > -0.7 else g[0]))
		P.line(im, from, from + Vector2(cos(a), sin(a) * 0.7 + 0.25) * rng.randf_range(3.0, 7.0), col)


## A clump of small leaves, lit from the upper left.
static func _leaf_clump(im: Image, x: int, y: int, r: int, g: Array[Color], rng: RandomNumberGenerator) -> void:
	P.ellipse(im, x, y, r + 1.0, r * 0.8 + 1.0, DARK)
	P.ellipse(im, x, y, r, r * 0.8, g[0])
	for i in r * 7:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf())
		var p := Vector2(x, y) + Vector2(cos(a), sin(a) * 0.8) * d * r
		var up := -(cos(a) + sin(a)) * d
		var col := g[3] if up > 0.8 else (g[2] if up > 0.1 else g[1])
		P.rect(im, int(p.x), int(p.y), 3, 2, col)
		P.px(im, int(p.x) + 1, int(p.y) + 2, g[0])
