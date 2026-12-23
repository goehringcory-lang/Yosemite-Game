class_name ClimbGround
extends RefCounted
## What stands at the foot of a climb and on top of it, put on ClimbWall's
## finished picture at full size: the park's own trees, plants, tents and
## boulders (the sprites you walk past outside, MiniArt.stamp), so the ground
## you leave is the ground you came from.
##
## GROUNDS and TOPS list the pieces: "name x y", the middle of the foot at
## column x (0..644, the wall picture) and y rows below the ground line (or,
## on a top, below the rock's upper edge there). A name without a folder is
## one of assets/sprites/ahwahnee's plants, in its picture for the season. A
## "<" after the row turns it round; "people/..." is somebody standing there.

const P := preload("res://scripts/climb/art/climb_paint.gd")
const L := preload("res://scripts/climb/art/climb_layout.gd")

## Ground colours: dark, base, light, lightest, then grass dark, grass, lit.
const SOILS := {
	"duff": ["5e4636", "7c6046", "967754", "b3966a", "3c6634", "5a8c40", "86b450"],
	"meadow": ["3c6a38", "54883e", "74a648", "9cc65c", "3c6a38", "74a648", "b4d870"],
	"sand": ["94846c", "b5a27e", "cdbb92", "e2d2aa", "4c7438", "74a048", "a0c45c"],
	"gravel": ["77727c", "98929a", "b8b0ac", "d6cdbc", "5a7a48", "84a058", "b0bc6c"],
	"till": ["5c5c74", "7c7c8e", "9c9aa4", "bcb8b8", "5a7050", "7c9060", "a4ac78"],
}

## The snow that lies on them in winter, dark to light.
const SNOW := ["a3b1cb", "ccd8e8", "e6eef7", "fbfdff"]

const GROUNDS := {
	"curry": {"soil": "duff", "put": [
		"tree_incense_cedar_a 24 8", "tree_white_fir_c 104 4", "tree_black_oak_a 560 14", "tree_incense_cedar_c 634 10",
		"plant_manzanita 150 12", "plant_bracken 456 10", "plant_fern_a 196 9",
		"curry/tent_cabin_3 58 64", "curry/tent_cabin_12 586 74", "curry/lamp_post 122 74", "rock_granite_c 486 40",
		"curry/woodpile 128 100", "clutter/wild_needles_a 240 46", "clutter/wild_cones 330 60", "clutter/wild_leaves 420 52",
		"clutter/picnic_table 500 116", "plant_shrub_a 20 104", "tree_dogwood_bloom_a 640 150", "clutter/wild_twigs 300 110", "plant_fern_b 392 134"]},
	"camp4": {"soil": "duff", "put": [
		"tree_ponderosa_a 40 8", "tree_live_oak_a 596 16", "tree_incense_cedar_b 128 5", "plant_manzanita 480 12", "plant_deerbrush 180 10",
		"buildings/camp4_tent_dome_0 64 66", "buildings/camp4_tent_dome_2 134 92", "buildings/camp4_tent_canvas 580 80",
		"rock_granite_b 500 48", "clutter/camp_chair 176 86", "buildings/camp4_table_rack 66 124", "clutter/camp_clothesline 520 112",
		"clutter/camp_haulbag 26 72", "buildings/camp4_fire_ring_cold 470 118", "clutter/wild_needles_b 250 50", "clutter/wild_leaves 380 60",
		"log_stump 596 130", "clutter/wild_cones 310 96"]},
	"valley_forest": {"soil": "duff", "put": [
		"tree_douglas_fir_a 30 8", "tree_live_oak_b 120 14", "tree_white_fir 520 6", "tree_incense_cedar_a 584 14", "tree_black_oak_c 640 20",
		"plant_fern_a 180 10", "plant_fern_b 470 10", "plant_bracken 440 14", "rock_mossy_a 86 44", "rock_mossy_b 540 46",
		"scenery/log_fallen_fir 560 96", "plant_deerbrush 24 70", "clutter/wild_leaves 240 46", "clutter/wild_needles_a 330 56",
		"plant_wildflowers_c 156 74", "clutter/wild_seedling 420 76", "plant_columbine 128 98", "clutter/wild_twigs 280 104", "rock_granite_c 40 128", "plant_fern_a 640 130"]},
	"half_dome_forest": {"soil": "duff", "put": [
		"tree_jeffrey_a 36 8", "tree_white_fir_c 116 5", "tree_red_fir_a 540 8", "tree_jeffrey_c 610 16", "plant_huckleberry_oak_a 178 10",
		"plant_pinemat_a 460 10", "rock_granite_b 76 48", "rock_granite_c 502 46", "scenery/rock_erratic 588 90", "clutter/wild_slab_a 250 50",
		"plant_greenleaf_manzanita_a 28 86", "clutter/wild_cones 340 56", "clutter/wild_needles_a 420 60", "log_fallen_a 116 110", "clutter/wild_pebbles 300 96", "plant_lupine 500 120"]},
	"ahwahnee": {"soil": "duff", "put": [
		"tree_black_oak_b 60 12", "tree_incense_cedar_b 150 6", "tree_maple_a 566 16", "tree_white_fir_b 636 10", "plant_azalea_a 196 10",
		"plant_fern_a 466 10", "rock_mossy_a 500 42", "garden_bench 96 66", "lamp_wrought 34 78", "garden_flowerbed_a 134 98", "plant_fern_b 600 62",
		"clutter/wild_leaves 240 48", "clutter/wild_leaves 350 64 <", "plant_wildflowers_a 440 80", "garden_table_umbrella 560 128", "plant_shrub_b 24 126", "clutter/wild_twigs 300 104"]},
	"el_cap_meadow": {"soil": "duff", "put": [
		"tree_ponderosa_b 34 8", "tree_live_oak_a 130 14", "tree_ponderosa_d 540 8", "tree_black_oak_a 624 18", "plant_manzanita 470 10", "plant_whiteleaf_manzanita 190 10",
		"rock_granite_a 88 58", "rock_granite_c 500 44", "rock_granite_d 170 52", "scenery/rock_split_erratic 590 98", "clutter/camp_haulbag 236 26", "clutter/camp_jug 256 30",
		"clutter/camp_rope 150 78", "clutter/wild_leaves 330 50", "clutter/wild_dry_grass 420 66", "plant_deerbrush 24 104", "clutter/wild_twigs 290 100", "plant_tall_grass_a 470 118", "plant_poppy 384 110"]},
	"tuolumne": {"soil": "gravel", "put": [
		"tree_lodgepole_b 36 8", "tree_lodgepole_a 96 6", "tree_whitebark 560 12", "tree_lodgepole_d 626 10", "plant_red_heather 180 8",
		"plant_wildflowers_b 460 8", "rock_granite_b 90 54", "scenery/rock_balanced 512 60", "clutter/wild_slab_a 250 44", "clutter/wild_slab_b 390 60",
		"plant_lupine_high 150 70", "plant_paintbrush 440 84", "plant_pinemat_b 330 56", "clutter/wild_pebbles 290 90", "tree_juniper_b 610 104", "plant_cushion_a 210 100", "clutter/wild_sedge 480 116"]},
	"moraine": {"soil": "till", "put": [
		"rock_granite_a 50 30", "rock_granite_b 140 26", "rock_granite_c 204 12", "rock_granite_a 560 38 <", "rock_granite_b 630 26", "rock_granite_d 470 12",
		"lyell/snow_patch_1 300 52", "scenery/rock_erratic 104 92", "lyell/snow_patch_2 540 104", "clutter/wild_slab_a 230 78", "rock_granite_c 430 78 <",
		"plant_cushion_a 180 60", "plant_cushion_b 390 48", "clutter/wild_pebbles 340 100", "lyell/krummholz_1 30 126", "rock_granite_d 610 134"]},
	"bridalveil_talus": {"soil": "duff", "put": [
		"tree_douglas_fir_b 40 6", "tree_live_oak_b 590 14", "tree_snag 136 6", "rock_granite_a 66 40", "rock_granite_b 150 24", "rock_granite_c 208 10",
		"rock_granite_a 540 44 <", "rock_granite_b 626 34 <", "rock_granite_d 462 12", "plant_deerbrush 486 18", "rock_granite_b 40 96 <", "rock_mossy_a 170 84",
		"plant_fern_a 110 62", "rock_granite_c 490 88", "rock_granite_a 590 128", "plant_bracken 250 60", "rock_granite_d 330 70", "rock_mossy_b 410 104", "clutter/wild_leaves 290 40"]},
	"mist_wall": {"soil": "duff", "put": [
		"tree_douglas_fir_a 40 6", "tree_alder_a 580 8", "rock_mossy_a 70 40", "rock_mossy_b 160 24", "rock_mossy_a 530 44 <", "plant_fern_a 208 10",
		"plant_fern_b 460 12", "plant_fern_a 110 66", "rock_mossy_b 440 70 <", "rock_granite_a 610 96", "plant_columbine 260 60", "plant_fern_b 330 80", "plant_monkeyflower 390 56"]},
}

const TOPS := {
	"tree_ledge": ["tree_jeffrey_b 70 6", "tree_live_oak_a 176 8", "tree_ponderosa_c 520 6", "plant_manzanita 250 5", "plant_greenleaf_manzanita_a 462 5", "rock_granite_c 300 7", "clutter/wild_needles_a 400 9", "plant_huckleberry_oak_b 24 6"],
	"anchor": ["tree_live_oak_b 90 8", "tree_black_oak_a 540 8", "plant_manzanita 196 5", "rock_granite_c 264 7", "plant_deerbrush 470 5", "plant_tall_grass_a 340 5", "clutter/wild_leaves 420 9"],
	"rim": ["glacier/gp_jeffrey_a 40 -4", "glacier/gp_red_fir_a 590 -4", "glacier/geology_hut 486 -4", "glacier/gp_jeffrey_b 556 -2", "plant_greenleaf_manzanita_a 100 2",
		"people/visitor_tourist 150 2", "people/traveler_hotel_guest 196 2", "people/stargazer_mom 262 2", "people/stargazer_kid 288 2", "people/visitor_photographer 356 2", "people/traveler_day_hiker 420 2",
		"rail 0 10"],
	"chimney_top": ["tree_jeffrey_a 80 6", "tree_white_fir_b 540 6", "tree_live_oak_a 480 8", "rock_granite_b 210 8", "plant_manzanita 140 5", "plant_huckleberry_oak_a 280 5", "clutter/wild_slab_a 420 9"],
	"arches_top": ["tree_jeffrey_c 70 8", "tree_ponderosa_a 160 6", "tree_jeffrey_a 530 6", "plant_whiteleaf_manzanita 230 5", "plant_manzanita 470 5", "clutter/wild_needles_b 380 9", "rock_granite_d 300 6"],
	"column_top": ["tree_jeffrey_b 110 6", "tree_juniper_a 520 8", "plant_manzanita 200 5", "rock_granite_b 270 8", "plant_pinemat_a 440 4", "rock_granite_d 470 7"],
	"el_cap_top": ["tree_jeffrey_c 130 8", "tree_juniper_b 520 8", "tree_jeffrey_b 40 6", "rock_granite_b 220 8", "plant_manzanita 280 5", "plant_pinemat_a 450 4", "scenery/rock_erratic 570 9", "clutter/wild_slab_a 340 9"],
	"spire_top": [],
	"peak_summit": [],
	"dome_top": ["buildings/crow_cairn 300 5", "clutter/wild_slab_a 220 7", "clutter/wild_slab_b 420 8", "rock_granite_d 150 6"],
	"glacier_ridge": ["rock_granite_c 90 8", "rock_granite_d 236 6", "rock_granite_d 150 7 <"],
	"boulder_top": ["clutter/wild_leaves 300 6", "clutter/wild_needles_a 420 7"],
}
## Tops steep enough that the rock falls away in shade to the right.
const PEAKS := ["spire_top", "peak_summit", "dome_top", "glacier_ridge", "boulder_top"]


# ------------------------------------------------------------- at the foot

## Paints the ground at the foot of the wall [param im]. Returns the picture,
## [param wide] pixels across, for the ground runs on past the wall's edge under
## the view.
static func paint_base(im: Image, kind: String, state: ClimbState, pal: Dictionary, seed_value: int, wide := 0) -> Image:
	var spec: Dictionary = GROUNDS.get(kind, {})
	if spec.is_empty():
		return im
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 5
	var wall_w := im.get_width()
	var h := im.get_height()
	if wide > wall_w:
		var wall := im
		im = Image.create_empty(wide, h, false, wall.get_format())
		im.blit_rect(wall, Rect2i(0, 0, wall_w, h), Vector2i.ZERO)
	var w := im.get_width()
	var y0 := (int(L.wall_px(state.top_row, 0, 0).y) + 7) * 2
	var winter := GameClock.season == GameClock.Season.WINTER
	var cols: Array[Color] = []
	for hex: String in SOILS[spec.soil]:
		var c := Color(hex)
		if winter:
			c = Color(SNOW[cols.size()]) if cols.size() < SNOW.size() else c.lerp(Color("eef4f8"), 0.45)
		cols.append(ClimbProps._lit(c, pal))
	# The rock darkens where it meets the ground.
	var shade := P.make(w, 26)
	for k in 3:
		shade.fill_rect(Rect2i(0, 26 - [26, 14, 6][k], w, 26), Color(0.08, 0.06, 0.16, [0.14, 0.26, 0.4][k]))
	im.blend_rect_mask(shade, im.get_region(Rect2i(0, y0 - 24, w, 26)), Rect2i(0, 0, w, 26), Vector2i(0, y0 - 24))
	var tops := PackedInt32Array()
	tops.resize(w)
	for x in w:
		var y := y0 + int(P.smooth_noise(x * 0.021, 1.0, seed_value) * 7.0 + P.smooth_noise(x * 0.11, 4.0, seed_value) * 3.0) - 3
		tops[x] = mini(y, h)
		im.fill_rect(Rect2i(x, y, 1, h - y), cols[1])
	_mottle(im, tops, cols, rng, w, h)
	for x in w:
		im.fill_rect(Rect2i(x, tops[x], 1, 2), cols[3] if P.smooth_noise(x * 0.06, 2.0, 5) > 0.4 else cols[2])
	_grass(im, tops, 0, w, cols, rng, 0.55 if spec.soil != "till" else 0.12)
	var put: Array = (spec.put as Array).duplicate()
	if state.route.boulder:
		put.append_array(["buildings/camp4_crash_pad 336 18", "buildings/camp4_crash_pad 404 22 <", "clutter/camp_crashpad 282 22"])
	# Past the wall only its brush and stones, low enough to leave the view open.
	put = put.filter(func(item: String) -> bool:
		var part := item.split(" ")
		return wide <= wall_w or not part[0].begins_with("tree_") or int(part[1]) < wall_w - 24 or int(part[2]) > 40)
	var low := put.filter(func(item: String) -> bool: return item.begins_with("plant_") or item.begins_with("clutter/wild_") or "rock_" in item)
	for x in range(wall_w + 30, w, 46):
		var piece: String = (low[rng.randi_range(0, low.size() - 1)] as String).get_slice(" ", 0)
		put.append("%s %d %d%s" % [piece, x + rng.randi_range(-14, 14), rng.randi_range(6, 130), " <" if rng.randf() < 0.5 else ""])
	_place(im, put, func(_x: int) -> int: return y0, pal, true)
	return im


## Swells of light and dark lying flat on the ground, then its small litter.
static func _mottle(im: Image, tops: PackedInt32Array, cols: Array[Color], rng: RandomNumberGenerator, w: int, h: int) -> void:
	var y0 := tops[0]
	for i in w / 7:
		var y := y0 + 6 + int(pow(rng.randf(), 1.3) * (h - y0 - 8))
		var far := clampf((y - y0) / 160.0, 0.2, 1.0)
		var x := rng.randi_range(0, w - 1)
		var rx := rng.randi_range(14, 60)
		var ry := maxi(int(rng.randf_range(2.0, 5.0) * far + 0.5), 1)
		var c: Color = cols[2] if i % 3 else cols[0]
		if i % 4 == 1 and (x < 190 or x > 440):
			# grass away from where everyone walks
			c = cols[4] if i % 8 == 1 else cols[5]
		for dy in range(-ry, ry + 1):
			var half := int(rx * sqrt(1.0 - float(dy * dy) / ((ry + 0.5) * (ry + 0.5)))) + rng.randi_range(-3, 3)
			for xx in [x - half, x - half + rng.randi_range(4, 12)]:
				if y + dy > tops[clampi(xx, 0, w - 1)] + 3 and y + dy > tops[clampi(xx + half * 2, 0, w - 1)] + 3:
					im.fill_rect(Rect2i(xx, y + dy, half * 2 - rng.randi_range(0, 8), 1), c)
	for i in w * 7 / 3:
		var x := rng.randi_range(0, w - 3)
		var y := tops[x] + 3 + int(pow(rng.randf(), 1.2) * (h - tops[x] - 4))
		if y >= h - 1:
			continue
		var k := rng.randi_range(0, 5)
		if k < 3:
			im.fill_rect(Rect2i(x, y, rng.randi_range(1, 3), 1), cols[[0, 3, 2][k]])
		elif k == 4 and (x < 200 or x > 430):
			im.fill_rect(Rect2i(x, y - 3, 1, 4), cols[5])
			im.fill_rect(Rect2i(x + 2, y - 2, 1, 3), cols[4])
			P.px(im, x, y - 3, cols[6])
		elif k == 3 and y > tops[x] + 12:
			# a little stone, lit on top
			im.fill_rect(Rect2i(x, y, 3, 1), cols[3])
			im.fill_rect(Rect2i(x, y + 1, 3, 1), cols[0])


## Grass standing along an edge, in clumps, [param amount] of the way.
static func _grass(im: Image, tops: PackedInt32Array, x0: int, x1: int, cols: Array[Color], rng: RandomNumberGenerator, amount: float) -> void:
	for x in range(maxi(x0, 1), mini(x1, tops.size() - 1)):
		var n := P.smooth_noise(x * 0.05, 8.0, 13)
		if n > amount or rng.randf() < 0.25:
			continue
		var tall := rng.randi_range(2, 4 + int((amount - n) * 9.0))
		var y := tops[x]
		im.fill_rect(Rect2i(x, y - tall, 1, tall + 1), cols[5])
		P.px(im, x, y - tall, cols[6])
		if tall > 4:
			P.px(im, x + (1 if x % 2 else -1), y - tall - 1, cols[6])
		P.px(im, x, y, cols[4])


# ---------------------------------------------------------------- on top

static func paint_finish(im: Image, kind: String, state: ClimbState, pal: Dictionary, outline: PackedInt32Array, ramp: PackedColorArray, seed_value: int) -> void:
	if not TOPS.has(kind):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 9
	var w := im.get_width()
	var y_top := int(L.wall_px(state.top_row, state.top_row, 0).y) + 7
	var small := _profile(kind, y_top, int(L.GRID_X + 2.5 * L.COL_W), w / 2, seed_value)
	var tops := PackedInt32Array()
	tops.resize(w)
	for x in w:
		var a := small[x / 2]
		var b := small[mini(x / 2 + 1, w / 2 - 1)]
		tops[x] = maxi(int(lerpf(a, b, (x % 2) * 0.5) * 2.0 + P.smooth_noise(x * 0.18, 2.0, seed_value) * 3.0), 1)
	var edge := mini(outline[clampi(y_top, 0, outline.size() - 1)] * 2, w)
	var n := ramp.size()
	var peak := kind in PEAKS
	var dark := Color(0.09, 0.08, 0.2, 0.2)
	for x in w:
		var t := tops[x]
		im.fill_rect(Rect2i(x, 0, 1, t), Color(0, 0, 0, 0))
		if x >= edge:
			continue
		var d := tops[mini(x + 4, w - 1)] - tops[maxi(x - 4, 0)]
		var lit := ramp[n - 2] if d < 7 else ramp[n / 2]
		if d > 7:
			# falling away from the light: two flat steps of shade
			for k: int in [16, 44]:
				var deep := k + int(P.smooth_noise(x * 0.08, k, 6) * 10.0)
				_shade(im, x, t, deep, dark)
		elif d > -7:
			# a level top: you see a little of it, then its lip
			var lip := 5 + int(P.smooth_noise(x * 0.07, 5.0, 8) * 5.0)
			im.fill_rect(Rect2i(x, t, 1, lip), ramp[n - 3])
			im.fill_rect(Rect2i(x, t + lip, 1, 1), ramp[n - 1])
			_shade(im, x, t + lip + 1, 5, dark)
		im.fill_rect(Rect2i(x, t, 1, 2), lit)
		# the outline, unbroken down a steep side
		var from := mini(t, mini(tops[maxi(x - 1, 0)], tops[mini(x + 1, w - 1)])) - 1
		im.fill_rect(Rect2i(x, from, 1, t - from), ramp[1])
	var cols: Array[Color] = []
	for hex: String in SOILS["gravel" if peak else "duff"]:
		cols.append(ClimbProps._lit(Color(hex), pal))
	if not peak:
		_grass(im, tops, 0, edge - 4, cols, rng, 0.42)
	_place(im, TOPS[kind], func(x: int) -> int: return tops[clampi(x, 0, w - 1)], pal, false)


static func _shade(im: Image, x: int, y: int, tall: int, dark: Color) -> void:
	for yy in range(y, mini(y + tall, im.get_height())):
		var c := im.get_pixel(x, yy)
		if c.a > 0.5:
			im.set_pixel(x, yy, Color(c.lerp(Color(dark, 1.0), dark.a), c.a))


## The height of the rock's upper edge in every column (y of the first row of
## rock), by summit type. Everything above it is cleared to the sky.
static func _profile(kind: String, y_top: int, cx: int, w: int, seed_value: int) -> PackedInt32Array:
	var top := PackedInt32Array()
	top.resize(w)
	for x in w:
		var n := P.smooth_noise(x * 0.07, 3.0, seed_value) - 0.5
		var n2 := P.smooth_noise(x * 0.025, 7.0, seed_value) - 0.5
		var y := y_top - 12 + int(roundf(n * 3.0))
		match kind:
			"tree_ledge", "anchor", "chimney_top", "arches_top":
				y = y_top - 22 + int(roundf(n * 4.0 + n2 * 6.0))
			"boulder_top":
				# A rounded top, highest over the line, the sky behind it.
				var u := (x - cx) / 150.0
				y = y_top - 4 - int(14.0 * maxf(1.0 - u * u, 0.0)) + int(roundf(n * 2.0))
			"column_top":
				y = y_top - 24 + int(roundf(n2 * 22.0 + n * 3.0))
			"el_cap_top":
				y = y_top - 22 + int(roundf(n2 * 20.0 + n * 2.0))
			"spire_top":
				y = y_top - 3
				var dx := absf(x - cx)
				var hh := (56.0 - dx) / 0.52
				if hh > 0.0:
					hh = minf(hh, 92.0) + n * 10.0 + sin(x * 0.4) * 1.5
					if dx < 4.0:
						hh = 92.0 + (4.0 - dx) * 1.5
					y = y_top - 3 - int(hh)
			"peak_summit":
				y = y_top - 3
				var dxp := float(x - cx)
				var hp := (68.0 - absf(dxp)) / 0.62
				if hp > 0.0:
					hp = minf(hp, 92.0) + n * 8.0
					if dxp > 0.0 and dxp < 10.0:
						hp = 92.0
					elif dxp <= 0.0 and dxp > -8.0:
						hp = 85.0
					y = y_top - 3 - int(hp)
			"dome_top":
				var u := (x - (cx - 24)) / 170.0
				var hd := 58.0
				if u > 0.0:
					hd = 58.0 * sqrt(maxf(1.0 - u * u, 0.0))
				else:
					hd = 58.0 + u * 22.0
				y = y_top - 4 - int(hd) + int(roundf(n * 2.0))
			"glacier_ridge":
				var hg := 84.0 - maxf(0.0, x - 132.0) * 0.5 + n * 6.0
				y = y_top - 6 - maxi(int(hg), 0)
		top[x] = clampi(y, 0, y_top)
	return top


# ------------------------------------------------------------- the pieces

## Stamps [param list], furthest first. [param line] gives the ground's row at
## a column.
static func _place(im: Image, list: Array, line: Callable, pal: Dictionary, shadows: bool) -> void:
	var pieces: Array = []
	for item: String in list:
		var part := item.split(" ")
		pieces.append({"name": part[0], "x": int(part[1]), "y": int(part[2]), "flip": part.size() > 3})
	pieces.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.y < b.y)
	for p: Dictionary in pieces:
		var y: int = line.call(p.x) + p.y
		if p.name == "rail":
			_rail(im, line, p.y, pal)
			continue
		if (p.name as String).begins_with("people/"):
			_person(im, (p.name as String).trim_prefix("people/"), p.x, y, pal)
			continue
		var path := path_of(p.name)
		if path == "":
			continue
		if shadows and p.y > 20:
			var wide := mini(MiniArt.sprite(path).get_used_rect().size.x, 90)
			VistaArt._ell(im, p.x + 4, y - 1, wide / 2, 3, ClimbProps._lit(Color("4a3a3c"), pal))
		MiniArt.stamp(im, path, p.x, y, pal, 0.0, p.flip)
		# lamplight and lit windows after dark
		var glow := path.trim_suffix(".png") + "_glow.png"
		if ClimbProps.night_amount(pal) > 0.4 and ResourceLoader.exists(MiniArt.SPRITES + glow):
			var g := MiniArt.sprite(glow)
			var used := MiniArt.sprite(path).get_used_rect()
			im.blend_rect(g, Rect2i(Vector2i.ZERO, g.get_size()), Vector2i(p.x - used.position.x - used.size.x / 2, y - used.end.y))


## The sprite a piece's name stands for, "" if there is none.
static func path_of(piece: String) -> String:
	var path := piece + ".png" if "/" in piece else MiniArt.plant_path(piece, GameClock.season)
	return path if ResourceLoader.exists(MiniArt.SPRITES + path) else ""


## Someone from the park, facing you, every other one waving.
static func _person(im: Image, who: String, x: int, y: int, pal: Dictionary) -> void:
	var sheet := MiniArt.sprite("npcs/%s.png" % who)
	var frame := MiniArt.lit(sheet, pal)
	im.blend_rect(frame, Rect2i((16 if x % 4 < 2 else 0) * 32, 0, 32, 48), Vector2i(x - 16, y - 48))


## Glacier Point's stone wall and iron railing along the rim.
static func _rail(im: Image, line: Callable, down: int, pal: Dictionary) -> void:
	for x in range(16, 600, 32):
		MiniArt.stamp(im, "glacier/rim_wall_h.png", x, line.call(x) + down, pal)
	var iron := ClimbProps._lit(Color("2c2c38"), pal)
	var iron_lit := ClimbProps._lit(Color("6a6c80"), pal)
	for x in range(4, 610):
		var y: int = line.call(x) + down - 28
		for r: int in [-14, -3]:
			P.px(im, x, y + r, iron_lit)
			P.px(im, x, y + r + 1, iron)
		if x % 12 == 0:
			im.fill_rect(Rect2i(x, y - 17, 2, 18), iron)
			P.px(im, x, y - 17, iron_lit)
