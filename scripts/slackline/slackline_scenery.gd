class_name SlacklineScenery
extends RefCounted
## What stands behind and around a slackline, for every place the game lets you
## walk one: Camp 4's three lines and your own line rigged between two trees
## anywhere in the park (TravelSlackline). Each area gets its true setting from
## data/slackline/scenery.json (tools/slackline/make_scenery.py writes it): the
## skyline you would really see there (ClimbLandscape landmarks), a terrain
## (which trees, which ground, a lake or river) and the season and the hour.
##
## The far country is painted in layers ([method build]) that SlackStage slides
## against each other a few pixels as the walker crosses: three skyline layers
## and the woods across the clearing (with the lake or river in front of
## them). What stands nearer (trees, boulders, tents, plants) is placed in
## metres by [method things], and SlackStage draws each at its own distance.
## SlacklineLife adds what moves.
##
## Everything is painted at the full 960 x 540, one art pixel to one game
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
## The row where the woods across the clearing stand, just under the horizon
## (SlackView.HORIZON), and how far the skyline is lifted to stand behind them.
const FOOT := 161
const LIFT := 92
## How far each layer slides across the walk, as a share of MARGIN.
const PARALLAX := {"far0": 0.06, "far1": 0.12, "far2": 0.2, "back": 0.34, "near": 0.6}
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

## The far country for [param prof] (see [method profile_for]) at [param pal] (a
## ClimbSky palette). Returns {"sky": texture, "layers": [{"tex", "par"}], far
## to near, "water": Rect2 (or empty) of the lake or river in menu units,
## "horizon": the row where the ground begins}.
static func build(pal: Dictionary, prof: Dictionary, seed_value: int, snow := 0.0) -> Dictionary:
	var t: Dictionary = prof.terrain
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var season := GameClock.season
	var water: String = t.get("water", "none")
	var sky := M.sky(pal)
	var out := {"sky": M.texture(sky), "layers": [], "water": Rect2(), "horizon": FOOT}
	var far := M.skyline(pal, _shifted(prof.view), seed_value, W2, LIFT)
	# the far woods, hazed, with the lake or river in front of them
	var back := P.make(W2, M.FULL.y)
	_far_woods(back, pal, rng, t, FOOT * 2, season, snow)
	if water != "none":
		var band := Vector2i(FOOT + 1, FOOT + (13 if water == "lake" else 8))
		_water(back, far, sky, pal, band * 2, water == "lake", rng)
		out["water"] = Rect2(MARGIN + 6, band.x, 480 - 12, band.y - band.x)
		out["horizon"] = band.y
	var near := P.make(W2, M.FULL.y)
	_near_woods(near, pal, rng, t, int(out.horizon) * 2 + 10, season, snow)
	for i in 3:
		out.layers.append({"tex": M.texture(far[i]), "par": PARALLAX["far%d" % i]})
	out.layers.append({"tex": M.texture(back), "par": PARALLAX.back})
	out.layers.append({"tex": M.texture(near), "par": PARALLAX.near})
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
		var low := hz + 40
		for y in range(hz - 6, low):
			var tt := float(y - hz + 6) / float(low - hz + 6)
			im.fill_rect(Rect2i(0, y, W2, 1), floor_dk if tt > 0.5 else floor_md)
			if tt < 0.2:
				for xx in W2:
					if not P.dither(xx, y, tt * 5.0):
						im.set_pixel(xx, y, floor_dk.darkened(0.12))
		var trunk := ClimbProps._lit(Color("47301f"), pal).lerp(floor_dk, 0.4)
		for i in int(46.0 * dense):
			var tx := rng.randi_range(0, W2 - 4)
			var top := hz - rng.randi_range(4, 30)
			P.rect(im, tx, top, 3, low - top, trunk)
			P.vline(im, tx, top, low - top, trunk.lightened(0.14))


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
## open behind the walker, so the walls and the line read clearly), their feet
## at row [param foot].
static func _near_woods(im: Image, pal: Dictionary, rng: RandomNumberGenerator, t: Dictionary, foot: int, season: int, snow: float) -> void:
	var open: float = t.get("open", 0.2)
	var trees: Dictionary = t.get("trees", {"ponderosa": 1})
	var step := int(lerpf(84.0, 190.0, open))
	var x := rng.randi_range(-12, 24)
	while x < W2 + 24:
		if absf(x - W2 / 2.0) > 250.0 - open * 60.0:
			plant_tree(im, _pick(trees, rng), x, foot + rng.randi_range(-6, 6), rng, pal, season, snow, 0.14)
		x += step + rng.randi_range(-int(step * 0.3), int(step * 0.3))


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


# ---------------------------------------------------------------- the trees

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


## How the trunk of a tree of species [param sp] is painted: {"bark" (the
## slack_trunk shader's style), "half" (half its width in metres), "cols"
## (its body, lit side, furrows and shade), "crown" ("needles", "leaves" or
## "high", for one whose boughs are all above the screen), "boughs" (metres to
## the lowest)}. A [param young] one is slim and branches lower.
static func trunk_of(sp: String, young := false) -> Dictionary:
	var t := {"bark": 0, "half": 0.42, "cols": ["a8683a", "d0925a", "47301f", "744630"], "crown": "needles", "boughs": 4.6}
	match sp:
		"jeffrey":
			t.merge({"cols": ["92693d", "b0925f", "3a2418", "6b4829"]}, true)
		"graypine", "juniper", "whitebark":
			t.merge({"cols": ["7a6a5a", "a8988a", "3a342e", "5a4c44"], "half": 0.32, "boughs": 3.2}, true)
		"sequoia":
			t.merge({"bark": 1, "half": 0.85, "cols": ["a0522d", "d9772a", "3a2418", "744630"], "crown": "high"}, true)
		"lodgepole":
			t.merge({"bark": 2, "half": 0.22, "cols": ["8a6a4a", "b4946a", "4a3a2a", "6a503a"], "boughs": 3.8}, true)
		"fir":
			t.merge({"bark": 1, "half": 0.36, "cols": ["6a625a", "948a80", "3a342e", "524a44"], "boughs": 3.6}, true)
		"cedar":
			t.merge({"bark": 1, "half": 0.42, "cols": ["a0623c", "c4845a", "40281c", "7a4a32"]}, true)
		"hemlock":
			t.merge({"bark": 1, "half": 0.28, "cols": ["5a4a42", "7e6a5c", "322822", "463a34"], "boughs": 3.4}, true)
		"oak":
			t.merge({"bark": 1, "half": 0.42, "cols": ["5a4c44", "826e5e", "2e2620", "463a34"], "crown": "leaves", "boughs": 3.4}, true)
		"cottonwood":
			t.merge({"bark": 1, "half": 0.42, "cols": ["8a7a64", "a8967a", "3e362c", "6a5c4a"], "crown": "leaves", "boughs": 3.8}, true)
		"aspen":
			t.merge({"bark": 3, "half": 0.17, "cols": ["e8e4d4", "ffffff", "a8a898", "c8c4b4"], "crown": "leaves", "boughs": 3.2}, true)
	if young:
		t.half = minf(float(t.half) * 0.55, 0.2)
		t.boughs = minf(float(t.boughs), 2.3)
		if t.crown == "high":
			t.crown = "needles"
	return t


## Pixels to a metre a bough is painted at (its nearest look).
const BOUGH_PPM := 66.0


## A bough reaching right from its trunk at the left edge, about [param length]
## metres long: {"image", "foot": where it leaves the trunk}.
static func bough(pal: Dictionary, crown: String, length: float, rng: RandomNumberGenerator, season: int, snow: float, small_leaves := false) -> Dictionary:
	var px := int(length * BOUGH_PPM)
	var im := P.make(px + 34, 96)
	var y := 58
	var wood := ClimbProps._lit(Color("47301f"), pal)
	if crown == "leaves":
		P.line(im, Vector2(0, y + 10), Vector2(px * 0.6, y - 4), wood, 5)
		P.line(im, Vector2(px * 0.5, y - 2), Vector2(px, y - 16), wood, 3)
		if season == GameClock.Season.WINTER:
			for k in 6:
				var bx := 20 + k * (px - 24) / 6
				P.line(im, Vector2(bx, y - 2 - k), Vector2(bx + 14, y - 26 - k), wood, 2)
		else:
			var g := ClimbProps._ramp(["7a4a22", "b0742a", "d8a63b", "ffd48a"] if season == GameClock.Season.FALL else ["1f4a2c", "3e6a2e", "5a8a3a", "84b04e"], pal)
			for k in 9:
				_leaf_clump(im, 22 + rng.randi_range(0, px - 16), y - 10 + rng.randi_range(-22, 12), 12 if small_leaves else 17, g, rng)
	else:
		var g := ClimbProps._ramp(ClimbProps.PINE, pal)
		P.line(im, Vector2(0, y + 6), Vector2(px * 0.55, y - 2), wood, 5)
		P.line(im, Vector2(px * 0.5, y - 2), Vector2(px, y - 12), wood, 3)
		for k in 7:
			var tx := 22 + k * (px - 22) / 6
			var ty := y - 2 - k * 2 + rng.randi_range(-7, 7)
			_needles(im, tx, ty, 17, g, rng)
			if snow > 0.2:
				P.ellipse(im, tx - 2, ty - 10, 10.0, 3.0, Color("d6f1ee"))
	return {"image": im, "foot": Vector2(0, y + 6)}


# ---------------------------------------------------------------- the clearing

## The clearing's floor, dark to light, for the slack_ground shader.
static func floor_colors(t: Dictionary, pal: Dictionary, season: int, snow: float) -> Array[Color]:
	return _ground_colors(t.get("ground", "duff"), pal, season, snow)


## What stands about the line, in metres: a list of {"x" (right of the line),
## "along" (metres from the first tree), "sprite" (a path under
## assets/sprites) or "tree" (a species), "ppm" (pixels to a metre), "small"
## (lies flat enough to need no shadow), "flip"}. [param meters] is the line's
## length; [param camp] sets up Camp 4 round the far tree.
static func things(t: Dictionary, meters: float, seed_value: int, camp: bool, season: int, snow: float) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7 + int(meters)
	var out: Array[Dictionary] = []
	var open: float = t.get("open", 0.2)
	var kind: String = t.get("ground", "duff")
	var trees: Dictionary = t.get("trees", {"ponderosa": 1})
	# trees either side: tall ones whose crowns are up out of sight
	var gap := lerpf(6.5, 22.0, open)
	for s: float in [-1.0, 1.0]:
		var a := rng.randf_range(4.0, 4.0 + gap * 0.7)
		while a < meters + 26.0:
			var past := a > meters
			out.append({"x": s * rng.randf_range(4.8 if past else 5.6, 11.0 if past else 8.5), "along": a, "tree": _pick(trees, rng)})
			a += gap * rng.randf_range(0.7, 1.4)
	# boulders, further out
	for i in int(meters / 9.0) + 3:
		var s := -1.0 if i % 2 == 0 else 1.0
		var n: String = ["a", "b", "c", "d"][rng.randi() % 4]
		out.append({"x": s * rng.randf_range(3.6, 7.5), "along": rng.randf_range(1.0, meters + 6.0), "sprite": plant("rock_granite_" + n, season, snow), "ppm": 84.0, "flip": rng.randf() < 0.5})
	if camp:
		out.append_array(_camp_things(meters))
	# plants and pebbles, all along both sides
	var plants: Array = {"meadow": ["plant_tall_grass_a", "plant_tall_grass_b", "plant_wildflowers_a", "plant_wildflowers_b"],
		"dry": ["plant_tall_grass_a", "plant_tall_grass_b", "plant_tall_grass_b"],
		"granite": ["rock_granite_d", "plant_tall_grass_b", "plant_pinemat_a", "rock_granite_c"],
		"gravel": ["plant_sedge", "plant_willow_low_a", "rock_river_a", "rock_river_b"],
		"fern": ["plant_fern_a", "plant_fern_b", "plant_bracken"]}.get(kind, ["plant_fern_a", "plant_tall_grass_a", "plant_shrub_a", "rock_granite_d"])
	var each := {"meadow": 0.55, "dry": 0.6, "fern": 0.5}.get(kind, 1.1) as float
	for s: float in [-1.0, 1.0]:
		var a := 0.6
		while a < meters + 8.0:
			var far := rng.randf()
			out.append({"x": s * lerpf(1.7, 6.0, far * far), "along": a, "sprite": plant(plants[rng.randi() % plants.size()], season, snow), "ppm": rng.randf_range(125.0, 165.0), "flip": rng.randf() < 0.5, "small": true})
			a += each * rng.randf_range(0.6, 1.5)
	return out


static func plant(name: String, season: int, snow: float) -> String:
	return M.plant_path(name, season, snow)


## Camp 4 round the far tree: the tents and the table behind it, the fire
## ring to one side, and crash pads and a cooler lying about.
static func _camp_things(meters: float) -> Array[Dictionary]:
	return [
		{"x": -5.2, "along": meters + 5.6, "sprite": "buildings/camp4_tent_dome_0.png", "ppm": 31.0},
		{"x": 4.4, "along": meters + 6.6, "sprite": "buildings/camp4_tent_canvas.png", "ppm": 33.0},
		{"x": 7.6, "along": meters + 4.4, "sprite": "buildings/camp4_tent_dome_2.png", "ppm": 31.0},
		{"x": -2.5, "along": meters + 6.4, "sprite": "clutter/picnic_table.png", "ppm": 32.0},
		{"x": -3.9, "along": meters + 2.7, "sprite": "curry/woodpile.png", "ppm": 42.0},
		{"x": 2.9, "along": meters + 2.6, "sprite": "clutter/camp_cooler.png", "ppm": 48.0},
		{"x": -3.3, "along": meters * 0.55, "sprite": "clutter/camp_crashpad.png", "ppm": 44.0, "small": true},
		{"x": 5.4, "along": meters * 0.34, "sprite": "clutter/camp_crashpad.png", "ppm": 44.0, "small": true, "flip": true},
	]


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
