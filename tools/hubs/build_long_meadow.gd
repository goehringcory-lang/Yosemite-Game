extends "res://tools/hubs/build_wilderness.gd"
## Builds Upper Long Meadow (upper_long_meadow), the John Muir Trail's walk
## from Cathedral Pass down to Sunrise High Sierra Camp, about 9,700 to
## 9,400 feet: a wilderness section (build_wilderness.gd) in place of the old
## 100-minute trail door between Cathedral Lakes and Sunrise.
##
## North is at the top. The trail comes in on the north edge from the south
## side of Cathedral Pass (a seam: Cathedral Lakes' map lies beside it), a
## broad sandy saddle with whitebark pines, and climbs gently south across
## the granite under Tresidder Peak's east face to the trail's high point,
## just under 10,000 feet. It drops past the foot of Columbia Finger into
## the head of Long Meadow and runs down the meadow's west edge, the
## meadow's creek wandering beside it, to the south edge, where Sunrise's
## map lies beside it (a seam too).
##
## Off the trail: two tarns on a granite bench under Tresidder Peak; the
## climbers' path to the foot of Columbia Finger, which fades out on its
## shoulder; and east, a faint use trail from the high point across the
## slabs toward the saddle under Echo Peaks, fading out long before Echo
## Lake, which lies in its basin beyond with Matthes Crest's fin along the
## east side. Echo Creek leaves the lake off the east edge. There's a
## backcountry camp at Echo Lake and one in the lodgepoles at the meadow's
## head.
##
## Run tools/hubs/rebuild_wilderness.sh long_meadow.

const LongMeadowArt = preload("res://tools/hubs/long_meadow_art.gd")
const LM := "res://assets/sprites/long_meadow/"

const GEO := Vector2(-119.4250, 37.8210)
const W := 96
const H := 128
## Where the trail crosses the north and south edges (tiles). The south one
## lines up with Sunrise's north edge, which is as wide: the meadow's creek
## leaves at CREEK_X, where Sunrise's creek comes in.
const NORTH_X := 44
const SOUTH_X := 46
const CREEK_X := 63
const PEAKS := {
	"tresidder_peak": Vector2(17, 34),
	"columbia_finger": Vector2(19, 74),
	"echo_peaks": Vector2(80, 20),
	"matthes_crest": Vector2(83, 104),
}
const TRAIL := [Vector2(NORTH_X, -1), Vector2(44, 6), Vector2(47, 12), Vector2(45, 20), Vector2(41, 28),
	Vector2(38, 36), Vector2(38, 44), Vector2(41, 50), Vector2(45, 56), Vector2(48, 63), Vector2(48, 72),
	Vector2(47, 80), Vector2(48, 90), Vector2(47, 100), Vector2(46, 110), Vector2(46, 120), Vector2(SOUTH_X, H)]
## Long Meadow's creek, from the springs at its head down to Sunrise.
const CREEK := [Vector2(52, 64), Vector2(55, 71), Vector2(53, 79), Vector2(58, 87), Vector2(56, 95),
	Vector2(60, 103), Vector2(58, 111), Vector2(62, 119), Vector2(CREEK_X, H)]
const ECHO_LAKE := Vector2(76, 40)
## Echo Creek, out of Echo Lake and away south-east off the edge.
const ECHO_CREEK := [Vector2(79, 44), Vector2(82, 49), Vector2(86, 53), Vector2(90, 58), Vector2(97, 61)]
const TARNS := [Vector2(29, 44), Vector2(25, 51)]
const HIGH_POINT := Vector2(39, 44)


func _ready() -> void:
	print("== Long Meadow art")
	LongMeadowArt.new().save_long_meadow()
	load_flora()
	import_assets()
	print("== Upper Long Meadow")
	_long_meadow()
	print("Done")
	get_tree().quit()


func _lm_layout() -> void:
	init_grid(W, H, Terrain.SUBALPINE)
	rng.seed = 1940
	noise.seed = 1940
	noise.frequency = 0.08
	# The walls: Tresidder and Columbia Finger's ridge on the west, Echo
	# Peaks and Matthes Crest's side on the east; open at the meadow's foot.
	_edge_wall("west", 0, 92, 5.0, 2.5)
	_edge_wall("west", 92, 110, 2.0, 1.5)
	_edge_wall("east", 0, 30, 6.0, 2.5)
	_edge_wall("east", 66, 118, 4.0, 2.0)
	# Cathedral Pass's south side: a broad sandy saddle, whitebark scattered.
	_ellipse(46.0, 5.0, 16.0, 8.0, Terrain.ALPINE, 0.3, [Terrain.SUBALPINE])
	_ellipse(48.0, 3.0, 9.0, 4.0, Terrain.SAND, 0.35, [Terrain.ALPINE])
	# Granite: the bench under Tresidder with its tarns, the high point, the
	# Finger's shoulder, the slabs east to the Echo saddle, Echo Lake's basin.
	_ellipse(30.0, 46.0, 10.0, 9.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE, Terrain.ALPINE])
	_ellipse(HIGH_POINT.x, HIGH_POINT.y, 8.0, 6.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	_ellipse(29.0, 80.0, 9.0, 6.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	_ellipse(60.0, 48.0, 12.0, 6.0, Terrain.GRANITE, 0.35, [Terrain.SUBALPINE])
	_ellipse(ECHO_LAKE.x, ECHO_LAKE.y, 15.0, 11.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	_ellipse(78.0, 60.0, 8.0, 5.0, Terrain.GRANITE, 0.35, [Terrain.SUBALPINE])
	_ellipse(70.0, 86.0, 6.0, 5.0, Terrain.GRANITE, 0.35, [Terrain.SUBALPINE])
	# Long Meadow: narrow at its head under the Finger, wide below, a wet
	# sedge middle along the creek.
	_ellipse(52.0, 66.0, 6.0, 4.0, Terrain.MEADOW, 0.3, [Terrain.SUBALPINE, Terrain.GRANITE])
	_ellipse(57.0, 96.0, 12.0, 30.0, Terrain.MEADOW, 0.25, [Terrain.SUBALPINE, Terrain.GRANITE])
	_ellipse(58.0, 100.0, 5.0, 22.0, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	# A little meadow under Echo Lake's outlet.
	_ellipse(84.0, 52.0, 5.0, 3.0, Terrain.MEADOW, 0.3, [Terrain.SUBALPINE, Terrain.GRANITE])
	# The water.
	_tarn(ECHO_LAKE.x, ECHO_LAKE.y, 7.0, 4.2)
	for t: Vector2 in TARNS:
		_tarn(t.x, t.y, 2.6, 1.7)
	_water(CREEK, 1, Terrain.CREEK, 0.2)
	_water(ECHO_CREEK, 1, Terrain.CREEK, 0.2)
	# The peaks, solid, on the walls.
	for m: String in PEAKS:
		_peak_base(PEAKS[m], LongMeadowArt.LM_PEAKS[m])
	var water_before := kind.duplicate()
	# The John Muir Trail.
	_path(TRAIL, 1, Terrain.TRAIL, 0.25)
	# Use trails that fade out: east from the high point toward the Echo
	# saddle, and to the foot of Columbia Finger.
	_use_trail([Vector2(40, 47), Vector2(48, 47), Vector2(55, 48), Vector2(62, 47), Vector2(68, 45), Vector2(72, 44)], 0.35)
	_use_trail([Vector2(47, 68), Vector2(41, 70), Vector2(35, 74), Vector2(29, 78), Vector2(25, 80)], 0.4)
	_bridge_crossings(water_before)
	# The camps' ground.
	_ellipse(69.0, 44.0, 3.5, 2.0, Terrain.CAMP, 0.3, [Terrain.SUBALPINE, Terrain.GRANITE, Terrain.SAND])
	_ellipse(41.0, 64.0, 3.5, 2.0, Terrain.CAMP, 0.3, [Terrain.SUBALPINE, Terrain.MEADOW])
	_mark_open()
	clear_trees(NORTH_X - 4, 0, NORTH_X + 5, 6)
	clear_trees(SOUTH_X - 4, H - 6, SOUTH_X + 5, H - 1)
	clear_trees(65, 41, 73, 47)
	clear_trees(37, 61, 45, 67)


func _long_meadow() -> void:
	_lm_layout()
	start_region("UpperLongMeadow", "upper_long_meadow", "Upper Long Meadow", GEO)
	_root.hub_id = "tuolumne_meadows"
	_root.walk_minutes = 100
	# The meadow's creek runs south, down to Sunrise.
	_root.set_meta("water_flow", Vector2(0.0, 5.0))
	paint_ground()
	_save_ground_art("ground_upper_long_meadow", 1940)
	_peak_sprites(PEAKS, LM)
	_lm_signs()
	_lm_exits()
	_lm_markers()
	_lm_dress()
	_finish("upper_long_meadow", 1.0)


func _lm_signs() -> void:
	sign_prop("PassSign", LM + "pass_sign.png", foot(48, 8), Vector2(8, 4), "Cathedral Pass",
		"About 9,700 feet, on the divide between the Tuolumne and the Merced. North, back over the pass, Cathedral Lakes and Tuolumne Meadows; south, the John Muir Trail down Long Meadow to Sunrise High Sierra Camp. Everything you can see from here is wilderness.")
	_info_sign("TresidderSign", foot(40, 26), "Tresidder Peak",
		"10,600 feet, the blocky summit over the pass, named for Donald Tresidder, president of Stanford and of the Yosemite Park and Curry Company. His wife Mary Curry Tresidder opened Sunrise camp, below.")
	_info_sign("HighPointSign", foot(42, 42), "The high point",
		"The trail's highest point between Tuolumne and Sunrise, just under 10,000 feet. A faint path heads east across the slabs: climbers and anglers bound for Echo Lake, which you can't see from here. Past the slabs there's no trail at all.")
	_info_sign("TarnsSign", foot(33, 49), "Tresidder tarns",
		"Two little tarns on a granite bench under Tresidder Peak, in hollows the glacier scraped out. No trail comes here; their water is snowmelt, cold into August.")
	_info_sign("ColumbiaFingerSign", foot(46, 76), "Columbia Finger",
		"About 10,320 feet, the slim spire every hiker on this stretch looks up at. The climbers' path leaves the meadow here and fades out on the shoulder; the last bit is real climbing.")
	_info_sign("LongMeadowSign", foot(44, 92), "Long Meadow",
		"A mile and a half of sedge and grass along a slow creek, the John Muir Trail on its west edge. Belding's ground squirrels whistle from the edges; deer come down in the evening. Sunrise camp is at its south end.")
	_info_sign("EchoLakeSign", foot(68, 40), "Echo Lake",
		"About 9,800 feet, in its own granite basin under Echo Peaks, reached only cross-country. Echo Creek leaves it for Echo Valley and the Merced, far below. The long fin to the south-east is Matthes Crest.")
	_info_sign("MatthesCrestSign", foot(73, 92), "Matthes Crest",
		"A mile-and-a-half knife edge of granite, named for the geologist François Matthes, who worked out how glaciers carved Yosemite. Its crest stood above the ice, which is why it's still so sharp.")
	_ambient("EchoCreekSpray", "mist", foot(90, 58), Vector2(10, 6))
	for b: Array in [[40, 10], [36, 30], [33, 40], [44, 50], [56, 46], [64, 52], [70, 36], [82, 36], [30, 84],
			[38, 100], [66, 90], [42, 116], [80, 64]]:
		_prop(_pick("rock_granite"), foot(b[0], b[1]))
	_fishing("EchoLakeWater", "Echo Lake", ECHO_LAKE.x, ECHO_LAKE.y + 5.0, Vector2(120, 64))
	_fishing("LongMeadowCreekWater", "Long Meadow Creek", 58, 104, Vector2(64, 96))
	_camp("EchoLakeCamp", "Echo Lake", "echo_lake_camp", 69, 44)
	_camp("MeadowHeadCamp", "Upper Long Meadow", "meadow_head_camp", 41, 64)


func _lm_exits() -> void:
	# North over the pass to Cathedral Lakes, and south down the meadow to
	# Sunrise: both seams, their maps lying beside this one.
	region_exit("ToCathedralLakes", tile_pos(NORTH_X, -0.5), Vector2(64, 16),
		"John Muir Trail, north over Cathedral Pass to Cathedral Lakes", "cathedral_lakes", "south")
	region_exit("ToSunriseCamp", tile_pos(SOUTH_X, H - 0.5), Vector2(64, 16),
		"John Muir Trail, down Long Meadow to Sunrise High Sierra Camp", "sunrise_camp", "north")


func _lm_markers() -> void:
	marker("arrival", NORTH_X, 3)
	marker("north", NORTH_X, 2.5)
	marker("south", SOUTH_X, H - 3)
	marker("high_point", HIGH_POINT.x + 2, HIGH_POINT.y)
	marker("meadow", 50, 96)
	place("Upper Long Meadow", 50, 80, 30)
	place("Cathedral Pass", 46, 6, 9)
	place("Long Meadow", 56, 100, 12)
	place("Tresidder Peak", 17, 30, 7, false)
	place("Columbia Finger", 20, 70, 7, false)
	place("Echo Peaks", 80, 16, 8, false)
	_wild_spot("tresidder_tarns", "Tresidder Tarns", 28, 47, 6)
	_wild_spot("echo_lake", "Echo Lake", ECHO_LAKE.x, ECHO_LAKE.y + 5.0, 10)
	_wild_spot("columbia_finger", "Columbia Finger's Shoulder", 27, 81, 5)
	_wild_spot("matthes_view", "Under Matthes Crest", 72, 88, 6)
	_wild_spot("echo_creek", "Echo Creek", 86, 54, 5)


func _lm_dress() -> void:
	_reserve_entities(1, 3)
	_dress_rock(220, 0.3)
	var all := Rect2i(0, 0, w, h)
	var high := Rect2i(0, 0, w, 60)
	var low := Rect2i(0, 60, w, h - 60)
	# Whitebark and krummholz up high, lodgepoles thickening down the meadow.
	_fringe_trees([Terrain.ALPINE], 6, 0.2, [["tree_whitebark", 3.0]], 1, 40.0)
	_fringe_trees([Terrain.SUBALPINE], 2, 0.5, [["tree_lodgepole", 4.0], ["tree_whitebark", 2.0], ["tree_snag", 0.3]], 1, 22.0)
	_fringe_trees([Terrain.GRANITE], 7, 0.14, [["tree_whitebark", 2.0], ["tree_lodgepole", 1.0]], 0, 40.0)
	_fringe_trees([Terrain.MEADOW], 10, 0.08, [["tree_lodgepole", 1.0]], 2, 70.0)
	for i in 40:
		var tx := rng.randi_range(2, w - 3)
		var ty := rng.randi_range(2, 58)
		if at(tx, ty) in [Terrain.ALPINE, Terrain.GRANITE] and not _any_kind(tx, ty, [Terrain.TRAIL, Terrain.LAKE, Terrain.CREEK], 1):
			_krummholz(tx, ty)
	_scatter_decor("plant_willow_low", [Terrain.WET_MEADOW, Terrain.SAND], 24, all, 0)
	_scatter_decor("plant_tall_grass", [Terrain.MEADOW, Terrain.WET_MEADOW], 34, low, 0)
	_scatter_decor("plant_wildflowers", [Terrain.MEADOW], 20, all, 1)
	_scatter_decor("plant_lupine", [Terrain.MEADOW, Terrain.SUBALPINE], 14, all, 1)
	_scatter_decor("plant_paintbrush", [Terrain.MEADOW, Terrain.GRANITE, Terrain.ALPINE], 18, all, 1)
	_scatter_decor("plant_cornlily", [Terrain.WET_MEADOW], 8, all, 0)
	_scatter_decor("rock_granite", [Terrain.GRANITE, Terrain.ALPINE], 34, high, 1)
	_scatter_decor("rock_granite", [Terrain.SUBALPINE, Terrain.GRANITE], 18, low, 1)
	_scatter_decor("rock_river", [Terrain.SAND], 10, all, 0)
	_scatter_decor("log_fallen", [Terrain.SUBALPINE], 10, low, 2)
	_scatter_decor("log_stump", [Terrain.SUBALPINE], 4, low, 2)
	_scatter_decor("plant_shrub", [Terrain.SUBALPINE], 10, all, 2)
