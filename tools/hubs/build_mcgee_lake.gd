extends "res://tools/hubs/build_wilderness.gd"
## Builds McGee Lake (mcgee_lake), the High Sierra Camp loop's trail from
## Glen Aulin up past McGee Lake, across Cathedral Creek and up through the
## red fir to May Lake, about 7,900 to 9,300 feet: a wilderness section
## (build_wilderness.gd) in place of the old 270-minute trail door between
## the two camps.
##
## North is at the top. The trail comes in on the north edge from Glen
## Aulin (a seam: Glen Aulin's map lies beside it, its south edge on this
## one's north), climbs out of the Tuolumne's canyon through lodgepole and
## runs along the north shore of McGee Lake, a shallow lake under a low
## granite dome. It drops west across McGee's outlet and Cathedral Creek,
## then climbs south through lodgepole flats and corn-lily meadows to the
## Murphy Creek junction (east past Polly Dome Lakes to Tenaya Lake) and
## the Ten Lakes junction (west under Tuolumne Peak toward Ten Lakes), and
## on up through red fir past Raisin Lake to switchbacks on granite under
## Mount Hoffmann, over the rise and down to May Lake (a seam into May
## Lake's map, its north edge on this one's south).
##
## Off the trail: the slabs of McGee's dome, the pools of Cathedral Creek,
## Polly Dome Lakes under Polly Dome, tarns on a bench under Tuolumne Peak,
## Raisin Lake, and a granite knob looking down on Tenaya Lake.
##
## Run tools/hubs/rebuild_wilderness.sh mcgee_lake.

const McGeeArt = preload("res://tools/hubs/mcgee_lake_art.gd")
const MG := "res://assets/sprites/mcgee_lake/"

const GEO := Vector2(-119.4600, 37.8600)
const W := 100
const H := 160
## Where the trail crosses the north edge from Glen Aulin (lines up with
## Glen Aulin's McGee Lake trail on its south edge), and the south edge to
## May Lake (its trail down to the lake, on its north edge).
const NORTH_X := 74
const SOUTH_X := 58
## Where the Ten Lakes trail leaves the west edge and the Murphy Creek
## trail the east edge.
const TEN_LAKES_Y := 88
const MURPHY_Y := 95
const PEAKS := {
	"mcgee_dome": Vector2(66, 28),
	"tuolumne_peak": Vector2(12, 122),
	"mount_hoffmann": Vector2(16, 159),
	"polly_dome": Vector2(88, 124),
}
const TRAIL := [Vector2(NORTH_X, -1), Vector2(72, 6), Vector2(68, 12), Vector2(64, 15), Vector2(56, 15),
	Vector2(48, 17), Vector2(44, 22), Vector2(38, 30), Vector2(34, 38), Vector2(32, 46), Vector2(30, 54),
	Vector2(33, 62), Vector2(36, 70), Vector2(40, 78), Vector2(42, 80), Vector2(41, 86), Vector2(40, 93),
	Vector2(42, 100), Vector2(44, 110), Vector2(46, 120), Vector2(48, 130), Vector2(50, 138), Vector2(52, 142),
	Vector2(60, 145), Vector2(53, 148), Vector2(61, 151), Vector2(55, 154), Vector2(58, 157), Vector2(SOUTH_X, H)]
const MURPHY_JCT := Vector2(42, 80)
const TEN_LAKES_JCT := Vector2(40, 93)
const MURPHY_TRAIL := [MURPHY_JCT, Vector2(50, 82), Vector2(60, 86), Vector2(70, 90), Vector2(80, 93),
	Vector2(90, MURPHY_Y), Vector2(W + 1, MURPHY_Y)]
const TEN_LAKES_TRAIL := [TEN_LAKES_JCT, Vector2(32, 92), Vector2(22, 90), Vector2(12, 89), Vector2(-1, TEN_LAKES_Y)]
## Cathedral Creek, in from the south-east under Cathedral Peak, north-west
## down to the Tuolumne below Glen Aulin.
const CATHEDRAL_CREEK := [Vector2(W + 1, 72), Vector2(86, 66), Vector2(72, 60), Vector2(58, 54), Vector2(44, 50),
	Vector2(32, 46), Vector2(24, 36), Vector2(20, 24), Vector2(18, 10), Vector2(16, -1)]
## McGee Lake's outlet, west to Cathedral Creek.
const OUTLET := [Vector2(49, 19), Vector2(42, 22), Vector2(34, 26), Vector2(26, 30), Vector2(22, 30)]
## The creek out of Polly Dome Lakes, north to Cathedral Creek.
const POLLY_CREEK := [Vector2(80, 102), Vector2(78, 92), Vector2(76, 80), Vector2(74, 70), Vector2(72, 60)]
## McGee Lake: centre and radii, in tiles.
const LAKE := Vector4(58, 19, 9, 2.5)
const POLLY_LAKES := Vector2(82, 106)
const RAISIN := Vector2(38, 136)
const BENCH := Vector2(20, 104)
const VIEW := Vector2(74, 150)


func _ready() -> void:
	print("== McGee Lake art")
	McGeeArt.new().save_mcgee_lake()
	load_flora()
	import_assets()
	print("== McGee Lake")
	_mg_build()
	print("Done")
	get_tree().quit()


func _mg_layout() -> void:
	init_grid(W, H, Terrain.SUBALPINE)
	rng.seed = 1961
	noise.seed = 1961
	noise.frequency = 0.08
	# Up the middle of the climb to May Lake: red fir, thinning out to
	# lodgepole and granite again under Mount Hoffmann.
	for y in range(80, 140):
		for x in w:
			var top := 96.0 + noise.get_noise_2d(x * 0.6, y * 0.6) * 12.0 + noise.get_noise_1d(x * 1.5 + 17.0) * 5.0
			var bottom := 132.0 + noise.get_noise_2d(x * 0.5 + 40.0, y * 0.5) * 6.0
			if y > top and y < bottom:
				put(x, y, Terrain.FIR)
	# The walls: the canyon rim toward the Tuolumne on the north (open where
	# the trail and Cathedral Creek come through), the ridge east toward
	# Polly Dome, Tuolumne Peak's ridge on the west, Mount Hoffmann's on the
	# south.
	_edge_wall("north", 0, 12, 3.0, 1.5)
	_edge_wall("north", 21, NORTH_X - 5, 3.5, 2.0)
	_edge_wall("north", NORTH_X + 6, w, 3.0, 2.0)
	_edge_wall("west", 0, TEN_LAKES_Y - 4, 3.5, 2.0)
	_edge_wall("west", TEN_LAKES_Y + 5, h, 4.0, 2.0)
	_edge_wall("east", 0, 67, 3.0, 1.5)
	_edge_wall("east", 77, MURPHY_Y - 4, 3.0, 1.5)
	_edge_wall("east", MURPHY_Y + 5, h, 3.5, 2.0)
	_edge_wall("south", 0, SOUTH_X - 5, 3.5, 2.0)
	_edge_wall("south", SOUTH_X + 6, w, 3.0, 1.5)
	# Granite: McGee's dome and its slabs, the canyon's rim knobs, the bench
	# under Tuolumne Peak, Polly Dome's apron, the switchbacks and the knob
	# over Tenaya Lake.
	_ellipse(60.0, 26.0, 10.0, 5.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	_ellipse(82.0, 10.0, 8.0, 5.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	_ellipse(30.0, 12.0, 6.0, 4.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	_ellipse(BENCH.x, BENCH.y, 10.0, 7.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE, Terrain.FIR])
	_ellipse(86.0, 114.0, 11.0, 5.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE, Terrain.FIR])
	_ellipse(57.0, 149.0, 9.0, 8.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE, Terrain.FIR])
	_ellipse(VIEW.x, VIEW.y, 8.0, 5.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE, Terrain.FIR])
	# Meadows: McGee Lake's boggy west end, along Cathedral Creek at the
	# ford, the corn-lily flats about the Murphy Creek junction.
	_ellipse(48.0, 20.0, 5.0, 3.0, Terrain.MEADOW, 0.25, [Terrain.SUBALPINE])
	_ellipse(47.0, 20.0, 3.0, 2.0, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	_ellipse(38.0, 48.0, 9.0, 5.0, Terrain.MEADOW, 0.25, [Terrain.SUBALPINE])
	_ellipse(40.0, 49.0, 5.0, 3.0, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	_ellipse(46.0, 76.0, 8.0, 6.0, Terrain.MEADOW, 0.25, [Terrain.SUBALPINE])
	_ellipse(48.0, 75.0, 4.0, 3.0, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	_ellipse(30.0, 66.0, 5.0, 4.0, Terrain.MEADOW, 0.25, [Terrain.SUBALPINE])
	_ellipse(POLLY_LAKES.x, POLLY_LAKES.y - 3.0, 7.0, 4.0, Terrain.MEADOW, 0.25, [Terrain.SUBALPINE, Terrain.FIR])
	# The water: McGee Lake, Polly Dome Lakes, Raisin Lake, the bench's
	# tarns and the creeks.
	_ellipse(LAKE.x, LAKE.y, LAKE.z + 1.0, LAKE.w + 0.8, Terrain.SAND, 0.15, [Terrain.SUBALPINE, Terrain.GRANITE, Terrain.MEADOW])
	_ellipse(LAKE.x, LAKE.y, LAKE.z, LAKE.w, Terrain.LAKE, 0.15, [Terrain.SAND])
	_tarn(POLLY_LAKES.x, POLLY_LAKES.y, 4.0, 2.5)
	_tarn(POLLY_LAKES.x - 7.0, POLLY_LAKES.y + 3.0, 2.2, 1.5)
	_tarn(RAISIN.x, RAISIN.y, 3.5, 2.2)
	_tarn(BENCH.x - 3.0, BENCH.y - 1.0, 2.6, 1.6)
	_tarn(BENCH.x + 4.0, BENCH.y + 2.0, 1.8, 1.2)
	_tarn(64.0, 112.0, 1.8, 1.2)
	_water(CATHEDRAL_CREEK, 1, Terrain.CREEK, 0.2)
	_water(OUTLET, 1, Terrain.CREEK, 0.15)
	_water(POLLY_CREEK, 1, Terrain.CREEK, 0.15)
	for m: String in PEAKS:
		_peak_base(PEAKS[m], McGeeArt.MG_PEAKS[m])
	var water_before := kind.duplicate()
	# The trails: Glen Aulin to May Lake, Murphy Creek, Ten Lakes.
	_path(TRAIL, 1, Terrain.TRAIL, 0.25)
	_path(MURPHY_TRAIL, 1, Terrain.TRAIL, 0.25)
	_path(TEN_LAKES_TRAIL, 1, Terrain.TRAIL, 0.25)
	# Faint paths: onto McGee's dome, down to Polly Dome Lakes, up to the
	# bench's tarns, over to Raisin Lake, out to the knob over Tenaya Lake.
	_use_trail([Vector2(62, 15), Vector2(66, 20), Vector2(64, 24)], 0.5)
	_use_trail([Vector2(76, 92), Vector2(78, 97), Vector2(80, 102)], 0.5)
	_use_trail([Vector2(28, 91), Vector2(25, 97), Vector2(22, 102)], 0.5)
	_use_trail([Vector2(48, 132), Vector2(43, 135), Vector2(40, 136)], 0.4)
	_use_trail([Vector2(60, 145), Vector2(66, 147), Vector2(71, 149)], 0.5)
	_bridge_crossings(water_before)
	# The camps' ground.
	_ellipse(53.0, 13.0, 3.0, 2.0, Terrain.CAMP, 0.3, [Terrain.SUBALPINE, Terrain.MEADOW, Terrain.GRANITE])
	_ellipse(42.0, 139.0, 3.0, 2.0, Terrain.CAMP, 0.3, [Terrain.SUBALPINE, Terrain.FIR, Terrain.GRANITE])
	_mark_open()
	clear_trees(NORTH_X - 4, 0, NORTH_X + 4, 6)
	clear_trees(SOUTH_X - 4, h - 6, SOUTH_X + 4, h - 1)
	clear_trees(0, TEN_LAKES_Y - 4, 6, TEN_LAKES_Y + 4)
	clear_trees(w - 6, MURPHY_Y - 4, w - 1, MURPHY_Y + 4)
	clear_trees(50, 11, 56, 15)
	clear_trees(39, 137, 45, 141)


func _mg_build() -> void:
	_mg_layout()
	start_region("McGeeLake", "mcgee_lake", "McGee Lake", GEO)
	_root.hub_id = "tuolumne_meadows"
	_root.walk_minutes = 270
	# Cathedral Creek runs north-west, down to the Tuolumne.
	_root.set_meta("water_flow", Vector2(-3.0, -4.0))
	paint_ground()
	_save_ground_art("ground_mcgee_lake", 1961)
	_peak_sprites(PEAKS, MG)
	_mg_signs()
	_mg_exits()
	_mg_markers()
	_mg_dress()
	_finish("mcgee_lake", 1.0)


func _mg_signs() -> void:
	_info_sign("CanyonRimSign", foot(70, 8), "Out of the canyon",
		"Behind you, the Tuolumne roars down through Glen Aulin. Ahead the trail levels out in lodgepole, about 8,000 feet, on its way to McGee Lake and up to May Lake.")
	_info_sign("McGeeLakeSign", foot(60, 13), "McGee Lake",
		"A shallow lake under a low granite dome, warm enough by August for a quick swim. Its outlet trickles west to Cathedral Creek; by late summer the lake can drop to a pond.")
	_info_sign("CathedralCreekSign", foot(35, 44), "Cathedral Creek",
		"Down from under Cathedral Peak, the creek winds northwest to the Tuolumne below Glen Aulin. In early summer the ford can run knee deep; later you can hop across on rocks.")
	sign_prop("MurphySign", MG + "murphy_sign.png", foot(MURPHY_JCT.x + 2, MURPHY_JCT.y - 2), Vector2(8, 4), "Trail junction",
		"Steel signs where the Murphy Creek trail leaves: east past Polly Dome Lakes and down Murphy Creek to Tenaya Lake; north, down to Glen Aulin; south, up to May Lake and the Ten Lakes trail.")
	sign_prop("TenLakesSign", MG + "ten_lakes_sign.png", foot(TEN_LAKES_JCT.x + 2, TEN_LAKES_JCT.y - 2), Vector2(8, 4), "Trail junction",
		"Steel signs where the trail west to Ten Lakes leaves, around under Tuolumne Peak: south, up through the red fir to May Lake; north, down to Glen Aulin and Tenaya Lake.")
	_info_sign("RedFirSign", foot(47, 112), "Red fir",
		"Tall, straight red firs, their bark deep red-brown and furrowed, in a cool forest of their own between the lodgepole below and the hemlock above. Snow stays late in their shade.")
	_info_sign("HoffmannSign", foot(50, 146), "Mount Hoffmann",
		"Mount Hoffmann's pale cliffs, 10,850 feet, at the very center of the park. May Lake lies under them, just over this rise. The trail to the summit leaves from the lake.")
	_info_sign("TuolumnePeakSign", foot(30, 118), "Tuolumne Peak",
		"West, the broken granite summit of Tuolumne Peak, 10,845 feet. Its benches hold little tarns that few people visit.")
	_ambient("CreekFordSpray", "mist", foot(32, 46), Vector2(8, 4))
	for b: Array in [[10, 6], [40, 8], [88, 20], [26, 50], [60, 44], [88, 50], [14, 70], [62, 70], [90, 84],
			[28, 80], [56, 98], [20, 130], [70, 108], [34, 124], [80, 136], [66, 156], [40, 152], [90, 148]]:
		_prop(_pick("rock_granite"), foot(b[0], b[1]))
	_fishing("McGeeLakeWater", "McGee Lake", LAKE.x, LAKE.y + 1.0, Vector2(200, 64))
	_fishing("CathedralCreekWater", "Cathedral Creek", 42, 50, Vector2(96, 64))
	_fishing("RaisinLakeWater", "Raisin Lake", RAISIN.x, RAISIN.y + 0.5, Vector2(80, 48))
	_camp("McGeeLakeCamp", "McGee Lake", "mcgee_lake_camp", 53, 13)
	_camp("RaisinLakeCamp", "Raisin Lake", "raisin_lake_camp", 42, 139)


func _mg_exits() -> void:
	# North down to Glen Aulin, and south over the rise to May Lake: both
	# seams, their maps lying beside this one.
	region_exit("ToGlenAulin", tile_pos(NORTH_X, -0.5), Vector2(64, 16),
		"McGee Lake Trail, down to Glen Aulin", "glen_aulin", "may_lake_trail")
	region_exit("ToMayLake", tile_pos(SOUTH_X, H - 0.5), Vector2(64, 16),
		"Trail up to May Lake", "may_lake", "glen_aulin_trail")
	# The Murphy Creek and Ten Lakes trails go on beyond this map.
	region_exit("MurphyCreekTrail", tile_pos(W - 1, MURPHY_Y), Vector2(16, 64), "Murphy Creek Trail, to Tenaya Lake", "", "") \
		.set("message", "The trail goes on past Polly Dome Lakes and down Murphy Creek, about three miles, to the Tioga Road at Tenaya Lake.")
	region_exit("TenLakesTrail", tile_pos(0, TEN_LAKES_Y), Vector2(16, 64), "Trail to Ten Lakes", "", "") \
		.set("message", "The trail goes on west around under Tuolumne Peak and over to the Ten Lakes basin, about nine miles.")


func _mg_markers() -> void:
	marker("arrival", NORTH_X - 0.5, 3)
	marker("north", NORTH_X - 0.5, 3)
	marker("south", SOUTH_X + 0.5, H - 3)
	marker("murphy_junction", MURPHY_JCT.x - 2, MURPHY_JCT.y + 1.5)
	marker("ten_lakes_junction", TEN_LAKES_JCT.x - 2, TEN_LAKES_JCT.y + 1.5)
	marker("cathedral_creek_ford", 31, 48)
	place("McGee Lake", LAKE.x, LAKE.y, 12)
	place("Cathedral Creek", 34, 46, 10)
	place("Polly Dome Lakes", POLLY_LAKES.x - 3.0, POLLY_LAKES.y, 8)
	place("Raisin Lake", RAISIN.x, RAISIN.y, 6)
	_wild_spot("mcgee_dome", "McGee's Dome", 70, 22, 4)
	_wild_spot("creek_pools", "Cathedral Creek Pools", 24, 36, 5)
	_wild_spot("polly_dome_lakes", "Polly Dome Lakes", POLLY_LAKES.x - 3.0, POLLY_LAKES.y + 3.0, 6)
	_wild_spot("raisin_lake", "Raisin Lake", RAISIN.x - 4.0, RAISIN.y + 2.0, 4)
	_wild_spot("peak_tarns", "Tuolumne Peak Tarns", BENCH.x, BENCH.y + 4.0, 6)
	_wild_spot("tenaya_view", "Over Tenaya Lake", VIEW.x, VIEW.y, 5)


func _mg_dress() -> void:
	_reserve_entities(1, 3)
	_dress_rock(220, 0.1)
	var all := Rect2i(0, 0, w, h)
	var low := Rect2i(0, 0, w, 90)
	_fringe_trees([Terrain.SUBALPINE], 2, 0.5, [["tree_lodgepole", 5.0], ["tree_white_fir", 0.6], ["tree_hemlock", 0.6], ["tree_snag", 0.3]], 1, 22.0)
	_fringe_trees([Terrain.FIR], 2, 0.46, [["tree_white_fir", 4.0], ["tree_lodgepole", 1.2], ["tree_hemlock", 0.6], ["tree_snag", 0.3]], 1, 22.0)
	_fringe_trees([Terrain.GRANITE], 7, 0.14, [["tree_lodgepole", 1.0], ["tree_whitebark", 0.5]], 0, 40.0)
	_fringe_trees([Terrain.MEADOW], 10, 0.06, [["tree_lodgepole", 1.0]], 2, 70.0)
	_scatter_decor("plant_willow_low", [Terrain.WET_MEADOW, Terrain.SAND], 22, all, 0)
	_scatter_decor("plant_tall_grass", [Terrain.MEADOW, Terrain.WET_MEADOW], 30, all, 0)
	_scatter_decor("plant_cornlily", [Terrain.WET_MEADOW, Terrain.MEADOW], 18, all, 0)
	_scatter_decor("plant_wildflowers", [Terrain.MEADOW], 16, all, 1)
	_scatter_decor("plant_lupine", [Terrain.MEADOW, Terrain.SUBALPINE], 12, all, 1)
	_scatter_decor("plant_paintbrush", [Terrain.MEADOW, Terrain.GRANITE], 10, all, 1)
	_scatter_decor("rock_granite", [Terrain.GRANITE], 34, all, 1)
	_scatter_decor("rock_granite", [Terrain.SUBALPINE, Terrain.FIR], 18, all, 1)
	_scatter_decor("rock_river", [Terrain.SAND], 10, all, 0)
	_scatter_decor("log_fallen", [Terrain.SUBALPINE, Terrain.FIR, Terrain.MEADOW], 18, all, 2)
	_scatter_decor("plant_manzanita", [Terrain.GRANITE], 10, low, 1)
	_scatter_decor("plant_shrub", [Terrain.SUBALPINE, Terrain.FIR], 12, all, 2)
