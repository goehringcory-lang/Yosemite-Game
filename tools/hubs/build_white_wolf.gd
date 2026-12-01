extends "res://tools/hubs/build_tuolumne.gd"
## Builds the western Tioga Road country, between Crane Flat and Olmsted
## Point, in the high country's look (the Tuolumne ground painter,
## lodgepoles on granite sand): three maps. Run
## tools/hubs/rebuild_white_wolf.sh, which runs this and moves the scenes and
## the art onto the game's 32px grid. Put story NPCs in
## scenes/story/content/<region>.tscn, not in the region scenes, so a
## rebuild keeps them.
##
## Everything here lies NORTH of the Tioga Road, so on every map the road
## runs along the bottom and north is up.
##
## - white_wolf (7,900 ft): a stop on the Tioga Road, 15 miles east of Crane
##   Flat. White Wolf Road, the old Tioga Road, runs a mile north to the
##   Meyers' lodge of 1926 on the meadow, its 24 tent cabins and four wood
##   cabins, and the campground by the Middle Fork of the Tuolumne. The
##   gated old road goes on north-west, 2.9 miles down to quiet, forest-
##   ringed Harden Lake, and past it the trail drops ten miles and 4,000
##   feet to Pate Valley in the Grand Canyon of the Tuolumne. East, across
##   the road from the lodge, the trail to Lukens Lake (2.3 miles), its
##   meadow of corn lilies and shooting stars at its east end, where the
##   short trail from the Tioga Road comes over a wooded saddle; and past
##   it the trail on east to the Ten Lakes trail.
## - yosemite_creek (7,500 ft): the next stop, five miles on, where the road
##   crosses Yosemite Creek. The Ten Lakes trail leaves north from the lot;
##   the Yosemite Creek trail follows the creek south to the brink of
##   Yosemite Falls.
## - ten_lakes (9,400 ft): the basin, a hike in. Up from Half Moon Meadow
##   (bottom left) by switchbacks to the pass plateau (9,668 ft), with the
##   Grand Canyon of the Tuolumne 4,000 feet below its north edge; the spur
##   south down to the two Grant Lakes; and east, down into the granite
##   basin of the Ten Lakes under Grand Mountain.

const WWArt = preload("res://tools/hubs/white_wolf_art.gd")
const WW := "res://assets/sprites/white_wolf/"
const ML := "res://assets/sprites/may_lake/"
const GEO_WW := Vector2(-119.6471, 37.8707)
const GEO_YC := Vector2(-119.5760, 37.8520)
const GEO_TL := Vector2(-119.5300, 37.9000)
## The sibling regions the long trails go to, added only once they exist.
const PATE_VALLEY := "res://scenes/regions/pate_valley.tscn"
const YOSEMITE_POINT := "res://scenes/regions/yosemite_point.tscn"

# White Wolf
const WW_W := 140
const WW_H := 72
const WW_ROAD := [Vector2(-1, 64), Vector2(20, 63), Vector2(40, 64), Vector2(64, 65), Vector2(90, 64), Vector2(116, 63), Vector2(141, 64)]
const WW_SPUR := [Vector2(40, 64), Vector2(40, 54), Vector2(39, 44), Vector2(40, 36), Vector2(41, 26)]
const HARDEN_ROAD := [Vector2(41, 26), Vector2(38, 20), Vector2(32, 17), Vector2(26, 16)]
## The Middle Fork, out of Lukens Lake's west end, west across the meadow,
## under the White Wolf Road and away north-west.
const MIDDLE_FORK := [Vector2(96, 31), Vector2(86, 34), Vector2(74, 37), Vector2(62, 38), Vector2(52, 34), Vector2(46, 28),
	Vector2(40, 23), Vector2(32, 21), Vector2(20, 22), Vector2(8, 20), Vector2(-1, 19)]
const LUKENS_C := Vector2(108, 30)
const HARDEN_C := Vector2(18, 10)
const LUKENS_TRAIL := [Vector2(43, 38), Vector2(52, 41), Vector2(64, 42), Vector2(76, 40), Vector2(88, 36), Vector2(95, 34)]
const LUKENS_SHORT := [Vector2(120, 61), Vector2(121, 54), Vector2(119, 47), Vector2(122, 40), Vector2(123, 36)]
const TEN_LAKES_CONNECTOR := [Vector2(122, 24), Vector2(128, 22), Vector2(134, 21), Vector2(141, 21)]

# Yosemite Creek
const YC_W := 72
const YC_H := 40
const YC_ROAD := [Vector2(-1, 29), Vector2(20, 28), Vector2(36, 28), Vector2(52, 29), Vector2(73, 28)]
const YOSEMITE_CREEK := [Vector2(30, -1), Vector2(32, 8), Vector2(30, 16), Vector2(34, 24), Vector2(33, 32), Vector2(30, 41)]

# Ten Lakes
const TL_W := 120
const TL_H := 70
const PASS := Vector2(26, 30)
const TL_LAKES := [[78.0, 30.0, 9.0, 5.0], [96.0, 22.0, 8.0, 4.5], [104.0, 40.0, 7.0, 4.0], [86.0, 48.0, 6.0, 3.5]]
const GRANT_LAKES := [[50.0, 54.0, 6.0, 3.5], [62.0, 60.0, 5.0, 3.0]]


func _ready() -> void:
	print("== White Wolf art")
	WWArt.new().save_white_wolf()
	load_flora()
	import_assets()
	print("== White Wolf")
	_white_wolf()
	print("== Yosemite Creek")
	_yosemite_creek()
	print("== Ten Lakes")
	_ten_lakes()
	print("Done")
	get_tree().quit()


func _sign_post(node_name: String, sprite: String, at_tile: Vector2) -> void:
	decor(node_name, WW + sprite + ".png", foot(at_tile.x, at_tile.y), Vector2(6, 4))


func _map_label(label: String, x: float, y: float) -> void:
	var p := Marker2D.new()
	p.set_script(load("res://scripts/world/place.gd"))
	p.name = label.replace(" ", "")
	p.position = tile_pos(x, y)
	p.set("display_name", label)
	p.set("radius", 0.0)
	p.set("show_banner", false)
	p.set("show_on_map", true)
	_places.add_child(p)


func _fish_water(node_name: String, at_tile: Vector2, size: Vector2, title: String) -> void:
	var fish := Node2D.new()
	fish.name = node_name
	fish.set_script(load("res://scripts/fishing/fishing_water.gd"))
	fish.position = foot(at_tile.x, at_tile.y)
	fish.set("kind", "lake")
	fish.set("size", size)
	fish.set("title", title)
	_entities.add_child(fish)


func _lake(c: Vector2, r: Vector2, shore: Array, sand := 0.8) -> void:
	_ellipse(c.x, c.y + 0.4, r.x + sand, r.y + sand, Terrain.SAND, 0.25, shore)
	_ellipse(c.x, c.y, r.x, r.y, Terrain.LAKE, 0.25, shore + [Terrain.SAND])


func _dress_high(granite_trees := 0.22, lodgepoles := 0.6) -> void:
	_reserve_entities(1, 3)
	var all := Rect2i(0, 0, w, h)
	_fringe_trees([Terrain.SUBALPINE], 2, lodgepoles, [["tree_lodgepole", 6.0], ["tree_white_fir", 1.0], ["tree_whitebark", 0.3], ["tree_snag", 0.3]], 1, 20.0)
	_fringe_trees([Terrain.GRANITE], 6, granite_trees, [["tree_whitebark", 1.5], ["tree_lodgepole", 1.5]], 0, 40.0)
	_fringe_trees([Terrain.TALUS], 5, 0.2, [["tree_whitebark", 2.0]], 0, 48.0)
	_fringe_trees([Terrain.MEADOW, Terrain.WET_MEADOW], 9, 0.1, [["tree_lodgepole", 1.0]], 2, 80.0)
	_scatter_decor("plant_willow_low", [Terrain.WET_MEADOW], 18, all, 0)
	_scatter_decor("plant_tall_grass", [Terrain.MEADOW, Terrain.WET_MEADOW], 30, all, 0)
	_scatter_decor("plant_wildflowers", [Terrain.MEADOW], 16, all, 1)
	_scatter_decor("plant_lupine", [Terrain.MEADOW, Terrain.SUBALPINE], 12, all, 1)
	_scatter_decor("plant_paintbrush", [Terrain.MEADOW, Terrain.SUBALPINE, Terrain.GRANITE], 14, all, 1)
	_scatter_decor("plant_cornlily", [Terrain.WET_MEADOW], 14, all, 0)
	_scatter_decor("rock_granite", [Terrain.GRANITE], 34, all, 1)
	_scatter_decor("rock_granite", [Terrain.SUBALPINE], 18, all, 1)
	_scatter_decor("rock_river", [Terrain.SAND], 10, all, 0)
	_scatter_decor("log_fallen", [Terrain.SUBALPINE], 12, all, 2)
	_scatter_decor("log_stump", [Terrain.SUBALPINE], 5, all, 2)
	_scatter_decor("plant_shrub", [Terrain.SUBALPINE], 16, all, 2)
	_scatter_decor("plant_manzanita", [Terrain.GRANITE], 10, all, 1)


# ================================================================ White Wolf

func _ww_layout() -> void:
	init_grid(WW_W, WW_H, Terrain.SUBALPINE)
	rng.seed = 1926
	noise.seed = 1926
	noise.frequency = 0.1
	# A few low granite knobs in the lodgepoles; the wooded saddle between
	# the road and Lukens Lake; the slabs over the canyon past Harden Lake.
	for slab: Array in [[80, 52, 6, 3], [100, 50, 5, 2.5], [62, 24, 5, 3], [132, 40, 5, 4], [6, 6, 6, 4], [30, 4, 5, 3], [88, 14, 6, 3]]:
		_ellipse(slab[0], slab[1], slab[2], slab[3], Terrain.GRANITE, 0.35, [Terrain.SUBALPINE])
	# White Wolf's meadow, between the lodge and the river, and the wet
	# meadow along the Middle Fork.
	_ellipse(54.0, 41.0, 13.0, 6.0, Terrain.MEADOW, 0.3, [Terrain.SUBALPINE, Terrain.GRANITE])
	_ellipse(64.0, 38.0, 9.0, 3.0, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW, Terrain.SUBALPINE])
	# Lukens Lake, and its meadow at the east end, wet into August.
	var shore := [Terrain.SUBALPINE, Terrain.GRANITE, Terrain.MEADOW]
	_ellipse(LUKENS_C.x + 15.0, LUKENS_C.y + 2.0, 9.0, 7.0, Terrain.MEADOW, 0.3, [Terrain.SUBALPINE, Terrain.GRANITE])
	_ellipse(LUKENS_C.x + 13.0, LUKENS_C.y + 1.0, 6.0, 5.0, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	_lake(LUKENS_C, Vector2(13.0, 6.0), shore + [Terrain.WET_MEADOW], 0.6)
	_ellipse(LUKENS_C.x - 7.0, LUKENS_C.y + 1.0, 6.0, 4.0, Terrain.LAKE, 0.3, shore + [Terrain.SAND])
	# Harden Lake: small, shallow, ringed in forest, a little meadow on the
	# near side.
	_ellipse(HARDEN_C.x, HARDEN_C.y + 6.0, 7.0, 3.0, Terrain.MEADOW, 0.3, [Terrain.SUBALPINE])
	_lake(HARDEN_C, Vector2(8.0, 4.0), [Terrain.SUBALPINE, Terrain.MEADOW, Terrain.GRANITE], 1.4)
	# The Middle Fork of the Tuolumne: shallow, walkable, over cobbles.
	_water(MIDDLE_FORK, 1, Terrain.CREEK, 0.4)
	# The roads, the lots, the trails, the campground.
	_path(WW_ROAD, 2, Terrain.ROAD)
	_path(WW_SPUR, 1, Terrain.ROAD)
	_path(HARDEN_ROAD, 1, Terrain.TRAIL, 0.2)
	_path([Vector2(26, 16), Vector2(20, 15), Vector2(12, 12), Vector2(8, 6), Vector2(10, -1)], 1, Terrain.TRAIL, 0.3)
	_bridge(40, 21, 25, 2)
	fill(30, 41, 37, 44, Terrain.PARKING) # the lodge's lot
	fill(112, 59, 124, 61, Terrain.PARKING) # the Lukens Lake trailhead, on the road
	_path(LUKENS_TRAIL, 1, Terrain.TRAIL, 0.3)
	_path(LUKENS_SHORT, 1, Terrain.TRAIL, 0.3)
	_path([Vector2(95, 34), Vector2(100, 37), Vector2(110, 38), Vector2(118, 37), Vector2(123, 36)], 1, Terrain.TRAIL, 0.3)
	_path([Vector2(123, 36), Vector2(124, 30), Vector2(122, 24)], 1, Terrain.TRAIL, 0.3)
	_path(TEN_LAKES_CONNECTOR, 1, Terrain.TRAIL, 0.3)
	# The campground, north of the lodge across the road, along the river.
	_ellipse(56.0, 21.0, 11.0, 5.0, Terrain.CAMP, 0.25, [Terrain.SUBALPINE, Terrain.GRANITE])
	_path([Vector2(41, 26), Vector2(48, 23), Vector2(56, 21), Vector2(64, 21)], 1, Terrain.TRAIL, 0.2)
	# The lodge's grounds and the tent cabins behind it.
	_ellipse(28.0, 37.5, 7.0, 2.5, Terrain.CAMP, 0.2, [Terrain.SUBALPINE, Terrain.GRANITE])
	_mark_open()
	clear_trees(10, 32, 40, 45) # the lodge, its cabins and lot
	clear_trees(110, 56, 126, 63) # the Lukens lot


func _white_wolf() -> void:
	_ww_layout()
	start_region("WhiteWolf", "white_wolf", "White Wolf", GEO_WW)
	# Over the Crane Flat gate, on the road that snow closes: with Tenaya
	# and Tuolumne in the high country's hub (drives, the map, the trout).
	_root.hub_id = "tuolumne_meadows"
	paint_ground()
	_save_ground_art("ground_white_wolf", 1926)
	_place_ww_lodge()
	_place_ww_campground()
	_place_ww_lakes()
	_place_ww_roads()
	_place_ww_markers()
	_dress_high(0.25, 0.62)
	_finish("white_wolf", 2.0)


func _place_ww_lodge() -> void:
	var lodge := building("WhiteWolfLodge", WW + "lodge.png", 28.0, 37, "White Wolf Lodge",
		"John and Alice Meyer's lodge on the meadow, opened about 1926 on the cattle homestead John Meyer took up in 1884, and run by the park's concessioner since the park bought it in 1951. The dining room is inside, and the porch looks out over the meadow. The roof fell in under the snow of 1968 to 1969 and was built back as it was.",
		24, 0)
	_glow_ww(lodge, "lodge")
	for c: Array in [[18.5, 38], [13.0, 35]]:
		var cabin := building("WoodCabin%d" % int(c[0]), WW + "cabin.png", c[0], c[1], "Cabins",
			"Four wood cabins with their own baths, two to a building, beside the lodge. Everyone else sleeps in the tent cabins out back.", 0, 0)
		_glow_ww(cabin, "cabin")
	# The tent cabins out back: canvas on wood frames among the lodgepoles.
	var spots := [[16.0, 29], [20.5, 28], [25.0, 29], [29.5, 28], [34.0, 29], [18.0, 26], [22.5, 25], [27.0, 26], [31.5, 25], [36.0, 26]]
	for i in spots.size():
		var s: Array = spots[i]
		decor("TentCabin%d" % i, WW + "tent_cabin_%d.png" % (i % 4), foot(s[0], s[1]), Vector2(30, 10))
	_info_sign("TentCabinsSign", foot(38, 27), "Tent cabins",
		"Twenty-four canvas tent cabins on wood platforms, each with beds, a wood stove and candles. No electricity. The bath house is shared.")
	_info_sign("WhiteWolfSign", foot(33, 40), "White Wolf",
		"7,900 feet. John Meyer, a cattleman, named this meadow before 1882 for the leader of a band of Native people camped here, called White Wolf. Breakfast and dinner in the lodge's dining room; the lodge and the campground open only once the Tioga Road is clear of snow.")
	decor("FoodLockerLodge", B + "bear_box.png", foot(37.5, 41), Vector2(14, 6))
	for car: Array in [[31, 43.6, 2], [35, 43.6, 8]]:
		decor("LodgeCar%d" % int(car[0]), C + "car_%d.png" % car[2], foot(car[0], car[1]), Vector2(24, 12))
	instance_scene("res://scenes/objects/travel_point.tscn", foot(36, 45), "Travel_White_Wolf").set("label", "White Wolf Lodge Parking")
	_picnic_tables("Lodge", [[24, 42], [44, 38]])


func _glow_ww(body: Node2D, sprite_name: String) -> void:
	var tex := (body.get_node("Sprite") as Sprite2D).texture
	var g := Sprite2D.new()
	g.name = body.name + "Glow"
	g.texture = texture(WW + sprite_name + "_glow.png")
	g.centered = false
	g.position = body.position - Vector2(tex.get_width() / 2.0, tex.get_height())
	g.z_index = 4
	g.set_script(load("res://scripts/world/night_glow.gd"))
	g.set("strength", 1.0)
	_root.add_child(g)


func _place_ww_campground() -> void:
	_sign_post("CampgroundSign", "sign_campground", Vector2(43, 26))
	_info_sign("CampgroundInfo", foot(46, 25), "White Wolf Campground",
		"74 sites in the lodgepoles along the Middle Fork of the Tuolumne, first come, first served, at nearly 8,000 feet. Store every scrap of food in your site's locker: the bears here know what a cooler is.")
	_picnic_tables("Camp", [[49, 19], [54, 18], [59, 19], [64, 20], [51, 23], [57, 24], [62, 23]])
	for i in 5:
		decor("CampLocker%d" % i, B + "bear_box.png", foot(48.5 + i * 4.0, 21.5 if i % 2 == 0 else 25.5), Vector2(14, 6))
	for t: Array in [[50, 21, 0], [61, 18, 1], [53, 25, 2], [65, 23, 3]]:
		decor("CampTent%d" % t[2], B + "camp4_tent_dome_%d.png" % t[2], foot(t[0], t[1]), Vector2(24, 8))
	decor("CampFireRing", ML + "fire_ring.png", foot(55, 22), Vector2(20, 6))
	_ambient("CampSmoke", "smoke", foot(55, 21.5), Vector2(4, 2))
	_info_sign("MiddleForkSign", foot(36, 23), "Middle Fork of the Tuolumne",
		"The river here is young: Lukens Lake's outflow and the snowmelt off the ridges, running northwest to meet the main Tuolumne deep in its Grand Canyon. In June it runs cold and high; by September you step across on the stones.")


func _place_ww_lakes() -> void:
	_info_sign("LukensLakeSign", foot(100, 38), "Lukens Lake",
		"8,218 feet, a still forest lake in the lodgepoles. Its east end is a meadow, wet and muddy into August, thick with corn lilies, shooting stars and paintbrush from mid-June. The mosquitoes love it too.")
	_info_sign("LukensMeadowSign", foot(126, 38), "Lukens Lake meadow",
		"Corn lilies stand waist high here by July, broad leaves and plumes of white flowers. Every part of the plant is poisonous to grazing animals, which is why the meadow is so full of them.")
	_info_sign("LukensTrailheadSign", foot(118, 59), "Lukens Lake Trailhead",
		"Lukens Lake, 0.8 mile north over a low wooded saddle and down to its meadow: one of the easiest lakes to walk to in the park. From White Wolf, it is 2.3 miles by the trail that leaves across the road from the lodge.")
	_sign_post("LukensJunction", "sign_lukens", Vector2(45, 39))
	_sign_post("TenLakesJunction", "sign_ten_lakes", Vector2(124, 25))
	_info_sign("HardenLakeSign", foot(26, 13), "Harden Lake",
		"7,500 feet, 2.9 miles down the old road from White Wolf. A shallow lake in the forest with no stream in or out: it warms enough for a swim by July, and by late summer it has shrunk to a pond inside a wide ring of dry mud. Half a mile on, the trail starts its long fall into the Grand Canyon of the Tuolumne.")
	_sign_post("HardenJunction", "sign_harden", Vector2(43, 25))
	_info_sign("OldTiogaRoadSign", foot(38, 18), "The old Tioga Road",
		"The gravel road northwest to Harden Lake is the old Great Sierra Wagon Road of 1883, which hauled machinery over these mountains to the Tioga silver mine east of the pass. It is closed to cars now; walk or ride.")
	_fish_water("LukensLakeWater", LUKENS_C + Vector2(-4, 1), Vector2(360, 110), "Lukens Lake")
	_fish_water("HardenLakeWater", HARDEN_C + Vector2(0, 1), Vector2(200, 80), "Harden Lake")
	_river_rocks(MIDDLE_FORK, 10)
	for b: Array in [[80, 51], [83, 53], [100, 49], [133, 39], [129, 42], [6, 6], [30, 4], [88, 13]]:
		_prop(_pick("rock_granite"), foot(b[0], b[1]))


func _place_ww_roads() -> void:
	# West, back down the Tioga Road to Crane Flat; east, on to the Yosemite
	# Creek bridge and the Ten Lakes trailhead (both stops on the drive, whose
	# closures and locks hold as on the map: RegionExit.stop_region).
	_drive_on("TiogaRoadWest", tile_pos(-0.5, 63.5), Vector2(12, 48), "Tioga Road", "yosemite_valley", 25, 15.0)
	var west := _exits.get_node("TiogaRoadWest")
	west.set("stop_region", "crane_flat")
	west.set("stop_spawn", "east")
	_drive_on("TiogaRoadEast", tile_pos(139.5, 63.5), Vector2(12, 48), "Tioga Road", "tuolumne_meadows", 12, 6.0)
	var east := _exits.get_node("TiogaRoadEast")
	east.set("stop_region", "yosemite_creek")
	east.set("stop_spawn", "west")
	east.set("closure", "tioga_road")
	# The long trails: on east to the Ten Lakes trail, and down past Harden
	# Lake into the Grand Canyon of the Tuolumne (once that map exists).
	_trail_door("TenLakesTrail", foot(137, 22), "Trail to Ten Lakes, 9.5 miles", "ten_lakes", "white_wolf_trail", 190)
	if ResourceLoader.exists(PATE_VALLEY):
		_trail_door("PateValleyTrail", foot(9.5, 2), "Trail to Pate Valley, 9.5 miles", "pate_valley", "white_wolf_trail", 270)
	else:
		_road_out("PateValleyTrail", tile_pos(10.5, -0.5), Vector2(64, 16), "Trail to Pate Valley",
			"The trail drops off the rim here, ten miles and 4,000 feet down switchbacks by Morrison Creek to Pate Valley on the floor of the Grand Canyon of the Tuolumne. Not today: it is a long way down, and longer back up.")


func _place_ww_markers() -> void:
	marker("arrival", 34, 46)
	marker("west", 2, 63.5)
	marker("east", 137, 63.5)
	marker("lodge", 28, 39)
	marker("meadow", 54, 42)
	marker("campground", 58, 23)
	marker("cabins", 26, 30)
	marker("lukens_lake", 100, 37)
	marker("lukens_meadow", 124, 34)
	marker("lukens_trailhead", 118, 60)
	marker("harden_lake", 22, 16)
	marker("pate_valley_trail", 10, 4)
	marker("ten_lakes_trail", 134, 22)
	marker("middle_fork", 36, 24)
	place("White Wolf", 32, 34, 14)
	place("White Wolf Campground", 56, 21, 10)
	place("Lukens Lake", LUKENS_C.x, LUKENS_C.y, 16)
	place("Harden Lake", HARDEN_C.x, HARDEN_C.y, 10)
	place("Lukens Lake Trailhead", 118, 60, 5, false)
	_map_label("Middle Fork Tuolumne", 70, 37)
	_map_label("Grand Canyon of the Tuolumne", 20, 1)


# ================================================================ Yosemite Creek

func _yc_layout() -> void:
	init_grid(YC_W, YC_H, Terrain.SUBALPINE)
	rng.seed = 1883
	noise.seed = 1883
	noise.frequency = 0.1
	# Yosemite Creek runs south over open granite, under the road bridge,
	# toward the brink of the falls 6.8 miles away.
	for slab: Array in [[30, 10, 9, 6], [36, 22, 6, 4], [28, 36, 8, 4], [56, 12, 7, 5], [12, 14, 6, 4], [8, 36, 6, 3]]:
		_ellipse(slab[0], slab[1], slab[2], slab[3], Terrain.GRANITE, 0.35, [Terrain.SUBALPINE])
	_ellipse(46.0, 18.0, 6.0, 3.0, Terrain.MEADOW, 0.3, [Terrain.SUBALPINE])
	_water(YOSEMITE_CREEK, 2, Terrain.CREEK, 0.5)
	_path(YC_ROAD, 2, Terrain.ROAD)
	_bridge(31, 26, 30, 4)
	for x in range(31, 36):
		for y in range(26, 31):
			if at(x, y) in [Terrain.CREEK, Terrain.SAND, Terrain.BRIDGE]:
				put(x, y, Terrain.BRIDGE)
	fill(40, 31, 52, 34, Terrain.PARKING) # the trailhead lot, south of the road
	# The Ten Lakes trail north from the road, east of the creek; the
	# Yosemite Creek trail south from the lot along the creek.
	_path([Vector2(42, 28), Vector2(41, 22), Vector2(43, 16), Vector2(40, 9), Vector2(41, 3), Vector2(40, -1)], 1, Terrain.TRAIL, 0.3)
	_path([Vector2(40, 34), Vector2(37, 36), Vector2(35, 38), Vector2(35, 41)], 1, Terrain.TRAIL, 0.3)
	_mark_open()
	clear_trees(38, 29, 54, 36)


func _yosemite_creek() -> void:
	_yc_layout()
	start_region("YosemiteCreek", "yosemite_creek", "Yosemite Creek", GEO_YC)
	_root.hub_id = "tuolumne_meadows"
	paint_ground()
	_save_ground_art("ground_yosemite_creek", 1883)
	_info_sign("TenLakesTrailheadSign", foot(44, 30), "Ten Lakes Trailhead",
		"7,500 feet, where the Tioga Road crosses Yosemite Creek. North: Half Moon Meadow, then switchbacks to Ten Lakes Pass (9,668 feet) and down into the Ten Lakes basin, 6.4 miles and 2,200 feet up to the first lake. A wilderness permit is needed to camp.")
	_info_sign("YosemiteCreekSign", foot(29, 25), "Yosemite Creek",
		"This is the creek that leaps off the Valley's rim as Yosemite Falls, 6.8 miles south and 2,600 feet below. By late summer it is a trickle between the boulders, and the falls go quiet.")
	_sign_post("TenLakesPost", "sign_ten_lakes", Vector2(41.5, 26))
	_sign_post("FallsPost", "sign_yosemite_creek", Vector2(38.5, 35))
	for i in 3:
		decor("FoodLocker%d" % i, B + "bear_box.png", foot(53.5 + i, 32), Vector2(14, 6))
	for car: Array in [[43, 34.6, 5], [47, 34.6, 9]]:
		decor("Car%d" % int(car[0]), C + "car_%d.png" % car[2], foot(car[0], car[1]), Vector2(24, 12))
	instance_scene("res://scenes/objects/travel_point.tscn", foot(50, 31), "Travel_Ten_Lakes_Trailhead").set("label", "Ten Lakes Trailhead Parking")
	_river_rocks(YOSEMITE_CREEK, 8)
	for b: Array in [[26, 9], [35, 12], [58, 13], [12, 15], [24, 36], [10, 36]]:
		_prop(_pick("rock_granite"), foot(b[0], b[1]))
	# Roads and trails.
	_drive_on("TiogaRoadWest", tile_pos(-0.5, 28.5), Vector2(12, 48), "Tioga Road", "yosemite_valley", 12, 6.0)
	var west := _exits.get_node("TiogaRoadWest")
	west.set("stop_region", "white_wolf")
	west.set("stop_spawn", "east")
	_drive_on("TiogaRoadEast", tile_pos(71.5, 28.5), Vector2(12, 48), "Tioga Road", "tuolumne_meadows", 18, 10.5)
	var east := _exits.get_node("TiogaRoadEast")
	east.set("stop_region", "tenaya_lake")
	east.set("stop_spawn", "west")
	east.set("closure", "tioga_road")
	_trail_door("TenLakesTrail", foot(40.5, 2), "Trail to Ten Lakes, 6.4 miles", "ten_lakes", "yosemite_creek_trail", 130)
	if ResourceLoader.exists(YOSEMITE_POINT):
		_trail_door("YosemiteCreekTrail", foot(35, 38.5), "Yosemite Creek Trail to Yosemite Falls, 6.8 miles", "yosemite_point", "yosemite_creek_trail", 200)
	else:
		_road_out("YosemiteCreekTrail", tile_pos(35.5, 39.5), Vector2(48, 16), "Yosemite Creek Trail",
			"The trail follows the creek south, 6.8 miles and 2,600 feet down to the brink of Yosemite Falls. Another day: it is a long walk down and a longer one back.")
	marker("arrival", 47, 30.5)
	marker("west", 2, 28.5)
	marker("east", 69, 28.5)
	marker("ten_lakes_trail", 41, 5)
	marker("falls_trail", 36, 36)
	marker("creek", 30, 20)
	place("Yosemite Creek", 32, 18, 10)
	place("Ten Lakes Trailhead", 46, 32, 5, false)
	_dress_high(0.25, 0.6)
	_finish("yosemite_creek", 1.5)


# ================================================================ Ten Lakes

func _tl_layout() -> void:
	init_grid(TL_W, TL_H, Terrain.SUBALPINE)
	rng.seed = 9668
	noise.seed = 9668
	noise.frequency = 0.08
	# Bare granite and whitebark pine above about 9,000 feet: the pass
	# plateau, the basin's walls, Grand Mountain's shoulder (top right), and
	# the rim of the Grand Canyon of the Tuolumne along the top edge.
	for x in w:
		var rim := 3.0 + noise.get_noise_1d(x * 2.0) * 1.5
		fill(x, 0, x, int(rim), Terrain.GRANITE)
		fill(x, 0, x, int(rim * 0.45), Terrain.TALUS)
	for slab: Array in [[PASS.x, PASS.y, 18.0, 12.0], [22.0, 12.0, 16.0, 8.0], [60.0, 22.0, 12.0, 9.0], [92.0, 32.0, 22.0, 16.0],
			[100.0, 8.0, 16.0, 7.0], [56.0, 44.0, 14.0, 8.0], [76.0, 56.0, 9.0, 6.0], [112.0, 56.0, 8.0, 8.0]]:
		_ellipse(slab[0], slab[1], slab[2], slab[3], Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	# Grand Mountain's talus slopes.
	_ellipse(104.0, 5.0, 14.0, 5.0, Terrain.TALUS, 0.3, [Terrain.GRANITE, Terrain.SUBALPINE])
	_ellipse(66.0, 16.0, 6.0, 3.0, Terrain.TALUS, 0.4, [Terrain.GRANITE])
	# Half Moon Meadow, down at the start of the climb.
	_ellipse(16.0, 59.0, 11.0, 5.5, Terrain.MEADOW, 0.3, [Terrain.SUBALPINE])
	_ellipse(15.0, 60.0, 7.0, 3.0, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	# The lakes: the Ten Lakes in their granite basin, east, and the two
	# Grant Lakes down the spur to the south.
	var shore := [Terrain.SUBALPINE, Terrain.GRANITE, Terrain.TALUS, Terrain.MEADOW]
	for l: Array in TL_LAKES + GRANT_LAKES:
		_lake(Vector2(l[0], l[1]), Vector2(l[2], l[3]), shore, 0.5)
	_ellipse(70.0, 34.0, 4.0, 2.0, Terrain.WET_MEADOW, 0.3, [Terrain.SUBALPINE, Terrain.GRANITE])
	# Granite right to the water, sand only in coves.
	for x in w:
		for y in h:
			if at(x, y) == Terrain.SAND and noise.get_noise_2d(x * 4.0, y * 4.0) > 0.0:
				put(x, y, Terrain.GRANITE)
	# The creek out of the lowest lake, and the outlet stream of the Grant
	# Lakes.
	_water([Vector2(86, 52), Vector2(90, 58), Vector2(96, 64), Vector2(100, 71)], 1, Terrain.CREEK, 0.3)
	_water([Vector2(66, 62), Vector2(70, 66), Vector2(72, 71)], 1, Terrain.CREEK, 0.3)
	# The trails: up from Half Moon Meadow by switchbacks to the pass; the
	# Grant Lakes spur south; down east into the basin and along its lakes.
	_path([Vector2(12, 71), Vector2(13, 64), Vector2(18, 58), Vector2(-1, 53)], 1, Terrain.TRAIL, 0.3)
	_path([Vector2(18, 58), Vector2(22, 54), Vector2(16, 50), Vector2(24, 46), Vector2(18, 42), Vector2(26, 38), Vector2(22, 34), PASS], 1, Terrain.TRAIL, 0.3)
	_path([PASS, Vector2(22, 22), Vector2(20, 14), Vector2(19, 8)], 1, Terrain.TRAIL, 0.4) # out to the rim
	_path([PASS, Vector2(34, 36), Vector2(42, 44), Vector2(46, 50), Vector2(50, 50)], 1, Terrain.TRAIL, 0.3)
	_path([PASS, Vector2(40, 27), Vector2(52, 28), Vector2(62, 30), Vector2(69, 31), Vector2(78, 36), Vector2(86, 42), Vector2(86, 44)], 1, Terrain.TRAIL, 0.3)
	_path([Vector2(78, 36), Vector2(90, 36), Vector2(98, 34), Vector2(100, 28), Vector2(97, 27)], 1, Terrain.TRAIL, 0.3)
	_path([Vector2(98, 34), Vector2(103, 35)], 1, Terrain.TRAIL, 0.3)
	_ellipse(72.0, 37.0, 3.5, 1.8, Terrain.CAMP, 0.3, [Terrain.SUBALPINE, Terrain.GRANITE])
	_mark_open()
	clear_trees(PASS.x - 8, PASS.y - 6, PASS.x + 8, PASS.y + 6)
	clear_trees(10, 4, 30, 12)


func _ten_lakes() -> void:
	_tl_layout()
	start_region("TenLakes", "ten_lakes", "Ten Lakes", GEO_TL)
	_root.hub_id = "tuolumne_meadows"
	paint_ground()
	_save_ground_art("ground_ten_lakes", 9668)
	_info_sign("TenLakesPassSign", foot(PASS.x + 2, PASS.y + 2), "Ten Lakes Pass",
		"9,668 feet, a broad plateau of granite and whitebark pine. Ahead, east, the trail drops into the Ten Lakes basin; the spur south goes down 1.2 miles to the two Grant Lakes. Walk north to the edge for the canyon.")
	_sign_post("PassJunction", "sign_pass", PASS + Vector2(-2, 1))
	_info_sign("CanyonRimSign", foot(20, 10), "Grand Canyon of the Tuolumne",
		"From the north edge of the pass, the ground falls away 4,000 feet to the Tuolumne River, roaring down its Grand Canyon from Tuolumne Meadows to Pate Valley and Hetch Hetchy. Far to the northeast, the peaks of the park's northern wilderness.")
	_info_sign("HalfMoonMeadowSign", foot(22, 60), "Half Moon Meadow",
		"A long meadow on the way up, where the climb to the pass begins in earnest: switchbacks for most of the next 1,500 feet. Stop and fill your water here.")
	_info_sign("TenLakesSign", foot(74, 39), "Ten Lakes",
		"Some 9,400 feet up, a staircase of lakes in a granite bowl under Grand Mountain, each a step lower than the last as the basin falls northeast toward the canyon. Brook and rainbow trout in the bigger lakes; mosquitoes in July.")
	_info_sign("GrantLakesSign", foot(48, 49), "Grant Lakes",
		"Two lakes in their own granite basin south of the pass, quieter than the Ten Lakes and a little warmer for a swim.")
	_info_sign("GrandMountainSign", foot(98, 14), "Grand Mountain",
		"About 9,450 feet, the rounded granite peak over the basin's north side, with the canyon on its far flank.")
	var camp := instance_scene("res://scenes/objects/backcountry_camp.tscn", foot(72, 37), "TenLakesCamp")
	camp.set("wake_spot", "camp")
	camp.set("place_name", "Ten Lakes")
	_info_sign("TenLakesCampSign", foot(68, 39), "Backpackers' camp",
		"Camp on bare ground at least 100 feet from the water, one night with a wilderness permit, and keep your food in a bear canister: there are no lockers up here.")
	for i in TL_LAKES.size():
		var l: Array = TL_LAKES[i]
		_fish_water("TenLakesWater%d" % i, Vector2(l[0], l[1] + 1.0), Vector2(l[2] * 24.0, l[3] * 20.0), "Ten Lakes")
	for i in GRANT_LAKES.size():
		var l: Array = GRANT_LAKES[i]
		_fish_water("GrantLakesWater%d" % i, Vector2(l[0], l[1] + 1.0), Vector2(l[2] * 24.0, l[3] * 20.0), "Grant Lakes")
	for b: Array in [[20, 30], [32, 26], [28, 20], [16, 10], [24, 8], [58, 20], [64, 26], [92, 28], [106, 30], [88, 22],
			[54, 46], [60, 42], [78, 54], [110, 50], [100, 46], [40, 30], [112, 20]]:
		_prop(_pick("rock_granite"), foot(b[0], b[1]))
	# The trails out: down to the Tioga Road at Yosemite Creek, and west to
	# White Wolf.
	_trail_door("YosemiteCreekTrail", foot(12, 68.5), "Trail to the Tioga Road at Yosemite Creek, 6.4 miles", "yosemite_creek", "ten_lakes_trail", 130, "tioga_road")
	_trail_door("WhiteWolfTrail", foot(1, 53), "Trail to White Wolf, 9.5 miles", "white_wolf", "ten_lakes_trail", 190, "tioga_road")
	marker("arrival", 16, 56)
	marker("yosemite_creek_trail", 14, 64)
	marker("white_wolf_trail", 5, 54)
	marker("half_moon_meadow", 16, 58)
	marker("pass", PASS.x, PASS.y + 3)
	marker("overlook", 19, 10)
	marker("camp", 72, 38)
	marker("lakes", 80, 37)
	marker("grant_lakes", 52, 50)
	place("Ten Lakes", 88, 36, 26)
	place("Ten Lakes Pass", PASS.x, PASS.y, 8)
	place("Grant Lakes", 56, 56, 10)
	place("Half Moon Meadow", 16, 59, 8)
	_map_label("Grand Mountain", 104, 2)
	_map_label("Grand Canyon of the Tuolumne", 30, 1)
	_dress_high(0.28, 0.45)
	_finish("ten_lakes", 1.5)
