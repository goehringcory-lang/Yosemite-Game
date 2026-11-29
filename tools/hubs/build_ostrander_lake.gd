extends "res://tools/hubs/build_outer_hub.gd"
## Builds Ostrander Lake, at about 8,500 feet in a glacial cirque under Horse
## Ridge, six miles south of Glacier Point Road, with the two-story stone ski
## hut (1941) by its outlet.
##
## Run tools/hubs/rebuild_glacier_road.sh (which draws the hut with
## badger_art.gd, runs this builder, migrates onto the 32px grid, paints
## native 32px ground, dresses wild clutter, builds normal maps and water
## cells, and re-imports).
##
## Layout: the map looks south from the hut across the lake to Horse Ridge,
## the cliff-banded ridge that walls the cirque, along the top. The hut stands
## on the near (north) shore by the outlet, with the trail from Glacier Point
## Road coming in past it along the bottom edge.

const GEO := Vector2(-119.5506, 37.6283)
const W := 72
const H := 50
const BP := "res://assets/sprites/badger_pass/"
const OUTLET := [Vector2(24, 29), Vector2(20, 34), Vector2(14, 40), Vector2(8, 46), Vector2(3, 50)]
const TRAIL := [Vector2(40, 49), Vector2(38, 44), Vector2(34, 40), Vector2(30, 37)]


func _ready() -> void:
	print("== Ostrander Lake")
	load_flora()
	import_assets()
	_ostrander_lake()
	print("Done")
	get_tree().quit()


func _ostrander_layout() -> void:
	init_grid(W, H, Terrain.SUBALPINE)
	rng.seed = 1941
	noise.seed = 1941
	noise.frequency = 0.1
	# Horse Ridge: its cliff bands along the top, talus and slabs at its foot.
	for x in w:
		var rim := 7.0 + noise.get_noise_1d(x * 3.0) * 2.0 + absf(x - 36.0) * 0.05
		fill(x, 0, x, int(rim), Terrain.CLIFF)
		fill(x, int(rim) + 1, x, int(rim) + 2, Terrain.TALUS)
	_ellipse(36.0, 13.0, 30.0, 4.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	# The lake, round and deep, filling the cirque.
	_ellipse(36.0, 22.0, 17.0, 8.0, Terrain.LAKE, 0.15, [Terrain.SUBALPINE, Terrain.GRANITE])
	# Granite slabs round the shore, and the outlet creek running away west.
	_ellipse(30.0, 33.0, 10.0, 4.0, Terrain.GRANITE, 0.25, [Terrain.SUBALPINE])
	_ellipse(56.0, 30.0, 7.0, 4.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	_water(OUTLET, 1, Terrain.CREEK, 0.25)
	# A small wet meadow below the outlet.
	_ellipse(14.0, 38.0, 6.0, 3.0, Terrain.WET_MEADOW, 0.3, [Terrain.SUBALPINE])
	_path(TRAIL, 1, Terrain.TRAIL, 0.25)
	_path([Vector2(30, 37), Vector2(30, 31)], 1, Terrain.TRAIL, 0.2)
	# The hut's packed yard.
	fill(25, 33, 35, 36, Terrain.BUILT)
	_mark_open()
	clear_trees(22, 28, 40, 39) # the hut and the shore in front
	clear_trees(34, 42, 44, 49) # the trail in


func _ostrander_lake() -> void:
	_ostrander_layout()
	start_region("OstranderLake", "ostrander_lake", "Ostrander Lake", GEO)
	_root.hub_id = "glacier_point"
	paint_ground()
	_save_ground_art("ground_ostrander_lake", 1941)
	_place_wall("ostrander_lake", 1941)
	_place_features_ostrander()
	_place_exits_ostrander()
	_place_markers_ostrander()
	_dress_ostrander()
	_finish("ostrander_lake", 1.5)


func _place_features_ostrander() -> void:
	_lit("OstranderHut", BP, "ostrander_hut", 30, 35, "Ostrander Ski Hut",
		"Built of local granite in 1941, two stories with bunks for 25 and a wood stove. In winter Yosemite Conservancy keeps it open with a hutkeeper, for skiers and snowshoers who come ten miles in from Badger Pass. In summer it's locked and quiet.")
	_info_sign("OstranderLakeSign", foot(26, 30), "Ostrander Lake",
		"8,500 feet, in a cirque a glacier carved out of Horse Ridge. The trail from Glacier Point Road is 6.2 miles and climbs about 1,500 feet, through red fir and lodgepole and past the burned slopes of Horizon Ridge.")
	_info_sign("HorseRidgeSign", foot(46, 30), "Horse Ridge",
		"The cliff-banded ridge walling the lake on the south, over 9,400 feet. From its crest you can see the Clark Range and the peaks around Merced Lake.")
	for b: Array in [[18, 28], [44, 31], [52, 26], [60, 32], [12, 30], [40, 36]]:
		_prop(_pick("rock_granite"), foot(b[0], b[1]))
	decor("OstranderSkiRack", BP + "ski_rack.png", foot(36, 36), Vector2(24, 4))
	var camp := instance_scene("res://scenes/objects/backcountry_camp.tscn", foot(56, 38), "OstranderCamp")
	camp.set("wake_spot", "camp")
	camp.set("place_name", "Ostrander Lake")


func _place_exits_ostrander() -> void:
	_trail_door("OstranderTrail", foot(40, 47), "Ostrander Lake Trail, back to Glacier Point Road",
		"bridalveil_creek", "ostrander_trailhead", 120)


func _place_markers_ostrander() -> void:
	marker("arrival", 38, 44)
	marker("trail", 40, 45)
	marker("hut", 30, 37)
	marker("lake", 36, 30)
	marker("outlet", 22, 31)
	marker("camp", 55, 39)
	place("Ostrander Lake", 36, 22, 14)
	place("Ostrander Ski Hut", 30, 34, 4)
	place("Horse Ridge", 36, 6, 10, false)


func _dress_ostrander() -> void:
	_reserve_entities(1, 3)
	var all := Rect2i(0, 0, w, h)
	_fringe_trees([Terrain.SUBALPINE], 3, 0.55, [["tree_lodgepole", 4.0], ["tree_white_fir", 1.5], ["tree_whitebark", 1.0], ["tree_snag", 0.3]], 1, 20.0)
	_fringe_trees([Terrain.GRANITE], 7, 0.2, [["tree_whitebark", 1.0], ["tree_lodgepole", 1.0]], 1, 40.0)
	_fringe_trees([Terrain.TALUS], 6, 0.2, [["tree_whitebark", 1.0]], 0, 40.0)
	_scatter_decor("plant_shrub", [Terrain.SUBALPINE], 14, all, 2)
	_scatter_decor("plant_wildflowers", [Terrain.WET_MEADOW, Terrain.SUBALPINE], 14, all, 1)
	_scatter_decor("plant_lupine", [Terrain.SUBALPINE], 10, all, 1)
	_scatter_decor("plant_paintbrush", [Terrain.GRANITE], 8, all, 1)
	_scatter_decor("plant_cornlily", [Terrain.WET_MEADOW], 8, all, 0)
	_scatter_decor("rock_granite", [Terrain.GRANITE, Terrain.SUBALPINE], 26, all, 1)
	_scatter_decor("log_fallen", [Terrain.SUBALPINE], 8, all, 2)
	_scatter_decor("log_stump", [Terrain.SUBALPINE], 4, all, 2)
