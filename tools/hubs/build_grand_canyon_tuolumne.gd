extends "res://tools/hubs/build_outer_hub.gd"
## Builds the Grand Canyon of the Tuolumne below Glen Aulin, as two areas:
##
## **The upper canyon** (`grand_canyon_tuolumne`, about 7,800 down to 6,400
## feet), walked straight on from Glen Aulin's west edge (a seam). North is
## at the top; the river runs north-west down a staircase of glacier-polished
## granite, the trail on its north bank the whole way: a mile of quiet glen
## (lodgepoles, meadow, the river meandering), then California Falls
## (stepped cascades and green pools, a beach at the foot), the trail
## switchbacking down beside it; slabs and pools to LeConte Falls (a wide
## sheet fanning over a tilted apron); then Waterwheel Falls, a long
## straight slide whose waterwheels curl up and back in high water, the trail
## dropping beside its brink in cobbled switchbacks to the flat where Return
## Creek comes down from Virginia Canyon under its footbridge. Below, the
## river bends west, and Cathedral Creek's fall shows across the water on
## the shaded south wall. The north side faces the sun: bare slab, juniper,
## manzanita; the south side is darker, with firs. A trail post at the west
## edge walks on down the canyon, past Register Creek and over the ridge
## above Muir Gorge, to Pate Valley.
##
## **Pate Valley** (`pate_valley`, about 4,400 feet), the canyon floor: hot,
## with ponderosa, incense cedar, black and canyon live oak. The trail comes
## in on the north bank, crosses the river by two footbridges over the
## channels round an island (calm water and sand beaches by them), runs
## west along the south bank past the trail crew's summer camp, and
## switchbacks up the south wall toward Harden Lake and White Wolf (a trail
## post, 360 min up; White Wolf's post down is 270). Piute Creek joins from
## the north below the bridges, and the Pleasant Valley trail leaves north.
## No trail goes on down the river.
##
## Layout and look were checked with Fable (notes and sources in
## docs/GRAND_CANYON_TUOLUMNE.md). The Native history of Pate Valley (its
## rock art and grinding rocks) is left out on purpose: it waits on tribal
## review, like the Native characters' lines.
##
## Run tools/hubs/rebuild_grand_canyon_tuolumne.sh to build, migrate onto the
## 32px grid, paint native 32px ground, dress wild clutter, and generate
## normal maps and water cells.

const TM := "res://assets/sprites/tuolumne/"
const GA := TM + "glen_aulin_"
const TW := "res://assets/sprites/tuolumne_canyon/water/"
const TC := "res://assets/sprites/tuolumne_canyon/"
const CanyonArt = preload("res://tools/hubs/tuolumne_canyon_art.gd")
const WHITE_WOLF := "res://scenes/regions/white_wolf.tscn"

# ---------------------------------------------------------------- upper canyon

const GEO := Vector2(-119.4820, 37.9340)
const W := 150
const H := 90
## Where Glen Aulin's trail meets this map's east edge (its row 10.5 there).
const EAST_TRAIL_Y := 62.5
## The Tuolumne, in from Glen Aulin's glen, down California, LeConte and
## Waterwheel Falls (north-west), bending west below Return Creek. The falls
## pictures are laid along the stretches between their in and out points.
const RIVER := [Vector2(151, 66.5), Vector2(144, 66.2), Vector2(138, 64.8), Vector2(132, 63.5), Vector2(127, 60.8),
	Vector2(122, 57.9), Vector2(112, 52.1), Vector2(108, 50.4), Vector2(103, 47.6), Vector2(98, 44.9),
	Vector2(86, 39.1), Vector2(80, 37.2), Vector2(74, 35.25), Vector2(50, 23.75), Vector2(45, 21.6), Vector2(40, 20.8),
	Vector2(32, 21.2), Vector2(22, 23.2), Vector2(12, 25.5), Vector2(-1, 28.5)]
## Each fall's centre (tiles), in the middle of its stretch of river.
const CALIFORNIA := Vector2(117, 55)
const LECONTE := Vector2(92, 42)
const WATERWHEEL := Vector2(62, 29.5)
## The pool and beach at the foot of California Falls.
const CAL_POOL := Vector2(108.5, 50.3)
## Return Creek, down from Virginia Canyon to its confluence below Waterwheel.
const RETURN_CREEK := [Vector2(44.5, -1), Vector2(43.5, 4), Vector2(42.6, 9), Vector2(42, 13), Vector2(41.3, 17), Vector2(40.6, 20.6)]
const RETURN_BRIDGE_Y := 15
## Cathedral Creek, falling down the south wall into the river across from the trail.
const CATHEDRAL_CREEK := [Vector2(16, 91), Vector2(15, 70), Vector2(14, 50), Vector2(13, 38), Vector2(12.5, 25.5)]
## The trail, on the north bank all the way.
const TRAIL := [Vector2(151, EAST_TRAIL_Y), Vector2(143, 62), Vector2(136, 60.2), Vector2(130, 57), Vector2(126, 53.8),
	Vector2(121, 52.4), Vector2(124, 50.2), Vector2(118, 48.4), Vector2(112, 46), Vector2(106, 44.2), Vector2(100, 41),
	Vector2(93, 37.4), Vector2(86, 34.2), Vector2(80, 32), Vector2(75, 30.4),
	# down beside Waterwheel's brink in cobbled switchbacks
	Vector2(70, 28.3), Vector2(73, 26.6), Vector2(66, 24.6), Vector2(69, 23), Vector2(61, 21.2), Vector2(56, 19.6),
	Vector2(50, 17.8), Vector2(46, 16.2), Vector2(42, RETURN_BRIDGE_Y + 0.5), Vector2(37, RETURN_BRIDGE_Y + 0.5),
	Vector2(30, 16.4), Vector2(22, 18.4), Vector2(14, 20.4), Vector2(6, 22), Vector2(-1, 22.5)]

# ---------------------------------------------------------------- Pate Valley

const PV_GEO := Vector2(-119.5880, 37.9310)
const PW := 84
const PH := 52
## The river, in from the east, splitting round an island at the bridges.
const PV_RIVER := [Vector2(85, 19.5), Vector2(76, 20.2), Vector2(66, 21.8), Vector2(56, 23), Vector2(48, 23.6), Vector2(42, 24.2)]
const PV_NORTH := [Vector2(42, 24.2), Vector2(38, 23.4), Vector2(34, 23.4), Vector2(29, 24.8), Vector2(26, 26.6)]
const PV_SOUTH := [Vector2(42, 24.2), Vector2(39, 28.4), Vector2(34, 30.0), Vector2(29, 29.2), Vector2(26, 26.6)]
const PV_BELOW := [Vector2(26, 26.6), Vector2(20, 27.8), Vector2(12, 28.6), Vector2(4, 29.2), Vector2(-1, 29.6)]
const BRIDGE_X := 35
## Piute Creek, down from the north to join just below the island.
const PIUTE := [Vector2(23.5, -1), Vector2(23, 6), Vector2(22, 13), Vector2(21.6, 20), Vector2(21.2, 27.4)]
const PV_TRAIL := [Vector2(85, 16.5), Vector2(76, 17), Vector2(66, 18.4), Vector2(56, 19.6), Vector2(46, 20.4),
	Vector2(38, 20.6), Vector2(BRIDGE_X + 0.5, 21), Vector2(BRIDGE_X + 0.5, 32.5), Vector2(30, 33.4), Vector2(22, 34.2),
	Vector2(14, 34.6), Vector2(9, 36.4),
	# up the south wall, past Morrison Creek, toward Harden Lake
	Vector2(13, 38.6), Vector2(7, 40.6), Vector2(12, 42.8), Vector2(6, 45), Vector2(9, 47.4), Vector2(4, 49.6), Vector2(3, 53)]
## The trail crew's camp, in the shade on the south bank.
const CREW := Vector2(25, 39)


func _ready() -> void:
	print("== Grand Canyon of the Tuolumne")
	load_flora()
	CanyonArt.new().save_signs()
	import_assets()
	_upper_canyon()
	_pate_valley()
	print("Done")
	get_tree().quit()


## The river's row at column [param x] (along [param points]).
func _row_on(points: Array, x: float) -> float:
	for i in points.size() - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		if (x <= a.x and x >= b.x) or (x >= a.x and x <= b.x):
			return lerpf(a.y, b.y, (x - a.x) / (b.x - a.x)) if b.x != a.x else a.y
	return (points[0] as Vector2).y if x > (points[0] as Vector2).x else (points[-1] as Vector2).y


# ================================================================ upper canyon

func _upper_layout() -> void:
	init_grid(W, H, Terrain.SUBALPINE)
	rng.seed = 1872
	noise.seed = 1872
	noise.frequency = 0.1
	# The north rim: Falls Ridge and the walls under Wildcat Point, low and
	# broken in the open upper canyon, higher and sheerer further down, with
	# a notch where Return Creek comes down.
	for x in w:
		var depth := 3.5 + noise.get_noise_1d(x * 3.0) * 1.5
		depth += 5.0 * clampf((70.0 - x) / 30.0, 0.0, 1.0)
		if absf(x - 44.0) < 3.0:
			depth = 0.0
		if depth < 1.0:
			continue
		fill(x, 0, x, int(depth), Terrain.CLIFF)
		fill(x, int(depth) + 1, x, int(depth) + 2, Terrain.TALUS)
	# The sunny north side: bare glacier-polished slabs and low domes.
	for e: Array in [[124.0, 24.0, 20.0, 11.0], [96.0, 18.0, 15.0, 8.0], [142.0, 40.0, 9.0, 8.0], [72.0, 14.0, 11.0, 5.0],
			[108.0, 37.0, 7.0, 4.0], [132.0, 47.0, 6.0, 3.0], [58.0, 12.0, 6.0, 3.5], [20.0, 12.0, 8.0, 4.0], [84.0, 27.0, 6.0, 3.0]]:
		_ellipse(e[0], e[1], e[2], e[3], Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	# Glen Aulin's low granite bench, carried on over the edge.
	_ellipse(150.0, 54.5, 7.0, 2.6, Terrain.TALUS, 0.25, [Terrain.SUBALPINE, Terrain.GRANITE])
	# The glen: sedge flats on both banks where the river idles.
	_ellipse(141.0, 59.0, 7.0, 2.6, Terrain.MEADOW, 0.3, [Terrain.SUBALPINE])
	_ellipse(140.0, 70.5, 8.0, 3.0, Terrain.MEADOW, 0.3, [Terrain.SUBALPINE])
	# Slabs the river runs over between the falls, and the Return Creek flat.
	for e: Array in [[118.0, 54.0, 8.0, 5.0], [103.0, 46.0, 6.0, 4.0], [92.0, 41.0, 9.0, 5.0], [80.0, 35.0, 6.0, 3.0],
			[62.0, 27.0, 16.0, 6.0]]:
		_ellipse(e[0], e[1], e[2], e[3], Terrain.GRANITE, 0.2, [Terrain.SUBALPINE])
	# The south side: from the river's far bank up the shaded south wall,
	# out of reach (the trail never crosses). Firs on the slope above a
	# band of cliff; in the upper canyon the south bank stays open to Glen
	# Aulin's.
	for x in w:
		var r := _row_on(RIVER, x)
		if x > 128:
			continue
		var foot_y := int(r + 4.5 + noise.get_noise_1d(x * 4.0 + 90.0) * 1.5)
		fill(x, foot_y, x, foot_y + 1, Terrain.TALUS)
		fill(x, foot_y + 2, x, foot_y + 3 + int(absf(noise.get_noise_1d(x * 6.0)) * 3.0), Terrain.CLIFF)
		fill(x, foot_y + 4 + int(absf(noise.get_noise_1d(x * 6.0)) * 3.0), x, h - 1, Terrain.FIR)
	for y in range(int(_row_on(RIVER, 128) + 4), h):
		fill(127, y, 129, y, Terrain.TALUS)
	for e: Array in [[60.0, 66.0, 14.0, 8.0], [28.0, 52.0, 10.0, 7.0], [100.0, 78.0, 12.0, 6.0], [10.0, 75.0, 7.0, 9.0]]:
		_ellipse(e[0], e[1], e[2], e[3], Terrain.CLIFF, 0.25, [Terrain.FIR])
	# The pool and beach at California Falls' foot.
	var shore := [Terrain.SUBALPINE, Terrain.GRANITE, Terrain.MEADOW, Terrain.SAND, Terrain.TALUS]
	_ellipse(CAL_POOL.x - 0.5, CAL_POOL.y - 2.6, 3.4, 1.4, Terrain.SAND, 0.15, shore)
	_ellipse(CAL_POOL.x, CAL_POOL.y, 3.6, 2.2, Terrain.LAKE, 0.15, shore)
	# A last pool below Waterwheel, where Return Creek comes in.
	_ellipse(45.5, 21.8, 3.2, 1.8, Terrain.LAKE, 0.15, shore)
	_water(RIVER, 2, Terrain.RIVER, 0.3)
	for p: Array in [[CALIFORNIA, Vector2(10, 5.75)], [LECONTE, Vector2(12, 5.75)], [WATERWHEEL, Vector2(24, 11.5)]]:
		_falls_on(p[0], p[1])
	_water(RETURN_CREEK, 1, Terrain.CREEK, 0.0)
	_water(CATHEDRAL_CREEK, 1, Terrain.RIVER, 0.0)
	var water_before := kind.duplicate()
	_path(TRAIL, 1, Terrain.TRAIL, 0.2)
	# Down to the beach below California Falls.
	_path([Vector2(112, 46), Vector2(109, 47.6)], 1, Terrain.TRAIL, 0.1)
	# Into the camp on the Return Creek flat.
	_path([Vector2(50, 17.8), Vector2(51, 13.5)], 1, Terrain.TRAIL, 0.1)
	for y in range(RETURN_BRIDGE_Y - 1, RETURN_BRIDGE_Y + 3):
		for x in range(38, 46):
			if at(x, y) == Terrain.TRAIL and water_before[y * w + x] in [Terrain.CREEK, Terrain.SAND]:
				put(x, y, Terrain.BRIDGE)
	_mark_open()
	clear_trees(140, 58, 150, 66) # the trail in from Glen Aulin
	clear_trees(110, 44, 128, 58) # California Falls
	clear_trees(84, 36, 100, 46) # LeConte Falls
	clear_trees(46, 17, 78, 36) # Waterwheel Falls
	clear_trees(36, 12, 47, 19) # the Return Creek bridge
	clear_trees(-1, 18, 6, 24) # the trail post down the canyon


## Lays FALLS over the river where a fall's picture will lie: [param half] is
## half its axis (tiles), the axis running from lower right to upper left.
func _falls_on(centre: Vector2, half: Vector2) -> void:
	var a := centre + half
	var b := centre - half
	for y in h:
		for x in w:
			if at(x, y) != Terrain.RIVER:
				continue
			var p := Vector2(x + 0.5, y + 0.5)
			var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
			if t > 0.02 and t < 0.98 and p.distance_to(a.lerp(b, t)) < 3.0:
				put(x, y, Terrain.FALLS)


func _upper_canyon() -> void:
	_upper_layout()
	start_region("GrandCanyonTuolumne", "grand_canyon_tuolumne", "Grand Canyon of the Tuolumne", GEO)
	_root.hub_id = "tuolumne_meadows"
	# The clock time walking it end to end takes (Region.walk_minutes): about
	# four miles from Glen Aulin to Return Creek, 2,000 feet down.
	_root.walk_minutes = 120
	paint_ground()
	_save_ground_art("ground_grand_canyon_tuolumne", 1872)
	_place_wall("grand_canyon_tuolumne", 1872)
	_place_falls()
	_place_return_creek()
	_place_upper_features()
	_place_upper_trails()
	_place_upper_markers()
	_dress_upper()
	_finish("grand_canyon_tuolumne", 1.5)


## A fall's slide (painted by tools/hubs/tuolumne_canyon_water.py) centred
## on [param centre], with spray at its foot.
func _slide(node_name: String, prefix: String, centre: Vector2, foot_at: Vector2, spray: Vector2) -> void:
	var anim := _animation(node_name, prefix, 8.0, centre * T, -5, TW)
	if anim:
		anim.centered = true
	_ambient(node_name + "Spray", "mist", foot_at * T, spray)


## A waterwheel standing up off the slide at [param at_tile] (see
## scripts/world/waterwheel_plume.gd).
func _wheel(n: int, at_tile: Vector2) -> void:
	var anim := _animation("Waterwheel%d" % n, "waterwheel_plume", 10.0, at_tile * T, 2, TW)
	if anim:
		anim.centered = true
		anim.offset = Vector2(0, -16)
		anim.set_script(load("res://scripts/world/waterwheel_plume.gd"))
		anim.autoplay = "default"


func _place_falls() -> void:
	_slide("CaliforniaFalls", "california_falls", CALIFORNIA, CALIFORNIA - Vector2(5.5, 3.2), Vector2(28, 10))
	_slide("LeConteFalls", "leconte_falls", LECONTE, LECONTE - Vector2(6.0, 3.0), Vector2(40, 14))
	_slide("WaterwheelFalls", "waterwheel_falls", WATERWHEEL, WATERWHEEL - Vector2(12.0, 5.8), Vector2(30, 12))
	# The wheels, where the slide hits its grooves.
	var n := 0
	for t in [0.3, 0.42, 0.55, 0.68]:
		n += 1
		_wheel(n, WATERWHEEL + Vector2(12, 5.75) - Vector2(24, 11.5) * t)
	for t in [0.55]:
		n += 1
		_wheel(n, LECONTE + Vector2(6, 2.875) - Vector2(12, 5.75) * t)
	# Cathedral Creek's fall on the south wall, across the river (the
	# Tuolumne Falls frames, stood on end).
	var cathedral := _animation("CathedralCreekFall", "tuolumne_falls", 8.0, Vector2(13.4 * T, 33.0 * T), -5, TM)
	if cathedral:
		cathedral.centered = true
		cathedral.rotation = -PI / 2.0
		cathedral.scale = Vector2(0.9, 0.35)
	_ambient("CathedralCreekSpray", "mist", Vector2(12.8 * T, 27.0 * T), Vector2(16, 6))


## The footbridge over Return Creek, bank to bank.
func _place_return_creek() -> void:
	var cols := []
	for x in range(36, 48):
		if at(x, RETURN_BRIDGE_Y) == Terrain.BRIDGE or at(x, RETURN_BRIDGE_Y + 1) == Terrain.BRIDGE:
			cols.append(x)
	if not cols.is_empty():
		# glen_aulin_creek_bridge is 160 px wide at 32px: 80 in builder pixels
		var sprite := _backdrop("glen_aulin_creek_bridge", Vector2(cols[0] * T - 10, RETURN_BRIDGE_Y * T - 2), -7, TM)
		sprite.name = "ReturnCreekBridge"
		sprite.scale.x = float((cols[-1] - cols[0] + 1) * T + 20) / 80.0
	_info_sign("ReturnCreekSign", foot(47, 14), "Return Creek",
		"Snowmelt from Virginia Canyon and Matterhorn Canyon, tumbling in over the boulders to join the Tuolumne just below Waterwheel Falls. The footbridge is the only dry way over in June.")


func _place_upper_features() -> void:
	_info_sign("GlenOfTheCanyon", foot(140, 60.6), "The Grand Canyon of the Tuolumne",
		"Below Glen Aulin the river leaves the high country and drops about 3,400 feet in fourteen miles to Pate Valley, down a canyon the glaciers carved as deep as Yosemite Valley's. Muir walked it in 1871 and named it. The trail keeps to the north bank the whole way.")
	_info_sign("CaliforniaFallsSign", foot(126, 51.5), "California Falls",
		"The first of the canyon's great falls: the river breaks white down a run of granite ledges, green troughs between them, into the pool below. At the bottom is a little beach, and in late summer a swimming hole.")
	_info_sign("LeConteFallsSign", foot(100, 39.4), "LeConte Falls",
		"Here the whole river fans out over a broad, tilted apron of polished granite. Named for Joseph LeConte, the Berkeley geologist who walked the high country with the Sierra Club and argued with Muir about glaciers. In high water it throws up a waterwheel of its own.")
	_info_sign("WaterwheelFallsSign", foot(77, 29.6), "Waterwheel Falls",
		"The river slides down a long, steep chute of granite, and where it hits the grooves it throws great curls of water up and back upstream, fifteen to forty feet high, turning like wheels. Come in June or early July: by late summer the wheels are gone and the slide runs thin and white.")
	_info_sign("CathedralCreekSign", foot(10, 21.8), "Cathedral Creek",
		"Across the river, Cathedral Creek falls down the shaded south wall to join the Tuolumne. It starts as snowmelt under Cathedral Peak, above Tuolumne Meadows.")
	sign_prop("GlenJunctionSign", TC + "glen_sign.png", foot(146, 61), Vector2(6, 4), "Trail sign",
		"Rust-brown steel, the letters cut through. East: Glen Aulin, and Tuolumne Meadows 5.3. West, down the canyon: California Falls 1.2, LeConte Falls 2.2, Waterwheel Falls 3.3, Pate Valley 14.")
	# The wall-foot rocks and river rocks.
	for b: Array in [[134, 55], [114, 43], [96, 35], [88, 31], [70, 21], [58, 16], [30, 14], [16, 17], [146, 51], [128, 40]]:
		_prop(_pick("rock_granite"), foot(b[0], b[1]))
	_river_rocks(RIVER, 14)
	# Trout in the pools.
	for f: Array in [["CaliforniaFallsPool", CAL_POOL, Vector2(90, 50), "California Falls pool"],
			["ReturnCreekPool", Vector2(45.5, 22), Vector2(80, 44), "Pool below Waterwheel Falls"]]:
		var fish := Node2D.new()
		fish.name = f[0]
		fish.set_script(load("res://scripts/fishing/fishing_water.gd"))
		fish.position = foot((f[1] as Vector2).x, (f[1] as Vector2).y + 1.0)
		fish.set("kind", "hole")
		fish.set("size", f[2])
		fish.set("title", f[3])
		_entities.add_child(fish)
	# The backpackers' camp on the Return Creek flat, below Waterwheel
	# (bear canisters: no bear boxes out here).
	var camp := instance_scene("res://scenes/objects/backcountry_camp.tscn", foot(52.5, 12.5), "WaterwheelCamp")
	camp.set("wake_spot", "waterwheel_camp")
	camp.set("place_name", "Waterwheel Falls")
	for d: Array in [[49.5, 11.6, 0], [55.4, 12.2, 2]]:
		decor("DomeTent%d" % int(d[0]), GA + "dome_tent_%d.png" % d[2], foot(d[0], d[1]), Vector2(20, 8))


func _place_upper_trails() -> void:
	# Glen Aulin's glen lies over the east edge (a seam).
	region_exit("ToGlenAulin", tile_pos(W - 0.5, EAST_TRAIL_Y), Vector2(16, 64), "Trail to Glen Aulin", "glen_aulin", "grand_canyon_trail")
	# On down the canyon to Pate Valley: a trail post, about ten and a half miles.
	_trail_door("PateValleyTrail", foot(3, 20.6), "Trail down the canyon to Pate Valley, 10.5 miles",
		"pate_valley", "canyon_trail", 300)


func _place_upper_markers() -> void:
	marker("arrival", W - 3, EAST_TRAIL_Y)
	marker("east", W - 3, EAST_TRAIL_Y)
	marker("glen_aulin_trail", W - 3, EAST_TRAIL_Y)
	marker("pate_valley_trail", 5, 22.5)
	marker("west", 5, 22.5)
	marker("california_falls", 125, 52.5)
	marker("california_falls_beach", 108, 47.6)
	marker("leconte_falls", 99, 40.5)
	marker("waterwheel_falls", 76, 31.0)
	marker("return_creek", 39, RETURN_BRIDGE_Y + 1.5)
	marker("waterwheel_camp", 52.5, 14.0)
	place("California Falls", CALIFORNIA.x, CALIFORNIA.y, 7)
	place("LeConte Falls", LECONTE.x, LECONTE.y, 7)
	place("Waterwheel Falls", WATERWHEEL.x, WATERWHEEL.y, 10)
	place("Return Creek", 42, 12, 5)
	place("Cathedral Creek", 13, 33, 5)
	place("Grand Canyon of the Tuolumne", 132, 62, 10)


func _dress_upper() -> void:
	_reserve_entities(1, 3)
	var all := Rect2i(0, 0, w, h)
	var upper := Rect2i(100, 0, 50, h)
	var lower := Rect2i(0, 0, 100, h)
	# Lodgepoles in the glen and the upper canyon; lower down Jeffrey pine
	# (drawn as ponderosa), white fir, the first incense cedars and black oaks.
	_fringe_trees([Terrain.SUBALPINE, Terrain.MEADOW], 2, 0.55, [["tree_lodgepole", 6.0], ["tree_white_fir", 1.0], ["tree_ponderosa", 0.8], ["tree_snag", 0.3]], 1, 20.0)
	_fringe_trees([Terrain.GRANITE], 6, 0.3, [["tree_ponderosa", 1.5], ["tree_lodgepole", 1.0]], 0, 36.0)
	_fringe_trees([Terrain.FIR], 2, 0.75, [["tree_white_fir", 4.0], ["tree_ponderosa", 1.5], ["tree_lodgepole", 1.0], ["tree_incense_cedar", 0.6]], 0, 18.0)
	_fringe_trees([Terrain.SAND], 6, 0.3, [["tree_willow", 1.0], ["tree_alder", 0.6]], 0, 40.0)
	_fringe_trees([Terrain.TALUS], 6, 0.3, [["tree_white_fir", 1.0], ["tree_snag", 0.3]], 0, 30.0)
	# Lower down, on the Return Creek flat and below.
	for t: Array in [[34, 13], [26, 13.5], [18, 15], [10, 17], [8, 13], [48, 9], [56, 9.5], [36, 18.5], [28, 19], [20, 20.5]]:
		_prop(_pick("tree_black_oak" if int(t[0]) % 3 == 0 else ("tree_incense_cedar" if int(t[0]) % 3 == 1 else "tree_ponderosa")), foot(t[0], t[1]))
	_scatter_decor("plant_manzanita", [Terrain.GRANITE, Terrain.SUBALPINE], 22, lower, 1)
	_scatter_decor("plant_manzanita", [Terrain.GRANITE], 10, upper, 1)
	_scatter_decor("plant_tall_grass", [Terrain.MEADOW], 18, all, 0)
	_scatter_decor("plant_wildflowers", [Terrain.MEADOW], 12, all, 1)
	_scatter_decor("plant_lupine", [Terrain.MEADOW, Terrain.SUBALPINE], 10, all, 1)
	_scatter_decor("plant_paintbrush", [Terrain.SUBALPINE, Terrain.GRANITE], 14, all, 1)
	_scatter_decor("plant_willow_low", [Terrain.SAND], 14, all, 0)
	_scatter_decor("rock_granite", [Terrain.GRANITE], 40, all, 1)
	_scatter_decor("rock_granite", [Terrain.SUBALPINE], 14, all, 1)
	_scatter_decor("rock_river", [Terrain.SAND], 12, all, 0)
	_scatter_decor("log_fallen", [Terrain.SUBALPINE], 6, all, 2)
	_scatter_decor("plant_shrub", [Terrain.SUBALPINE, Terrain.FIR], 14, all, 2)


# ================================================================ Pate Valley

func _pate_layout() -> void:
	init_grid(PW, PH, Terrain.FOOTHILL)
	rng.seed = 1890
	noise.seed = 1890
	noise.frequency = 0.1
	# The north wall: tan granite streaked black and rust, rising out of
	# chaparral, with a gap where Piute Creek and the Pleasant Valley trail
	# come down.
	for x in w:
		var depth := 6.0 + noise.get_noise_1d(x * 3.0) * 2.0
		var gap := absf(x - 25.0) - 3.0
		if gap < 4.0:
			depth *= clampf(gap / 4.0, 0.0, 1.0)
		if depth < 1.0:
			continue
		fill(x, 0, x, int(depth), Terrain.CLIFF)
		fill(x, int(depth) + 1, x, int(depth) + 1, Terrain.TALUS)
	# The canyon floor: dry grass and oaks in the open, pine and cedar
	# woods along the river and under the south wall.
	for e: Array in [[62.0, 22.0, 22.0, 5.0], [36.0, 22.0, 10.0, 4.0], [30.0, 36.0, 16.0, 5.0], [62.0, 38.0, 20.0, 5.0],
			[8.0, 26.0, 9.0, 6.0]]:
		_ellipse(e[0], e[1], e[2], e[3], Terrain.FOREST, 0.35, [Terrain.FOOTHILL])
	# Chaparral on the sunny slope under the north wall.
	for e: Array in [[60.0, 11.0, 20.0, 4.0], [12.0, 11.0, 9.0, 3.5], [40.0, 10.0, 8.0, 3.0]]:
		_ellipse(e[0], e[1], e[2], e[3], Terrain.SCRUB, 0.3, [Terrain.FOREST, Terrain.FOOTHILL])
	_ellipse(70.0, 14.0, 7.0, 3.0, Terrain.GRANITE, 0.3, [Terrain.FOREST, Terrain.SCRUB, Terrain.FOOTHILL])
	# The south wall: shaded, wooded above a band of cliff, broken in the
	# south-west where the trail switchbacks up toward Harden Lake.
	for x in w:
		var top := int(44.0 + noise.get_noise_1d(x * 2.5 + 200.0) * 2.0)
		if x < 17:
			continue
		fill(x, top, x, top + 1, Terrain.TALUS)
		fill(x, top + 2, x, top + 3, Terrain.CLIFF)
		fill(x, top + 4, x, h - 1, Terrain.FIR)
	_ellipse(8.0, 44.0, 9.0, 8.0, Terrain.FIR, 0.25, [Terrain.FOREST, Terrain.FOOTHILL])
	# Sandy beaches and gravel bars by the bridges, and the island.
	var floor_kinds := [Terrain.FOREST, Terrain.FOOTHILL]
	_ellipse(46.0, 21.6, 4.0, 1.2, Terrain.SAND, 0.2, floor_kinds)
	_ellipse(30.0, 31.6, 4.0, 1.4, Terrain.SAND, 0.2, floor_kinds)
	# The island between the channels: sand and willows round a wooded middle.
	_ellipse(35.0, 26.6, 6.0, 2.2, Terrain.SAND, 0.15, floor_kinds)
	_ellipse(35.0, 26.6, 4.0, 1.1, Terrain.FOREST, 0.15, [Terrain.SAND])
	# The calm pool above the bridges.
	var shore := [Terrain.FOREST, Terrain.SAND, Terrain.FOOTHILL]
	_ellipse(48.0, 23.4, 5.0, 2.0, Terrain.LAKE, 0.15, shore)
	_water(PV_RIVER, 2, Terrain.RIVER, 0.3)
	_water(PV_NORTH, 2, Terrain.RIVER, 0.0)
	_water(PV_SOUTH, 2, Terrain.RIVER, 0.0)
	_water(PV_BELOW, 2, Terrain.RIVER, 0.3)
	_water(PIUTE, 1, Terrain.CREEK, 0.2)
	var water_before := kind.duplicate()
	_path(PV_TRAIL, 1, Terrain.TRAIL, 0.2)
	# The Pleasant Valley trail, north up Piute Creek's side, from the junction.
	_path([Vector2(40, 20.6), Vector2(31, 18), Vector2(27, 12), Vector2(26.5, -1)], 1, Terrain.TRAIL, 0.25)
	# Into the trail crew's camp.
	_path([Vector2(28, 33.6), Vector2(CREW.x + 1, CREW.y - 1.5)], 1, Terrain.TRAIL, 0.15)
	for y in range(20, 34):
		for dx in 2:
			if water_before[y * w + BRIDGE_X + dx] == Terrain.RIVER:
				put(BRIDGE_X + dx, y, Terrain.BRIDGE)
	# Where the Pleasant Valley trail crosses nothing: it keeps east of Piute
	# Creek. (No bridge over the Tuolumne below here, and no trail.)
	_mark_open()
	clear_trees(78, 14, 84, 20) # the trail in from up the canyon
	clear_trees(32, 19, 40, 34) # the bridges
	clear_trees(CREW.x - 6, CREW.y - 3, CREW.x + 6, CREW.y + 3) # the trail crew's camp
	clear_trees(0, 46, 8, 52) # the trail post out


func _pate_valley() -> void:
	_pate_layout()
	start_region("PateValley", "pate_valley", "Pate Valley", PV_GEO)
	_root.hub_id = "tuolumne_meadows"
	paint_ground()
	_save_ground_art("ground_pate_valley", 1890)
	_place_wall("pate_valley", 1890)
	_place_pate_bridges()
	_place_pate_features()
	_place_pate_trails()
	_place_pate_markers()
	_dress_pate()
	_finish("pate_valley", 2.0)


## The two footbridges over the river's channels round the island.
func _place_pate_bridges() -> void:
	var runs := []
	var run := []
	for y in range(18, 36):
		if at(BRIDGE_X, y) == Terrain.BRIDGE:
			run.append(y)
		elif not run.is_empty():
			runs.append(run)
			run = []
	if not run.is_empty():
		runs.append(run)
	var n := 0
	for r: Array in runs:
		n += 1
		# footbridge is 72 x 160 at 32px: 36 x 80 in builder pixels
		var sprite := _backdrop("footbridge", Vector2(BRIDGE_X * T + T - 18, r[0] * T - 6), -7, TM)
		sprite.name = "PateValleyBridge%d" % n
		sprite.scale.y = float((r[-1] - r[0] + 1) * T + 12) / 80.0


func _place_pate_features() -> void:
	_info_sign("PateValleySign", foot(44, 19.2), "Pate Valley",
		"The floor of the Grand Canyon of the Tuolumne, about 4,400 feet up: fourteen miles and 3,400 feet below Glen Aulin. Down here it's another country: ponderosa and incense cedar, black oaks and canyon live oaks, and summer afternoons over 100 degrees.")
	_info_sign("RattlesnakeSign", foot(30, 32.6), "Watch where you step",
		"Rattlesnakes are common in the canyon below 6,000 feet, sunning on the warm granite and the trail. Give them room: step back and walk around. They'd rather not meet you either. Bears come to the beaches at dusk; keep your food in its canister.")
	_info_sign("PiuteCreekSign", foot(19.4, 22), "Piute Creek",
		"Down from Pleasant Valley and the lakes of the park's far north, Piute Creek joins the Tuolumne just below the island.")
	sign_prop("PateJunctionSign", TC + "pate_junction_sign.png", foot(41.5, 19.6), Vector2(6, 4), "Trail junction",
		"Rust-brown steel, the letters cut through. East, up the canyon: Waterwheel Falls 10.5, Glen Aulin 14. North: Pleasant Valley. West, over the bridges and up the south wall: Harden Lake 6.5, White Wolf 9.5.")
	# The trail crew's camp: canvas wall tents in the shade, the cook fly,
	# bear boxes and the tool cache.
	for c: Array in [[CREW.x - 3.5, CREW.y, 0], [CREW.x + 3.5, CREW.y - 0.4, 1], [CREW.x, CREW.y + 2.6, 0]]:
		decor("CrewTent%d" % int(c[0] * 10), GA + "staff_tent_%d.png" % c[2], foot(c[0], c[1]), Vector2(26, 10))
	decor("CrewBearBox", GA + "bear_box.png", foot(CREW.x + 1.2, CREW.y - 2.0), Vector2(24, 8))
	decor("CrewWoodpile", TM + "woodpile.png", foot(CREW.x - 1.8, CREW.y - 2.4), Vector2(24, 8))
	_info_sign("TrailCrewSign", foot(CREW.x + 4.8, CREW.y - 2.4), "Trail crew camp",
		"A trail crew lives here all summer, a long way from any road: they rebuild the canyon trail by hand, with rock bars, double jacks and crosscut saws, setting the stone steps you walked down. Their food comes in on mules.")
	# The beach by the bridges, and its backpackers' camp.
	var camp := instance_scene("res://scenes/objects/backcountry_camp.tscn", foot(45.5, 18.4), "PateValleyCamp")
	camp.set("wake_spot", "camp")
	camp.set("place_name", "Pate Valley")
	for d: Array in [[48.5, 18.0, 1], [43.0, 17.6, 2]]:
		decor("DomeTent%d" % int(d[0]), GA + "dome_tent_%d.png" % d[2], foot(d[0], d[1]), Vector2(20, 8))
	for b: Array in [[52, 17], [64, 16], [72, 22], [20, 36], [12, 31], [56, 33]]:
		_prop(_pick("rock_granite"), foot(b[0], b[1]))
	_river_rocks(PV_RIVER, 8)
	_river_rocks(PV_BELOW, 6)
	var fish := Node2D.new()
	fish.name = "PateValleyPool"
	fish.set_script(load("res://scripts/fishing/fishing_water.gd"))
	fish.position = foot(48, 24.4)
	fish.set("kind", "hole")
	fish.set("size", Vector2(120, 50))
	fish.set("title", "Pate Valley pool")
	_entities.add_child(fish)


func _place_pate_trails() -> void:
	# Back up the canyon past Muir Gorge to Waterwheel Falls.
	_trail_door("CanyonTrail", foot(81.5, 15.2), "Trail up the canyon to Waterwheel Falls, 10.5 miles",
		"grand_canyon_tuolumne", "pate_valley_trail", 360)
	# Up the south wall past Morrison Creek and Harden Lake to White Wolf.
	if ResourceLoader.exists(WHITE_WOLF):
		_trail_door("WhiteWolfTrail", foot(6.5, 49.4), "Trail to White Wolf, 9.5 miles",
			"white_wolf", "pate_valley_trail", 360, "tioga_road")
	else:
		region_exit("WhiteWolfTrail", tile_pos(3, PH - 0.5), Vector2(48, 16), "Trail to Harden Lake and White Wolf", "", "") \
			.set("message", "The trail switchbacks on up the south wall, 3,500 feet, past Morrison Creek to Harden Lake and White Wolf.")
	region_exit("PleasantValleyTrail", tile_pos(26.5, -0.5), Vector2(48, 16), "Trail to Pleasant Valley", "", "") \
		.set("message", "The Pleasant Valley trail climbs north beside Piute Creek into the roadless lake country of the park's north.")
	region_exit("DownTheRiver", tile_pos(-0.5, 29.6), Vector2(16, 96), "The Tuolumne, on down the canyon", "", "") \
		.set("message", "No trail goes on down the river. Below Pate Valley the Tuolumne runs on through trailless gorges to Hetch Hetchy.")


func _place_pate_markers() -> void:
	marker("arrival", 79, 17.5)
	marker("east", 79, 17.5)
	marker("canyon_trail", 79, 17.5)
	marker("camp", 46, 19.6)
	marker("bridges", BRIDGE_X + 0.5, 20)
	marker("trail_crew", CREW.x, CREW.y - 1.6)
	marker("white_wolf_trail", 8, 47.6)
	marker("harden_lake_trail", 8, 47.6)
	marker("piute_creek", 20, 23)
	place("Pate Valley", 50, 28, 14)
	place("Pate Valley bridges", BRIDGE_X, 27, 4)
	place("Piute Creek", 22, 14, 4)
	place("Trail crew camp", CREW.x, CREW.y, 4)


func _dress_pate() -> void:
	# Big ponderosas and incense cedars over the trail; black oaks and canyon
	# live oaks in the open; alders and willows by the water.
	for t: Array in [[44, 16.2], [50, 16.6], [56, 18], [38, 18.6], [30, 36.2], [20, 35.6], [33, 34.8]]:
		_prop(_pick("tree_ponderosa"), foot(t[0], t[1]))
	_reserve_entities(1, 3)
	var all := Rect2i(0, 0, w, h)
	_fringe_trees([Terrain.FOREST], 3, 0.55, [["tree_ponderosa", 4.0], ["tree_incense_cedar", 3.0], ["tree_black_oak", 2.5],
		["tree_live_oak", 1.5], ["tree_dogwood", 0.5], ["tree_sugar_pine", 0.3], ["tree_snag", 0.2]], 1, 24.0)
	_fringe_trees([Terrain.FOOTHILL], 6, 0.4, [["tree_black_oak", 2.0], ["tree_live_oak", 1.0], ["tree_ponderosa", 0.6]], 1, 40.0)
	_fringe_trees([Terrain.SCRUB], 6, 0.3, [["tree_live_oak", 2.0], ["tree_gray_pine", 0.3]], 0, 36.0)
	_fringe_trees([Terrain.FIR], 3, 0.6, [["tree_white_fir", 2.0], ["tree_incense_cedar", 2.0], ["tree_ponderosa", 1.5]], 0, 22.0)
	_fringe_trees([Terrain.SAND], 5, 0.35, [["tree_alder", 1.5], ["tree_willow", 1.0]], 0, 36.0)
	_fringe_trees([Terrain.TALUS], 5, 0.3, [["tree_live_oak", 1.0]], 0, 30.0)
	_mark_oaks()
	_scatter_decor("plant_manzanita", [Terrain.SCRUB], 26, all, 1)
	_scatter_decor("plant_chamise", [Terrain.SCRUB], 16, all, 1)
	_scatter_decor("plant_bracken", [Terrain.FOREST], 24, all, 1)
	_scatter_decor("plant_fern", [Terrain.FOREST], 10, all, 1)
	_scatter_decor("plant_tall_grass", [Terrain.FOOTHILL], 16, all, 0)
	_scatter_decor("plant_willow_low", [Terrain.SAND], 14, all, 0)
	_scatter_decor("rock_granite", [Terrain.FOREST, Terrain.SCRUB, Terrain.GRANITE], 24, all, 1)
	_scatter_decor("rock_river", [Terrain.SAND], 14, all, 0)
	_scatter_decor("log_fallen", [Terrain.FOREST], 6, all, 2)
	_scatter_decor("plant_shrub", [Terrain.FOREST], 12, all, 2)
