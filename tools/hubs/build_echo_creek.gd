extends "res://tools/hubs/build_wilderness.gd"
## Builds Echo Creek (echo_creek), the Merced Lake trail from Sunrise High
## Sierra Camp down Echo Creek to Echo Valley and up the Merced toward
## Merced Lake, about 9,700 to 7,000 feet: a wilderness section
## (build_wilderness.gd) in place of the old 270-minute trail door between
## the two camps, checked with Fable.
##
## North is at the top. The trail comes in on the west edge from Sunrise (a
## seam: Sunrise's map lies beside it, its east edge on this one's west),
## climbs over a low forested ridge to the high point, about 9,700 feet,
## and drops to the Cathedral Fork of Echo Creek, following it south down
## lodgepole flats and small meadows. Matthes Crest's south end stands
## between the Cathedral Fork and the main fork, and the trail crosses Echo
## Creek just below where the two join, by slab cascades and pools. Below,
## the creek drops away into a slabby gorge while the trail traverses the
## benches east of it, through red fir and Jeffrey pine, to the fork where
## the high trail goes west toward Sunrise Creek and the John Muir Trail (a
## trail post on the west edge), and on down into Echo Valley: a boggy
## flat of burned snags, young lodgepole and willow where Echo Creek's
## branches join the Merced. At the Echo Valley junction the Merced River
## trail goes west, down toward Bunnell Point and Little Yosemite Valley (a
## trail post on the west edge), and east up the river's granite slides to
## the foot of Merced Lake (a seam into Merced Lake's map, its west edge on
## this one's east).
##
## Off the trail: a granite lookout below the ridge, a meadow across the
## Cathedral Fork, the pools above the confluence, tarns on a granite bench
## west of the creek, the view from the high trail over Echo Valley to
## Bunnell Point and the Clark Range, and the Merced's slides below the lake.
##
## Run tools/hubs/rebuild_wilderness.sh echo_creek.

const EchoArt = preload("res://tools/hubs/echo_creek_art.gd")
const EC := "res://assets/sprites/echo_creek/"

const GEO := Vector2(-119.4400, 37.7650)
const W := 100
const H := 170
## Where the trail crosses the west edge from Sunrise (lines up with
## Sunrise's Merced Lake trail on its east edge), and the east edge to
## Merced Lake (its trail along the north shore, on its west edge).
const WEST_Y := 8
const EAST_Y := 136
## Where the high trail and the Merced River trail leave the west edge.
const HIGH_Y := 120
const RIVER_Y := 146
const PEAKS := {
	"matthes_south": Vector2(66, 30),
	"sugarloaf_dome": Vector2(14, 138),
	"bunnell_point": Vector2(22, 169),
	"clark_range": Vector2(70, 169),
}
const TRAIL := [Vector2(-1, WEST_Y), Vector2(8, WEST_Y), Vector2(16, 6), Vector2(24, 6), Vector2(31, 10),
	Vector2(36, 16), Vector2(38, 24), Vector2(39, 34), Vector2(41, 44), Vector2(43, 54), Vector2(45, 64),
	Vector2(48, 74), Vector2(52, 83), Vector2(57, 90), Vector2(61, 94), Vector2(66, 96), Vector2(70, 101),
	Vector2(72, 108), Vector2(69, 113), Vector2(74, 118), Vector2(70, 123), Vector2(72, 128), Vector2(66, 134),
	Vector2(58, 140), Vector2(50, 144)]
const HIGH_FORK := Vector2(72, 128)
const JUNCTION := Vector2(50, 144)
const HIGH_TRAIL := [HIGH_FORK, Vector2(62, 129), Vector2(52, 128), Vector2(42, 126), Vector2(32, 124),
	Vector2(22, 122), Vector2(12, 121), Vector2(-1, HIGH_Y)]
const RIVER_TRAIL_EAST := [JUNCTION, Vector2(58, 141), Vector2(68, 139), Vector2(80, 137), Vector2(90, EAST_Y),
	Vector2(W + 1, EAST_Y)]
const RIVER_TRAIL_WEST := [JUNCTION, Vector2(38, 145), Vector2(28, 145), Vector2(18, 146), Vector2(8, RIVER_Y),
	Vector2(-1, RIVER_Y)]
## The Cathedral Fork, in from the north, beside the trail.
const CATHEDRAL_FORK := [Vector2(44, -1), Vector2(42, 10), Vector2(41, 20), Vector2(43, 30), Vector2(45, 40),
	Vector2(47, 50), Vector2(49, 60), Vector2(52, 70), Vector2(55, 80), Vector2(58, 87), Vector2(61, 91)]
## The main fork, in from Echo Lake's basin to the north-east.
const MAIN_FORK := [Vector2(84, -1), Vector2(82, 12), Vector2(80, 24), Vector2(79, 36), Vector2(77, 48),
	Vector2(75, 60), Vector2(72, 72), Vector2(68, 82), Vector2(64, 88), Vector2(61, 91)]
## Echo Creek below the confluence, down its gorge into Echo Valley.
const LOWER := [Vector2(61, 91), Vector2(62, 98), Vector2(63, 106), Vector2(62, 114), Vector2(63, 122),
	Vector2(60, 130), Vector2(56, 138), Vector2(53, 145), Vector2(51, 151)]
## Long Meadow's creek, in off Sunrise's east edge (lines up with it there),
## down under the ridge to the Cathedral Fork.
const MEADOW_CREEK := [Vector2(-1, WEST_Y - 3), Vector2(4, 6), Vector2(9, 9), Vector2(14, 14), Vector2(20, 16),
	Vector2(28, 18), Vector2(36, 19), Vector2(41, 20)]
## A side branch across Echo Valley.
const BRANCH := [Vector2(56, 138), Vector2(61, 143), Vector2(62, 151)]
## The Merced, out of the foot of Merced Lake and west down the canyon.
const RIVER := [Vector2(W + 1, 147), Vector2(96, 147), Vector2(88, 149), Vector2(80, 150), Vector2(70, 150),
	Vector2(60, 151), Vector2(50, 151), Vector2(40, 152), Vector2(30, 151), Vector2(20, 152), Vector2(10, 153),
	Vector2(-1, 153)]
## Merced Lake's foot, running on east into Merced Lake's map.
const LAKE := Vector3(104, 147, 5.5)
const BENCH := Vector2(28, 81)
const FORK_MEADOW := Vector2(54, 52)


func _ready() -> void:
	print("== Echo Creek art")
	EchoArt.new().save_echo_creek()
	load_flora()
	import_assets()
	print("== Echo Creek")
	_ec_build()
	print("Done")
	get_tree().quit()


func _ec_layout() -> void:
	init_grid(W, H, Terrain.SUBALPINE)
	rng.seed = 1951
	noise.seed = 1951
	noise.frequency = 0.08
	# Down the gorge and in the canyon: red fir, then Jeffrey pine.
	for y in range(80, h):
		for x in w:
			var edge := 94.0 + noise.get_noise_2d(x * 0.6, y * 0.6) * 14.0 + noise.get_noise_1d(x * 1.5 + 31.0) * 5.0
			if at(x, y) == Terrain.SUBALPINE and y > edge:
				put(x, y, Terrain.FIR)
	# The walls: the ridge toward Sunrise on the north-west, Echo Ridge and
	# Matthes Crest's foot on the north (open where the two forks come in),
	# the ridge toward Merced Lake on the east, and the canyon's south wall.
	_edge_wall("north", 0, 39, 3.0, 2.0)
	_edge_wall("north", 48, 80, 3.5, 2.0)
	_edge_wall("north", 89, w, 3.0, 2.0)
	_edge_wall("west", 0, WEST_Y - 6, 3.0, 1.5)
	_edge_wall("west", WEST_Y + 5, HIGH_Y - 4, 4.0, 2.0)
	_edge_wall("west", HIGH_Y + 5, RIVER_Y - 4, 3.0, 1.5)
	_edge_wall("west", 157, h, 3.0, 1.5)
	_edge_wall("east", 0, EAST_Y - 5, 4.0, 2.0)
	_edge_wall("east", 155, h, 3.0, 1.5)
	_edge_wall("south", 0, w, 3.0, 1.5)
	# The gorge: granite walls each side of the creek where it drops away,
	# the trail on the benches east of it.
	for i in range(LOWER.size() - 1):
		var a: Vector2 = LOWER[i]
		var b: Vector2 = LOWER[i + 1]
		if a.y < 99.0 or b.y > 127.0:
			continue
		for s in 8:
			var p := a.lerp(b, s / 8.0)
			for side: int in [-3, 3]:
				var x := int(p.x) + side + int(noise.get_noise_1d(p.y * 3.0) * 1.5)
				put(x, int(p.y), Terrain.CLIFF)
				put(x + signi(side), int(p.y), Terrain.TALUS)
	_ellipse(63.0, 112.0, 9.0, 16.0, Terrain.GRANITE, 0.3, [Terrain.FIR, Terrain.SUBALPINE])
	# Lodgepole flats and small meadows along the Cathedral Fork.
	_ellipse(42.0, 32.0, 6.0, 8.0, Terrain.MEADOW, 0.25, [Terrain.SUBALPINE])
	_ellipse(FORK_MEADOW.x, FORK_MEADOW.y, 8.0, 10.0, Terrain.MEADOW, 0.25, [Terrain.SUBALPINE])
	_ellipse(FORK_MEADOW.x - 1.0, FORK_MEADOW.y + 1.0, 4.0, 5.0, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	_ellipse(50.0, 70.0, 5.0, 6.0, Terrain.MEADOW, 0.25, [Terrain.SUBALPINE])
	# Granite: the lookout knob below the ridge, the bench and its tarns,
	# the slabs at the confluence, the Merced's slides.
	_ellipse(14.0, 13.0, 6.0, 4.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	_ellipse(BENCH.x, BENCH.y, 11.0, 9.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE, Terrain.FIR])
	_ellipse(64.0, 86.0, 8.0, 5.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE, Terrain.FIR])
	_ellipse(84.0, 149.0, 13.0, 5.0, Terrain.GRANITE, 0.25, [Terrain.FIR, Terrain.SUBALPINE])
	_ellipse(30.0, 128.0, 6.0, 3.0, Terrain.GRANITE, 0.3, [Terrain.FIR])
	# Echo Valley: a boggy flat where the branches meet the river.
	_ellipse(50.0, 144.0, 16.0, 7.0, Terrain.MEADOW, 0.25, [Terrain.FIR, Terrain.SUBALPINE])
	_ellipse(52.0, 147.0, 11.0, 4.0, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	# The water.
	_ellipse(LAKE.x, LAKE.y, 9.0, LAKE.z + 0.8, Terrain.SAND, 0.15, [Terrain.FIR, Terrain.GRANITE, Terrain.SUBALPINE])
	_ellipse(LAKE.x, LAKE.y, 8.0, LAKE.z, Terrain.LAKE, 0.15, [Terrain.SAND])
	_tarn(BENCH.x - 2.0, BENCH.y - 2.0, 3.2, 2.0)
	_tarn(BENCH.x + 3.0, BENCH.y + 3.0, 2.2, 1.5)
	_water(CATHEDRAL_FORK, 1, Terrain.CREEK, 0.2)
	_water(MAIN_FORK, 1, Terrain.CREEK, 0.2)
	_water(MEADOW_CREEK, 1, Terrain.CREEK, 0.15)
	_water(LOWER, 1, Terrain.CREEK, 0.2)
	_water(BRANCH, 1, Terrain.CREEK, 0.1)
	_water(RIVER, 2, Terrain.RIVER, 0.3)
	for m: String in PEAKS:
		_peak_base(PEAKS[m], EchoArt.EC_PEAKS[m])
	var water_before := kind.duplicate()
	# The trails: Echo Creek, the high trail, the Merced River trail both ways.
	_path(TRAIL, 1, Terrain.TRAIL, 0.25)
	_path(HIGH_TRAIL, 1, Terrain.TRAIL, 0.25)
	_path(RIVER_TRAIL_EAST, 1, Terrain.TRAIL, 0.25)
	_path(RIVER_TRAIL_WEST, 1, Terrain.TRAIL, 0.25)
	# Faint paths: down to the confluence pools, and up onto the bench.
	_use_trail([Vector2(58, 89), Vector2(62, 87), Vector2(66, 85)], 0.6)
	_use_trail([Vector2(41, 72), Vector2(36, 75), Vector2(32, 78)], 0.4)
	_bridge_crossings(water_before)
	# The camps' ground.
	_ellipse(56.0, 95.0, 3.0, 2.0, Terrain.CAMP, 0.3, [Terrain.FIR, Terrain.SUBALPINE, Terrain.GRANITE])
	_ellipse(40.0, 141.0, 3.5, 2.0, Terrain.CAMP, 0.3, [Terrain.MEADOW, Terrain.FIR])
	_mark_open()
	clear_trees(0, WEST_Y - 4, 6, WEST_Y + 4)
	clear_trees(0, HIGH_Y - 4, 6, HIGH_Y + 4)
	clear_trees(0, RIVER_Y - 4, 6, RIVER_Y + 4)
	clear_trees(w - 6, EAST_Y - 4, w - 1, EAST_Y + 4)
	clear_trees(53, 93, 59, 97)
	clear_trees(37, 139, 43, 143)


func _ec_build() -> void:
	_ec_layout()
	start_region("EchoCreek", "echo_creek", "Echo Creek", GEO)
	_root.hub_id = "tuolumne_meadows"
	_root.walk_minutes = 145
	# The creeks run south, down to the Merced; the river runs west.
	_root.set_meta("water_flow", Vector2(0.0, 5.0))
	paint_ground()
	_save_ground_art("ground_echo_creek", 1951)
	_peak_sprites(PEAKS, EC)
	_ec_signs()
	_ec_exits()
	_ec_markers()
	_ec_dress()
	_finish("echo_creek", 1.0)


func _ec_signs() -> void:
	_info_sign("EchoRidgeSign", foot(26, 8), "Over the ridge",
		"The high point of the trail, about 9,700 feet, in mountain hemlock and western white pine. Behind you, Columbia Finger and Tresidder Peak over Long Meadow; ahead, down through the trees, Echo Creek.")
	_info_sign("CathedralForkSign", foot(37, 40), "The Cathedral Fork",
		"This fork of Echo Creek runs down from the slopes south of Cathedral Pass, through lodgepole flats and little meadows. The main fork comes down the far side of Matthes Crest, out of Echo Lake.")
	_info_sign("ConfluenceSign", foot(54, 92), "Echo Creek",
		"The two forks join here and slide over granite in cascades and pools. Below, the creek drops away into a gorge; the trail keeps to the benches east of it.")
	sign_prop("HighTrailSign", EC + "high_trail_sign.png", foot(HIGH_FORK.x + 2, HIGH_FORK.y - 2), Vector2(8, 4), "Trail junction",
		"Steel signs where the high trail leaves Echo Creek: west, across the creek and over toward Sunrise Creek and the John Muir Trail; south, down to Echo Valley; north, back up Echo Creek to Sunrise.")
	sign_prop("EchoValleySign", EC + "echo_valley_sign.png", foot(JUNCTION.x + 2, JUNCTION.y - 2), Vector2(8, 4), "Trail junction",
		"Steel signs at the Echo Valley junction: east, up the Merced to Merced Lake; west, down past Bunnell Point to Little Yosemite Valley; north, up Echo Creek to Sunrise.")
	_info_sign("EchoValleyBurnSign", foot(44, 138), "Echo Valley",
		"About 7,000 feet, where Echo Creek's branches wander into the Merced. The Meadow Fire burned through here in 2014: snags stand over young lodgepole, aspen, ferns and willow. Wet underfoot in early summer.")
	_info_sign("BunnellSign", foot(16, 143), "Down the Merced",
		"West, the river enters its gorge past Bunnell Point, the bald prow across the river, on its way down past Bunnell Cascade and Sugarloaf Dome to Little Yosemite Valley.")
	_info_sign("ClarkSign", foot(72, 140), "The Clark Range",
		"Across the canyon to the south: Mount Clark's spire, then Gray Peak and Red Peak along the crest. The Merced's headwaters are under them.")
	_ambient("ConfluenceSpray", "mist", foot(62, 92), Vector2(10, 6))
	_ambient("GorgeSpray", "mist", foot(63, 110), Vector2(6, 12))
	_ambient("SlidesSpray", "mist", foot(84, 149), Vector2(12, 6))
	for b: Array in [[12, 4], [30, 14], [52, 20], [34, 50], [60, 64], [86, 40], [88, 70], [30, 96], [80, 92],
			[46, 104], [82, 110], [40, 118], [86, 124], [24, 136], [76, 144], [36, 158], [90, 160]]:
		_prop(_pick("rock_granite"), foot(b[0], b[1]))
	_fishing("CathedralForkWater", "the Cathedral Fork", 45, 46, Vector2(80, 64))
	_fishing("ConfluenceWater", "Echo Creek", 62, 90, Vector2(96, 64))
	_fishing("EchoValleyWater", "the Merced", 46, 151, Vector2(160, 48))
	_fishing("MercedLakeFootWater", "Merced Lake", LAKE.x - 3.0, LAKE.y, Vector2(96, 64))
	_camp("EchoCreekCamp", "Echo Creek", "echo_creek_camp", 56, 95)
	_camp("EchoValleyCamp", "Echo Valley", "echo_valley_camp", 40, 141)


func _ec_exits() -> void:
	# West over the ridge to Sunrise, and east up the river to Merced Lake:
	# both seams, their maps lying beside this one.
	region_exit("ToSunriseCamp", tile_pos(-0.5, WEST_Y), Vector2(16, 64),
		"Merced Lake Trail, up over the ridge to Sunrise High Sierra Camp", "sunrise_camp", "merced_lake_trail")
	region_exit("ToMercedLake", tile_pos(W - 0.5, EAST_Y), Vector2(16, 64),
		"Merced River Trail, up the river to Merced Lake", "merced_lake", "west")
	# The Merced River trail down past Bunnell Cascade: a seam into the
	# Merced River wilderness section (build_merced_river.gd). The high trail
	# over to Sunrise Creek and the John Muir Trail: a trail post.
	_trail_door("HighTrail", foot(1.5, HIGH_Y - 1), "High trail, over to Sunrise Creek and down the John Muir Trail to Little Yosemite Valley",
		"little_yosemite_valley", "high_trail", 150)
	region_exit("MercedRiverTrail", tile_pos(-0.5, RIVER_Y), Vector2(16, 64),
		"Merced River Trail, down past Bunnell Cascade toward Little Yosemite Valley", "merced_river", "east")


func _ec_markers() -> void:
	marker("arrival", 3, WEST_Y)
	marker("west", 3, WEST_Y)
	marker("east", W - 3, EAST_Y)
	marker("high_trail", 4, HIGH_Y + 0.5)
	marker("merced_river_trail", 4, RIVER_Y + 0.5)
	marker("echo_valley_junction", JUNCTION.x - 2, JUNCTION.y + 1.5)
	marker("confluence", 58, 93)
	place("Echo Creek", 55, 70, 40)
	place("Cathedral Fork", 44, 34, 10)
	place("Echo Valley", 50, 145, 14)
	place("Echo Creek Gorge", 63, 112, 8)
	_wild_spot("ridge_view", "The Ridge Lookout", 14, 13, 5)
	_wild_spot("fork_meadow", "Cathedral Fork Meadow", FORK_MEADOW.x + 2.0, FORK_MEADOW.y, 6)
	_wild_spot("confluence_pools", "The Confluence Pools", 67, 85, 4)
	_wild_spot("bench_tarns", "Echo Bench Tarns", BENCH.x, BENCH.y + 5.0, 7)
	_wild_spot("high_trail_view", "Over Echo Valley", 30, 128, 5)
	_wild_spot("merced_slides", "The Merced's Slides", 84, 146, 6)


func _ec_dress() -> void:
	_reserve_entities(1, 3)
	_dress_rock(220, 0.1)
	var all := Rect2i(0, 0, w, h)
	var high := Rect2i(0, 0, w, 95)
	var low := Rect2i(0, 95, w, h - 95)
	_fringe_trees([Terrain.SUBALPINE], 2, 0.5, [["tree_lodgepole", 5.0], ["tree_white_fir", 0.8], ["tree_whitebark", 0.4], ["tree_snag", 0.3]], 1, 22.0)
	_fringe_trees([Terrain.FIR], 2, 0.44, [["tree_white_fir", 3.0], ["tree_ponderosa", 2.0], ["tree_lodgepole", 1.0], ["tree_snag", 0.5]], 1, 22.0)
	_fringe_trees([Terrain.GRANITE], 7, 0.14, [["tree_lodgepole", 1.0], ["tree_ponderosa", 0.8]], 0, 40.0)
	_fringe_trees([Terrain.MEADOW], 10, 0.08, [["tree_lodgepole", 1.0], ["tree_snag", 1.2]], 2, 70.0)
	# Echo Valley's burn shows in the snags standing over its meadows.
	_scatter_decor("plant_willow_low", [Terrain.WET_MEADOW, Terrain.SAND], 30, all, 0)
	_scatter_decor("plant_tall_grass", [Terrain.MEADOW, Terrain.WET_MEADOW], 34, all, 0)
	_scatter_decor("plant_wildflowers", [Terrain.MEADOW], 18, all, 1)
	_scatter_decor("plant_lupine", [Terrain.MEADOW, Terrain.SUBALPINE], 12, high, 1)
	_scatter_decor("plant_paintbrush", [Terrain.MEADOW, Terrain.GRANITE], 12, high, 1)
	_scatter_decor("plant_cornlily", [Terrain.WET_MEADOW], 10, all, 0)
	_scatter_decor("rock_granite", [Terrain.GRANITE], 34, all, 1)
	_scatter_decor("rock_granite", [Terrain.SUBALPINE, Terrain.FIR], 18, all, 1)
	_scatter_decor("rock_river", [Terrain.SAND], 10, all, 0)
	_scatter_decor("log_fallen", [Terrain.SUBALPINE, Terrain.FIR, Terrain.MEADOW], 18, all, 2)
	_scatter_decor("log_stump", [Terrain.FIR], 6, low, 2)
	_scatter_decor("plant_manzanita", [Terrain.GRANITE, Terrain.FIR], 18, low, 1)
	_scatter_decor("plant_shrub", [Terrain.SUBALPINE, Terrain.FIR], 14, all, 2)
