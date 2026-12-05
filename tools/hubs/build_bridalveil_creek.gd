extends "res://tools/hubs/build_outer_hub.gd"
## Builds Bridalveil Creek, a stop on Glacier Point Road in the red fir and
## lodgepole forest at about 7,000 feet, between Chinquapin and Glacier Point.
##
## Run tools/hubs/rebuild_rim_country.sh (which runs this builder,
## migrates onto the 32px grid, paints native 32px ground, dresses wild
## clutter, builds normal maps and water cells, and re-imports).
##
## Layout, in the order you meet things driving east from Chinquapin (miles
## from the junction: McGurk Meadow trailhead 7.5, campground turn 7.7,
## Ostrander Lake trailhead 9.3, Mono Meadow trailhead 10.5, Glacier Point
## 15.7):
## - Glacier Point Road enters at the bottom-left from Badger Pass
##   (build_badger_pass.gd), runs east across the middle of the map, then
##   bends north and leaves the top edge, walking on to Glacier Point.
## - North of the road, the McGurk Meadow trail heads north-west past the
##   meadow and the old McGurk cabin, off the west edge toward the Pohono Trail
##   and Dewey Point (build_dewey_point.gd).
## - Nearly opposite, south of the road, the spur to Bridalveil Creek
##   Campground in the firs beside the creek, which crosses the road just east
##   of the turn, flowing north-west toward the Valley rim.
## - Further east on the south side, the Ostrander Lake trail, heading south
##   (build_ostrander_lake.gd).
## - Further east again, where the road bends north, the Mono Meadow
##   trailhead, with the trail down past the meadow and on north-east to
##   Illilouette Creek.

const GEO := Vector2(-119.6230, 37.6630)
const W := 72
const H := 56
const TM := "res://assets/sprites/tuolumne/"
const ROAD_LINE := [Vector2(37, 0), Vector2(37, 3), Vector2(43, 6), Vector2(51, 11), Vector2(57, 18), Vector2(58, 26),
	Vector2(55, 32), Vector2(48, 36), Vector2(40, 38), Vector2(32, 40), Vector2(25, 43), Vector2(21, 48), Vector2(20, H - 1)]
const CREEK := [Vector2(44, H), Vector2(41, 49), Vector2(37, 42), Vector2(35, 37), Vector2(31, 30), Vector2(26, 23),
	Vector2(18, 15), Vector2(9, 8), Vector2(-1, 4)]
const CAMP_SITES := [[28, 47], [33, 46], [36, 49], [29, 51], [34, 52]]
## The McGurk Meadow trail's row on the west edge, where it walks on into
## Dewey Point.
const MCGURK_ROW := 36


func _ready() -> void:
	print("== Bridalveil Creek")
	load_flora()
	import_assets()
	_bridalveil_creek()
	print("Done")
	get_tree().quit()


func _bridalveil_layout() -> void:
	init_grid(W, H, Terrain.FIR)
	rng.seed = 1890
	noise.seed = 1890
	noise.frequency = 0.1
	# McGurk Meadow: a wet subalpine meadow north of the road.
	_ellipse(12.0, 27.0, 10.0, 6.0, Terrain.MEADOW, 0.25, [Terrain.FIR])
	_ellipse(12.0, 27.0, 6.0, 3.0, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	# Mono Meadow, small and wet, down the trail north-east of the trailhead.
	_ellipse(66.0, 24.0, 5.0, 3.0, Terrain.MEADOW, 0.25, [Terrain.FIR])
	_ellipse(66.0, 24.0, 2.5, 1.5, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	# Bridalveil Creek, shallow and walkable, flowing north-west.
	_water(CREEK, 1, Terrain.CREEK, 0.25)
	var creek_before := kind.duplicate()
	# Glacier Point Road, three tiles wide, laid over the creek as a bridge deck.
	_path(ROAD_LINE, 3, Terrain.ROAD)
	for k in w * h:
		if creek_before[k] == Terrain.CREEK and kind[k] == Terrain.ROAD:
			kind[k] = Terrain.BRIDGE
	# Bridalveil Creek Campground: a dirt clearing in the firs south of the
	# road, along the creek, down a short spur.
	_ellipse(32.0, 49.0, 7.0, 5.0, Terrain.CAMP, 0.25, [Terrain.FIR])
	_path([Vector2(29, 41), Vector2(30, 45)], 2, Terrain.TRAIL, 0.2)
	# McGurk Meadow trail: north-west off the road past the cabin and along
	# the meadow's south edge, off the west edge toward the Pohono Trail and
	# Dewey Point.
	_path([Vector2(24, 43), Vector2(21, 40), Vector2(17, 37), Vector2(10, 36), Vector2(4, 36), Vector2(0, 36)], 1, Terrain.TRAIL, 0.25)
	fill(0, MCGURK_ROW, 3, MCGURK_ROW, Terrain.TRAIL)
	# Ostrander Lake trail: south off the road, up toward Horse Ridge.
	_path([Vector2(45, 38), Vector2(47, 43), Vector2(49, 48), Vector2(51, 53)], 1, Terrain.TRAIL, 0.25)
	# Mono Meadow trailhead lot beside the road, and the trail down past the
	# meadow and on north-east toward Illilouette Creek.
	fill(60, 29, 63, 32, Terrain.PARKING)
	_path([Vector2(63, 30), Vector2(64, 27), Vector2(66, 25), Vector2(69, 22), Vector2(W - 1, 22)], 1, Terrain.TRAIL, 0.3)
	_mark_open()
	clear_trees(2, 20, 24, 39) # McGurk Meadow, its cabin and trail
	clear_trees(0, MCGURK_ROW - 2, 5, MCGURK_ROW + 2) # the McGurk trail at the edge
	clear_trees(24, 42, 40, 55) # the campground
	clear_trees(48, 50, 54, 55) # the Ostrander Lake trail door
	clear_trees(58, 19, 71, 33) # trailhead lot and Mono Meadow


func _bridalveil_creek() -> void:
	_bridalveil_layout()
	start_region("BridalveilCreek", "bridalveil_creek", "Bridalveil Creek", GEO)
	_root.hub_id = "glacier_point"
	# The clock time walking it end to end takes (Region.walk_minutes).
	_root.walk_minutes = 60
	paint_ground()
	_save_ground_art("ground_bridalveil_creek", 1890)
	_place_features_bridalveil()
	_place_exits_bridalveil()
	_place_markers_bridalveil()
	_dress_bridalveil()
	_finish("bridalveil_creek", 2.0)


func _place_features_bridalveil() -> void:
	# The old McGurk cabin at the north edge of its meadow, a ruin kept by the park.
	building("McGurkCabin", TM + "mccauley_cabin.png", 18, 33, "McGurk Meadow Cabin",
		"John McGurk's log cabin, built in the 1890s at the edge of this meadow. He ran stock here in the summers, as sheepmen and cattlemen did across the high Sierra before and after the park was set aside. The roof is long gone, but the logs still stand.")
	_info_sign("McGurkMeadowSign", foot(22, 38), "McGurk Meadow",
		"A wet subalpine meadow at about 7,000 feet. Before the park took over its care, sheep and cattle grazed these meadows each summer. Now corn lilies, shooting stars and Pacific tree frogs have it back, and mule deer graze at dusk.")
	_info_sign("BridalveilCreekSign", foot(38, 34), "Bridalveil Creek",
		"This small creek gathers snowmelt from the meadows and ridges here, then runs down to the lip of the Valley, where it leaps 620 feet as Bridalveil Fall.")
	_info_sign("BridalveilCampgroundSign", foot(27, 44), "Bridalveil Creek Campground",
		"A forest campground of red fir and lodgepole pine at 7,200 feet, open in summer. Store your food in the bear boxes, always.")
	_info_sign("MonoMeadowSign", foot(64, 28), "Mono Meadow Trailhead",
		"The trail runs east through the forest to Mono Meadow, then drops into the canyon of Illilouette Creek. Sierra Miwok and Mono Paiute travelers used routes like this one across the high country.")
	_info_sign("GlacierRoadSign", foot(33.75, 4), "Glacier Point Road",
		"The road climbs about sixteen miles from Chinquapin past Badger Pass to Glacier Point, and the snow closes it each winter.")
	# Campsites: a tent, a table and a bear box each, and cold fire rings.
	_campsites("BridalveilCamp", CAMP_SITES)
	for i in 3:
		var s: Array = CAMP_SITES[i]
		decor("BridalveilFireRing%d" % i, "res://assets/sprites/buildings/camp4_fire_ring_cold.png", foot(s[0] + 3, s[1] - 1), Vector2(10, 4))
	# Erratic granite boulders in the meadows and forest.
	for b: Array in [[8, 44], [17, 46], [46, 31], [57, 38], [66, 50], [38, 28]]:
		_prop(_pick("rock_granite"), foot(b[0], b[1]))


func _place_exits_bridalveil() -> void:
	# North on foot to Glacier Point.
	region_exit("GlacierPointRoadNorth", tile_pos(37, -0.5), Vector2(48, 12), "Glacier Point Road, north to Glacier Point",
		"glacier_point", "road_south")
	# South on foot along the road into Badger Pass.
	region_exit("GlacierPointRoadSouth", tile_pos(21, H - 1), Vector2(48, 16), "Glacier Point Road, on to Badger Pass",
		"badger_pass", "north")
	# West along the McGurk Meadow trail to the Pohono Trail and Dewey Point.
	region_exit("McGurkMeadowTrail", tile_pos(-0.5, MCGURK_ROW), Vector2(12, 48), "McGurk Meadow trail, to Dewey Point",
		"dewey_point", "mcgurk_trail")
	# South up to Ostrander Lake.
	_trail_door("OstranderLakeTrail", foot(51, 53), "Ostrander Lake Trail, 6.2 miles to the stone ski hut",
		"ostrander_lake", "trail", 120)
	# East down to Illilouette Creek.
	_trail_door("MonoMeadowTrail", foot(70, 22), "Mono Meadow Trail, down to Illilouette Creek",
		"illilouette", "bridge", 60)


func _place_markers_bridalveil() -> void:
	marker("north", 37, 2)
	marker("south", 20, H - 3)
	marker("arrival", 38, 6)
	marker("mcgurk_meadow", 22, 42)
	marker("mcgurk_trail", 2, MCGURK_ROW)
	marker("west", 2, MCGURK_ROW)
	marker("ostrander_trailhead", 50, 51)
	marker("campground", 32, 48)
	marker("mono_meadow", 68, 22)
	place("McGurk Meadow", 12, 27, 10)
	place("Bridalveil Creek Campground", 32, 49, 8)
	place("Mono Meadow Trailhead", 62, 31, 6)
	place("Mono Meadow", 66, 24, 5)


func _dress_bridalveil() -> void:
	_reserve_entities(1, 3)
	var all := Rect2i(0, 0, w, h)
	# Lodgepole and red fir forest (white fir and snags stand in for red fir).
	_fringe_trees([Terrain.FIR], 2, 0.6, [["tree_lodgepole", 4.0], ["tree_white_fir", 3.0], ["tree_snag", 0.35]], 1, 20.0)
	_fringe_trees([Terrain.MEADOW, Terrain.WET_MEADOW], 8, 0.25, [["tree_lodgepole", 3.0], ["tree_white_fir", 1.0]], 3, 50.0)
	_fringe_trees([Terrain.CAMP], 4, 0.4, [["tree_lodgepole", 3.0], ["tree_white_fir", 1.0]], 2, 30.0)
	_scatter_decor("plant_shrub", [Terrain.FIR], 18, all, 2)
	_scatter_decor("plant_manzanita", [Terrain.FIR], 10, all, 2)
	_scatter_decor("plant_wildflowers", [Terrain.MEADOW], 20, all, 1)
	_scatter_decor("plant_lupine", [Terrain.MEADOW, Terrain.FIR], 12, all, 1)
	_scatter_decor("plant_cornlily", [Terrain.WET_MEADOW], 12, all, 0)
	_scatter_decor("plant_tall_grass", [Terrain.MEADOW, Terrain.WET_MEADOW], 30, all, 0)
	_scatter_decor("plant_cattails", [Terrain.WET_MEADOW], 6, all, 0)
	_scatter_decor("rock_granite", [Terrain.FIR], 12, all, 2)
	_scatter_decor("log_fallen", [Terrain.FIR], 12, all, 2)
	_scatter_decor("log_stump", [Terrain.FIR], 6, all, 2)
	_scatter_decor("plant_mushrooms", [Terrain.FIR], 8, all, 2)
