extends "res://tools/hubs/build_outer_hub.gd"
## Builds May Lake (9,270 feet) and its High Sierra Camp, north of the Tioga
## Road above Olmsted Point, under the pale granite of Mount Hoffmann, the
## mountain at the middle of the park.
##
## Up is north. The old Tioga Road (the May Lake Road, a narrow strip of
## broken pavement now) comes up from the south, off the bottom edge at the
## right, where this map lies above the Tenaya Lake map's top edge at its west
## end (a seam: scripts/world/seam.gd), past Snow Flat, and ends at the
## trailhead lot at the bottom right, with its little lily pond, vault toilet
## and food lockers. (Until 2026-12-05 it came in off the top edge and ran
## down the right side: tools/hubs/may_lake_road_south.py moved it.) The trail, 1.2 miles and
## about 500 feet up, climbs left through lodgepoles and red fir and then
## over open granite slabs and erratics, Clouds Rest and Half Dome behind
## you, to the lake's south-east corner. Right along the east shore is the
## camp: eight canvas tent cabins among the boulders and mountain hemlocks,
## the stone kitchen of 1938 with the canvas dining tent, the shower house,
## the staff tents, and the hitching rail behind the kitchen where the mule
## strings from Tuolumne are unloaded. Left along the south shore is the
## backpackers' camp, and past it the use trail up Mount Hoffmann. The main
## trail goes on north past the camp, to Raisin Lake and Glen Aulin.
## Mount Hoffmann itself rises from the far shore: its foot is the cliff and
## talus along the top rows, and the mountain above the map is a backdrop
## (tools/hubs/may_lake_hoffmann.py, scenes/world/may_lake_hoffmann.tscn,
## put in by the dressing overlay scenes/story/dressing/may_lake.tscn).
##
## Run tools/hubs/rebuild_may_lake.sh to draw the art, build, migrate onto
## the 32px grid, paint native 32px ground, dress wild clutter, and generate
## normal maps and water cells.

const MayLakeArt = preload("res://tools/hubs/may_lake_art.gd")
const ML := "res://assets/sprites/may_lake/"
const GEO := Vector2(-119.4936, 37.8472)
const BED := "res://scenes/objects/hsc_bed.tscn"
const W := 110
const H := 70
const LAKE_C := Vector2(34.0, 21.0)
## Where the May Lake Road leaves the bottom edge, beside Tenaya Lake's map
## (its exit MayLakeRoad sits at column 5.5 of that map's top row).
const ROAD_X := 103
const ROAD := [Vector2(ROAD_X, 56), Vector2(ROAD_X, H + 1)]
const TRAIL := [Vector2(92, 57), Vector2(87, 55), Vector2(82, 51), Vector2(78, 47), Vector2(73, 45), Vector2(75, 42),
	Vector2(70, 40), Vector2(72, 37), Vector2(67, 35), Vector2(63, 32), Vector2(61, 30)]
## The guest tent cabins: [x, foot row, picture].
const TENTS := [[59.5, 11, 0], [65.5, 9, 1], [61.5, 24, 2], [67.0, 25, 3], [72.5, 23, 0], [77.5, 27, 1], [64.5, 30, 2], [70.5, 31, 3]]


func _ready() -> void:
	print("== May Lake art")
	MayLakeArt.new().save_may_lake()
	print("== May Lake")
	load_flora()
	import_assets()
	_may_lake()
	print("Done")
	get_tree().quit()


func _may_layout() -> void:
	init_grid(W, H, Terrain.SUBALPINE)
	rng.seed = 1938
	noise.seed = 1938
	noise.frequency = 0.1
	# Mount Hoffmann's foot along the top: steep, ledgy granite with talus
	# aprons running down to the water, lower and broken toward the camp,
	# and a forested ridge to the right where the road comes in.
	for x in w:
		var depth := 5.5 + noise.get_noise_1d(x * 0.8) * 1.2 + smoothstep(0.0, 30.0, x) * 1.5
		depth *= 1.0 - smoothstep(56.0, 74.0, x)
		if depth >= 1.0:
			fill(x, 0, x, int(depth), Terrain.CLIFF)
			fill(x, int(depth) + 1, x, int(depth) + 2 + int(absf(noise.get_noise_1d(x * 1.5 + 40.0)) * 3.0), Terrain.TALUS)
	# Granite everywhere the soil is thin: round the lake, the camp's knoll,
	# the open slabs the trail climbs, and the benches dropping away south.
	for slab: Array in [[34, 23, 30, 13], [68, 20, 12, 13], [72, 40, 11, 7], [52, 44, 16, 6], [26, 46, 18, 7],
			[86, 14, 7, 6], [10, 58, 10, 6], [44, 60, 12, 5], [88, 36, 5, 4]]:
		_ellipse(slab[0], slab[1], slab[2], slab[3], Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	# A meadow east of the camp, wet where the snow lies late.
	_ellipse(97.0, 24.0, 7.0, 5.0, Terrain.MEADOW, 0.3, [Terrain.SUBALPINE, Terrain.GRANITE])
	_ellipse(96.0, 25.0, 4.5, 3.0, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	# The lily pond by the trailhead lot, ringed in sedge.
	_ellipse(84.0, 62.0, 6.5, 4.0, Terrain.WET_MEADOW, 0.3, [Terrain.SUBALPINE, Terrain.GRANITE])
	_ellipse(84.0, 62.0, 4.5, 2.6, Terrain.LAKE, 0.2, [Terrain.WET_MEADOW])
	# May Lake: a rounded basin under the mountain, a bay at its west end,
	# its south shore low granite with the drop to Tenaya Canyon beyond.
	var shore := [Terrain.SUBALPINE, Terrain.GRANITE, Terrain.TALUS, Terrain.MEADOW]
	_ellipse(LAKE_C.x, LAKE_C.y + 0.5, 26.0, 10.0, Terrain.SAND, 0.2, shore)
	_ellipse(LAKE_C.x, LAKE_C.y, 24.5, 8.6, Terrain.LAKE, 0.25, shore + [Terrain.SAND])
	_ellipse(LAKE_C.x - 15.0, LAKE_C.y + 2.0, 8.0, 6.0, Terrain.LAKE, 0.3, shore + [Terrain.SAND])
	_ellipse(LAKE_C.x + 14.0, LAKE_C.y - 1.0, 10.0, 7.0, Terrain.LAKE, 0.3, shore + [Terrain.SAND])
	# Granite right to the water along most of the shore: the sand only in coves.
	for x in w:
		for y in h:
			if at(x, y) == Terrain.SAND and noise.get_noise_2d(x * 4.0, y * 4.0) > -0.15:
				put(x, y, Terrain.GRANITE)
	# The road, the lot, the trail, the camp's paths.
	_path(ROAD, 2, Terrain.TRAIL, 0.25)
	fill(92, 54, 106, 59, Terrain.PARKING)
	_path(TRAIL, 1, Terrain.TRAIL, 0.3)
	# Right along the shore to the camp, and on north past it to Glen Aulin.
	_path([Vector2(61, 30), Vector2(62, 26), Vector2(64, 20), Vector2(68, 17), Vector2(74, 14), Vector2(80, 10),
		Vector2(84, 5), Vector2(87, -1)], 1, Terrain.TRAIL, 0.25)
	_path([Vector2(64, 20), Vector2(69, 21), Vector2(74, 24), Vector2(78, 29)], 1, Terrain.TRAIL, 0.2)
	# Left along the south shore to the backpackers' camp, and on up
	# Mount Hoffmann's south-west slopes: off the left edge.
	_path([Vector2(61, 30), Vector2(54, 33), Vector2(46, 35), Vector2(38, 34), Vector2(26, 33), Vector2(16, 31),
		Vector2(8, 28), Vector2(-1, 26)], 1, Terrain.TRAIL, 0.3)
	# The camp ground, trodden round the kitchen and the dining tent.
	# Pale decomposed-granite sand round the buildings, trodden dirt only at the
	# kitchen door and the hitching rail.
	_ellipse(70.0, 18.0, 7.0, 3.2, Terrain.TRAIL, 0.2, [Terrain.SUBALPINE, Terrain.GRANITE])
	_ellipse(74.5, 18.6, 2.2, 1.2, Terrain.CAMP, 0.2, [Terrain.SUBALPINE, Terrain.GRANITE, Terrain.TRAIL])
	_ellipse(81.0, 15.0, 4.5, 2.5, Terrain.CAMP, 0.2, [Terrain.SUBALPINE, Terrain.GRANITE, Terrain.TRAIL])
	_ellipse(44.0, 37.0, 5.0, 2.5, Terrain.CAMP, 0.2, [Terrain.SUBALPINE, Terrain.GRANITE, Terrain.TRAIL])
	_mark_open()
	clear_trees(ROAD_X - 3, 58, ROAD_X + 4, H) # the road in from the seam
	clear_trees(90, 50, 108, 61) # the lot
	clear_trees(58, 6, 86, 33) # the camp
	clear_trees(39, 33, 50, 40) # the backpackers' camp
	clear_trees(65, 34, 79, 47) # the open slabs


func _may_lake() -> void:
	_may_layout()
	start_region("MayLake", "may_lake", "May Lake", GEO)
	# In the high country with Tuolumne Meadows: its hub (drives, the map,
	# the brook trout).
	_root.hub_id = "tuolumne_meadows"
	paint_ground()
	_save_ground_art("ground_may_lake", 1938)
	_place_trailhead()
	_place_camp()
	_place_lake_features()
	_place_exits_may()
	_place_markers_may()
	_place_hemlocks()
	_dress_may()
	_finish("may_lake", 2.0)
	_save_shape()


## Notes where Mount Hoffmann's rock meets the ground in each column and
## where the lake is, for the backdrop painter (tools/hubs/may_lake_hoffmann.py).
func _save_shape() -> void:
	var foot_rows := []
	for x in w:
		var rows := 0
		while rows < h and at(x, rows) == Terrain.CLIFF:
			rows += 1
		foot_rows.append(rows)
	var lake := []
	for y in h:
		var row := ""
		for x in w:
			row += "1" if at(x, y) == Terrain.LAKE and y < 40 else "0"
		lake.append(row)
	var f := FileAccess.open("res://tools/hubs/may_lake_shape.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"tile": T * 2, "w": w, "h": h, "cliff_rows": foot_rows, "lake": lake}) + "\n")


## The end of the old road: the lot, the pond, the vault toilet, the food
## lockers, and the trail sign.
func _place_trailhead() -> void:
	decor("VaultToilet", ML + "vault_toilet.png", foot(107.5, 55), Vector2(36, 10))
	for i in 4:
		decor("FoodLocker%d" % i, B + "bear_box.png", foot(93.5 + i, 53), Vector2(14, 6))
	for car: Array in [[96, 58.6, 2], [100, 58.6, 6], [104, 56.6, 9]]:
		decor("Car%d" % int(car[0]), C + "car_%d.png" % car[2], foot(car[0], car[1]), Vector2(24, 12))
	decor("TrailheadSignpost", ML + "trail_sign.png", foot(90.5, 56), Vector2(6, 4))
	_info_sign("MayLakeTrailheadSign", foot(91, 58), "May Lake Trailhead",
		"8,850 feet, at the end of a stretch of the old Tioga Road. The trail climbs 1.2 miles and about 500 feet, through lodgepoles and red fir and then over open granite, to May Lake and its High Sierra Camp under Mount Hoffmann. Store all food in the lockers.")
	_info_sign("SnowFlatSign", foot(105, 62.5), "Snow Flat",
		"A meadow on the old road where the snow lies deep and late. Snow surveyors have measured it here every spring for the water that will run down to the Valley and the cities below.")
	_info_sign("OldTiogaRoadSign", foot(101.5, 61), "The old Tioga Road",
		"The road you are walking is the old Tioga Road, a mining road of 1883 that the park paved and used until the new road went in along the slabs below in 1961. Its broken pavement still leads to May Lake.")
	_info_sign("PondSign", foot(79, 64), "A trailhead pond",
		"A shallow pond in a hollow of the granite, ringed with sedge, its pads of yellow pond lily floating by midsummer.")


## The High Sierra Camp on the east shore.
func _place_camp() -> void:
	var hall := building("DiningTentKitchen", ML + "dining_kitchen.png", 70.0, 17, "May Lake High Sierra Camp",
		"The dining tent and the stone kitchen. Breakfast and a family-style dinner for the guests, lemonade and trail lunches at the counter for anyone passing. The kitchen's granite walls have stood since 1938; the canvas comes down every September when the camp closes.",
		24, -36)
	_glow_for(hall, "dining_kitchen")
	decor("DinnerTriangle", ML + "dinner_triangle.png", foot(62.5, 17.5), Vector2(6, 4))
	decor("HitchRail", ML + "hitch_rail.png", foot(81.0, 13), Vector2(56, 6))
	decor("HayBales", ML + "hay_bales.png", foot(84.5, 15), Vector2(30, 8))
	decor("StaffTent0", ML + "staff_tent_0.png", foot(80.0, 20), Vector2(46, 12))
	decor("StaffTent1", ML + "staff_tent_1.png", foot(84.5, 23), Vector2(46, 12))
	decor("ShowerHouse", ML + "shower_house.png", foot(80.0, 32), Vector2(60, 14))
	decor("FireRing", ML + "fire_ring.png", foot(60.5, 18), Vector2(20, 6))
	_ambient("FireRingSmoke", "smoke", foot(60.5, 17.5), Vector2(4, 2))
	decor("CampSign", ML + "camp_sign.png", foot(64.5, 32), Vector2(60, 4))
	decor("TrailJunction", ML + "trail_sign.png", foot(59.0, 31), Vector2(6, 4))
	decor("WaterSign", ML + "water_sign.png", foot(58.5, 14), Vector2(6, 4))
	for t: Array in TENTS:
		var i := TENTS.find(t)
		decor("GuestTent%d" % i, ML + "hsc_tent_%d.png" % t[2], foot(t[0], t[1]), Vector2(58, 14))
		# the bed at the cabin's door (the High Sierra Camps' shared HscBed)
		if ResourceLoader.exists(BED):
			var door_dx := -13.0 if int(t[2]) % 2 == 0 else 12.0
			var bed := instance_scene(BED, foot(float(t[0]) + door_dx / T, float(t[1]) + 0.6), "GuestBed%d" % i)
			bed.set("camp_id", "may_lake")
	_info_sign("HoffmannSign", foot(57.5, 22), "Mount Hoffmann",
		"10,850 feet, straight across the water: the mountain at the geographic center of Yosemite. Its pale granite face glows pink at sunrise and lies upside down in the lake on a still morning. A steep use trail climbs its southwest slopes from the backpackers' camp to a summit view of nearly the whole park.")
	_info_sign("CampHistorySign", foot(66.5, 33), "May Lake High Sierra Camp",
		"Opened in July 1938, on a site Mary Curry Tresidder chose, to replace the old camp at Tenaya Lake. Eight tent cabins sleep 36 guests on the loop of five High Sierra Camps, each a day's walk from the next. Everything else, the food, the linen and the propane, comes up the trail on the mule strings from the Tuolumne Meadows stables.")
	_info_sign("WaterIntakeSign", foot(57.5, 15), "No swimming",
		"No swimming: domestic water supply. May Lake is the camp's drinking water. Fish from the shore, and wash well away from it.")


func _glow_for(body: Node2D, sprite_name: String) -> void:
	var tex := (body.get_node("Sprite") as Sprite2D).texture
	var g := Sprite2D.new()
	g.name = body.name + "Glow"
	g.texture = texture(ML + sprite_name + "_glow.png")
	g.centered = false
	g.position = body.position - Vector2(tex.get_width() / 2.0, tex.get_height())
	g.z_index = 4
	g.set_script(load("res://scripts/world/night_glow.gd"))
	g.set("strength", 1.0)
	_root.add_child(g)


## The lake shore, the backpackers' camp, the views.
func _place_lake_features() -> void:
	_info_sign("MayLakeSign", foot(50, 33), "May Lake",
		"9,270 feet, in a bowl of granite at the foot of Mount Hoffmann. The ice that ground this basin left it shallow and clear; brook trout cruise its rocky shores. Its south side does not end in forest but drops away, to Tenaya Lake and Clouds Rest far below.")
	_info_sign("CloudsRestViewSign", foot(52, 48), "The view south",
		"From the slabs below May Lake: Tenaya Canyon falling away, the long granite back of Clouds Rest beyond it, and the rounded top of Half Dome peeking past its shoulder. On clear nights the camp's guests once came up the ridge behind camp to watch the Firefall pour off Glacier Point.")
	# The backpackers' camp, separate from the High Sierra Camp, with its
	# own bear boxes.
	var camp := instance_scene("res://scenes/objects/backcountry_camp.tscn", foot(43, 36), "MayLakeBackpackersCamp")
	camp.set("wake_spot", "backpackers")
	camp.set("place_name", "May Lake")
	for i in 2:
		decor("BackpackerLocker%d" % i, B + "bear_box.png", foot(47.5 + i, 37), Vector2(14, 6))
	_info_sign("BackpackersSign", foot(41, 39), "Backpackers' camp",
		"A walk-in camp for those carrying their own tent, apart from the High Sierra Camp. One night with a wilderness permit; food in the lockers.")
	# Brook trout in the lake.
	var fish := Node2D.new()
	fish.name = "MayLakeWater"
	fish.set_script(load("res://scripts/fishing/fishing_water.gd"))
	fish.position = foot(40, 26)
	fish.set("kind", "lake")
	fish.set("size", Vector2(320, 110))
	fish.set("title", "May Lake")
	_entities.add_child(fish)
	# Erratics on the open slabs the trail crosses.
	for b: Array in [[68, 44], [76, 39], [71, 47], [80, 44], [63, 41], [56, 46], [48, 44], [30, 47], [20, 44], [86, 31], [54, 38]]:
		_prop(_pick("rock_granite"), foot(b[0], b[1]))
	# Boulders through the camp.
	for b: Array in [[60, 25], [69, 27], [74, 29], [64, 13], [77, 21], [58, 28], [70, 11]]:
		_prop(_pick("rock_granite"), foot(b[0], b[1]))


func _place_exits_may() -> void:
	# Down the old road to the Tioga Road at Tenaya Lake's west end (a seam:
	# that map's top edge lies along this map's bottom edge there).
	region_exit("MayLakeRoad", tile_pos(ROAD_X + 0.5, H - 0.5), Vector2(64, 16), "May Lake Road, to the Tioga Road", "tenaya_lake", "may_lake_road")
	# On north past the camp to Raisin Lake, McGee Lake and Glen Aulin, the
	# next High Sierra Camp on the loop (a seam: the McGee Lake wilderness
	# section, build_mcgee_lake.gd, whose map lies beside this one's top edge).
	region_exit("GlenAulinTrail", tile_pos(86.5, -0.5), Vector2(64, 16), "Trail past Raisin Lake and McGee Lake to Glen Aulin", "mcgee_lake", "south")
	# The use trail up Mount Hoffmann leaves the map to the left.
	_road_out("HoffmannUseTrail", tile_pos(-0.5, 26.5), Vector2(16, 64), "Mount Hoffmann use trail",
		"The use trail climbs steeply up Mount Hoffmann's southwest slopes, over loose granite sand, toward the summit plateau 1,500 feet above. Not today: the light is going, and the camp's dinner bell will ring soon.")


func _place_markers_may() -> void:
	marker("arrival", ROAD_X + 0.5, H - 3.5)
	marker("tenaya_road", ROAD_X + 0.5, H - 3.5)
	marker("trailhead", 96, 56)
	marker("snow_flat", 100, 64.5)
	marker("pond", 86, 59)
	marker("camp", 69, 19.5)
	marker("dining_tent", 67.5, 17.8)
	marker("camp_store", 66, 18.5)
	marker("kitchen", 74.75, 17.8)
	marker("corral", 81, 15)
	marker("lake", 50, 31)
	marker("backpackers", 45, 38)
	marker("glen_aulin_trail", 84.75, 3.5)
	marker("hoffmann_trail", 3, 26.5)
	marker("view_south", 52, 50)
	place("May Lake High Sierra Camp", 70, 20, 12)
	place("May Lake", 34, 21, 22)
	place("May Lake Trailhead", 98, 56, 8)
	place("Snow Flat", 99.5, 64, 7)
	for label: Array in [["Mount Hoffmann", 30, 1], ["Clouds Rest", 50, 68]]:
		var p := Marker2D.new()
		p.set_script(load("res://scripts/world/place.gd"))
		p.name = (label[0] as String).replace(" ", "")
		p.position = tile_pos(label[1], label[2])
		p.set("display_name", label[0])
		p.set("radius", 0.0)
		p.set("show_banner", false)
		p.set("show_on_map", true)
		_places.add_child(p)


## Mountain hemlocks, the camp's own tree: through the camp, along the east
## and north shores, and in the cooler hollows.
func _place_hemlocks() -> void:
	var spots := [[58, 9], [63, 7], [69, 8], [74, 10], [77, 7], [86, 9], [60, 16], [74, 16.5], [85, 18], [64, 26],
		[78, 24], [82, 27], [61, 34], [69, 33], [75, 33], [84, 32], [56, 12], [52, 34], [36, 36], [24, 35], [14, 33],
		[8, 18], [4, 23], [88, 24], [90, 13]]
	for i in spots.size():
		var s: Array = spots[i]
		var tx := int(s[0])
		var ty := int(s[1])
		if not at(tx, ty) in [Terrain.SUBALPINE, Terrain.GRANITE, Terrain.CAMP, Terrain.MEADOW]:
			continue
		var v: String = ["a", "b", "c"][i % 3]
		var tree := prop_body("MountainHemlock%d" % i, ML + "tree_mountain_hemlock_%s.png" % v, [base_rect(Vector2(10, 6))])
		(tree.get_node("Sprite") as Sprite2D).offset.y += 3
		tree.position = foot(float(s[0]), float(s[1]))
		_entities.add_child(tree)


## Lodgepoles on the granite sand, red fir lower down by the road, whitebark
## pines up on Hoffmann's foot, willow and sedge by the pond and Snow Flat.
func _dress_may() -> void:
	_reserve_entities(1, 3)
	var all := Rect2i(0, 0, w, h)
	_fringe_trees([Terrain.SUBALPINE], 2, 0.6, [["tree_lodgepole", 6.0], ["tree_white_fir", 1.2], ["tree_whitebark", 0.6], ["tree_snag", 0.3]], 1, 20.0)
	_fringe_trees([Terrain.GRANITE], 6, 0.25, [["tree_whitebark", 1.5], ["tree_lodgepole", 1.5]], 0, 40.0)
	_fringe_trees([Terrain.TALUS], 5, 0.25, [["tree_whitebark", 2.0]], 0, 48.0)
	_fringe_trees([Terrain.MEADOW, Terrain.WET_MEADOW], 9, 0.12, [["tree_lodgepole", 1.0]], 2, 80.0)
	_scatter_decor("plant_willow_low", [Terrain.WET_MEADOW], 16, all, 0)
	_scatter_decor("plant_tall_grass", [Terrain.MEADOW, Terrain.WET_MEADOW], 26, all, 0)
	_scatter_decor("plant_wildflowers", [Terrain.MEADOW], 12, all, 1)
	_scatter_decor("plant_lupine", [Terrain.MEADOW, Terrain.SUBALPINE], 10, all, 1)
	_scatter_decor("plant_paintbrush", [Terrain.MEADOW, Terrain.SUBALPINE, Terrain.GRANITE], 14, all, 1)
	_scatter_decor("plant_cornlily", [Terrain.WET_MEADOW], 6, all, 0)
	_scatter_decor("rock_granite", [Terrain.GRANITE], 40, all, 1)
	_scatter_decor("rock_granite", [Terrain.SUBALPINE], 16, all, 1)
	_scatter_decor("rock_river", [Terrain.SAND], 8, all, 0)
	_scatter_decor("log_fallen", [Terrain.SUBALPINE], 8, all, 2)
	_scatter_decor("log_stump", [Terrain.SUBALPINE], 4, all, 2)
	_scatter_decor("plant_shrub", [Terrain.SUBALPINE], 12, all, 2)
	_scatter_decor("plant_manzanita", [Terrain.GRANITE], 10, all, 1)
