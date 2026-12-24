class_name SlacklineScenery
extends RefCounted
## What stands behind and around a slackline, for every place the game lets you
## walk one: Camp 4's three lines and your own line rigged between two trees
## anywhere in the park (TravelSlackline). Each area gets its true setting from
## data/slackline/scenery.json (tools/slackline/make_scenery.py writes it): the
## painted view of the real country that stands nearest to it (VistaPicture)
## and a terrain (which trees, which ground, a lake or river).
##
## Everything nearer than that is placed in metres: the trees, tents and
## boulders by [method things], the tufts, cones and stones of the ground by
## [method litter]. SlackStage draws each at its own distance. Their pictures
## are the park's own sprites, and the boughs and litter that
## tools/slackline/paint_woods.py paints and tools/blender/slack_woods.py
## models. SlacklineLife adds what moves.

const P := preload("res://scripts/climb/art/climb_paint.gd")
const M := preload("res://scripts/ui/mini_art.gd")
const DATA_PATH := "res://data/slackline/scenery.json"
const GROUND_Y := 232
## The row where the ground gives out into the far country, a little under the
## horizon (SlackView.HORIZON).
const FOOT := 157
const DARK := Color("2a1b14")
## The ground's row in [method paint_ground], in game pixels.
const G2 := GROUND_Y * 2
## The pictures of tools/slackline/paint_woods.py: a bough's cell, where it
## leaves its trunk, how many of the row are boughs (the rest are limbs seen
## end on), and a piece of litter's cell and foot.
const WOODS := "slackline/"
const BOUGH_CELL := Vector2i(208, 136)
const BOUGH_ROOT := Vector2(4, 78)
const BOUGHS := 5
const CLUMPS := 3
const BIT_CELL := Vector2i(40, 40)
const BIT_FOOT := Vector2(20, 38)
const BITS := 10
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


## The setting for [param region_id] ("" is Camp 4): {"region",
## "terrain", "vista" (a painted view's id), "bearing" (which way it looks)}.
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
	var far := ["vista_pothole_dome", 168] if Climate.zone(region_id, hub_id) == "subalpine" else ["topout_swan_slab", 196]
	return {"region": rid, "terrain": terrain, "vista": entry.get("vista", far[0]), "bearing": float(entry.get("bearing", far[1]))}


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


## Pixels to a metre a bough and a piece of litter are painted at (their
## nearest look).
const BOUGH_PPM := 66.0
const BIT_PPM := 92.0


## The row of boughs a tree of species [param sp] is hung with now, or "" for
## one with none in sight.
static func boughs_of(sp: String, crown: String, season: int, snow: float) -> String:
	if crown == "high":
		return ""
	if crown == "leaves":
		if season == GameClock.Season.WINTER or snow > 0.45:
			return "boughs_bare"
		return "boughs_%s%s" % ["aspen" if sp == "aspen" else "leaf", "_fall" if season == GameClock.Season.FALL else ""]
	var kind: String = {"fir": "fir", "hemlock": "fir", "cedar": "cedar", "juniper": "cedar", "sequoia": "cedar"}.get(sp, "pine")
	return "boughs_%s%s" % [kind, "_winter" if snow > 0.2 else ""]


## The limbs on a tree of species [param sp], the topmost first: a list of
## {"h" (metres up), "side" (1 right), "reach" (its length as you see it, as a
## share of the painted one), "cell", "front" (this side of the trunk), "size"
## (how big it's drawn), "off" (metres right of the trunk), "dark" (0..1, how
## far in the shade)}. They stand all
## round the trunk, so the crown has a near side and a far one.
static func crown_of(sp: String, trunk: Dictionary, tall: float, young: bool, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if trunk.crown == "high":
		return out
	var leafy: bool = trunk.crown == "leaves"
	var slim := sp in ["fir", "hemlock", "cedar", "lodgepole", "sequoia"]
	var low: float = trunk.boughs
	var full := (0.6 if young else 1.0) * (0.74 if slim else 1.0) * (1.25 if leafy else 1.0)
	# a limb seen end on is painted in the middle of its cell
	var middle := (BOUGH_CELL.x * 0.5 - BOUGH_ROOT.x) / BOUGH_PPM
	var h := low + rng.randf_range(0.0, 0.5)
	var turn := rng.randf() * TAU
	while h < tall:
		var up := (h - low) / (tall - low)
		# a pine's crown is widest a third of the way up, a fir's at its foot
		var shape := lerpf(1.0, 0.16, up) if slim else (lerpf(0.72, 1.0, up / 0.3) if up < 0.3 else lerpf(1.0, 0.24, (up - 0.3) / 0.7))
		turn += 2.4 + rng.randf_range(-0.3, 0.3)
		var across := cos(turn)
		var near := sin(turn) > 0.0
		var size := full * shape * rng.randf_range(0.86, 1.14)
		var limb := {"h": h, "side": 1.0 if across > 0.0 else -1.0, "front": near, "size": size, "dark": 0.0 if near else 0.42 + 0.3 * absf(sin(turn))}
		if absf(across) < 0.55:
			limb.merge({"cell": BOUGHS + rng.randi() % CLUMPS, "reach": 1.0, "off": (across * 1.1 - float(limb.side) * middle) * size})
		else:
			limb.merge({"cell": rng.randi() % BOUGHS, "reach": lerpf(0.5, 1.0, absf(across)), "off": 0.0})
		out.append(limb)
		h += (0.14 if young else (0.2 if slim else 0.27)) * rng.randf_range(0.7, 1.3) * (1.5 if leafy else 1.0)
	out.reverse()
	return out


# ---------------------------------------------------------------- the clearing

## The clearing's floor for the slack_ground shader: five steps, dark to
## light, then the two of the path worn across it.
static func floor_colors(t: Dictionary, pal: Dictionary, season: int, snow: float) -> Array[Color]:
	var hexes: Array = ["38282a", "573c30", "775338", "96704a", "bd9560", "a07c56", "c09c70"]
	match t.get("ground", "duff"):
		"fern":
			hexes = ["2a2c28", "444430", "655a3c", "82714a", "a8945e", "8c7250", "ac9068"]
		"meadow":
			hexes = ["2c4a30", "41692f", "5d8a36", "84ab42", "b4cc5c", "9c8450", "c0a468"]
			if season == GameClock.Season.FALL:
				hexes = ["5c4630", "84662f", "ab883c", "cfac52", "e8cd7a", "9c8450", "c0a468"]
		"granite":
			hexes = ["5a5468", "827a8a", "a69ea4", "c8beb8", "e8dfd0", "b4a48c", "d0c2a8"]
		"gravel":
			hexes = ["564b48", "77685a", "998670", "b8a485", "d4c3a0", "a8906c", "c8b08a"]
		"dry":
			hexes = ["745634", "99763c", "bd994c", "d8ba66", "eed68a", "a88654", "c8a870"]
	if snow > 0.3:
		hexes = ["8ea2c8", "b2c4e0", "d2dff0", "eaf1fa", "ffffff", "a4b4d0", "c4d2e6"]
	var out: Array[Color] = []
	for hx: String in hexes:
		out.append(ClimbProps._lit(Color(hx), pal))
	return out


## How far along (metres from the first tree) the ground of terrain [param t]
## goes behind a line of [param meters]: to the water, to a brink, or into the
## woods, and where the water starts and ends (both 0 if there is none). The
## shore curls round toward you on the left ([method shore_at]).
static func reach_of(t: Dictionary, meters: float) -> Dictionary:
	var out := {"end": meters + 46.0, "shore": 0.0, "bank": 0.0, "drop": false}
	match t.get("water", "none"):
		"lake":
			out.merge({"shore": meters + 6.5, "bank": 1000.0, "end": 1000.0}, true)
		"river":
			out.merge({"shore": meters + 7.0, "bank": meters + 19.0}, true)
	if t.get("drop", false):
		out.merge({"end": meters + 4.6, "drop": true}, true)
	return out


## Where the water starts at [param x] metres right of the line, for a shore
## that lies [param shore] metres along behind the far tree. The slack_ground
## shader curls it the same way.
static func shore_at(shore: float, x: float) -> float:
	return shore - 1.25 * maxf(-x - 3.5, 0.0)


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
	var land := reach_of(t, meters)
	var dry := func(x: float, along: float) -> bool: return along < float(land.end) - 1.0 and (land.shore == 0.0 or along < shore_at(land.shore, x) - 1.5 or along > float(land.bank) + 1.0)
	# trees either side, standing back further the further off they are, so the
	# country shows between them
	var gap := lerpf(6.0, 22.0, open)
	for s: float in [-1.0, 1.0]:
		var a := rng.randf_range(4.0, 4.0 + gap * 0.6)
		while a < meters + 9.0:
			var x := s * (rng.randf_range(5.2, 7.6) + a * 0.11)
			if dry.call(x, a):
				out.append({"x": x, "along": a, "tree": _pick(trees, rng)})
			a += gap * rng.randf_range(0.7, 1.4)
	# the woods across the clearing: the park's own trees, whole
	if not land.drop:
		for i in int(lerpf(64.0, 16.0, open)):
			var past := 11.0 + 34.0 * float(i) / lerpf(64.0, 16.0, open) + rng.randf_range(-1.0, 1.0)
			var s := -1.0 if i % 2 == 0 else 1.0
			if not dry.call(s * 12.0, meters + past):
				continue
			var away := meters + past + SlackView.BACK
			var sp := _pick(trees, rng)
			var young := rng.randf() < 0.3
			var tall: float = {"oak": 11.0, "cottonwood": 15.0, "aspen": 10.0, "juniper": 8.0, "whitebark": 9.0, "sequoia": 42.0, "hemlock": 17.0, "lodgepole": 18.0, "graypine": 14.0}.get(sp, 23.0)
			var path := tree_path(sp, rng, season, snow)
			var high := float(M.sprite(path).get_used_rect().size.y)
			out.append({"x": s * away * lerpf(0.24, 1.5, pow(rng.randf(), 1.4)), "along": meters + past, "sprite": path,
				"ppm": high / (tall * rng.randf_range(0.8, 1.15) * (0.4 if young else 1.0)), "flip": rng.randf() < 0.5})
	# where the woods are thick, a stand of younger trees closes them off at the
	# back, so the painted view starts above it
	if not land.drop and land.shore == 0.0 and open < 0.3:
		var stand := meters + 45.5
		var x := -1.45
		while x < 1.45:
			var path := tree_path(_pick(trees, rng), rng, season, snow)
			var high := float(M.sprite(path).get_used_rect().size.y)
			out.append({"x": x * (stand + SlackView.BACK), "along": stand + rng.randf_range(-1.5, 0.0), "sprite": path,
				"ppm": high / rng.randf_range(9.0, 17.0), "flip": rng.randf() < 0.5})
			x += rng.randf_range(0.03, 0.055)
	# boulders, further out
	for i in int(meters / 9.0) + 3:
		var s := -1.0 if i % 2 == 0 else 1.0
		var n: String = ["a", "b", "c", "d"][rng.randi() % 4]
		var x := s * rng.randf_range(3.6, 7.5)
		var a := rng.randf_range(1.0, meters + 4.0)
		if dry.call(x, a):
			out.append({"x": x, "along": a, "sprite": plant("rock_granite_" + n, season, snow), "ppm": 84.0, "flip": rng.randf() < 0.5})
	if camp:
		out.append_array(_camp_things(meters))
	# bushes along both sides, and more of them where the woods begin
	var plants: Array = {"meadow": ["plant_tall_grass_a", "plant_willow_low_a"], "dry": ["plant_tall_grass_a", "plant_tall_grass_b"],
		"granite": ["plant_pinemat_a", "plant_pinemat_b", "rock_granite_c"], "gravel": ["plant_sedge", "plant_willow_low_a"],
		"fern": ["plant_fern_a", "plant_fern_b", "plant_bracken"]}.get(kind, ["plant_fern_a", "plant_shrub_a", "plant_shrub_a"])
	if snow > 0.3:
		plants = ["rock_granite_c", "rock_granite_d", "plant_shrub_a"]
	var bush := func(x: float, along: float) -> void:
		if dry.call(x, along):
			out.append({"x": x, "along": along, "sprite": plant(plants[rng.randi() % plants.size()], season, snow), "ppm": rng.randf_range(78.0, 120.0), "flip": rng.randf() < 0.5, "small": true, "dark": 0.3 * (1.0 - open)})
	for s: float in [-1.0, 1.0]:
		var a := 1.0
		while a < meters + 9.0:
			bush.call(s * rng.randf_range(2.6, 6.5), a)
			a += rng.randf_range(1.8, 4.2)
		if not land.drop:
			for i in 9:
				bush.call(s * rng.randf_range(2.0, 13.0), meters + rng.randf_range(9.0, 22.0))
	return out


## The row of litter that lies on ground of terrain [param t] now.
static func litter_of(t: Dictionary, season: int, snow: float) -> String:
	var kind: String = t.get("ground", "duff")
	if snow > 0.3:
		return "litter_snow"
	if kind == "meadow" and season == GameClock.Season.FALL:
		return "litter_meadow_fall"
	return "litter_" + kind


## The tufts, needles, cones and stones on the ground about the line, the far
## ones first: {"x", "along" (metres), "cell", "flip", "size"}. They leave the
## worn path clear.
static func litter(t: Dictionary, meters: float, seed_value: int, snow: float) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 13 + int(meters)
	var kind: String = t.get("ground", "duff")
	var land := reach_of(t, meters)
	var out: Array[Dictionary] = []
	var thick: float = 0.7 if snow > 0.3 else {"meadow": 2.6, "dry": 1.9, "fern": 1.7, "gravel": 1.3, "granite": 0.7}.get(kind, 1.5)
	var end := minf(meters + 14.0, float(land.end) - 0.3)
	# it grows in patches, not evenly
	var patches := FastNoiseLite.new()
	patches.seed = seed_value
	patches.frequency = 0.22
	for i in int((end + 2.0) * 18.0 * thick):
		var x := rng.randf_range(-9.0, 9.0)
		var along := rng.randf_range(-2.0, end)
		var here := patches.get_noise_2d(x, along)
		var cell := rng.randi() % BITS
		var grows := cell < 4
		if land.shore > 0.0 and along > shore_at(land.shore, x) - 0.4:
			continue
		if absf(x) < 0.55 + 0.25 * here or (grows and here < rng.randf_range(-0.25, 0.3)):
			continue
		out.append({"x": x, "along": along, "cell": cell, "flip": rng.randf() < 0.5, "size": rng.randf_range(0.75, 1.25)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.along > b.along)
	return out


static func plant(name: String, season: int, snow: float) -> String:
	return M.plant_path(name, season, snow)


## Camp 4 round the far tree: the tents and the table behind it, the fire
## ring to one side, and a crash pad and a cooler by the fire.
static func _camp_things(meters: float) -> Array[Dictionary]:
	return [
		{"x": -5.2, "along": meters + 5.6, "sprite": "buildings/camp4_tent_dome_0.png", "ppm": 31.0},
		{"x": 4.4, "along": meters + 6.6, "sprite": "buildings/camp4_tent_canvas.png", "ppm": 33.0},
		{"x": 7.6, "along": meters + 4.4, "sprite": "buildings/camp4_tent_dome_2.png", "ppm": 31.0},
		{"x": -2.5, "along": meters + 6.4, "sprite": "clutter/picnic_table.png", "ppm": 32.0},
		{"x": -3.9, "along": meters + 2.7, "sprite": "curry/woodpile.png", "ppm": 42.0},
		{"x": 2.9, "along": meters + 2.6, "sprite": "clutter/camp_cooler.png", "ppm": 48.0},
		{"x": 5.6, "along": meters + 3.6, "sprite": "clutter/camp_crashpad.png", "ppm": 44.0, "small": true, "flip": true},
	]
