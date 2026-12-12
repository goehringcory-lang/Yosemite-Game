extends "res://tools/hubs/build_wilderness.gd"
## Builds the Sunrise Lakes (sunrise_lakes), the Sunrise Lakes Trail from
## the Clouds Rest junction past the three Sunrise Lakes to Sunrise High
## Sierra Camp, about 9,100 to 9,500 feet: a wilderness section
## (build_wilderness.gd) in place of the old 100-minute trail door between
## Clouds Rest and Sunrise. With it, the High Sierra Camp loop is walked
## from Tenaya Lake's trailhead on round to Tuolumne.
##
## North is at the top. The trail comes in on the west edge from the
## Clouds Rest junction (a seam: Clouds Rest's map lies beside this one,
## its east edge on this one's west), climbs to a flat saddle with long
## views south-west down Tenaya Canyon, and runs east along a mostly
## treeless ridge of white boulders before dropping to the first (lower)
## lake, in the shade of granite cliffs to its south-east. It skirts the
## lake's west shore, crosses its outlet, and goes down a steep hillside
## and east past the second lake, which lies in its own hollow a short way
## north of the trail. It climbs gently to the third (upper) lake, ringed
## with grass and mudflats, then up a ravine to the south-east and over
## to the east edge, where Sunrise's map lies beside this one (a seam too).
## Sunrise Mountain rises over the lakes' north slopes.
##
## Off the trail: the second lake's cascading inlet, a tarn up under
## Sunrise Mountain, the saddle's view down Tenaya Canyon, the white boulder
## ridge, and the upper lake's grassy flats. There's a backcountry camp on
## the upper lake's north shore.
##
## Run tools/hubs/rebuild_wilderness.sh sunrise_lakes.

const SunriseLakesArt = preload("res://tools/hubs/sunrise_lakes_art.gd")
const SL := "res://assets/sprites/sunrise_lakes/"

const GEO := Vector2(-119.4600, 37.7990)
const W := 140
const H := 84
## Where the trail crosses the west edge (lines up with Clouds Rest's
## Sunrise Lakes Trail on its east edge) and the east edge (lines up with
## Sunrise's on its west edge).
const WEST_Y := 62
const EAST_Y := 58
const PEAKS := {
	"sunrise_mountain": Vector2(84, 15),
	"lake_cliffs": Vector2(56, 52),
}
const SADDLE := Vector2(16, 55)
const LOWER_LAKE := Vector2(45, 42)
const MIDDLE_LAKE := Vector2(72, 30)
const UPPER_LAKE := Vector2(96, 42)
const TARN := Vector2(62, 18)
const TRAIL := [Vector2(-1, WEST_Y), Vector2(6, 61), Vector2(12, 57), Vector2(SADDLE.x, SADDLE.y),
	Vector2(22, 53), Vector2(28, 52), Vector2(34, 50), Vector2(37, 47), Vector2(37, 42), Vector2(38, 37),
	Vector2(41, 34), Vector2(46, 33), Vector2(52, 35), Vector2(58, 37), Vector2(64, 38), Vector2(72, 39),
	Vector2(80, 41), Vector2(86, 43), Vector2(90, 46), Vector2(96, 48), Vector2(102, 48), Vector2(107, 51),
	Vector2(112, 55), Vector2(118, 57), Vector2(126, 58), Vector2(133, 58), Vector2(W + 1, EAST_Y)]
## The first lake's outlet, out of its north-west corner and away north
## and west down toward Tenaya Canyon.
const LOWER_OUTLET := [Vector2(43, 40), Vector2(41, 37), Vector2(38, 33), Vector2(33, 30), Vector2(28, 26), Vector2(22, 22),
	Vector2(14, 18), Vector2(6, 15), Vector2(-1, 13)]
## The second lake's inlet, cascading down the granite from the tarn.
const MIDDLE_INLET := [Vector2(TARN.x + 1, TARN.y + 2), Vector2(65, 22), Vector2(68, 25), Vector2(70, 28)]
## The upper lake's outlet, down past the second lake's hollow.
const UPPER_OUTLET := [Vector2(91, 40), Vector2(86, 37), Vector2(80, 34), Vector2(76, 31)]


func _ready() -> void:
	print("== Sunrise Lakes art")
	SunriseLakesArt.new().save_sunrise_lakes()
	load_flora()
	import_assets()
	print("== Sunrise Lakes")
	_sl_build()
	print("Done")
	get_tree().quit()


func _sl_layout() -> void:
	init_grid(W, H, Terrain.SUBALPINE)
	rng.seed = 1983
	noise.seed = 1983
	noise.frequency = 0.08
	# The walls: Sunrise Mountain's slopes on the north, the rim over Tenaya
	# Canyon and Sunrise Creek on the south; open where the trail goes out.
	_edge_wall("north", 0, w, 4.0, 2.0)
	_edge_wall("south", 0, w, 3.0, 2.0)
	_edge_wall("west", 0, 8, 3.0, 1.5)
	_edge_wall("west", 20, WEST_Y - 5, 3.0, 1.5)
	_edge_wall("west", WEST_Y + 6, h, 3.0, 1.5)
	_edge_wall("east", 0, EAST_Y - 6, 3.0, 1.5)
	_edge_wall("east", EAST_Y + 6, h, 3.0, 1.5)
	# Granite: the saddle, the white boulder ridge, the hillside below the
	# first lake, the second lake's hollow, the slabs up to the tarn, the
	# ravine to the south-east.
	_ellipse(SADDLE.x, SADDLE.y, 9.0, 5.0, Terrain.SAND, 0.3, [Terrain.SUBALPINE])
	_ellipse(27.0, 50.0, 12.0, 5.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE, Terrain.SAND])
	_ellipse(LOWER_LAKE.x, LOWER_LAKE.y, 11.0, 9.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	_ellipse(MIDDLE_LAKE.x, MIDDLE_LAKE.y, 9.0, 6.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	_ellipse(TARN.x, TARN.y + 1.0, 8.0, 5.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	_ellipse(108.0, 52.0, 6.0, 5.0, Terrain.GRANITE, 0.35, [Terrain.SUBALPINE])
	_ellipse(20.0, 72.0, 14.0, 5.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	_ellipse(120.0, 30.0, 10.0, 8.0, Terrain.GRANITE, 0.35, [Terrain.SUBALPINE])
	# The upper lake's grass and mudflats, and a wet meadow by the second.
	_ellipse(UPPER_LAKE.x, UPPER_LAKE.y, 12.0, 8.0, Terrain.MEADOW, 0.25, [Terrain.SUBALPINE, Terrain.GRANITE])
	_ellipse(UPPER_LAKE.x - 2.0, UPPER_LAKE.y + 3.0, 9.0, 5.0, Terrain.WET_MEADOW, 0.25, [Terrain.MEADOW])
	_ellipse(MIDDLE_LAKE.x + 6.0, MIDDLE_LAKE.y + 3.0, 5.0, 3.0, Terrain.WET_MEADOW, 0.25, [Terrain.SUBALPINE, Terrain.GRANITE])
	# The water.
	_tarn(LOWER_LAKE.x, LOWER_LAKE.y, 5.0, 4.0)
	_tarn(MIDDLE_LAKE.x, MIDDLE_LAKE.y, 4.0, 2.6)
	_tarn(UPPER_LAKE.x, UPPER_LAKE.y, 5.5, 3.5)
	_tarn(TARN.x, TARN.y, 2.4, 1.6)
	_water(LOWER_OUTLET, 1, Terrain.CREEK, 0.2)
	_water(MIDDLE_INLET, 1, Terrain.CREEK, 0.15)
	_water(UPPER_OUTLET, 1, Terrain.CREEK, 0.15)
	# The rock, solid.
	for m: String in PEAKS:
		_peak_base(PEAKS[m], SunriseLakesArt.SL_PEAKS[m])
	var water_before := kind.duplicate()
	# The Sunrise Lakes Trail.
	_path(TRAIL, 1, Terrain.TRAIL, 0.25)
	# Use trails that fade out: down to the second lake, out along the
	# saddle's rim for the view, and onto the upper lake's grassy flats.
	_use_trail([Vector2(70, 39), Vector2(71, 36), Vector2(72, 34)], 0.6)
	_use_trail([Vector2(14, 57), Vector2(12, 62), Vector2(13, 67), Vector2(16, 71)], 0.4)
	_use_trail([Vector2(98, 48), Vector2(100, 45), Vector2(102, 41), Vector2(101, 37)], 0.45)
	_bridge_crossings(water_before)
	# The camp's ground, on the upper lake's north shore.
	_ellipse(97.0, 35.0, 3.5, 2.0, Terrain.CAMP, 0.3, [Terrain.SUBALPINE, Terrain.MEADOW, Terrain.GRANITE])
	_mark_open()
	clear_trees(0, WEST_Y - 4, 6, WEST_Y + 4)
	clear_trees(w - 6, EAST_Y - 4, w - 1, EAST_Y + 4)
	clear_trees(93, 32, 101, 37)


func _sl_build() -> void:
	_sl_layout()
	start_region("SunriseLakes", "sunrise_lakes", "Sunrise Lakes", GEO)
	_root.hub_id = "tuolumne_meadows"
	_root.walk_minutes = 100
	paint_ground()
	_save_ground_art("ground_sunrise_lakes", 1983)
	_peak_sprites(PEAKS, SL)
	_sl_signs()
	_sl_exits()
	_sl_markers()
	_sl_dress()
	_finish("sunrise_lakes", 1.0)


func _sl_signs() -> void:
	sign_prop("SaddleSign", SL + "saddle_sign.png", foot(18, 53), Vector2(8, 4), "Sunrise Lakes Trail",
		"Steel signs on the saddle above the Clouds Rest junction: east, along the ridge and past the three Sunrise Lakes to Sunrise High Sierra Camp; west and down, the junction, Clouds Rest and the switchbacks to Tenaya Lake.")
	_info_sign("SaddleViewSign", foot(13, 59), "The saddle",
		"A flat, sandy saddle at the top of the long climb from Tenaya Lake. South-west the land falls away into the head of Tenaya Canyon, with Clouds Rest's long ridge beyond it.")
	_info_sign("RidgeSign", foot(30, 48), "The boulder ridge",
		"A mostly treeless ridge strewn with white granite boulders the glaciers dropped as they melted back: erratics, carried here from the peaks to the east.")
	_info_sign("LowerLakeSign", foot(35, 41), "The first Sunrise Lake",
		"About 9,170 feet, the lowest of the three, in the shade of granite cliffs on its south-east side. The trail skirts its west shore and crosses its outlet.")
	_info_sign("MiddleLakeSign", foot(68, 38), "The second Sunrise Lake",
		"Just north of the trail, in its own hollow, an easy walk down the slope. Its inlet comes down the granite as little cascades and shallow pools.")
	_info_sign("UpperLakeSign", foot(92, 47), "The third Sunrise Lake",
		"About 9,430 feet, the highest and the biggest of the three, ringed with grass and mudflats. Sunrise Mountain rises over its north slopes. Sunrise camp is over the ridge, up the ravine to the south-east.")
	_info_sign("SunriseMountainSign", foot(82, 24), "Sunrise Mountain",
		"About 9,970 feet, the broad granite summit north of the lakes. Its slopes were scraped smooth by the ice that filled these basins.")
	_ambient("InletSpray", "mist", foot(67, 24), Vector2(8, 4))
	for b: Array in [[22, 50], [25, 52], [29, 51], [33, 49], [26, 49], [31, 53], [40, 46], [52, 32],
			[62, 40], [78, 44], [86, 38], [104, 52], [110, 49], [120, 54], [124, 34], [10, 70], [48, 60],
			[76, 60], [100, 66], [128, 66]]:
		_prop(_pick("rock_granite"), foot(b[0], b[1]))
	_fishing("LowerLakeWater", "the first Sunrise Lake", LOWER_LAKE.x, LOWER_LAKE.y + 4.0, Vector2(120, 64))
	_fishing("MiddleLakeWater", "the second Sunrise Lake", MIDDLE_LAKE.x, MIDDLE_LAKE.y + 2.0, Vector2(96, 48))
	_fishing("UpperLakeWater", "the third Sunrise Lake", UPPER_LAKE.x, UPPER_LAKE.y + 3.0, Vector2(128, 64))
	_camp("UpperLakeCamp", "the third Sunrise Lake", "upper_lake_camp", 97, 35)


func _sl_exits() -> void:
	# West down to the Clouds Rest junction, and east over to Sunrise: both
	# seams, their maps lying beside this one.
	region_exit("ToCloudsRest", tile_pos(-0.5, WEST_Y), Vector2(16, 64),
		"Sunrise Lakes Trail, down to the Clouds Rest junction and Tenaya Lake", "clouds_rest", "sunrise_lakes_trail")
	region_exit("ToSunriseCamp", tile_pos(W - 0.5, EAST_Y), Vector2(16, 64),
		"Sunrise Lakes Trail, over the ridge to Sunrise High Sierra Camp", "sunrise_camp", "sunrise_lakes_trail")


func _sl_markers() -> void:
	marker("arrival", 3, WEST_Y)
	marker("west", 3, WEST_Y)
	marker("east", W - 3, EAST_Y)
	marker("saddle", SADDLE.x, SADDLE.y)
	place("Sunrise Lakes", 70, 40, 34)
	place("The Saddle", SADDLE.x, SADDLE.y, 6)
	place("First Sunrise Lake", LOWER_LAKE.x, LOWER_LAKE.y, 7)
	place("Second Sunrise Lake", MIDDLE_LAKE.x, MIDDLE_LAKE.y, 6)
	place("Third Sunrise Lake", UPPER_LAKE.x, UPPER_LAKE.y, 8)
	place("Sunrise Mountain", PEAKS.sunrise_mountain.x, PEAKS.sunrise_mountain.y - 4.0, 9, false)
	_wild_spot("middle_lake_inlet", "The Inlet Cascades", 66, 24, 4)
	_wild_spot("mountain_tarn", "Tarn under Sunrise Mountain", TARN.x - 4.0, TARN.y + 1.0, 5)
	_wild_spot("canyon_view", "Over Tenaya Canyon", 18, 71, 5)
	_wild_spot("boulder_ridge", "Among the Erratics", 24, 46, 4)
	_wild_spot("upper_flats", "The Upper Lake's Flats", 107, 39, 5)


func _sl_dress() -> void:
	_reserve_entities(1, 3)
	_dress_rock(220, 0.25)
	var all := Rect2i(0, 0, w, h)
	# Lodgepoles and hemlocks round the lakes, whitebark on the ridges, the
	# boulder ridge itself mostly bare.
	_fringe_trees([Terrain.SUBALPINE], 2, 0.42, [["tree_lodgepole", 4.0], ["tree_hemlock", 2.0], ["tree_whitebark", 1.0], ["tree_snag", 0.3]], 1, 22.0)
	_fringe_trees([Terrain.GRANITE], 7, 0.1, [["tree_whitebark", 2.0], ["tree_lodgepole", 1.0]], 0, 40.0)
	_fringe_trees([Terrain.MEADOW], 10, 0.06, [["tree_lodgepole", 1.0]], 2, 70.0)
	for i in 30:
		var tx := rng.randi_range(2, w - 3)
		var ty := rng.randi_range(2, 30)
		if at(tx, ty) == Terrain.GRANITE and not _any_kind(tx, ty, [Terrain.TRAIL, Terrain.LAKE, Terrain.CREEK], 1):
			_krummholz(tx, ty)
	_scatter_decor("plant_willow_low", [Terrain.WET_MEADOW, Terrain.SAND], 20, all, 0)
	_scatter_decor("plant_tall_grass", [Terrain.MEADOW, Terrain.WET_MEADOW], 30, all, 0)
	_scatter_decor("plant_wildflowers", [Terrain.MEADOW], 16, all, 1)
	_scatter_decor("plant_lupine", [Terrain.MEADOW, Terrain.SUBALPINE], 12, all, 1)
	_scatter_decor("plant_paintbrush", [Terrain.MEADOW, Terrain.GRANITE], 14, all, 1)
	_scatter_decor("plant_cornlily", [Terrain.WET_MEADOW], 6, all, 0)
	_scatter_decor("rock_granite", [Terrain.GRANITE], 40, all, 1)
	_scatter_decor("rock_granite", [Terrain.SUBALPINE], 16, all, 1)
	_scatter_decor("rock_river", [Terrain.SAND], 10, all, 0)
	_scatter_decor("log_fallen", [Terrain.SUBALPINE], 12, all, 2)
	_scatter_decor("log_stump", [Terrain.SUBALPINE], 4, all, 2)
	_scatter_decor("plant_shrub", [Terrain.SUBALPINE], 10, all, 2)
