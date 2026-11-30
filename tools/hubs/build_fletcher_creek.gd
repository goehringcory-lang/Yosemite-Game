extends "res://tools/hubs/build_wilderness.gd"
## Builds Fletcher Creek (fletcher_creek), the trail from Vogelsang High
## Sierra Camp down Fletcher Creek to Merced Lake, about 9,600 to 7,500 feet:
## a wilderness section (build_wilderness.gd) in place of the old 210-minute
## trail door between the two camps.
##
## North is at the top. The trail comes in on the east edge from Vogelsang
## (a seam: Vogelsang's map lies beside it, its west edge on this one's
## east), with Fletcher Creek beside it, and runs west and south-west down
## the long subalpine meadows of upper Fletcher Creek to the junction where
## the spur to Emeric Lake goes west. Below, the creek slides over bare
## granite past a smooth dome, and the trail drops through lodgepole, then
## red fir and Jeffrey pine in switchbacks, to the junction with the Lewis
## Creek trail (in from the east edge, up Lewis Creek to Vogelsang Pass: a
## trail post), crosses Lewis Creek and goes on south off the edge to Merced
## Lake (a seam too), the two creeks joined beside it.
##
## Off the trail: Babcock Lake in its own hollow to the west, a faint path
## fading out long before it; a tarn on a granite bench east of the
## meadows; the shoulder of the dome over the slides; and a meadow on Lewis
## Creek's far bank.
##
## Run tools/hubs/rebuild_wilderness.sh fletcher_creek.

const FletcherArt = preload("res://tools/hubs/fletcher_creek_art.gd")
const FC := "res://assets/sprites/fletcher_creek/"

const GEO := Vector2(-119.3720, 37.7680)
const W := 100
const H := 150
## Where the trail crosses the east edge (lines up with Vogelsang's
## Fletcher Creek trail on its west edge) and the south edge (Merced Lake's
## trail up to Vogelsang, on its north edge).
const EAST_Y := 14
const SOUTH_X := 60
## Where the Lewis Creek trail leaves the east edge for Vogelsang Pass.
const LEWIS_Y := 98
const PEAKS := {
	"fletcher_dome": Vector2(33, 88),
}
const TRAIL := [Vector2(W, EAST_Y), Vector2(92, 15), Vector2(84, 19), Vector2(76, 24), Vector2(69, 30),
	Vector2(64, 36), Vector2(63, 44), Vector2(66, 50), Vector2(67, 58), Vector2(64, 66), Vector2(60, 74),
	Vector2(58, 84), Vector2(57, 94), Vector2(62, 100), Vector2(55, 104), Vector2(63, 108), Vector2(56, 112),
	Vector2(63, 116), Vector2(60, 121), Vector2(60, 130), Vector2(60, 140), Vector2(SOUTH_X, H)]
const JUNCTION := Vector2(61, 121)
const EMERIC_FORK := Vector2(64, 36)
## Fletcher Creek, in from Vogelsang, sliding down past the dome to Lewis Creek.
const FLETCHER := [Vector2(W, EAST_Y + 3), Vector2(93, 21), Vector2(85, 25), Vector2(77, 30), Vector2(71, 35),
	Vector2(67, 41), Vector2(61, 48), Vector2(56, 57), Vector2(51, 66), Vector2(47, 76), Vector2(46, 86),
	Vector2(45, 96), Vector2(44, 106), Vector2(44, 116), Vector2(45, 124), Vector2(46, 133)]
## Lewis Creek, in from the east edge, and the two together off the south edge.
const LEWIS := [Vector2(W, LEWIS_Y + 3), Vector2(92, 106), Vector2(82, 112), Vector2(74, 117), Vector2(66, 123),
	Vector2(58, 128), Vector2(51, 131), Vector2(46, 133), Vector2(47, 141), Vector2(48, H)]
const LEWIS_TRAIL := [JUNCTION, Vector2(68, 116), Vector2(76, 111), Vector2(84, 106), Vector2(92, 101), Vector2(W, LEWIS_Y)]
const EMERIC := Vector2(19, 40)
const BABCOCK := Vector2(22, 66)
const BENCH_TARN := Vector2(84, 62)


func _ready() -> void:
	print("== Fletcher Creek art")
	FletcherArt.new().save_fletcher_creek()
	load_flora()
	import_assets()
	print("== Fletcher Creek")
	_fc_build()
	print("Done")
	get_tree().quit()


func _fc_layout() -> void:
	init_grid(W, H, Terrain.SUBALPINE)
	rng.seed = 1916
	noise.seed = 1916
	noise.frequency = 0.08
	# The lower canyon, below the slides: red fir and Jeffrey pine.
	for y in range(84, h):
		for x in w:
			var edge := 100.0 + noise.get_noise_2d(x * 0.6, y * 0.6) * 14.0 + noise.get_noise_1d(x * 1.5 + 77.0) * 5.0
			if at(x, y) == Terrain.SUBALPINE and y > edge:
				put(x, y, Terrain.FIR)
	# The walls: the ridge toward the Merced on the west, the ridge between
	# Fletcher and Lewis creeks on the east, open where the trail and the
	# creeks come in, and the north ridge under Vogelsang.
	_edge_wall("north", 0, w - 6, 3.0, 2.0)
	_edge_wall("west", 0, h, 4.0, 2.0)
	_edge_wall("east", 0, EAST_Y - 4, 4.0, 1.5)
	_edge_wall("east", EAST_Y + 8, LEWIS_Y - 5, 5.0, 2.0)
	_edge_wall("east", LEWIS_Y + 9, h, 4.0, 1.5)
	_edge_wall("south", 0, 40, 3.0, 1.5)
	_edge_wall("south", 68, w, 3.0, 1.5)
	# A band of cliff and talus where the canyon steepens below the slides,
	# broken where the trail switchbacks down and the creek falls through.
	for x in range(6, w - 6):
		if (x > 38 and x < 50) or (x > 52 and x < 68):
			continue
		var y := int(99.0 + noise.get_noise_1d(x * 4.0) * 2.0)
		put(x, y, Terrain.CLIFF)
		put(x, y + 1, Terrain.TALUS)
	# Upper Fletcher Creek's long meadows, wet along the creek.
	_ellipse(78.0, 26.0, 16.0, 9.0, Terrain.MEADOW, 0.25, [Terrain.SUBALPINE])
	_ellipse(64.0, 44.0, 10.0, 10.0, Terrain.MEADOW, 0.25, [Terrain.SUBALPINE])
	_ellipse(76.0, 27.0, 9.0, 4.0, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	_ellipse(64.0, 46.0, 5.0, 6.0, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	# Granite: Emeric Lake's basin, Babcock's hollow, the bench east, the
	# slides round the dome.
	_ellipse(EMERIC.x, EMERIC.y, 14.0, 10.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	_ellipse(BABCOCK.x, BABCOCK.y, 9.0, 7.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	_ellipse(BENCH_TARN.x, BENCH_TARN.y, 10.0, 8.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	_ellipse(44.0, 80.0, 16.0, 13.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	_ellipse(34.0, 72.0, 7.0, 4.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	# Lewis Creek's meadow on its far bank.
	_ellipse(82.0, 124.0, 9.0, 5.0, Terrain.MEADOW, 0.3, [Terrain.FIR, Terrain.SUBALPINE])
	# The water.
	_tarn(EMERIC.x, EMERIC.y, 8.0, 4.6)
	_tarn(BABCOCK.x, BABCOCK.y, 4.2, 2.6)
	_tarn(BENCH_TARN.x, BENCH_TARN.y, 3.0, 1.9)
	_water(FLETCHER, 1, Terrain.CREEK, 0.2)
	_water(LEWIS, 1, Terrain.CREEK, 0.2)
	for m: String in PEAKS:
		_peak_base(PEAKS[m], FletcherArt.FC_PEAKS[m])
	var water_before := kind.duplicate()
	# The trails: Fletcher Creek, the Emeric Lake spur, the Lewis Creek trail.
	_path(TRAIL, 1, Terrain.TRAIL, 0.25)
	_path([EMERIC_FORK, Vector2(54, 37), Vector2(44, 38), Vector2(34, 40), Vector2(29, 41)], 1, Terrain.TRAIL, 0.25)
	_path(LEWIS_TRAIL, 1, Terrain.TRAIL, 0.25)
	# A faint path toward Babcock Lake that fades out on the way.
	_use_trail([Vector2(63, 62), Vector2(54, 62), Vector2(44, 63), Vector2(36, 65), Vector2(29, 66)], 0.35)
	_bridge_crossings(water_before)
	# The camps' ground.
	_ellipse(21.0, 48.0, 3.5, 2.0, Terrain.CAMP, 0.3, [Terrain.SUBALPINE, Terrain.GRANITE, Terrain.SAND])
	_ellipse(67.0, 128.0, 3.5, 2.0, Terrain.CAMP, 0.3, [Terrain.FIR, Terrain.SUBALPINE])
	_mark_open()
	clear_trees(w - 6, EAST_Y - 4, w - 1, EAST_Y + 4)
	clear_trees(w - 6, LEWIS_Y - 4, w - 1, LEWIS_Y + 4)
	clear_trees(SOUTH_X - 4, h - 6, SOUTH_X + 5, h - 1)
	clear_trees(17, 45, 25, 51)
	clear_trees(63, 125, 71, 131)


func _fc_build() -> void:
	_fc_layout()
	start_region("FletcherCreek", "fletcher_creek", "Fletcher Creek", GEO)
	_root.hub_id = "tuolumne_meadows"
	_root.walk_minutes = 190
	# The creeks run south, down to Merced Lake.
	_root.set_meta("water_flow", Vector2(0.0, 5.0))
	paint_ground()
	_save_ground_art("ground_fletcher_creek", 1916)
	_peak_sprites(PEAKS, FC)
	_fc_signs()
	_fc_exits()
	_fc_markers()
	_fc_dress()
	_finish("fletcher_creek", 1.0)


func _fc_signs() -> void:
	sign_prop("EmericJunctionSign", FC + "emeric_sign.png", foot(EMERIC_FORK.x + 2, EMERIC_FORK.y - 2), Vector2(8, 4), "Trail junction",
		"Steel signs where the spur to Emeric Lake leaves Fletcher Creek: east, back up the meadows to Vogelsang; west, a mile to Emeric Lake; south, down the creek to Merced Lake.")
	_info_sign("FletcherMeadowsSign", foot(84, 16), "Fletcher Creek",
		"The creek runs out of Fletcher Lake, at Vogelsang, and down these long meadows: lodgepole at the edges, sedge and shooting stars along the water. It's about 7.6 miles by trail to Merced Lake, and two thousand feet down.")
	_info_sign("EmericLakeSign", foot(30, 43), "Emeric Lake",
		"About 9,330 feet, a broad lake under granite benches, named for the Emeric family of early backpackers. A good camp, and brook trout cruising the shallows.")
	_info_sign("SlidesSign", foot(56, 82), "The slides",
		"Fletcher Creek slides in thin sheets down the bare granite here, past the dome's foot. Glacier-polished rock: in early summer the whole slab runs with water.")
	sign_prop("LewisJunctionSign", FC + "lewis_sign.png", foot(JUNCTION.x + 2, JUNCTION.y - 2), Vector2(8, 4), "Trail junction",
		"Where the Fletcher Creek and Lewis Creek trails meet. North, up Fletcher Creek to Vogelsang; east, up Lewis Creek and over Vogelsang Pass; south, a mile down to Merced Lake.")
	_info_sign("CanyonSign", foot(64, 104), "Down to the Merced",
		"The canyon steepens here: switchbacks down through red fir and Jeffrey pine, the creek falling through a notch in the granite beside you. Merced Lake is below.")
	_ambient("SlidesSpray", "mist", foot(46, 92), Vector2(10, 8))
	_ambient("NotchSpray", "mist", foot(44, 101), Vector2(8, 6))
	for b: Array in [[88, 12], [72, 20], [58, 30], [28, 34], [12, 44], [40, 58], [26, 60], [80, 56], [90, 68],
			[52, 76], [38, 78], [70, 84], [30, 110], [76, 124], [52, 140], [86, 136]]:
		_prop(_pick("rock_granite"), foot(b[0], b[1]))
	_fishing("EmericLakeWater", "Emeric Lake", EMERIC.x, EMERIC.y + 5.0, Vector2(140, 64))
	_fishing("FletcherCreekWater", "Fletcher Creek", 70, 34, Vector2(96, 64))
	_camp("EmericLakeCamp", "Emeric Lake", "emeric_lake_camp", 21, 48)
	_camp("LewisCreekCamp", "Lewis Creek", "lewis_creek_camp", 67, 128)


func _fc_exits() -> void:
	# East up the creek to Vogelsang, and south down to Merced Lake: both
	# seams, their maps lying beside this one.
	region_exit("ToVogelsang", tile_pos(W - 0.5, EAST_Y), Vector2(16, 64),
		"Fletcher Creek Trail, up the meadows to Vogelsang", "vogelsang", "merced_lake_trail")
	region_exit("ToMercedLake", tile_pos(SOUTH_X, H - 0.5), Vector2(64, 16),
		"Fletcher Creek Trail, down to Merced Lake", "merced_lake", "fletcher_creek_trail")
	# Up Lewis Creek and over Vogelsang Pass to the camp: a trail post where
	# the trail leaves the east edge.
	_trail_door("LewisCreekTrail", foot(W - 2.5, LEWIS_Y - 1), "Lewis Creek Trail, up over Vogelsang Pass to Vogelsang",
		"vogelsang", "lewis_creek_trail", 150, "tioga_road")


func _fc_markers() -> void:
	marker("arrival", W - 3, EAST_Y)
	marker("east", W - 3, EAST_Y)
	marker("south", SOUTH_X, H - 3)
	marker("lewis_creek_trail", W - 5, LEWIS_Y + 1.5)
	marker("emeric_junction", EMERIC_FORK.x - 1, EMERIC_FORK.y + 2)
	marker("lewis_junction", JUNCTION.x - 2, JUNCTION.y + 2)
	marker("meadow", 76, 24)
	place("Fletcher Creek", 60, 60, 40)
	place("Emeric Lake", EMERIC.x, EMERIC.y, 12)
	place("Fletcher Creek Slides", 48, 84, 8)
	place("Lewis Creek Junction", JUNCTION.x, JUNCTION.y, 6)
	_wild_spot("babcock_lake", "Babcock Lake", BABCOCK.x, BABCOCK.y + 4.0, 7)
	_wild_spot("bench_tarn", "Fletcher Bench Tarn", BENCH_TARN.x, BENCH_TARN.y + 3.0, 6)
	_wild_spot("dome_shoulder", "The Dome's Shoulder", 33, 72, 5)
	_wild_spot("lewis_meadow", "Lewis Creek Meadow", 84, 125, 6)


func _fc_dress() -> void:
	_reserve_entities(1, 3)
	_dress_rock(240, 0.15)
	var all := Rect2i(0, 0, w, h)
	var high := Rect2i(0, 0, w, 98)
	var low := Rect2i(0, 98, w, h - 98)
	_fringe_trees([Terrain.SUBALPINE], 2, 0.5, [["tree_lodgepole", 5.0], ["tree_white_fir", 0.6], ["tree_whitebark", 0.8], ["tree_snag", 0.3]], 1, 22.0)
	_fringe_trees([Terrain.FIR], 2, 0.46, [["tree_white_fir", 4.0], ["tree_lodgepole", 1.0], ["tree_ponderosa", 1.2], ["tree_snag", 0.3]], 1, 22.0)
	_fringe_trees([Terrain.GRANITE], 7, 0.14, [["tree_lodgepole", 1.5], ["tree_whitebark", 0.6]], 0, 40.0)
	_fringe_trees([Terrain.MEADOW], 10, 0.07, [["tree_lodgepole", 1.0]], 2, 70.0)
	_scatter_decor("plant_willow_low", [Terrain.WET_MEADOW, Terrain.SAND], 26, all, 0)
	_scatter_decor("plant_tall_grass", [Terrain.MEADOW, Terrain.WET_MEADOW], 34, all, 0)
	_scatter_decor("plant_wildflowers", [Terrain.MEADOW], 20, all, 1)
	_scatter_decor("plant_lupine", [Terrain.MEADOW, Terrain.SUBALPINE], 14, all, 1)
	_scatter_decor("plant_paintbrush", [Terrain.MEADOW, Terrain.GRANITE], 14, high, 1)
	_scatter_decor("plant_cornlily", [Terrain.WET_MEADOW], 8, all, 0)
	_scatter_decor("rock_granite", [Terrain.GRANITE], 34, all, 1)
	_scatter_decor("rock_granite", [Terrain.SUBALPINE, Terrain.FIR], 18, all, 1)
	_scatter_decor("rock_river", [Terrain.SAND], 10, all, 0)
	_scatter_decor("log_fallen", [Terrain.SUBALPINE, Terrain.FIR], 14, all, 2)
	_scatter_decor("log_stump", [Terrain.FIR], 5, low, 2)
	_scatter_decor("plant_manzanita", [Terrain.GRANITE, Terrain.FIR], 14, low, 1)
	_scatter_decor("plant_shrub", [Terrain.SUBALPINE, Terrain.FIR], 12, all, 2)
