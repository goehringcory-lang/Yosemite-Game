extends "res://tools/hubs/build_outer_hub.gd"
## Builds Merced Lake (7,150 feet) in the upper Merced River canyon, and the
## Merced Lake High Sierra Camp at the head of the lake: the lowest, warmest,
## shadiest and biggest of the five camps, a long day's walk from anywhere.
##
## North is at the top. The lake fills the west half of a granite bowl; the
## trail comes in off the west edge along a ledge between the north wall and
## the water, past the cattle gate, to the junction at the head of the lake:
## the backpackers' camp under big pines to the north, the High Sierra Camp
## to the south between the trail and the river (its National Register
## nomination bounds it by the river on the south and the lake on the west),
## with a sedge meadow between the camp and the open water. In the camp the
## dining tent, cookhouse and crew tent stand in a row, white guest tents
## on their concrete slabs in a half circle round the campfire ring, the
## bathhouses and the log icehouse behind. East of camp: the barn, the
## packers' hitch rail and the stock pasture, then the trail crosses braided
## Lewis Creek on three footbridges to the log ranger station at the
## junction (north up to Vogelsang, east up the river to Washburn Lake).
## The Merced comes in from the east and spills over a short cascade into
## the head of the lake. The far shore is out of reach.
##
## Visual notes come from the camp's 2004 National Register nomination and
## trip reports, checked with Fable (sources in docs/MERCED_LAKE.md).
##
## Run tools/hubs/rebuild_merced_lake.sh to build, migrate onto the 32px
## grid, paint native 32px ground, dress wild clutter, and generate normal
## maps and water cells.

const MLA = preload("res://tools/hubs/merced_lake_art.gd")
const ML := "res://assets/sprites/merced_lake/"
const TM := "res://assets/sprites/tuolumne/"
const BED := "res://scenes/objects/hsc_bed.tscn"
const GEO := Vector2(-119.4110, 37.7378)
const W := 124
const H := 60
## The Merced, in from the east edge to the cascade at the head of the lake.
const RIVER := [Vector2(125, 45), Vector2(116, 46), Vector2(106, 44), Vector2(96, 45), Vector2(86, 43), Vector2(76, 43),
	Vector2(66, 42), Vector2(58, 40), Vector2(52, 38)]
## Lewis Creek, braided into three channels on the lodgepole flat.
const LEWIS := [
	[Vector2(102, 11), Vector2(100.5, 16), Vector2(101.5, 21), Vector2(100, 27), Vector2(101, 33), Vector2(99.5, 39), Vector2(100, 45)],
	[Vector2(106, 12), Vector2(104.5, 18), Vector2(106, 23), Vector2(104.5, 29), Vector2(102, 35), Vector2(100.5, 41)],
	[Vector2(104.5, 18), Vector2(108, 21), Vector2(109.5, 26), Vector2(108, 32), Vector2(106.5, 38), Vector2(105, 45)],
]
## The trail along the north shore and up the river.
const TRAIL := [Vector2(-1, 23), Vector2(8, 23), Vector2(20, 22), Vector2(34, 22), Vector2(46, 22), Vector2(58, 22),
	Vector2(72, 22), Vector2(86, 23), Vector2(100, 23), Vector2(110, 23), Vector2(118, 23), Vector2(124, 24)]
## The trail junction at the west end (Echo Creek forks off further down).
const ECHO_FORK := Vector2(9, 23)
const FLETCHER_X := 116
## The campfire ring the guest tents face.
const FIRE := Vector2(70, 34)


func _ready() -> void:
	print("== Merced Lake")
	MLA.new().save_all()
	load_flora()
	import_assets()
	_merced_lake()
	print("Done")
	get_tree().quit()


func _layout() -> void:
	init_grid(W, H, Terrain.SUBALPINE)
	rng.seed = 1916
	noise.seed = 1916
	noise.frequency = 0.1
	# The bowl's north wall: tall over the lake, where the trail squeezes
	# along a ledge, lower over the camp, broken where Lewis Creek comes down
	# and where the Vogelsang trail climbs out.
	for x in w:
		var depth := 7.0 + noise.get_noise_1d(x * 3.0) * 2.0
		if x < 48:
			depth += 7.0 * clampf((48.0 - x) / 10.0, 0.0, 1.0)
		var gap := minf(absf(x - FLETCHER_X) - 4.0, absf(x - 104.0) - 1.0)
		if gap < 6.0:
			depth *= clampf(gap / 6.0, 0.0, 1.0)
		if depth < 1.0:
			continue
		fill(x, 0, x, int(depth), Terrain.CLIFF)
		fill(x, int(depth) + 1, x, int(depth) + 2 + int(absf(noise.get_noise_1d(x * 5.0 + 40.0)) * 2.0), Terrain.TALUS)
	# The ravine the Vogelsang trail climbs: open granite, walkable.
	_ellipse(float(FLETCHER_X), 5.0, 8.0, 10.0, Terrain.GRANITE, 0.2, [Terrain.SUBALPINE])
	# Slabs round the west end and along the river.
	_ellipse(120.0, 38.0, 4.0, 4.0, Terrain.GRANITE, 0.28, [Terrain.SUBALPINE])
	# East Meadow by the ranger station, grazed short and trampled by stock.
	_ellipse(118.0, 30.0, 5.0, 3.5, Terrain.MEADOW, 0.35, [Terrain.SUBALPINE])
	_ellipse(117.0, 30.5, 2.0, 1.2, Terrain.SAND, 0.4, [Terrain.MEADOW])
	_ellipse(120.5, 29.0, 1.5, 1.0, Terrain.SAND, 0.4, [Terrain.MEADOW])
	# The far side: dark-streaked granite rising toward the Clark Range.
	for x in w:
		var top := int(51.0 + noise.get_noise_1d(x * 2.0 + 300.0) * 3.0)
		fill(x, top, x, h - 1, Terrain.GRANITE)
	_ellipse(30.0, 57.0, 20.0, 5.0, Terrain.CLIFF, 0.2, [Terrain.GRANITE])
	_ellipse(96.0, 58.0, 24.0, 5.0, Terrain.CLIFF, 0.2, [Terrain.GRANITE])
	# Pine duff under the big Jeffrey pines: the camp and the backpackers' camp.
	_ellipse(70.0, 31.0, 15.0, 9.5, Terrain.CAMP, 0.25, [Terrain.SUBALPINE])
	_ellipse(58.0, 15.0, 10.0, 5.0, Terrain.CAMP, 0.25, [Terrain.SUBALPINE])
	# The low granite ledge the river spills over into the lake.
	_ellipse(55.0, 42.0, 3.0, 1.6, Terrain.GRANITE, 0.2, [Terrain.SUBALPINE, Terrain.CAMP])
	# The shore meadow filling in the head of the lake, and the stock pasture.
	_ellipse(51.0, 31.0, 6.0, 7.0, Terrain.WET_MEADOW, 0.3, [Terrain.SUBALPINE, Terrain.CAMP])
	_ellipse(91.0, 35.0, 7.0, 5.5, Terrain.MEADOW, 0.25, [Terrain.SUBALPINE])
	# The lake, ringed in sand and granite.
	var shore := [Terrain.SUBALPINE, Terrain.GRANITE, Terrain.WET_MEADOW, Terrain.SAND, Terrain.TALUS]
	_ellipse(22.0, 34.0, 30.0, 9.0, Terrain.SAND, 0.15, shore)
	_ellipse(22.0, 34.0, 29.0, 8.4, Terrain.LAKE, 0.18, shore)
	# The ledge: granite between the wall's foot and the water.
	_ellipse(20.0, 22.0, 26.0, 2.2, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE, Terrain.TALUS])
	_water(RIVER, 2, Terrain.RIVER, 0.35)
	for channel: Array in LEWIS:
		_water(channel, 1, Terrain.CREEK, 0.0)
	var water_before := kind.duplicate()
	_path(TRAIL, 1, Terrain.TRAIL, 0.25)
	# Up from the ranger station toward Vogelsang, switchbacking north.
	_path([Vector2(FLETCHER_X - 3, 23), Vector2(FLETCHER_X - 4, 17), Vector2(FLETCHER_X - 2, 12), Vector2(FLETCHER_X + 1, 7),
		Vector2(FLETCHER_X, -1)], 1, Terrain.TRAIL, 0.25)
	# Into the camp, round the fire ring, and to the bathhouses.
	_path([Vector2(60, 22), Vector2(62, 27), Vector2(62, 33), Vector2(FIRE.x, FIRE.y), Vector2(78, 33), Vector2(80, 27), Vector2(80, 22)], 1, Terrain.TRAIL, 0.15)
	# Into the backpackers' camp.
	_path([Vector2(56, 22), Vector2(57, 17)], 1, Terrain.TRAIL, 0.15)
	# Footbridges where the trail crosses Lewis Creek's channels.
	for y in h:
		for x in range(96, 114):
			if at(x, y) == Terrain.TRAIL and water_before[y * w + x] in [Terrain.CREEK, Terrain.SAND]:
				put(x, y, Terrain.BRIDGE)
	_mark_open()
	# Unlike a campground's open sand, this camp stands in the shade of its
	# pines: let trees grow on its duff, round the clearings below.
	for i in kind.size():
		if kind[i] == Terrain.CAMP:
			no_trees[i] = 0
	clear_trees(-1, 19, 6, 27) # the trail in from the west
	clear_trees(FLETCHER_X - 4, -1, FLETCHER_X + 4, 6) # the Vogelsang trail out
	clear_trees(82, 23, 98, 29) # the barn, hitch rail and mule strings
	clear_trees(110, 17, 122, 26) # the ranger station and junction
	clear_trees(61, 25, 77, 31) # the dining tent and cookhouse
	clear_trees(66, 31, 74, 36) # the fire ring


func _merced_lake() -> void:
	_layout()
	start_region("MercedLake", "merced_lake", "Merced Lake", GEO)
	_root.hub_id = "tuolumne_meadows"
	paint_ground()
	_save_ground_art("ground_merced_lake", 1916)
	_place_wall("merced_lake", 1916)
	_place_camp()
	_place_east()
	_place_features()
	_place_trails()
	_place_markers()
	_dress_canyon()
	_finish("merced_lake", 2.0)


## The camp, laid out from the National Register nomination: the dining tent,
## the cookhouse and the crew tent in one row facing the trail, white guest
## tents on their slabs in a half circle round the fire ring, the
## bathhouses and the log icehouse behind the kitchen.
func _place_camp() -> void:
	_lit("DiningTent", ML, "dining_tent", 65, 29, "Dining tent",
		"Breakfast and supper are served family style under the white canvas, at long tables, at a set hour. Between meals it's the camp's store and card room.")
	_lit("Cookhouse", ML, "cookhouse", 70, 29, "Cookhouse",
		"The camp kitchen: a wood-frame cookhouse with a shake roof, about 18 by 36 feet. Everything in it came up the trail on a mule.")
	_lit("CrewTent", ML, "crew_tent", 74, 29, "Crew tent",
		"Where the camp crew sleeps, at the kitchen's back door. They're up before anyone to light the stoves.")
	_lit("BathhouseWest", ML, "bathhouse", 63, 25, "Bathhouse",
		"Hot showers and flush toilets, a long way from any road. In 1928 Merced Lake was the only High Sierra Camp with hot showers.")
	_lit("BathhouseEast", ML, "bathhouse", 76, 25, "Bathhouse",
		"The second bathhouse. A line forms at supper time, when the hikers come in dusty from the trail.")
	building("Icehouse", ML + "icehouse.png", 70, 25, "Icehouse",
		"Built of local logs, with a second log wall inside and two feet of insulation between them. Ice cut from the lake in winter once kept the food cold all summer. The east wall leans now; two timbers hold it up.")
	decor("CampBell", ML + "camp_bell.png", foot(61.5, 29), Vector2(16, 4))
	decor("Woodpile", TM + "woodpile.png", foot(77.5, 29.5), Vector2(24, 8))
	decor("Clothesline", ML + "clothesline.png", foot(79, 38), Vector2.ZERO)
	# The campfire ring, where the ranger talks at eight.
	var fire := instance_scene("res://scenes/story/station.tscn", foot(FIRE.x, FIRE.y), "CampfireRing")
	fire.set("station", "campfire")
	fire.set("display_name", "Campfire ring")
	fire.set("texture", texture(B + "camp4_fire_ring.png"))
	fire.set("frames", Camp4Art.FIRE_FRAMES)
	fire.set("fps", 8.0)
	fire.set("ground_inset", Camp4Art.FIRE_INSET)
	fire.set("body_size", Vector2(24, 8))
	fire.set("reach_size", Vector2(28, 16))
	ambient(fire, "smoke", Vector2(0, -16), Vector2(2, 1))
	for stump in [Vector2(-28, 4), Vector2(28, 4), Vector2(0, 18)]:
		_prop("log_stump", foot(FIRE.x, FIRE.y) + stump)
	# Guest tents on their concrete slabs: a half circle facing the fire.
	var n := 0
	for i in 9:
		var a := PI * (0.06 + 0.88 * i / 8.0)
		n += 1
		_guest_tent(n, FIRE.x + cos(a) * 11.0, FIRE.y + 1.0 + sin(a) * 4.5)
	# More along the camp's edges, by the meadow and toward the barn.
	for t: Array in [[56.5, 29], [57, 34], [58.5, 38], [83, 37.5], [83.5, 27.5]]:
		n += 1
		_guest_tent(n, t[0], t[1])
	# Your bed for the night, at tent 1's door (the High Sierra Camps'
	# shared bed: it books the stay and sleeps).
	if ResourceLoader.exists(BED):
		var a0 := PI * 0.06
		var bed := instance_scene(BED, foot(FIRE.x + cos(a0) * 11.0, int(FIRE.y + 1.0 + sin(a0) * 4.5)) + Vector2(0, 8), "MercedLakeBed")
		bed.set("camp_id", "merced_lake")
		bed.set("wake_spot", "camp")
	sign_prop("MercedLakeCampSign", ML + "trail_sign.png", foot(59, 22), Vector2(10, 4), "Merced Lake High Sierra Camp",
		"Elevation 7,150 feet. The lowest and biggest of the five High Sierra Camps: a cavalry patrol camp from 1905, first pitched for guests in 1916, rebuilt for 59 in 1928. Thirteen miles from Yosemite Valley and nearly fifteen from Tuolumne Meadows; every pound of food comes in on a mule.")


func _guest_tent(n: int, tx: float, ty: float) -> void:
	_lit("GuestTent%d" % n, ML, "guest_tent_%d" % (n % MLA.GUEST_TENTS), tx, int(ty),
		"Tent %d" % n, "A white canvas tent on a concrete slab: steel-frame beds with wool blankets and a candle lantern. Down here at 7,150 feet the nights are mild, so there's no woodstove.")


## East of camp: the barn and hitch rail where the mule strings unload, the
## fenced stock pasture, the braided channels of Lewis Creek, and the log
## ranger station at the trail junction.
func _place_east() -> void:
	building("Barn", ML + "barn.png", 95, 26, "Barn",
		"Shingle siding on a granite footing, under a galvanized roof: feed for the stock and the packers' tack. The mule strings come in from the Tuolumne Meadows Stables by way of Vogelsang.")
	decor("HitchRail", ML + "hitch_rail.png", foot(88, 26), Vector2(56, 6))
	for fx in [86.5, 89.5, 92.5, 95.5]:
		decor("PastureFence%d" % int(fx), ML + "pole_fence.png", foot(fx, 29.5), Vector2(48, 4))
	_info_sign("PastureSign", foot(84.5, 30), "Stock pasture",
		"The packers' mules and horses graze here between trips. Shut the gates, and give a mule string the trail: step off on the uphill side and stand still while they pass.")
	_lit("RangerStation", ML, "ranger_station", 118, 21, "Merced Lake Ranger Station",
		"A cabin of lodgepole logs on a granite footing, with a rubble-stone chimney and a shake roof. A ranger lives here all summer, patrolling the trails and helping hikers in trouble.")
	for fx in [115.5, 120.5]:
		decor("StationFence%d" % int(fx), ML + "pole_fence.png", foot(fx, 22.6), Vector2(48, 4))
	sign_prop("RangerJunctionSign", ML + "trail_sign.png", foot(FLETCHER_X - 5, 22), Vector2(10, 4), "Trail junction",
		"North: Babcock Lake 3.7, Emeric Lake 5.8, Bernice Lake 6.8, Vogelsang High Sierra Camp 7.6, Tuolumne Meadows 14.7. East: Washburn Lake 3. West: Merced Lake High Sierra Camp .8.")


func _place_features() -> void:
	decor("CattleGate", ML + "cattle_gate.png", foot(46, 21), Vector2.ZERO)
	_info_sign("CattleGateSign", foot(44, 21), "Please close the gate",
		"Pack stock graze at the head of the lake. Shut the gate behind you.")
	sign_prop("WestJunctionSign", ML + "trail_sign.png", foot(ECHO_FORK.x + 2, 21), Vector2(10, 4), "Trail junction",
		"West: down the Merced past Echo Valley and Bunnell Cascade: Nevada Fall 10.4, Yosemite Valley 13.9. The Echo Creek Trail forks north two miles down, to Sunrise High Sierra Camp, about 10 miles from here.")
	_info_sign("MercedLakeSign", foot(30, 23), "Merced Lake",
		"The Merced River rests here in an almond-shaped granite bowl the glaciers scooped out, before it drops on down the canyon to Little Yosemite Valley. Ospreys fish the lake for its rainbow and brown trout.")
	_info_sign("InletSign", foot(57, 37), "The inlet",
		"The river pours over a short, wide cascade into the head of the lake. The pool below it is the camp's swimming hole.")
	var cascade := _animation("InletCascade", "glen_aulin_rapids", 8.0, Vector2(55.0 * T, 39.0 * T), -5, V)
	if cascade:
		cascade.centered = true
		cascade.rotation = PI / 2.0
		cascade.scale = Vector2(0.8, 0.5)
	_ambient("InletSpray", "mist", foot(53, 38), Vector2(20, 8))
	# The backpackers' camp, north of the trail under big pines: bear boxes,
	# a restroom and a water tap.
	var camp := instance_scene("res://scenes/objects/backcountry_camp.tscn", foot(57, 15), "MercedLakeBackpackersCamp")
	camp.set("wake_spot", "backpackers_camp")
	camp.set("place_name", "Merced Lake")
	for bx: Array in [[52, 17], [61, 17], [55, 12]]:
		decor("BearBox%d" % bx[0], B + "bear_box.png", foot(bx[0], bx[1]), Vector2(24, 8))
	building("BackpackersRestroom", ML + "restroom.png", 63, 13, "Restroom",
		"Flush toilets and a water tap for the backpackers' camp. Treat lake and creek water before you drink it.")
	for b: Array in [[12, 20], [24, 19], [38, 19], [40, 26], [100, 19], [120, 28], [122, 36], [4, 30], [48, 24]]:
		_prop(_pick("rock_granite"), foot(b[0], b[1]))
	_river_rocks(RIVER, 12)
	# Trout in the lake.
	var fish := Node2D.new()
	fish.name = "MercedLakeWater"
	fish.set_script(load("res://scripts/fishing/fishing_water.gd"))
	fish.position = foot(25, 31)
	fish.set("kind", "hole")
	fish.set("size", Vector2(220, 80))
	fish.set("title", "Merced Lake")
	_entities.add_child(fish)


func _place_trails() -> void:
	# Down the canyon to Little Yosemite Valley: a trail post to walk it.
	_trail_door("MercedRiverTrail", foot(2, 21), "Merced River Trail, down past Bunnell Cascade to Little Yosemite Valley",
		"little_yosemite_valley", "merced_lake_trail", 240)
	# The Echo Creek trail to Sunrise forks off two miles down the canyon,
	# so its trail post stands beside the one down the river.
	_trail_door("EchoCreekTrail", foot(5, 21), "Echo Creek Trail, up past Echo Valley to Sunrise High Sierra Camp",
		"sunrise_camp", "merced_lake_trail", 270, "tioga_road")
	# Up Fletcher Creek past Babcock and Emeric Lakes to Vogelsang, from the
	# junction by the ranger station: a seam into the Fletcher Creek
	# wilderness section (build_fletcher_creek.gd), whose map lies beside
	# this one's north edge.
	region_exit("FletcherCreekTrail", tile_pos(FLETCHER_X, -0.5), Vector2(64, 16),
		"Fletcher Creek Trail, up toward Emeric Lake and Vogelsang", "fletcher_creek", "south")
	region_exit("WashburnLakeTrail", tile_pos(W - 1, 24), Vector2(16, 64), "Merced River Trail, up to Washburn Lake", "", "") \
		.set("message", "The trail goes on up the Merced three miles to Washburn Lake, and on toward the river's sources under the Clark Range and Mount Lyell.")


func _place_markers() -> void:
	marker("arrival", 4, 23.5)
	marker("west", 4, 23.5)
	marker("merced_river_trail", 4, 23.5)
	marker("echo_creek_trail", 6, 23.5)
	marker("sunrise_trail", 6, 23.5)
	marker("fletcher_creek_trail", FLETCHER_X, 3)
	marker("vogelsang_trail", FLETCHER_X, 3)
	marker("camp", FIRE.x, FIRE.y - 2)
	marker("dining_tent", 65, 30)
	marker("kitchen", 70, 30)
	marker("corral", 88, 27)
	marker("ranger_station", 118, 23.5)
	marker("backpackers_camp", 59, 16)
	marker("lake", 30, 24)
	marker("inlet", 56, 37)
	place("Merced Lake High Sierra Camp", 70, 30, 14)
	place("Merced Lake", 25, 37, 20)
	place("Merced Lake Backpackers Camp", 57, 15, 6)
	place("Merced Lake Ranger Station", 118, 21, 6)
	place("Lewis Creek", 105, 30, 5)


func _dress_canyon() -> void:
	# The camp's own big Jeffrey pines and firs, between and behind the tents
	# (the scatter below keeps clear of buildings, so these are placed).
	for t: Array in [[60, 26.5], [73, 24.5], [79.5, 26], [84.5, 26], [58.5, 31.5], [67.5, 36.5], [75.5, 31.5],
			[61.5, 40.5], [68, 41], [75.5, 41], [82, 40], [53, 20], [60, 19], [50, 14], [54, 13], [62, 16.5]]:
		_prop(_pick("tree_white_fir" if int(t[0]) % 5 == 0 else "tree_ponderosa"), foot(t[0], t[1]))
	_reserve_entities(1, 3)
	var all := Rect2i(0, 0, w, h)
	# Big Jeffrey pines (the ponderosa's high-country twin) shading the camp,
	# with white fir; lodgepoles on the flat by Lewis Creek.
	_fringe_trees([Terrain.CAMP], 3, 0.42, [["tree_ponderosa", 5.0], ["tree_white_fir", 1.5], ["tree_sugar_pine", 0.4]], 1, 34.0)
	_fringe_trees([Terrain.SUBALPINE], 2, 0.55, [["tree_ponderosa", 3.0], ["tree_lodgepole", 3.0], ["tree_white_fir", 1.2],
		["tree_incense_cedar", 0.3], ["tree_snag", 0.3]], 1, 22.0)
	_fringe_trees([Terrain.GRANITE], 6, 0.3, [["tree_ponderosa", 1.2], ["tree_lodgepole", 1.0], ["tree_whitebark", 0.4]], 0, 36.0)
	_fringe_trees([Terrain.WET_MEADOW, Terrain.SAND], 8, 0.2, [["tree_lodgepole", 1.0], ["tree_willow", 0.8]], 1, 44.0)
	_fringe_trees([Terrain.TALUS], 5, 0.35, [["tree_white_fir", 1.0], ["tree_snag", 0.4]], 0, 30.0)
	_scatter_decor("plant_willow_low", [Terrain.SAND, Terrain.WET_MEADOW], 20, all, 0)
	_scatter_decor("plant_tall_grass", [Terrain.WET_MEADOW, Terrain.MEADOW], 24, all, 0)
	_scatter_decor("plant_wildflowers", [Terrain.WET_MEADOW, Terrain.MEADOW], 16, all, 1)
	_scatter_decor("plant_cornlily", [Terrain.WET_MEADOW], 6, all, 0)
	_scatter_decor("plant_lupine", [Terrain.SUBALPINE], 10, all, 1)
	_scatter_decor("plant_paintbrush", [Terrain.SUBALPINE, Terrain.GRANITE], 12, all, 1)
	_scatter_decor("plant_manzanita", [Terrain.GRANITE, Terrain.SUBALPINE], 14, all, 1)
	_scatter_decor("plant_bracken", [Terrain.CAMP], 6, all, 2)
	_scatter_decor("rock_granite", [Terrain.GRANITE], 30, all, 1)
	_scatter_decor("rock_granite", [Terrain.SUBALPINE, Terrain.CAMP], 14, all, 2)
	_scatter_decor("rock_river", [Terrain.SAND], 14, all, 0)
	_scatter_decor("log_fallen", [Terrain.SUBALPINE], 8, all, 2)
	_scatter_decor("log_stump", [Terrain.SUBALPINE, Terrain.CAMP], 5, all, 2)
	_scatter_decor("plant_shrub", [Terrain.SUBALPINE], 12, all, 2)
