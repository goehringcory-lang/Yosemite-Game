extends "res://tools/hubs/build_outer_hub.gd"
## Builds Sunrise High Sierra Camp (9,400 feet, 37.7952 N 119.4327 W), the
## last of the High Sierra Camps, opened July 15, 1961: a narrow granite bench
## above the south end of Long Meadow, on the John Muir Trail between
## Cathedral Pass and Little Yosemite Valley.
##
## North is at the top. Long Meadow runs down the middle from the north edge
## and narrows to a tail at the south; its creek wanders down it and leaves
## by the east edge low down, where the Merced Lake trail follows it toward
## Echo Creek. The John Muir Trail comes down the meadow's west edge from
## Cathedral Pass, passes under the bench, and leaves by the south edge for
## Sunrise Creek and Little Yosemite Valley. The camp stands on the bench at
## the meadow's south-west corner, behind a granite retaining wall with a
## cobble stair up from the meadow trail: the stone cookhouse with the long
## dining tent on its east end at the north of the bench, two irregular rows
## of canvas tent cabins, the two-story bath house against the slope, and the
## campfire at the far end. The Sunrise Lakes trail comes in from the west
## (from Tenaya Lake), with the buildings north of it and the backpackers'
## camp and bear lockers south. Two granite domes stand behind camp to the
## west with a tarn in the saddle between them. The pack string's corral is
## across the meadow in the lodgepoles to the north-east.
##
## Every way out is a long trail, so the camp is hike-in only: north up Long
## Meadow (walked, through Upper Long Meadow to Cathedral Pass; the others
## are timed RegionDoors), west by the Sunrise
## Lakes (Tenaya Lake), south down Sunrise Creek (Little Yosemite Valley),
## and east over the ridge and down Echo Creek (walked too, through the Echo
## Creek wilderness section to Merced Lake).
##
## Run tools/hubs/rebuild_sunrise.sh to build, migrate onto the 32px grid,
## paint native 32px ground, dress wild clutter, and generate normal maps
## and water cells.
##
## Hand-edited since (geography check, PR #395): the Merced Lake trail now
## leaves the John Muir Trail up Long Meadow north of camp (by the corral
## trail) and heads east, then down past the corral to the bridge over the
## meadow's creek and out the east edge; the old trail east along the
## south end of camp is gone, and MercedLakeJunctionSign stands at the fork.
## A rebuild would bring the old route back.

const SunriseArt = preload("res://tools/hubs/sunrise_art.gd")
const TM := "res://assets/sprites/tuolumne/"
const GEO := Vector2(-119.4327, 37.7952)
const W := 96
const H := 64
## Long Meadow's creek, down the meadow and off the east edge toward Echo Creek.
const CREEK := [Vector2(63, -1), Vector2(61, 8), Vector2(64, 16), Vector2(60, 24), Vector2(62, 32), Vector2(60, 40),
	Vector2(64, 46), Vector2(72, 51), Vector2(82, 55), Vector2(97, 57)]
## Where the domes stand (their foot, in tiles).
const MASS_AT := {
	"sunrise_dome_west": Vector2(9, 40),
	"sunrise_dome_south": Vector2(14, 63),
}
## The bench: a narrow north-south granite strip at the meadow's south-west.
const BENCH := Rect2i(25, 24, 17, 30)
## Where the cobble stair climbs from the trail junction up into camp (tiles).
const STAIR := Vector2(38.5, 56.6)
## The guest tent cabins, two irregular rows facing the meadow: [x, foot y, variant].
const CABINS := [[40, 36, 0], [38.6, 40.8, 1], [40.2, 45.2, 2], [38.8, 49.6, 0], [33, 36.8, 1],
	[34.6, 41.4, 0], [32.8, 46, 2], [28.5, 34, 1], [34.4, 50.4, 2]]


func _ready() -> void:
	print("== Sunrise art")
	SunriseArt.new().save_sunrise()
	load_flora()
	import_assets()
	print("== Sunrise High Sierra Camp")
	_sunrise()
	print("Done")
	get_tree().quit()


func _sunrise_layout() -> void:
	init_grid(W, H, Terrain.SUBALPINE)
	rng.seed = 1961
	noise.seed = 1961
	noise.frequency = 0.1
	# Granite: the slopes up to Sunrise Mountain on the west, the bench, the
	# slabs climbing east toward Echo Creek, and the domes behind camp.
	_ellipse(10.0, 22.0, 9.0, 14.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	_ellipse(88.0, 18.0, 9.0, 14.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	_ellipse(86.0, 42.0, 8.0, 6.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	_ellipse(48.0, 60.0, 7.0, 4.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	for m: String in MASS_AT:
		var at_t: Vector2 = MASS_AT[m]
		var size: Vector3i = SunriseArt.SUNRISE_MASSES[m]
		_ellipse(at_t.x, at_t.y - size.z / 2.0 / T, size.x * 0.42 / T, size.z / 2.0 / T + 0.8, Terrain.GRANITE, 0.35)
	for y in range(BENCH.position.y, BENCH.end.y):
		for x in range(BENCH.position.x, BENCH.end.x):
			var edge := noise.get_noise_2d(x * 2.0, y * 2.0) * 1.5
			if x < BENCH.end.x - 1 + int(edge) and x > BENCH.position.x + int(edge):
				put(x, y, Terrain.GRANITE)
	# Long Meadow: wide in the north, narrowing to a tail below the bench;
	# a wet sedge middle along the creek.
	_ellipse(62.0, 14.0, 18.0, 24.0, Terrain.MEADOW, 0.25, [Terrain.SUBALPINE, Terrain.GRANITE])
	_ellipse(58.0, 38.0, 12.0, 9.0, Terrain.MEADOW, 0.25, [Terrain.SUBALPINE])
	_ellipse(62.0, 48.0, 7.0, 4.0, Terrain.MEADOW, 0.25, [Terrain.SUBALPINE])
	_ellipse(62.0, 16.0, 8.0, 18.0, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	_ellipse(60.0, 38.0, 5.0, 5.0, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	# The tarn in the saddle between the domes.
	var shore := [Terrain.SUBALPINE, Terrain.GRANITE, Terrain.SAND]
	_ellipse(14.0, 49.0, 4.5, 2.8, Terrain.SAND, 0.2, shore)
	_ellipse(14.0, 49.0, 3.6, 2.1, Terrain.LAKE, 0.2, shore)
	# The domes are solid rock.
	for m: String in MASS_AT:
		var at_t: Vector2 = MASS_AT[m]
		var size: Vector3i = SunriseArt.SUNRISE_MASSES[m]
		var rx := size.x * 0.3 / T
		var depth := size.z * 0.75 / T
		for y in range(int(at_t.y - depth), int(at_t.y)):
			var f := (at_t.y - y) / depth
			var half := rx * sqrt(maxf(0.0, 1.0 - f * f * 0.6))
			for x in range(int(at_t.x - half), int(at_t.x + half) + 1):
				put(x, y, Terrain.CLIFF)
	# The creek.
	_water(CREEK, 1, Terrain.CREEK, 0.2)
	# The bench's foot: a talus step down to the meadow trail.
	for y in range(BENCH.position.y + 2, BENCH.end.y - 2):
		put(BENCH.end.x, y, Terrain.TALUS)
	for x in range(BENCH.position.x + 2, BENCH.end.x + 1):
		if absf(x - STAIR.x) > 1.0:
			put(x, BENCH.end.y, Terrain.TALUS)
	# The John Muir Trail: down the meadow's west edge from Cathedral Pass,
	# under the bench, then south-west toward Sunrise Creek.
	_path([Vector2(46, -1), Vector2(46, 10), Vector2(44, 22), Vector2(44, 34), Vector2(44, 46), Vector2(44, 52),
		Vector2(42, 57), Vector2(38, 59), Vector2(36, 64)], 1, Terrain.TRAIL, 0.3)
	# Up the cobble stair from the junction into camp, and along the bench
	# between the rows of cabins.
	_path([Vector2(38.5, 58), Vector2(38.5, 52), Vector2(36.5, 48), Vector2(36.5, 38), Vector2(36, 33), Vector2(35, 30)], 1, Terrain.TRAIL, 0.2)
	_path([Vector2(36.5, 48), Vector2(31, 51)], 1, Terrain.TRAIL, 0.2)
	# The Sunrise Lakes trail, in from the west past the spring and the
	# backpackers' camp to the John Muir Trail.
	_path([Vector2(-1, 56), Vector2(10, 56), Vector2(20, 57), Vector2(30, 57.5), Vector2(38, 58), Vector2(42, 57)], 1, Terrain.TRAIL, 0.3)
	_path([Vector2(26, 57), Vector2(27, 60)], 1, Terrain.TRAIL, 0.2)
	# The Merced Lake trail, along the creek and off the east edge.
	_path([Vector2(43, 56), Vector2(56, 55), Vector2(66, 54), Vector2(76, 57), Vector2(86, 59), Vector2(97, 60)], 1, Terrain.TRAIL, 0.3)
	# The packers' spur, from the JMT across the meadow to the corral.
	_path([Vector2(44, 24), Vector2(54, 26), Vector2(66, 29), Vector2(74, 31), Vector2(78, 32)], 1, Terrain.TRAIL, 0.25)
	_mark_open()
	clear_trees(BENCH.position.x, BENCH.position.y - 2, BENCH.end.x + 1, BENCH.end.y + 1) # the camp
	clear_trees(42, 0, 49, 63) # the JMT
	clear_trees(70, 26, 86, 37) # the corral and the string's room beside it
	clear_trees(10, 52, 44, 62) # the Sunrise Lakes trail and the backpackers' camp
	clear_trees(88, 54, 95, 62) # the Merced Lake trail
	clear_trees(36, 58, 40, 63) # the JMT south


func _sunrise() -> void:
	_sunrise_layout()
	start_region("SunriseCamp", "sunrise_camp", "Sunrise High Sierra Camp", GEO)
	_root.hub_id = "tuolumne_meadows"
	paint_ground()
	_save_ground_art("ground_sunrise_camp", 1961)
	_place_masses()
	_place_camp()
	_place_signs()
	_place_trails()
	_place_markers()
	_dress_sunrise()
	_finish("sunrise_camp", 2.0)


func _place_masses() -> void:
	for m: String in MASS_AT:
		var at_t: Vector2 = MASS_AT[m]
		decor(m.to_pascal_case(), TM + m + ".png", Vector2(at_t.x * T + T / 2.0, at_t.y * T))


func _place_camp() -> void:
	# The cookhouse and dining tent at the north end of the bench.
	_lit("Cookhouse", TM, "sunrise_cookhouse", 34.0, 31, "Cookhouse and Dining Tent",
		"The stone cookhouse was built in 1961 of granite gathered on the spot, with the dining tent on its east end: canvas sides on a concrete floor, screened toward Long Meadow and the Clark Range. Dinner is family style at long tables, called by the triangle at six.")
	# The bath house, two stories against the granite slope on the west.
	_lit("BathHouse", TM, "sunrise_bath_house", 27.5, 42, "Bath House",
		"Built in 1997 of granite and weathered boards: hot showers upstairs off a breezeway, warmed by the sun, and solar composting toilets with their vault below. The spring above camp gives the water.")
	# The tent cabins, each with a guest's bed at its door (HscBed).
	for i in CABINS.size():
		var c: Array = CABINS[i]
		decor("TentCabin%d" % i, TM + "sunrise_tent_cabin_%d.png" % c[2], foot(c[0], c[1]), Vector2(36, 10))
		var bed := instance_scene("res://scenes/objects/hsc_bed.tscn", foot(c[0] - 0.1, c[1] + 0.4), "TentCabinBed%d" % i)
		bed.set("camp_id", "sunrise")
	# The bench's granite retaining wall above the trail junction, broken
	# by the cobble stair up into camp.
	for x: float in [28.6, 32.0, 35.3, 41.7]:
		decor("RetainingWall%d" % int(x), TM + "sunrise_retaining_wall.png", foot(x, STAIR.y - 1.4), Vector2(56, 6))
	decor("CobbleStair", TM + "sunrise_stone_stair.png", foot(STAIR.x, STAIR.y))
	decor("DinnerTriangle", TM + "sunrise_triangle.png", foot(40.5, 31.2), Vector2(4, 4))
	var fire := decor("CampFire", TM + "sunrise_fire_ring.png", foot(31, 52))
	night_light(fire, Vector2(0, -14), 150.0, 0.9, 0.35)
	_ambient("CampFireSmoke", "smoke", foot(31, 51.5), Vector2(4, 2))
	decor("SpringBox", TM + "sunrise_spring_box.png", foot(12, 55), Vector2(14, 6))
	# The corral and hitch rail, in the lodgepoles across the meadow.
	decor("Corral", TM + "sunrise_corral.png", foot(78, 30))
	decor("HitchRail", TM + "sunrise_hitch_rail.png", foot(73, 34), Vector2(40, 4))
	# Bear lockers south-west of the buildings, by the backpackers' camp.
	for i in 3:
		decor("BearLocker%d" % i, B + "bear_box.png", foot(20 + i * 1.5, 59), Vector2(14, 6))
	var camp := instance_scene("res://scenes/objects/backcountry_camp.tscn", foot(27, 60), "SunriseBackpackersCamp")
	camp.set("wake_spot", "backpackers")
	camp.set("place_name", "Sunrise backpackers' camp")
	# Whitebark pines and lodgepoles growing out of the bench's cracks.
	for t: Array in [[30, 38.6, "tree_whitebark"], [26.5, 46.5, "tree_lodgepole"], [29.2, 43, "tree_whitebark"], [41.2, 41.6, "tree_whitebark"]]:
		_prop(_pick(t[2]), foot(t[0], t[1]))
	# Glacial erratics on the bench and round the meadow.
	for b: Array in [[27, 29], [41, 27], [31.4, 48.6], [41, 38.4], [31.2, 33.4], [26, 38], [52, 44], [70, 40], [56, 20], [80, 12], [18, 30], [86, 48]]:
		_prop(_pick("rock_granite"), foot(b[0], b[1]))
	_river_rocks(CREEK, 8)


func _place_signs() -> void:
	sign_prop("CampSign", TM + "sunrise_camp_sign.png", foot(22.5, 55.3), Vector2(60, 6), "Sunrise High Sierra Camp",
		"Elevation 9,400 feet. Opened July 15, 1961, by Mary Curry Tresidder, the last of Yosemite's High Sierra Camps: nine canvas tent cabins on a granite bench above Long Meadow. Everything here came in on a mule's back.")
	sign_prop("MeadowSign", TM + "sunrise_meadow_sign.png", foot(41, 59.5), Vector2(8, 4), "Sunrise Camp",
		"Up the stone stairs: Sunrise High Sierra Camp. The John Muir Trail runs on along the meadow, north to Cathedral Pass and south down Sunrise Creek.")
	_info_sign("LongMeadowSign", foot(50, 30), "Long Meadow",
		"A long sedge meadow at 9,300 feet, fed by snowmelt off Columbia Finger and Tresidder Peak. The John Muir Trail follows its west edge from Cathedral Pass. Look north for the knife-edge of Matthes Crest and the teeth of Echo Peaks; at dawn the sun comes up over the Clark Range to the southeast, which gave the camp its name.")
	_info_sign("ClarkRangeSign", foot(41, 33), "The Clark Range",
		"From the dining tent's screened side you look southeast past the meadow's tail to the Clark Range: Mount Clark's sharp summit and the dome of Mount Florence. They catch the first light here and the last pink alpenglow at dusk.")
	_info_sign("TarnSign", foot(19, 47), "The Hidden Tarn",
		"A small lake tucked in the saddle between the two granite domes behind camp. Few guests ever find it.")
	_info_sign("SunriseLakesSign", foot(5, 53), "Sunrise Lakes Trail",
		"West over the shoulder of Sunrise Mountain to the three Sunrise Lakes and the junction below Clouds Rest, then down the switchbacks to Tenaya Lake: about seven and a half miles.")
	_info_sign("JMTJunctionSign", foot(45.5, 58), "John Muir Trail",
		"North: Cathedral Pass, Cathedral Lakes, Tuolumne Meadows. South: Sunrise Creek, Little Yosemite Valley, Happy Isles. East: Echo Creek and Merced Lake High Sierra Camp, about ten miles.")


func _place_trails() -> void:
	# North up Long Meadow toward Cathedral Pass: a seam, Upper Long
	# Meadow's map (tools/hubs/build_long_meadow.gd) lying beside this one.
	region_exit("JMTNorth", tile_pos(46, -0.5), Vector2(64, 16),
		"John Muir Trail, north up Long Meadow toward Cathedral Pass", "upper_long_meadow", "south")
	# West past the Sunrise Lakes: a seam into the Sunrise Lakes wilderness
	# section (tools/hubs/build_sunrise_lakes.gd), whose map lies beside this
	# one's west edge.
	region_exit("SunriseLakesTrail", tile_pos(-0.5, 55), Vector2(16, 64),
		"Sunrise Lakes Trail, west past the Sunrise Lakes to the Clouds Rest junction and Tenaya Lake", "sunrise_lakes", "east")
	_trail_door("JMTSouth", foot(36.6, 61.8),
		"John Muir Trail, down Sunrise Creek to Little Yosemite Valley",
		"little_yosemite_valley", "half_dome_trail", 210, "tioga_road")
	_trail_door("ForsythTrail", foot(33.6, 61.8),
		"Forsyth Trail, west off the John Muir Trail through the red firs to the Clouds Rest junction",
		"clouds_rest", "forsyth_trail", 150, "tioga_road")
	# East over the ridge and down Echo Creek toward Merced Lake: a seam into
	# the Echo Creek wilderness section (tools/hubs/build_echo_creek.gd),
	# whose map lies beside this one's east edge.
	region_exit("MercedLakeTrail", tile_pos(W - 0.5, 60), Vector2(16, 64),
		"Merced Lake Trail, over the ridge and down Echo Creek toward Merced Lake", "echo_creek", "west")


func _place_markers() -> void:
	marker("arrival", 46, 4.5)
	marker("north", 46, 4.5)
	marker("sunrise_lakes_trail", 3, 55)
	marker("jmt_south", 38.4, 59.4)
	marker("merced_lake_trail", 93, 59.6)
	marker("camp", 36.5, 43)
	marker("dining_tent", 35, 32.5)
	marker("kitchen_door", 31.5, 32.5)
	marker("corral", 74, 36)
	marker("backpackers", 29, 61)
	marker("stair", 38.5, 59)
	marker("meadow", 60, 20)
	place("Sunrise High Sierra Camp", 35, 42, 10)
	place("Long Meadow", 62, 16, 14)
	place("Sunrise Backpackers' Camp", 26, 60, 5)
	place("Hidden Tarn", 14, 49, 4)
	place("Corral", 77, 31, 5)


func _dress_sunrise() -> void:
	_reserve_entities(1, 3)
	var all := Rect2i(0, 0, w, h)
	_fringe_trees([Terrain.SUBALPINE], 2, 0.6, [["tree_lodgepole", 6.0], ["tree_whitebark", 1.6], ["tree_snag", 0.4]], 1, 20.0)
	_fringe_trees([Terrain.GRANITE], 6, 0.3, [["tree_whitebark", 2.4], ["tree_lodgepole", 1.4]], 0, 36.0)
	_fringe_trees([Terrain.MEADOW], 8, 0.15, [["tree_lodgepole", 1.0]], 1, 44.0)
	_scatter_decor("plant_tall_grass", [Terrain.MEADOW, Terrain.WET_MEADOW], 36, all, 0)
	_scatter_decor("plant_wildflowers", [Terrain.MEADOW], 20, all, 1)
	_scatter_decor("plant_lupine", [Terrain.MEADOW, Terrain.SUBALPINE], 14, all, 1)
	_scatter_decor("plant_paintbrush", [Terrain.MEADOW, Terrain.SUBALPINE, Terrain.GRANITE], 14, all, 1)
	_scatter_decor("plant_cornlily", [Terrain.WET_MEADOW], 10, all, 0)
	_scatter_decor("plant_willow_low", [Terrain.WET_MEADOW, Terrain.SAND], 14, all, 0)
	_scatter_decor("rock_granite", [Terrain.GRANITE], 28, all, 1)
	_scatter_decor("rock_granite", [Terrain.SUBALPINE], 14, all, 1)
	_scatter_decor("log_fallen", [Terrain.SUBALPINE], 8, all, 2)
	_scatter_decor("log_stump", [Terrain.SUBALPINE], 4, all, 2)
	_scatter_decor("plant_shrub", [Terrain.SUBALPINE], 12, all, 2)
