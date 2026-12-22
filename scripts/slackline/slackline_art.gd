class_name SlacklineArt
extends RefCounted
## The Camp 4 screens' still pictures, painted at the full 960 x 540 (MiniArt)
## in the light of the hour: the sky and the far walls across the Valley
## (Glacier Point, Sentinel Rock and Cathedral Rocks, as you see them from
## Camp 4) and the campground under its pines, out of the park's own trees,
## tents and boulders. The slackline screen's layered setting is
## SlacklineScenery; this is the flat one other screens stand on.

const P := preload("res://scripts/climb/art/climb_paint.gd")
const M := preload("res://scripts/ui/mini_art.gd")
const SCREEN := Vector2i(480, 270)
## The campground floor, the same for every line.
const GROUND_Y := 232
const DARK := Color("2a1b14")
## What you see across the Valley from Camp 4 (ClimbLandscape landmarks).
const VIEW := [
	{"k": "glacier_point", "x": 420, "s": 1.3, "l": 0},
	{"k": "sentinel_rock", "x": 330, "s": 1.05, "l": 1},
	{"k": "cathedral_rocks", "x": 150, "s": 1.0, "l": 1},
	{"k": "sierra_crest", "x": 300, "s": 1.0, "l": 2},
]
## Who's watching a line: a ClimbProfiles.BELAYERS look, where they are (metres
## to the right of the line, and along it as a share of its length plus so many
## metres past), and whether they're sitting. Two are halfway along and two
## wait by the far tree.
const CROWD := [
	{"look": "wren_alvarez", "x": -2.1, "along": 1.0, "past": 1.5, "sit": true},
	{"look": "warren_harding", "x": -2.9, "along": 0.62, "past": 0.0, "sit": true},
	{"look": "beverly_johnson", "x": 2.3, "along": 1.0, "past": 2.2, "sit": false},
	{"look": "royal_robbins", "x": 3.8, "along": 0.4, "past": 0.0, "sit": true},
]
## Where the campfire burns on [method backdrop].
const FIRE := Vector2(214, 246)


## The whole still background for [param pal] (a ClimbSky palette), 960 x 540:
## sky, far walls, the forest round Camp 4, the boulders, tents and the dirt.
## Without [param camp] it's a quiet clearing anywhere in the park: the same
## woods with no tents. [param view] swaps the skyline (ClimbLandscape
## landmarks, laid out in menu units) for somewhere other than Camp 4.
static func backdrop(pal: Dictionary, seed_value: int, camp := true, view: Array = VIEW) -> Image:
	var im := M.sky(pal)
	for layer: Image in M.skyline(pal, view, seed_value):
		im.blend_rect(layer, Rect2i(Vector2i.ZERO, layer.get_size()), Vector2i.ZERO)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var gy := GROUND_Y * 2
	# The far edge of the campground: a hazy wall of pines.
	var x := -10
	while x < M.FULL.x + 20:
		M.far_pine(im, x, gy - 52 + rng.randi_range(-8, 8), rng.randi_range(120, 196), rng, pal, 0.34)
		x += 26 + rng.randi_range(-9, 9)
	# The shady forest floor under them, with trunks going back into the dark.
	var floor_dk := ClimbProps._lit(Color("1d3326"), pal)
	var floor_md := ClimbProps._lit(Color("2c4a30"), pal)
	for y in range(gy - 64, gy):
		var t := float(y - (gy - 64)) / 64.0
		for xx in M.FULL.x:
			# a soft dithered edge on top, then solid shade
			if t > 0.2 or P.dither(xx, y, t * 5.0):
				im.set_pixel(xx, y, floor_dk if t > 0.5 else floor_md)
	var trunk := ClimbProps._lit(Color("47301f"), pal).lerp(floor_dk, 0.4)
	for i in 40:
		var tx := rng.randi_range(0, M.FULL.x - 4)
		var top := gy - rng.randi_range(22, 54)
		P.rect(im, tx, top, 3, gy - top, trunk)
	# Nearer pines, cedars and black oaks.
	for i in 7:
		var near: String = ["tree_ponderosa_a", "tree_black_oak_a", "tree_incense_cedar_a", "tree_ponderosa_c"][i % 4]
		var at: int = [30, 118, 224, 312, 700, 836, 934][i]
		M.stamp(im, "ahwahnee/%s.png" % near, at + rng.randi_range(-16, 16), gy - 8 + rng.randi_range(-4, 4), pal, 0.12, rng.randf() < 0.5)
	SlacklineScenery.paint_ground(im, pal, rng, {"ground": "duff"}, GameClock.season, 0.0)
	if camp:
		SlacklineScenery.paint_camp(im, pal)
	else:
		M.stamp(im, "ahwahnee/rock_granite_c.png", 296, gy + 24, pal)
		M.stamp(im, "ahwahnee/rock_granite_d.png", 866, gy + 16, pal)
	return im


## The King Cobra stump at the end of the Camp 4 line, 64 x 80, with the
## six-pack on it unless [param taken].
static func stump(pal: Dictionary, taken: bool) -> Image:
	var im := P.make(64, 80)
	ClimbProps.shadow(im, 32, 76, 27, 4.0, 0.35)
	var wood := M.lit(M.sprite("curry/stump.png"), pal)
	var used := wood.get_used_rect()
	var top := 77 - used.size.y
	im.blend_rect(wood, used, Vector2i(32 - used.size.x / 2, top))
	if taken:
		return im
	var can := ClimbProps._lit(Color("2b2a30"), pal)
	var band := ClimbProps._lit(Color("d8a63b"), pal)
	var silver := ClimbProps._lit(Color("bdb8ae"), pal)
	for i in [3, 4, 5, 0, 1, 2]:
		var cx: int = 14 + (i % 3) * 13 + (5 if i >= 3 else 0)
		var cy := top - 20 + (0 if i < 3 else -5)
		P.rect(im, cx - 1, cy + 1, 13, 24, DARK)
		P.rect(im, cx, cy, 11, 26, DARK)
		P.rect(im, cx, cy + 2, 11, 22, can)
		P.rect(im, cx + 1, cy + 1, 9, 2, silver)
		P.rect(im, cx + 3, cy + 1, 5, 1, silver.darkened(0.3))
		P.rect(im, cx, cy + 9, 11, 7, band)
		P.rect(im, cx + 3, cy + 11, 5, 3, DARK)
		P.rect(im, cx + 2, cy + 3, 2, 20, can.lightened(0.28))
		P.rect(im, cx + 9, cy + 3, 2, 20, can.darkened(0.3))
		P.rect(im, cx + 1, cy + 24, 9, 1, silver)
	# the plastic rings holding them together
	P.rect(im, 13, top - 15, 44, 2, Color(0.9, 0.9, 0.85, 0.5))
	return im
