extends "res://tools/hubs/build_outer_hub.gd"
## Builds the way up Tenaya Canyon from Mirror Lake to the north rim: two
## areas, in the Valley floor's look. Run tools/hubs/rebuild_tenaya_canyon.sh,
## which runs this:
##
##   godot --headless --path . res://tools/hubs/build_tenaya_canyon.tscn
##
## and then moves the scenes and the art onto the game's 32px grid.
##
## - Tenaya Canyon (tenaya_canyon): the Mirror Lake loop past the lake, up
##   the canyon floor between Mount Watkins (the wall across the top) and
##   Half Dome's shoulder (south, below the map). The old lakebed going to
##   meadow (Mirror Meadow), the Snow Creek Trail junction at the foot of the
##   north wall, two footbridges over Tenaya Creek by a gravel island, the
##   2009 Ahwiyah Point rockfall on the south side, and the end of the trail:
##   above it the canyon is trailless, but for a cairn and a faint path on
##   into the boulders to Crow's Camp (a seam off the east edge). Joined to Mirror Lake at its west edge
##   by two seams, the loop's north and south sides (Mirror Lake rows 18 and
##   31). The wall is Crow's Camp's painting of the same wall (the lidar
##   painter, tools/art32/walls32, can't be rerun here), so the cliff
##   outline is Crow's Camp's: same width, same seed, same _wall().
## - Snow Creek (snow_creek): the top of the Snow Creek Trail, 2,600 feet up
##   the switchbacks, on the rim at about 6,700 feet: the upper switchbacks
##   on a scrub slope at the bottom, the granite shelf over the canyon (a
##   vista, data/park/vistas.json), red fir and Jeffrey pine, the junction
##   where the old pack trail goes west to Indian Rock and North Dome, and
##   the footbridge over Snow Creek, past which the trail goes north to the
##   Tioga Road (Tenaya Lake's west end, scenes/story/doors/tenaya_lake.tscn).
##   The North Dome door is added only once scenes/regions/north_dome.tscn
##   exists (the North Rim's builder adds the door back).

const CW := 48
const CH := 36
## Crow's Camp's seed: the wall's outline must match its painting.
const WALL_SEED := 1975
const CSCENE := "tenaya_canyon"
const CGEO := Vector2(-119.5380, 37.7500)
## The loop's two sides, as they leave the west edge into Mirror Lake.
const NORTH_ROW := 18
const SOUTH_ROW := 31
## The faint path off the east edge to Crow's Camp (its row 25.5).
const CROW_ROW := 17

const SW := 64
const SH := 48
const SSCENE := "snow_creek"
const SGEO := Vector2(-119.5290, 37.7620)
const NORTH_DOME := "res://scenes/regions/north_dome.tscn"


func _ready() -> void:
	print("== Tenaya Canyon and Snow Creek")
	load_flora()
	import_assets()
	_tenaya_canyon()
	_snow_creek()
	print("Done")
	get_tree().quit()


# ================================================================ Tenaya Canyon

func _tenaya_canyon() -> void:
	_begin(CW, CH, WALL_SEED)
	_wall(6.0, 2.0, 3)
	rng.seed = 1903
	noise.seed = 1903
	noise.frequency = 0.1
	# Tenaya Creek down the canyon from its head (east), split round a gravel
	# island, out west toward Mirror Lake (rows 24-26 at Mirror Lake's edge).
	var creek := [Vector2(49, 19), Vector2(43, 20), Vector2(38, 21), Vector2(31, 22), Vector2(22, 23),
		Vector2(13, 24), Vector2(5, 25), Vector2(-1, 25)]
	var side := [Vector2(43, 20), Vector2(40, 24), Vector2(36, 26), Vector2(31, 25), Vector2(28, 23)]
	# The old lakebed, going to grass and sand on both banks.
	_ellipse(13.0, 21.0, 11.0, 2.5, Terrain.MEADOW, 0.3)
	_ellipse(11.0, 28.0, 10.0, 2.5, Terrain.MEADOW, 0.3)
	_ellipse(8.0, 27.0, 5.0, 1.5, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	_ellipse(17.0, 25.5, 13.0, 2.0, Terrain.SAND, 0.3, [Terrain.FOREST, Terrain.MEADOW])
	_water(creek, 2, Terrain.CREEK, 0.35)
	_water(side, 2, Terrain.CREEK, 0.3)
	# The island between the channels.
	_ellipse(36.5, 23.0, 3.0, 1.6, Terrain.SAND, 0.1, [Terrain.FOREST, Terrain.MEADOW])
	# The 2009 rockfall: boulders under Ahwiyah Point, along the south side.
	for y in range(SOUTH_ROW + 2, CH):
		for x in range(14, 38):
			var n := noise.get_noise_2d(x * 1.6, y * 1.6)
			var edge := absf(x - 26.0) / 12.0
			if at(x, y) == Terrain.FOREST and n > -0.35 + edge * 0.6:
				put(x, y, Terrain.TALUS)
	# The head of the canyon: house-sized blocks and brush close it off.
	for y in range(11, CH):
		for x in range(43, CW):
			var n := noise.get_noise_2d(x * 2.0, y * 2.0)
			if at(x, y) in [Terrain.FOREST, Terrain.MEADOW, Terrain.SAND] and n > -0.3 - (x - 43) * 0.25:
				put(x, y, Terrain.TALUS)
			elif at(x, y) == Terrain.FOREST and x < 45:
				put(x, y, Terrain.SCRUB)

	# The loop: up the north bank, over the two footbridges, back down the
	# south bank through the rockfall.
	var north := [Vector2(-1, NORTH_ROW), Vector2(8, NORTH_ROW), Vector2(15, 17.4), Vector2(22, 17),
		Vector2(29, 18), Vector2(35, 19), Vector2(37.5, 20)]
	var island := [Vector2(37.5, 20), Vector2(37.5, 22), Vector2(36.5, 24), Vector2(36, 27), Vector2(35, 29)]
	var south := [Vector2(35, 29), Vector2(30, 30.5), Vector2(22, SOUTH_ROW), Vector2(12, SOUTH_ROW), Vector2(-1, SOUTH_ROW)]
	_path(north, 2, Terrain.TRAIL, 0.3)
	_path(island, 2, Terrain.TRAIL, 0.15)
	_path(south, 2, Terrain.TRAIL, 0.3)
	# The creek again over the trail where it crosses, then the bridges: one
	# out to the gravel bar in the middle, one on to the south bank.
	_path(creek, 2, Terrain.CREEK, 0.8)
	_path(side, 2, Terrain.CREEK, 0.8)
	fill(36, 22, 38, 23, Terrain.SAND)
	fill(37, 22, 37, 23, Terrain.TRAIL)
	_bridge(37, 20, 21, 2)
	_bridge(36, 24, 26, 2)
	# Past the bridges, a last stretch of gravel bank to the end of the trail,
	# and past the cairn only the creek bank on into the boulders: Crow's Camp
	# is a secret, so no trail and no "path" in the exit's label (that would
	# draw a trail, a fingerpost and a "?" to it; see Wayfinding.SECRET).
	_path([Vector2(39, 20), Vector2(42, 18.5)], 1, Terrain.SAND, 0.2)
	_path([Vector2(42, 18.5), Vector2(44, CROW_ROW), Vector2(CW, CROW_ROW)], 2, Terrain.SAND, 0.2)
	# The Snow Creek Trail: up from the junction to the foot of the wall.
	var foot_y := _foot_of_wall(22)
	_path([Vector2(22, 17), Vector2(22, foot_y)], 1, Terrain.TRAIL, 0.2)
	# Both loop sides run straight off the west edge.
	fill(0, NORTH_ROW, 2, NORTH_ROW + 1, Terrain.TRAIL)
	fill(0, SOUTH_ROW, 2, SOUTH_ROW + 1, Terrain.TRAIL)
	_mark_open()

	start_region("TenayaCanyon", CSCENE, "Tenaya Canyon", CGEO)
	paint_ground()
	_save_ground_art("ground_tenaya_canyon", 1903)
	# Crow's Camp's painting of this same wall (see the top of this file).
	_backdrop("crows_camp_wall", Vector2.ZERO, -8, V)
	_info_sign("MirrorMeadowSign", foot(10, 16), "Mirror Meadow",
		"A rockfall from the walls just east of Washington Column once dammed Tenaya Creek, and the lake behind it reached more than a mile up the canyon. The creek has been filling it with sand ever since: up here the old lakebed is already meadow.")
	_info_sign("SnowCreekJunctionSign", foot(24, 16), "Snow Creek Trail",
		"The Snow Creek Trail leaves the loop here and climbs the north wall in more than a hundred switchbacks: 2,600 feet in under two miles, to the rim beside Snow Creek. There's no water on the way up.")
	_info_sign("TenayaCreekBridgesSign", foot(34, 18), "Tenaya Creek",
		"The loop crosses the creek here on two footbridges, by way of the gravel island. Don't rock-hop it: Tenaya Creek runs thigh deep in a few steps, and the current can pin you against the boulders.")
	_info_sign("RockfallSign", foot(24, 30), "The 2009 rockfall",
		"In March 2009 a slab broke off Ahwiyah Point, high on Half Dome's shoulder above you, and buried this side of the loop in boulders and shattered trees. The trail was rebuilt through the debris.")
	_info_sign("CanyonEndSign", foot(41, 17), "End of the trail",
		"Above here Tenaya Canyon has no trail: polished slabs, deep pools and drops the creek has worn smooth, all the way up to Tenaya Lake. Rangers carry people out of it every year. Turn back here.")
	_trail_door("SnowCreekTrail", foot(22, foot_y), "Snow Creek Trail, up the switchbacks to the rim",
		SSCENE, "switchbacks", 60)
	sign_prop("Cairn", B + "crow_cairn.png", foot(43, CROW_ROW - 1), Vector2(12, 5), "Another cairn",
		"The same five flat stones, at the very end of the trail. Beyond them there's no trail at all, only the creek going on up into the boulders.")
	_dress_canyon()
	marker("arrival", 6, NORTH_ROW)
	marker("west", 2, NORTH_ROW)
	marker("south_loop", 2, SOUTH_ROW)
	marker("snow_creek_trail", 22, foot_y + 2)
	marker("bridges", 36, 18)
	marker("rockfall", 24, SOUTH_ROW - 1)
	marker("trail_end", 40, 18.5)
	marker("meadow", 12, 21)
	marker("cairn", CW - 3, CROW_ROW + 0.5)
	place("Tenaya Canyon", 30, 22, 12)
	place("Mirror Meadow", 13, 23, 8)
	place("Mount Watkins", 30, 3, 0)
	place("Half Dome", 22, CH - 1, 0)
	region_exit("ToMirrorLake", tile_pos(-0.5, NORTH_ROW), Vector2(12, 48), "Mirror Lake", "mirror_lake", "tenaya_canyon")
	region_exit("ToMirrorLakeSouth", tile_pos(-0.5, SOUTH_ROW), Vector2(12, 48), "Mirror Lake, the south side", "mirror_lake", "tenaya_canyon_south")
	region_exit("ToCrowsCamp", tile_pos(CW - 0.5, CROW_ROW + 0.5), Vector2(12, 48), "Up Tenaya Creek, into the boulders", "crows_camp", "west")
	_finish(CSCENE, 2.0)


func _dress_canyon() -> void:
	_dress(40, 60)
	# Big blocks out on the rockfall, and in the head of the canyon.
	var blocks := 0
	for y in range(SOUTH_ROW + 2, CH):
		for x in range(14, CW):
			if at(x, y) == Terrain.TALUS and rng.randf() < 0.05:
				if blocks % 3 == 0:
					decor("Block%d" % blocks, B + "camp4_boulder.png", foot(x, y), Vector2(48, 12))
				else:
					_prop(_pick("rock_granite"), foot(x, y))
				blocks += 1
	for y in range(12, SOUTH_ROW + 2):
		for x in range(43, CW):
			if at(x, y) == Terrain.TALUS and rng.randf() < 0.07:
				_prop(_pick("rock_granite"), foot(x, y))
	_scatter_decor("rock_mossy", [Terrain.FOREST], 10, Rect2i(0, 0, CW, CH), 1)
	_scatter_decor("rock_river", [Terrain.SAND], 14, Rect2i(0, 0, CW, CH), 0)
	_scatter_decor("tree_snag", [Terrain.FOREST], 3, Rect2i(10, SOUTH_ROW - 4, 28, 6), 2)


# ================================================================ Snow Creek

func _snow_creek() -> void:
	init_grid(SW, SH, Terrain.FIR)
	rng.seed = 1873
	noise.seed = 1873
	noise.frequency = 0.08
	# The upper switchbacks: a steep slope of scrub and broken granite under
	# the rim, falling away into Tenaya Canyon off the bottom of the map.
	for y in SH:
		for x in SW:
			if y > 29 + noise.get_noise_1d(x * 3.0) * 2.5:
				put(x, y, Terrain.SCRUB)
	for rib: Array in [[24, 40, 4, 2], [6, 36, 3, 2], [32, 34, 3, 1], [16, 45, 3, 1]]:
		_ellipse(rib[0], rib[1], rib[2], rib[3], Terrain.GRANITE, 0.35, [Terrain.SCRUB])
	# The granite shelf at the top of the switchbacks, sloping to the drop.
	_ellipse(8.0, 30.0, 7.0, 3.0, Terrain.GRANITE, 0.25)
	# Slabs in the firs.
	for slab: Array in [[54, 30, 4, 2], [12, 12, 3, 2], [26, 8, 3, 2], [58, 18, 3, 2], [44, 40, 3, 2]]:
		_ellipse(slab[0], slab[1], slab[2], slab[3], Terrain.GRANITE, 0.4, [Terrain.FIR, Terrain.SCRUB])
	# A little meadow by the creek, below the junction.
	_ellipse(28.0, 14.0, 4.0, 2.0, Terrain.MEADOW, 0.3, [Terrain.FIR])
	# Snow Creek: down from May Lake (north), under the footbridge and over
	# the rim into the canyon as Snow Creek Falls.
	var creek := [Vector2(38, -1), Vector2(36, 8), Vector2(38, 16), Vector2(36, 24), Vector2(39, 32),
		Vector2(43, 40), Vector2(45, SH)]
	_path(creek, 2, Terrain.RIVER, 0.6)
	for y in SH:
		for x in SW:
			if at(x, y) in [Terrain.FIR, Terrain.SCRUB, Terrain.MEADOW] and _any_kind(x, y, [Terrain.RIVER], 1) and rng.randf() < 0.45:
				put(x, y, Terrain.SAND if y < 30 else Terrain.GRANITE)

	# The switchbacks, zigzagging up from the door at the bottom.
	var zig := [Vector2(12, 46), Vector2(30, 44), Vector2(10, 41), Vector2(30, 38), Vector2(9, 35),
		Vector2(27, 32), Vector2(19, 29), Vector2(20, 23)]
	_path(zig, 1, Terrain.TRAIL, 0.25)
	# West: the old pack trail along the rim to Indian Rock and North Dome.
	_path([Vector2(20, 23), Vector2(12, 21), Vector2(5, 19)], 1, Terrain.TRAIL, 0.3)
	# East over the footbridge, then north up the creek toward the Tioga Road.
	_path([Vector2(20, 23), Vector2(30, 22), Vector2(37, 22), Vector2(42, 20), Vector2(46, 14),
		Vector2(48, 7), Vector2(50, 3)], 1, Terrain.TRAIL, 0.3)
	# The creek again over the trail, then the footbridge.
	_path(creek, 2, Terrain.RIVER, 0.6)
	_bridge(35, 21, 23, 4)
	# The spur out onto the shelf.
	_path([Vector2(19, 29), Vector2(12, 30), Vector2(8, 30)], 1, Terrain.TRAIL, 0.2)
	for k in SW * SH:
		if kind[k] in [Terrain.TRAIL, Terrain.RIVER, Terrain.BRIDGE, Terrain.GRANITE, Terrain.SAND]:
			no_trees[k] = 1
	if no_trees.size() != SW * SH:
		no_trees.resize(SW * SH)
	clear_trees(2, 27, 14, 33)
	clear_trees(9, 44, 15, 47)
	clear_trees(2, 17, 8, 21)
	clear_trees(47, 0, 53, 5)

	start_region("SnowCreek", SSCENE, "Snow Creek", SGEO)
	paint_ground()
	_save_ground_art("ground_snow_creek", 1873)
	_info_sign("SnowCreekJunctionTopSign", foot(22, 22), "Snow Creek junction",
		"West: the old pack trail along the rim toward Indian Rock and North Dome. East, over the footbridge: north up Snow Creek to the Tioga Road, five miles and 1,700 feet more. South: down the switchbacks to Mirror Lake, 2,600 feet below.")
	_info_sign("SnowCreekSign", foot(33, 20), "Snow Creek",
		"Snow Creek runs down from May Lake, under Mount Hoffmann. Just below here it pours over the rim into Tenaya Canyon as Snow Creek Falls, one of the tallest falls in the park, though you'll only see it while the snowmelt's high.")
	_info_sign("ShelfSign", foot(13, 28), "The rim",
		"The granite here slopes away into the drop of Tenaya Canyon, with Half Dome straight across. Stay back from the edge: the gravel on the slab rolls like ball bearings.")
	_info_sign("SwitchbacksTopSign", foot(16, 43), "The switchbacks",
		"More than a hundred of them, blasted and stacked into the wall in the 1900s. Give way to hikers coming up: it's 2,600 feet down to Mirror Lake.")
	_trail_door("SnowCreekTrailDown", foot(12, 46), "Snow Creek Trail, down the switchbacks to Mirror Lake",
		CSCENE, "snow_creek_trail", 45)
	_trail_door("SnowCreekTrailNorth", foot(50, 2), "Snow Creek Trail, north to the Tioga Road",
		"tenaya_lake", "snow_creek_trailhead", 150, "tioga_road")
	if ResourceLoader.exists(NORTH_DOME):
		_trail_door("NorthDomeTrail", foot(5, 18), "Pack trail west, toward Indian Rock and North Dome",
			"north_dome", "snow_creek_trail", 75)
	else:
		_info_sign("PackTrailSign", foot(5, 18), "Pack trail",
			"The old pack trail goes west along the rim from here, toward Indian Rock and North Dome.")
	_dress_snow_creek()
	marker("arrival", 20, 25)
	marker("switchbacks", 13, 44)
	marker("shelf", 9, 30)
	marker("north_dome_trail", 7, 19.5)
	marker("tioga_trail", 49, 5)
	marker("footbridge", 37, 24)
	place("Snow Creek", 37, 20, 10)
	place("Snow Creek Footbridge", 36, 22, 3, false)
	place("Mount Watkins", SW - 2, 8, 0)
	place("Half Dome", 10, SH - 1, 0)
	place_blockers()
	add_forage(SSCENE, 1.5)
	for child in _root.get_children():
		_own(child, _root)
	pack(_root, DIR + SSCENE + ".tscn")
	print("  ", SSCENE)


## Red fir and Jeffrey pine on the rim, oak and pine on the slope.
func _dress_snow_creek() -> void:
	_reserve_entities(1, 3)
	var all := Rect2i(0, 0, SW, SH)
	_fringe_trees([Terrain.FIR], 2, 0.55, [["tree_white_fir", 4.0], ["tree_ponderosa", 2.0], ["tree_lodgepole", 0.6], ["tree_snag", 0.35]], 1, 20.0)
	_fringe_trees([Terrain.SCRUB], 6, 0.3, [["tree_black_oak", 0.6], ["tree_ponderosa", 1.0], ["tree_incense_cedar", 0.6]], 1, 40.0)
	_fringe_trees([Terrain.GRANITE], 8, 0.12, [["tree_ponderosa", 1.0]], 0, 44.0)
	_scatter_decor("plant_manzanita", [Terrain.GRANITE, Terrain.SCRUB, Terrain.FIR], 30, all, 1)
	_scatter_decor("plant_shrub", [Terrain.FIR, Terrain.SCRUB], 16, all, 2)
	_scatter_decor("plant_lupine", [Terrain.MEADOW, Terrain.FIR], 10, all, 1)
	_scatter_decor("plant_wildflowers", [Terrain.MEADOW], 14, all, 1)
	_scatter_decor("plant_tall_grass", [Terrain.MEADOW], 12, all, 0)
	_scatter_decor("rock_granite", [Terrain.GRANITE, Terrain.SCRUB, Terrain.FIR], 30, all, 1)
	_scatter_decor("rock_river", [Terrain.SAND], 8, all, 0)
	_scatter_decor("log_fallen", [Terrain.FIR], 10, all, 2)
	_scatter_decor("log_stump", [Terrain.FIR], 4, all, 2)
