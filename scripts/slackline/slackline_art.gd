class_name SlacklineArt
extends RefCounted
## Still pictures for the slackline and the camp games, painted at the full
## 960 x 540 (MiniArt) in the light of the hour, out of the park's own trees
## and boulders: the clearing that volleyball, the Classic and the mule string
## stand in, and the stump at the end of the Camp 4 line. The slackline's own
## layered setting is SlacklineScenery.

const P := preload("res://scripts/climb/art/climb_paint.gd")
const M := preload("res://scripts/ui/mini_art.gd")
const SCREEN := Vector2i(480, 270)
## The campground floor, the same for every line.
const GROUND_Y := 232
const DARK := Color("2a1b14")
## The trees that frame a clearing: which, and where its foot stands across.
const SIDES := [
	["tree_ponderosa_a", 30], ["tree_lodgepole_b", 112], ["tree_lodgepole_a", 186],
	["tree_lodgepole_c", 806], ["tree_ponderosa_c", 876], ["tree_lodgepole_a", 938],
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


## A quiet clearing in the woods for [param pal] (a ClimbSky palette), 960 x
## 540: a far line of pines, nearer trees down both sides and the forest
## floor. The sky and the middle are left clear for the view from there
## ([method MiniArt.far_view]) to stand behind it.
static func clearing(pal: Dictionary, seed_value: int) -> Image:
	var im := P.make(M.FULL.x, M.FULL.y)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var gy := GROUND_Y * 2
	# the far edge of the woods, taller toward the sides
	var x := -10
	while x < M.FULL.x + 20:
		var side := absf(x / float(M.FULL.x) - 0.5) * 2.0
		M.far_pine(im, x, gy - 58 + rng.randi_range(-6, 6), int(rng.randf_range(54.0, 84.0) + side * side * 74.0), rng, pal, 0.14)
		x += 20 + rng.randi_range(-7, 8)
	# the shady floor under them, with trunks going back into the dark
	var floor_dk := ClimbProps._lit(Color("1d3326"), pal)
	var floor_md := ClimbProps._lit(Color("2c4a30"), pal)
	for xx in M.FULL.x:
		var brush := gy - 72 + int(P.smooth_noise(xx * 0.05, 3.0, 5) * 14.0 + P.noise(xx / 3, 1, 9) * 4.0)
		P.rect(im, xx, brush, 1, 22, floor_md)
		P.rect(im, xx, brush + 22, 1, gy - brush - 22, floor_dk)
	var trunk := ClimbProps._lit(Color("47301f"), pal).lerp(floor_dk, 0.4)
	for i in 40:
		var tx := rng.randi_range(0, M.FULL.x - 4)
		var top := gy - rng.randi_range(22, 46)
		P.rect(im, tx, top, 3, gy - top, trunk)
	# nearer pines down the sides, the middle left open
	for i in SIDES.size():
		var spec: Array = SIDES[i]
		M.stamp(im, "ahwahnee/%s.png" % spec[0], int(spec[1]) + rng.randi_range(-10, 10), gy - 8 + rng.randi_range(-4, 4), pal, 0.12, rng.randf() < 0.5)
	SlacklineScenery.paint_ground(im, pal, rng, {"ground": "duff"}, GameClock.season, 0.0)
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
