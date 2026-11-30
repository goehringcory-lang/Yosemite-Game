extends "res://tools/hubs/build_outer_hub.gd"
## Builds Glen Aulin (about 7,800 feet), north of Tuolumne Meadows where the
## Tuolumne River tumbles down its granite gorge: Tuolumne Falls, White
## Cascade into its deep green pool, and the canvas tent cabins of the Glen
## Aulin High Sierra Camp, with Conness Creek joining.
##
## North is at the top. The river comes in from the east edge, runs west
## over granite slabs, spills down Tuolumne Falls (x=62), passes under the
## trail's footbridge, and reaches the round pool under White Cascade (on
## the north wall, x=28). The camp stands on the pool's east side; the river
## leaves by the west edge. The trail from Tuolumne Meadows (the Glen Aulin
## Trail, here the John Muir Trail's old line past Soda Springs) arrives
## straight off the south edge at column 62 (a seam, scripts/world/seam.gd).
##
## Run tools/hubs/rebuild_glen_aulin.sh to build, migrate onto the 32px
## grid, paint native 32px ground, dress wild clutter, and generate normal
## maps and water cells.

const TM := "res://assets/sprites/tuolumne/"
const GA := TM + "glen_aulin_"
const GlenAulinArt = preload("res://tools/hubs/glen_aulin_art.gd")
const GEO := Vector2(-119.4220, 37.9100)
const W := 100
const H := 64
## The Tuolumne comes in from the east edge, slides down Tuolumne Falls
## (x 60-65), and runs north-west to the head of White Cascade.
const RIVER := [Vector2(100, 43), Vector2(88, 44), Vector2(76, 42), Vector2(66, 40), Vector2(62, 40), Vector2(56, 38),
	Vector2(50, 35), Vector2(45, 32), Vector2(41, 29), Vector2(38, 26)]
## White Cascade: the river fans down a slanting granite face, about NW,
## into the pool.
const CASCADE := Vector2(39.5, 27.5)
const POOL := Vector2(30.0, 20.0)
const POOL_R := Vector2(8.5, 6.5)
## The river leaves the pool's west end, calm now, through the glen.
const OUTLET := [Vector2(21, 19.5), Vector2(16, 17.5), Vector2(8, 15.5), Vector2(-1, 14.5)]
## Conness Creek slides down the slabs from the north and joins the pool at
## its lower (north-west) end, between the trail junction and the camp.
const CONNESS := [Vector2(33, -1), Vector2(31, 4), Vector2(28, 8), Vector2(26, 11), Vector2(24.5, 14.5), Vector2(23.5, 16.5)]
## Where the trail crosses the outlet (a footbridge just below the pool),
## the trail junction on the north bank, and the Conness Creek footbridge.
const OUTLET_BRIDGE_X := 19
const JUNCTION := Vector2(19.5, 11.5)
const CREEK_BRIDGE_Y := 11
## Where the guest tent cabins stand among the lodgepoles on the north
## shore: [x, foot y, tent number, art variant]. Loose rows, not a grid.
const TENTS := [[31.0, 8.7, 1, 0], [33.5, 8.4, 2, 1], [39.4, 13.4, 3, 2], [43.1, 13.8, 4, 3],
	[46.7, 13.3, 5, 0], [39.8, 17.5, 6, 1], [43.4, 17.2, 7, 2], [46.9, 17.7, 8, 3]]


func _ready() -> void:
	print("== Glen Aulin")
	load_flora()
	GlenAulinArt.new().save_camp()
	import_assets()
	_glen_aulin()
	print("Done")
	get_tree().quit()


func _glen_layout() -> void:
	init_grid(W, H, Terrain.SUBALPINE)
	rng.seed = 1910
	noise.seed = 1910
	noise.frequency = 0.1
	# The north wall of the gorge: low granite benches behind the camp, a
	# gap where the PCT climbs into Cold Canyon, a notch for Conness Creek,
	# and a higher wall east over the river.
	for x in w:
		var depth := int(4.5 + noise.get_noise_1d(x * 3.0) * 1.4)
		if x > 58:
			depth += 2
		if abs(x - 17) <= 2:
			depth = 0
		elif abs(x - 31) <= 1:
			depth = 1
		elif x >= 47 and x <= 57:
			depth = 2
		if depth > 0:
			fill(x, 0, x, depth - 1, Terrain.CLIFF)
		fill(x, depth, x, depth + 1, Terrain.TALUS)
	# Bare, glacier-polished granite: the bowl round the pool and camp, the
	# benches of the backpackers' camp, the slabs along the river.
	_ellipse(62.0, 41.0, 12.0, 5.0, Terrain.GRANITE, 0.28, [Terrain.SUBALPINE])
	_ellipse(82.0, 43.0, 14.0, 5.5, Terrain.GRANITE, 0.28, [Terrain.SUBALPINE])
	_ellipse(46.0, 31.0, 9.0, 5.0, Terrain.GRANITE, 0.28, [Terrain.SUBALPINE])
	_ellipse(39.0, 27.0, 5.0, 4.0, Terrain.GRANITE, 0.2, [Terrain.SUBALPINE])
	_ellipse(52.0, 5.0, 7.0, 4.0, Terrain.GRANITE, 0.25, [Terrain.SUBALPINE, Terrain.TALUS])
	_ellipse(29.0, 5.0, 6.0, 3.0, Terrain.GRANITE, 0.25, [Terrain.SUBALPINE, Terrain.TALUS])
	_ellipse(6.0, 30.0, 7.0, 9.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	_ellipse(92.0, 22.0, 9.0, 8.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	_ellipse(14.0, 56.0, 12.0, 6.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	_ellipse(88.0, 58.0, 12.0, 6.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	_ellipse(40.0, 50.0, 8.0, 5.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	_ellipse(70.0, 22.0, 8.0, 6.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	# The glen: a quiet sedge flat west of the junction where the river
	# slows, under the lodgepoles.
	_ellipse(7.0, 8.0, 8.0, 3.5, Terrain.MEADOW, 0.3, [Terrain.SUBALPINE, Terrain.GRANITE])
	_ellipse(9.0, 21.0, 7.0, 3.0, Terrain.MEADOW, 0.3, [Terrain.SUBALPINE, Terrain.GRANITE])
	# The pool under White Cascade, with the sand beach on its north shore
	# below the camp.
	var shore := [Terrain.SUBALPINE, Terrain.GRANITE, Terrain.MEADOW, Terrain.SAND, Terrain.TALUS]
	_ellipse(POOL.x, POOL.y, POOL_R.x + 1.2, POOL_R.y + 1.0, Terrain.GRANITE, 0.2, shore)
	_ellipse(31.5, POOL.y - POOL_R.y + 0.4, 6.0, 1.9, Terrain.SAND, 0.15, shore)
	_ellipse(POOL.x, POOL.y, POOL_R.x, POOL_R.y, Terrain.LAKE, 0.18, shore)
	# The river, Tuolumne Falls, White Cascade, the outlet, and Conness Creek.
	_water(RIVER, 2, Terrain.RIVER, 0.35)
	for x in range(60, 65):
		for y in h:
			if at(x, y) == Terrain.RIVER:
				put(x, y, Terrain.FALLS)
	for y in range(21, 35):
		for x in range(33, 47):
			if at(x, y) == Terrain.RIVER and Vector2(x, y).distance_to(CASCADE) < 5.5:
				put(x, y, Terrain.FALLS)
	_water(OUTLET, 2, Terrain.RIVER, 0.25)
	_water(CONNESS, 1, Terrain.RIVER, 0.2)
	var water_before := kind.duplicate()
	# The trail: up from the south edge at column 62 (the Meadows' trail,
	# already over its first footbridge upstream), west along the south bank
	# past Tuolumne Falls and White Cascade to the outlet footbridge, then
	# the north-bank junction.
	_path([Vector2(62, 64), Vector2(62, 52), Vector2(56, 49), Vector2(50, 45), Vector2(44, 38), Vector2(39, 33),
		Vector2(32, 30.5), Vector2(25, 29), Vector2(20.5, 25), Vector2(19.5, 21)], 1, Terrain.TRAIL, 0.25)
	_path([Vector2(19.5, 21), Vector2(19.5, 14), JUNCTION], 1, Terrain.TRAIL, 0.0)
	# A spur to the slabs beside Tuolumne Falls.
	_path([Vector2(59, 50), Vector2(61, 45)], 1, Terrain.TRAIL, 0.2)
	# The McGee Lake trail, south-west toward May Lake, forks off the south
	# bank shortly before the bridge.
	_path([Vector2(25, 29), Vector2(20, 35), Vector2(14, 45), Vector2(10, 64)], 1, Terrain.TRAIL, 0.3)
	# From the junction: west down the glen toward the Grand Canyon of the
	# Tuolumne, north up Cold Canyon (the PCT), east over Conness Creek into camp.
	_path([JUNCTION, Vector2(12, 11), Vector2(5, 10.5), Vector2(-1, 10.5)], 1, Terrain.TRAIL, 0.25)
	_path([JUNCTION, Vector2(18, 6), Vector2(17, -1)], 1, Terrain.TRAIL, 0.2)
	_path([JUNCTION, Vector2(24, CREEK_BRIDGE_Y), Vector2(29, CREEK_BRIDGE_Y), Vector2(31, 10.5)], 1, Terrain.TRAIL, 0.0)
	# Camp paths: along the front of the tents, down to the beach, out to
	# the hitch rail and up through the camp to the backpackers' benches.
	_path([Vector2(31, 10.5), Vector2(38, 10.6), Vector2(45, 11), Vector2(49, 10)], 1, Terrain.TRAIL, 0.15)
	_path([Vector2(34, 10.6), Vector2(33.5, 12.8)], 1, Terrain.TRAIL, 0.1)
	_path([Vector2(41.5, 10.8), Vector2(41.5, 15.5), Vector2(49, 15.5), Vector2(52, 15.8)], 1, Terrain.TRAIL, 0.1)
	_path([Vector2(45, 10.8), Vector2(47, 8.8)], 1, Terrain.TRAIL, 0.1)
	_path([Vector2(49, 10), Vector2(52, 7), Vector2(54, 5)], 1, Terrain.TRAIL, 0.2)
	# The decks go back over the water the trail lines crossed.
	for y in range(13, 25):
		for dx in 2:
			if water_before[y * w + OUTLET_BRIDGE_X + dx] in [Terrain.RIVER, Terrain.SAND]:
				put(OUTLET_BRIDGE_X + dx, y, Terrain.BRIDGE)
	for x in range(23, 30):
		for dy in 2:
			if water_before[(CREEK_BRIDGE_Y + dy) * w + x] == Terrain.RIVER:
				put(x, CREEK_BRIDGE_Y + dy, Terrain.BRIDGE)
	_mark_open()
	clear_trees(57, 46, 67, 63) # the trail in from the south edge
	clear_trees(57, 36, 67, 44) # Tuolumne Falls
	clear_trees(16, 18, 23, 26) # the outlet footbridge
	clear_trees(16, 9, 31, 14) # the junction and the creek bridge
	clear_trees(27, 5, 50, 19) # the camp
	clear_trees(48, 7, 57, 20) # the hitch rail, washhouse and crew tents
	clear_trees(47, 2, 59, 9) # the backpackers' camp


func _glen_aulin() -> void:
	_glen_layout()
	start_region("GlenAulin", "glen_aulin", "Glen Aulin", GEO)
	_root.hub_id = "tuolumne_meadows"
	paint_ground()
	_save_ground_art("ground_glen_aulin", 1910)
	_place_wall("glen_aulin", 1910)
	_place_tuolumne_falls()
	_place_white_cascade()
	_place_bridges()
	_place_camp()
	_place_glen_features()
	_place_trails_glen()
	_place_markers_glen()
	_dress_glen()
	_finish("glen_aulin", 2.0)


## Tuolumne Falls: the river breaking white down its long run of granite
## steps, flowing west (frames painted by tools/hubs/glen_aulin_cascades.py),
## with spray at its foot.
func _place_tuolumne_falls() -> void:
	var falls := _animation("TuolumneFalls", "tuolumne_falls", 8.0, Vector2(62.5 * T, 40.5 * T), -5, TM)
	if falls:
		falls.centered = true
	_ambient("TuolumneFallsSpray", "mist", Vector2(59.5 * T, 40.5 * T), Vector2(32, 12))


## White Cascade: the river fanning down its slanting granite face, about
## north-west, into the pool; broad and short, with spray where it lands
## (frames painted by tools/hubs/glen_aulin_cascades.py).
func _place_white_cascade() -> void:
	var cascade := _animation("WhiteCascade", "white_cascade", 8.0, Vector2(CASCADE.x * T, CASCADE.y * T), -5, TM)
	if cascade:
		cascade.centered = true
	_ambient("WhiteCascadeSpray", "mist", Vector2((CASCADE.x - 2.0) * T, (CASCADE.y - 1.5) * T), Vector2(40, 16))


## The two footbridges a few steps apart: over the Tuolumne just below the
## pool (north-south), and over Conness Creek into camp (east-west).
func _place_bridges() -> void:
	var rows := []
	for y in range(12, 26):
		if at(OUTLET_BRIDGE_X, y) == Terrain.BRIDGE:
			rows.append(y)
	if not rows.is_empty():
		var size := Vector2i(36, 80)
		var sprite := _backdrop("footbridge", Vector2(OUTLET_BRIDGE_X * T + T - size.x / 2.0, rows[0] * T - 6), -7, TM)
		sprite.scale.y = float((rows[-1] - rows[0] + 1) * T + 12) / size.y
	var cols := []
	for x in range(23, 30):
		if at(x, CREEK_BRIDGE_Y) == Terrain.BRIDGE or at(x, CREEK_BRIDGE_Y + 1) == Terrain.BRIDGE:
			cols.append(x)
	if not cols.is_empty():
		# bank to bank, a little past the water each side
		var sprite := _backdrop("glen_aulin_creek_bridge", Vector2(cols[0] * T - 10, CREEK_BRIDGE_Y * T - 2), -7, TM)
		sprite.scale.x = float((cols[-1] - cols[0] + 1) * T + 20) / 80.0


## The High Sierra Camp on the pool's north shore, east of Conness Creek.
func _place_camp() -> void:
	# The dining tent joined to the stone kitchen and store.
	var hall := _lit("DiningHall", TM, "glen_aulin_dining_hall", 38.5, 8, "Glen Aulin High Sierra Camp",
		"The dining tent, its canvas sides rolled up in fine weather, and at its east end the little stone kitchen and store. Supper is family style at the long tables when the triangle rings, and the store sells hikers a few snacks, cold drinks and moleskin.")
	hall.set("extra_text", "Lamplight shows through the canvas. The crew is washing up, and someone is reading aloud from the camp's shelf of books.")
	hall.set("extra_hours", Vector2i(19, 23))
	night_light(hall, Vector2(-40, -24), 110.0, 0.8, 0.1)
	_info_sign("CampStore", foot(41.8, 9.4), "Camp Store",
		"A counter under a propped-up shutter: trail mix, candy bars, lemonade, lip balm, moleskin and a postcard of White Cascade. Everything here came in on a mule.")
	# Guest tent cabins: eight, four cots apiece, 32 guests.
	for t: Array in TENTS:
		var body := decor("TentCabin%d" % t[2], GA + "tent_cabin_%d.png" % t[3], foot(t[0], t[1]), Vector2(30, 12))
		body.set_script(load("res://scripts/objects/hsc_tent_cabin.gd"))
		body.set("number", t[2])
		body.set("camp_id", "glen_aulin")
		body.set("camp_name", "Glen Aulin")
		# a candle lantern lit in a couple of the tents after dark
		if t[2] in [2, 6]:
			night_light(body, Vector2(0, -20), 40.0, 0.6, 0.15)
	# The crew's tents, east of the guests'.
	for c: Array in [[52.0, 14.2, 0], [55.0, 13.6, 1], [53.5, 17.8, 0]]:
		decor("StaffTent%d" % int(c[0]), GA + "staff_tent_%d.png" % c[2], foot(c[0], c[1]), Vector2(26, 10))
	decor("Washhouse", GA + "washhouse.png", foot(49.5, 11.8), Vector2(32, 10))
	var bell := sign_prop("SupperTriangle", GA + "bell.png", foot(35.0, 8.6), Vector2(6, 4), "The Triangle",
		"A steel triangle on a peeled post by the dining tent. At six a crew member rings it for the happy half hour, and again for supper.")
	bell.z_index = 0
	decor("WaterTap", GA + "water_tap.png", foot(37.5, 10.0), Vector2(6, 4))
	decor("HitchRail", GA + "hitch_rail.png", foot(47.5, 7.6), Vector2(56, 4))
	sign_prop("CampSign", GA + "camp_sign.png", foot(29.6, 12.4), Vector2(60, 4), "Glen Aulin High Sierra Camp",
		"Elevation 7,800 feet. Eight canvas tent cabins, four cots in each, beside the pool under White Cascade: one of the five High Sierra Camps, a day's walk apart, each supplied by mule from Tuolumne Meadows. The camp has stood here since 1927, moved a little upriver from its first site of 1923, which had too many mosquitoes.")
	# The beach: a fire ring with log benches looking across the pool at the cascade.
	var ring := decor("BeachFireRing", GA + "fire_ring.png", foot(33.5, 14.0), Vector2(22, 6))
	night_light(ring, Vector2(0, -6), 70.0, 0.9, 0.35)
	_ambient("BeachFireSmoke", "smoke", foot(33.5, 13.6), Vector2(4, 2))
	decor("BeachBenchWest", GA + "log_bench.png", foot(31.4, 14.2), Vector2(22, 4))
	decor("BeachBenchEast", GA + "log_bench.png", foot(35.6, 13.8), Vector2(22, 4))
	for p: Array in [[36.0, 11.8], [41.5, 11.6]]:
		decor("PicnicTable%d" % int(p[0]), "res://assets/sprites/clutter/picnic_table.png", foot(p[0], p[1]), Vector2(28, 8))
	# The backpackers' camp, up on the granite benches behind.
	var camp := instance_scene("res://scenes/objects/backcountry_camp.tscn", foot(52.5, 6.2), "GlenAulinCamp")
	camp.set("wake_spot", "backpackers")
	camp.set("place_name", "Glen Aulin")
	for b: Array in [[50.0, 5.6], [55.2, 7.4]]:
		decor("BearBox%d" % int(b[0]), GA + "bear_box.png", foot(b[0], b[1]), Vector2(24, 8))
	for d: Array in [[51.0, 3.9, 0], [54.0, 4.2, 2], [56.4, 9.0, 1]]:
		decor("DomeTent%d" % int(d[0]), GA + "dome_tent_%d.png" % d[2], foot(d[0], d[1]), Vector2(20, 8))
	decor("BackpackersFireRing", GA + "fire_ring.png", foot(52.0, 8.8), Vector2(22, 6))
	# The lodgepoles the camp is tucked among.
	for t: Array in [[44.9, 12.2], [37.6, 16.4], [41.6, 19.9], [45.3, 19.8], [49.3, 14.6], [44.0, 6.0], [50.2, 18.6], [36.8, 6.4]]:
		_prop(_pick("tree_lodgepole"), foot(t[0], t[1]))
	decor("CompostingToilet", GA + "toilet.png", foot(57.0, 5.4), Vector2(18, 10))


func _place_glen_features() -> void:
	_info_sign("TuolumneFallsSign", foot(60, 47), "Tuolumne Falls",
		"A wide cascade, about 100 feet in all, where the Tuolumne River slides and splashes down a broad face of granite. Stand on the slabs beside it and feel the spray.")
	_info_sign("WhiteCascadeSign", foot(22, 23), "White Cascade",
		"The river fans down a last slanting face of granite into a broad green pool, and the roar follows you into camp. In late summer, when the water drops, the pool is a swimming hole.")
	_info_sign("ConnessCreekSign", foot(27, 8), "Conness Creek",
		"Snowmelt from Mount Conness slides down these slabs to join the Tuolumne at the foot of the pool. The creek and the mountain are named for John Conness, the senator who brought the 1864 Yosemite Grant to Congress.")
	_info_sign("GlenSign", foot(8, 12.5), "The Glen",
		"Below the camp the river goes quiet through a flat of lodgepoles and sedge: the 'beautiful glen' of the name, from the Gaelic gleann alainn. Downstream it falls again and again, California, LeConte and Waterwheel Falls, into the Grand Canyon of the Tuolumne.")
	sign_prop("JunctionSign", GA + "junction_sign.png", foot(21.2, 10.0), Vector2(6, 4), "Trail Junction",
		"Rust-brown steel, the letters cut through. East over the footbridge: Glen Aulin High Sierra Camp. South over the river: Tuolumne Meadows, 5.3 miles. West: Waterwheel Falls, 3.3 miles, down the Grand Canyon of the Tuolumne. North: the Pacific Crest Trail, up Cold Canyon to Virginia Canyon.")
	sign_prop("McGeeSign", GA + "mcgee_sign.png", foot(26.8, 31.0), Vector2(6, 4), "Trail Junction",
		"Rust-brown steel, the letters cut through. South-west: McGee Lake, and May Lake, 8.6 miles on, by the trail over the granite: the next High Sierra Camp on the loop.")

	# Granite boulders and river rocks.
	for b: Array in [[10, 24], [14, 6], [60, 30], [70, 36], [76, 48], [92, 36], [30, 40], [72, 58], [52, 56], [64, 12]]:
		_prop(_pick("rock_granite"), foot(b[0], b[1]))
	_river_rocks(RIVER, 10)

	# Trout in the pool.
	var fish := Node2D.new()
	fish.name = "GlenAulinPoolWater"
	fish.set_script(load("res://scripts/fishing/fishing_water.gd"))
	fish.position = foot(POOL.x, POOL.y + 3)
	fish.set("kind", "hole")
	fish.set("size", Vector2(130, 70))
	fish.set("title", "Glen Aulin Pool")
	_entities.add_child(fish)


func _place_trails_glen() -> void:
	# The Glen Aulin Trail runs off the south edge, up to Tuolumne Meadows
	# (a seam: the Meadows' map lies beside this one).
	region_exit("ToTuolumne", tile_pos(62, H - 0.5), Vector2(64, 16), "Glen Aulin Trail, to Tuolumne Meadows", "tuolumne_meadows", "glen_aulin_trail")
	# South-west up past McGee Lake to May Lake, the High Sierra Camp loop (a
	# seam: the McGee Lake wilderness section, build_mcgee_lake.gd).
	region_exit("MayLakeTrail", tile_pos(10, H - 0.5), Vector2(64, 16), "McGee Lake Trail, up past McGee Lake to May Lake", "mcgee_lake", "north")
	# West down the glen into the Grand Canyon of the Tuolumne (a seam:
	# tools/hubs/build_grand_canyon_tuolumne.gd).
	region_exit("ToGrandCanyon", tile_pos(-0.5, 10.5), Vector2(16, 64), "Trail down the Grand Canyon of the Tuolumne", "grand_canyon_tuolumne", "glen_aulin_trail")


func _place_markers_glen() -> void:
	marker("arrival", 62, H - 2.5)
	marker("south", 62, H - 2.5)
	marker("camp", 39, 11)
	marker("pool", 32, 12.5)
	marker("backpackers", 52.5, 8)
	marker("tuolumne_falls", 60, 46)
	marker("white_cascade", 38, 31)
	marker("junction", 19.5, 12.5)
	# Where the McGee Lake trail from May Lake comes in (the High Sierra Camp loop).
	marker("may_lake_trail", 11, 61)
	# Where the trail up the Grand Canyon of the Tuolumne comes in.
	marker("grand_canyon_trail", 2, 10.5)
	# The High Sierra Camp's places (data/park/high_sierra_camps/glen_aulin.json).
	marker("hsc_glen_aulin", 39, 11)
	marker("hsc_glen_aulin_dining", 37.5, 9)
	marker("hsc_glen_aulin_kitchen", 44.5, 8.5)
	marker("hsc_glen_aulin_store", 41.8, 9.6)
	marker("hsc_glen_aulin_hitch", 47.5, 9)
	marker("hsc_glen_aulin_arrival", 30.5, 11)
	place("Glen Aulin High Sierra Camp", 39, 11, 10)
	place("Glen Aulin Pool", POOL.x, POOL.y, 8)
	place("White Cascade", CASCADE.x, CASCADE.y, 5)
	place("Tuolumne Falls", 62, 41, 8)
	place("Glen Aulin Trail", 62, 56, 8)
	place("Glen Aulin", 8, 12, 8)


func _dress_glen() -> void:
	_reserve_entities(1, 3)
	var all := Rect2i(0, 0, w, h)
	_fringe_trees([Terrain.SUBALPINE], 2, 0.6, [["tree_lodgepole", 6.0], ["tree_ponderosa", 0.8], ["tree_whitebark", 1.0], ["tree_snag", 0.3]], 1, 20.0)
	_fringe_trees([Terrain.GRANITE], 6, 0.3, [["tree_whitebark", 2.0], ["tree_lodgepole", 1.2], ["tree_ponderosa", 0.5]], 0, 36.0)
	_fringe_trees([Terrain.MEADOW, Terrain.SAND], 7, 0.25, [["tree_lodgepole", 1.0]], 1, 40.0)
	_scatter_decor("plant_willow_low", [Terrain.SAND], 20, all, 0)
	_scatter_decor("plant_tall_grass", [Terrain.MEADOW], 20, all, 0)
	_scatter_decor("plant_wildflowers", [Terrain.MEADOW], 14, all, 1)
	_scatter_decor("plant_lupine", [Terrain.MEADOW, Terrain.SUBALPINE], 12, all, 1)
	_scatter_decor("plant_paintbrush", [Terrain.MEADOW, Terrain.SUBALPINE, Terrain.GRANITE], 14, all, 1)
	_scatter_decor("rock_granite", [Terrain.GRANITE], 30, all, 1)
	_scatter_decor("rock_granite", [Terrain.SUBALPINE], 16, all, 1)
	_scatter_decor("rock_river", [Terrain.SAND], 14, all, 0)
	_scatter_decor("log_fallen", [Terrain.SUBALPINE], 8, all, 2)
	_scatter_decor("log_stump", [Terrain.SUBALPINE], 4, all, 2)
	_scatter_decor("plant_shrub", [Terrain.SUBALPINE], 14, all, 2)
	_scatter_decor("plant_manzanita", [Terrain.GRANITE], 8, all, 1)
