extends "res://tools/hubs/build_outer_hub.gd"
## Builds Badger Pass on Glacier Point Road, at about 7,200 feet in the red
## fir forest five miles up from Chinquapin: the ski area, Summit Meadow, and
## the road down to the Wawona Road.
##
## Run tools/hubs/rebuild_glacier_road.sh (which draws the art with
## badger_art.gd, runs this builder, migrates onto the 32px grid, paints
## native 32px ground, dresses wild clutter, builds normal maps and water
## cells, and re-imports).
##
## Layout (the road runs east-west across the north third):
## - Glacier Point Road comes in on the north edge from Bridalveil Creek
##   (walk straight on, no fade), past Summit Meadow at the road's high point,
##   and leaves on the west edge as the drive down to Chinquapin.
## - A short spur runs south to the big parking lot, with the lodge (1935) on
##   the lot's south side and its sundeck facing the slopes.
## - The runs rise south of the lodge to a wooded ridgetop at about 8,000 feet:
##   Eagle, the triple chair, to the top, and the Bruin double on the
##   gentler slope west. In summer the runs are meadow.
## - East of the spur, the gate where the road is closed beyond the ski area
##   in winter, when it becomes a groomed ski track to Glacier Point.

const GEO := Vector2(-119.6636, 37.6619)
const W := 96
const H := 60
const BP := "res://assets/sprites/badger_pass/"
## The road: in from the north edge (Bridalveil Creek), west across the map.
const ROAD_LINE := [Vector2(80, 0), Vector2(79, 6), Vector2(74, 12), Vector2(64, 15), Vector2(52, 16),
	Vector2(40, 15), Vector2(28, 16), Vector2(16, 19), Vector2(6, 22), Vector2(0, 23)]
const SPUR := [Vector2(52, 16), Vector2(52, 21), Vector2(52, 24)]
const LOT := Rect2i(38, 24, 30, 7)
## The lodge's foot: centered on the lot's south side.
const LODGE := Vector2(53, 37)


func _ready() -> void:
	print("== Badger Pass")
	load_flora()
	import_assets()
	_badger_pass()
	print("Done")
	get_tree().quit()


func _badger_layout() -> void:
	init_grid(W, H, Terrain.FIR)
	rng.seed = 1935
	noise.seed = 1935
	noise.frequency = 0.1
	# The runs: wide meadow strips down the hill south of the lodge, with tree
	# islands between them, the bunny slope by the lodge.
	_ellipse(53.0, 42.0, 30.0, 6.0, Terrain.MEADOW, 0.2, [Terrain.FIR]) # the base area
	for run: Array in [[66, 50, 7, 10], [54, 52, 5, 9], [40, 50, 8, 9], [28, 52, 6, 8], [76, 54, 4, 7]]:
		_ellipse(run[0], run[1], run[2], run[3], Terrain.MEADOW, 0.25, [Terrain.FIR])
	# Summit Meadow: a wet meadow at the road's high point, south of the road
	# at the east end.
	_ellipse(86.0, 20.0, 8.0, 5.0, Terrain.MEADOW, 0.25, [Terrain.FIR])
	_ellipse(86.0, 21.0, 4.5, 2.5, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	# A trickle out of Summit Meadow, north under the road toward Bridalveil
	# Creek's headwaters.
	_water([Vector2(88, 24), Vector2(90, 18), Vector2(91, 10), Vector2(94, 2), Vector2(96, -1)], 1, Terrain.CREEK, 0.25)
	# Granite outcrops on the ridge and in the forest.
	for b: Array in [[16, 56, 4, 2], [84, 50, 3, 2], [10, 34, 3, 2], [30, 30, 2, 1]]:
		_ellipse(b[0], b[1], b[2], b[3], Terrain.GRANITE, 0.35, [Terrain.FIR])
	var creek_before := kind.duplicate()
	_path(ROAD_LINE, 3, Terrain.ROAD)
	for k in w * h:
		if creek_before[k] == Terrain.CREEK and kind[k] == Terrain.ROAD:
			kind[k] = Terrain.BRIDGE
	_path(SPUR, 3, Terrain.ROAD)
	fill(LOT.position.x, LOT.position.y, LOT.end.x - 1, LOT.end.y - 1, Terrain.PARKING)
	# Packed ground round the lodge and its deck.
	fill(44, 31, 62, 37, Terrain.BUILT)
	# The old cross-country track east from the lodge to the road's gate.
	_path([Vector2(62, 33), Vector2(70, 28), Vector2(74, 20), Vector2(72, 15)], 1, Terrain.TRAIL, 0.25)
	# The track clips the lot's corner on its way: the lot stays whole there
	# (it left one tile of asphalt cut off on the far side of the track).
	fill(LOT.position.x, LOT.position.y, LOT.end.x - 1, LOT.end.y - 1, Terrain.PARKING)
	_mark_open()
	clear_trees(36, 22, 70, 46) # the lot, the lodge and the base area
	clear_trees(78, 14, 95, 26) # Summit Meadow


func _badger_pass() -> void:
	_badger_layout()
	start_region("BadgerPass", "badger_pass", "Badger Pass", GEO)
	_root.hub_id = "glacier_point"
	# The clock time walking it end to end takes (Region.walk_minutes).
	_root.walk_minutes = 50
	paint_ground()
	_save_ground_art("ground_badger_pass", 1935)
	_place_features_badger()
	_place_exits_badger()
	_place_markers_badger()
	_dress_badger()
	_finish("badger_pass", 1.5)


func _place_features_badger() -> void:
	_lit("BadgerPassLodge", BP, "badger_lodge", LODGE.x, int(LODGE.y), "Badger Pass Ski Lodge",
		"Built in 1935, when the new Glacier Point Road opened, in the park's rustic style with a Swiss chalet's roof. Badger Pass is California's oldest downhill ski area still running: ten runs and 800 feet of vertical, from 7,200 feet up to 8,000.")
	# The chairlifts, laid from the top terminal (the sprite's foot, up the
	# hill to the south) back down toward the lodge. NOTE: the shipped scene
	# re-lays them by hand as a terminal, towers and an overhead rope
	# (tools/art32/vehicles32/lift.py; EagleTerminal/EagleTower1-3 and the
	# rope on EagleLift's Sprite); a rebuild from here brings back the old
	# single-sprite lifts, so redo that by hand after one.
	decor("EagleLift", BP + "lift_line.png", foot(66, 58), Vector2(16, 8))
	decor("BruinLift", BP + "lift_line.png", foot(38, 57), Vector2(16, 8))
	decor("SkiRack", BP + "ski_rack.png", foot(63, 36), Vector2(24, 4))
	decor("SkiRackWest", BP + "ski_rack.png", foot(43, 36), Vector2(24, 4))
	decor("WinterGate", BP + "road_gate.png", foot(70, 12), Vector2(6, 4))
	_info_sign("EagleLiftSign", foot(69, 39), "Eagle",
		"The triple chair, to the top of the ridge at 8,000 feet. The very first lift here, in 1936, was a sled hauled up the hill on a cable, the \"Upski\", that skiers called the Queen Mary.")
	_info_sign("BruinLiftSign", foot(35, 40), "Bruin",
		"A double chair on the gentler slopes west of the lodge, where most people in the park first learn to ski.")
	_info_sign("BadgerPassSign", foot(57, 22), "Badger Pass Ski Area",
		"Ski and snowboard runs, a ski school, and cross-country trails, in winter. In summer the runs are meadows full of wildflowers, and the lodge is a quiet trailhead.")
	_info_sign("SummitMeadowSign", foot(80, 18), "Summit Meadow",
		"The high point of Glacier Point Road, a mile past Badger Pass. In winter it is the first mile of the groomed ski track that runs 10.5 miles out to Glacier Point.")
	_info_sign("WinterGateSign", foot(68, 10), "Glacier Point Road",
		"Beyond the ski area the road is closed to cars from the first big snow until May. In winter it is groomed for skiers: Glacier Point is 10.5 miles on, and the stone hut at Ostrander Lake about 10 miles by Horizon Ridge.")
	_info_sign("ChinquapinSign", foot(6, 20), "Glacier Point Road",
		"Five miles down to Chinquapin on the Wawona Road: north to the Valley, south to Wawona.")
	for b: Array in [[22, 28], [12, 40], [84, 44], [90, 32], [30, 36], [78, 30]]:
		_prop(_pick("rock_granite"), foot(b[0], b[1]))


func _place_exits_badger() -> void:
	# North-east on foot along the road into Bridalveil Creek.
	region_exit("GlacierPointRoadNorth", tile_pos(80, -0.5), Vector2(48, 12), "Glacier Point Road, on to Bridalveil Creek",
		"bridalveil_creek", "south")
	# West, the drive down to Chinquapin and the Wawona Road.
	_drive_exit("GlacierPointRoadWest", tile_pos(-0.5, 23), Vector2(12, 48), "Glacier Point Road, down to the Wawona Road",
		"yosemite_valley")


func _place_markers_badger() -> void:
	marker("north", 80, 2)
	marker("arrival", 54, 22)
	marker("lodge", LODGE.x, LODGE.y + 2)
	marker("slopes", 60, 46)
	marker("summit_meadow", 84, 19)
	marker("west", 3, 23)
	marker("chinquapin", 3, 23)
	place("Badger Pass Ski Area", 53, 40, 12)
	place("Summit Meadow", 86, 20, 7)


func _dress_badger() -> void:
	_reserve_entities(1, 3)
	var all := Rect2i(0, 0, w, h)
	# Red fir forest, with white fir and lodgepole, and a few big Jeffrey pines.
	_fringe_trees([Terrain.FIR], 2, 0.62, [["tree_white_fir", 4.0], ["tree_lodgepole", 3.0], ["tree_snag", 0.3]], 1, 20.0)
	_fringe_trees([Terrain.MEADOW, Terrain.WET_MEADOW], 8, 0.18, [["tree_lodgepole", 3.0], ["tree_white_fir", 1.0]], 3, 50.0)
	_scatter_decor("plant_shrub", [Terrain.FIR], 14, all, 2)
	_scatter_decor("plant_manzanita", [Terrain.FIR, Terrain.GRANITE], 10, all, 2)
	_scatter_decor("plant_wildflowers", [Terrain.MEADOW], 34, all, 1)
	_scatter_decor("plant_lupine", [Terrain.MEADOW], 16, all, 1)
	_scatter_decor("plant_cornlily", [Terrain.WET_MEADOW, Terrain.MEADOW], 14, all, 0)
	_scatter_decor("plant_tall_grass", [Terrain.MEADOW, Terrain.WET_MEADOW], 26, all, 0)
	_scatter_decor("rock_granite", [Terrain.FIR, Terrain.GRANITE], 14, all, 2)
	_scatter_decor("log_fallen", [Terrain.FIR], 10, all, 2)
	_scatter_decor("log_stump", [Terrain.FIR], 6, all, 2)
	_scatter_decor("plant_mushrooms", [Terrain.FIR], 6, all, 2)
