extends "res://tools/hubs/build_outer_hub.gd"
## Builds Crane Flat and its two groves of giant sequoias, the Tuolumne Grove
## and the Merced Grove, laid out like the real ones and squeezed so they can
## be walked. Run tools/hubs/rebuild_crane_flat.sh, which runs this:
##
##   godot --headless --path . res://tools/hubs/build_crane_flat.tscn
##   ONLY=tuolumne_grove godot --headless --path . res://tools/hubs/build_crane_flat.tscn
##
## and then moves the scenes and the art onto the game's 32px grid. It
## rewrites scenes/regions/crane_flat.tscn, tuolumne_grove.tscn and
## merced_grove.tscn, their painted grounds, and the art in
## assets/sprites/crane_flat/ (crane_flat_art.gd). Put story NPCs in
## scenes/story/content/<region>.tscn, not in the region scenes, so a
## rebuild keeps them.
##
## Crane Flat (6,200 ft), north at the top. Big Oak Flat Road comes in from
## the west edge (from the Big Oak Flat Entrance, where Evergreen Road turns
## off for Hetch Hetchy) to the junction, then bends away southeast and down
## off the bottom edge to the Valley. At the junction the Tioga Road leaves
## north, then curves east along the top of the map and off the east edge
## for the high country. In the wedge east of the junction between the two
## roads, the Crane Flat store and gas station. The meadow runs north along
## the first half mile of the Tioga Road, mostly east of it. A little way up
## the Tioga Road on its west side is the Tuolumne Grove lot, where the
## closed Old Big Oak Flat Road goes down north off the top edge into the
## grove (a seam). Opposite, east of the road, the NatureBridge campus.
## West of the junction, the campground south of Big Oak Flat Road, and the
## lookout road leaving its north side and climbing northwest to the fire
## lookout and the helibase on their hilltop (6,645 ft). At the far west, the
## Merced Grove lot on the south side of Big Oak Flat Road, where the old
## Coulterville Road goes down south off the bottom edge into the grove (a
## seam). The forest is white and red fir, sugar pine, incense cedar and
## Jeffrey pine, with lodgepoles round the meadow.
##
## The groves lie downhill of their lots: walk in, and climb back out.

const CraneFlatArt = preload("res://tools/hubs/crane_flat_art.gd")
const CF := "res://assets/sprites/crane_flat/"
const EP := "res://assets/sprites/el_portal/"
const WWS := "res://assets/sprites/wawona/"
const GEO_CRANE_FLAT := Vector2(-119.7987, 37.7536)
const GEO_TUOLUMNE_GROVE := Vector2(-119.8072, 37.7591)
const GEO_MERCED_GROVE := Vector2(-119.8378, 37.7474)

## The Tioga Road's drive out of the east edge: to Tuolumne Meadows, with its
## first stop (the White Wolf thread moves this to "white_wolf"/"west").
const TIOGA_STOP_REGION := "tenaya_lake"
const TIOGA_STOP_SPAWN := "west"
const TIOGA_MINUTES := 55
const TIOGA_MILES := 30.0

## Crane Flat, in tiles (16px).
const CW := 120
const CH := 64
const JUNCTION := Vector2(64, 40)
const BOF_WEST := [Vector2(-1, 42), Vector2(10, 42), Vector2(24, 43), Vector2(40, 41), Vector2(52, 40), Vector2(64, 40)]
const BOF_DOWN := [Vector2(64, 40), Vector2(70, 45), Vector2(76, 51), Vector2(81, 57), Vector2(82, 65)]
const TIOGA := [Vector2(64, 40), Vector2(65, 32), Vector2(66, 24), Vector2(69, 16), Vector2(76, 11), Vector2(90, 10), Vector2(104, 10), Vector2(121, 10)]
const LOOKOUT_ROAD := [Vector2(42, 41), Vector2(41, 35), Vector2(36, 28), Vector2(30, 22), Vector2(24, 17), Vector2(20, 14)]
## The lookout's hilltop clearing.
const HILL := Vector2(19, 11)
## Where the old roads leave the map for the groves.
const TUOLUMNE_TRAIL_X := 56
const MERCED_TRAIL_X := 10

## The groves, in tiles.
const GW := 84
const GH := 60
## Where each grove's old road comes in from Crane Flat.
const GROVE_ROAD_X := 42


func _ready() -> void:
	print("== Crane Flat art")
	CraneFlatArt.new().save_all()
	load_flora()
	import_assets()
	var builds := {"crane_flat": _crane_flat, "tuolumne_grove": _tuolumne_grove, "merced_grove": _merced_grove}
	var only := OS.get_environment("ONLY").split(",", false)
	for id: String in builds:
		if only.is_empty() or id in only:
			print("== ", id)
			(builds[id] as Callable).call()
	print("Done")
	get_tree().quit()


## The trees of the forest at 6,000 feet and a little above.
const FIR_TABLE := [["tree_white_fir", 4.0], ["tree_sugar_pine", 2.0], ["tree_incense_cedar", 1.6], ["tree_ponderosa", 1.2],
	["tree_lodgepole", 0.6], ["tree_snag", 0.2]]
## The forest round the groves, lower and wetter: the sequoias stand among them.
const GROVE_TABLE := [["tree_white_fir", 3.0], ["tree_sugar_pine", 2.2], ["tree_incense_cedar", 2.4], ["tree_ponderosa", 1.2],
	["tree_dogwood", 1.4], ["tree_snag", 0.15]]


# ================================================================ Crane Flat

func _crane_flat_layout() -> void:
	_begin(CW, CH, 1961)
	# The lookout's hill: red fir and granite, bare on top.
	_ellipse(HILL.x + 2, HILL.y + 2, 18.0, 12.0, Terrain.FIR, 0.3)
	_ellipse(HILL.x, HILL.y, 6.0, 4.0, Terrain.GRANITE, 0.3, [Terrain.FIR])
	# The meadow, north along the Tioga Road and mostly east of it, with a
	# wet heart of corn lilies and a smaller opening west of the road.
	_ellipse(84.0, 25.0, 15.0, 8.0, Terrain.MEADOW, 0.3)
	_ellipse(79.0, 22.0, 6.0, 3.0, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	_ellipse(91.0, 29.0, 4.0, 2.0, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	_ellipse(58.0, 33.0, 5.0, 2.5, Terrain.MEADOW, 0.3)
	# The roads.
	_path(BOF_WEST, 2, Terrain.ROAD)
	_path(BOF_DOWN, 2, Terrain.ROAD)
	_path(TIOGA, 2, Terrain.ROAD)
	_path(LOOKOUT_ROAD, 1, Terrain.TRAIL, 0.2)
	# The store and its pumps, in the wedge east of the junction.
	fill(67, 40, 86, 43, Terrain.PARKING)
	# The helibase's pad on the hilltop, beside the lookout.
	fill(HILL.x + 5, HILL.y - 1, HILL.x + 11, HILL.y + 2, Terrain.PAVED)
	# The campground: loops of dirt road in the trees south of the road.
	_path([Vector2(46, 42), Vector2(46, 47), Vector2(40, 50), Vector2(34, 54), Vector2(40, 58), Vector2(48, 56), Vector2(52, 51), Vector2(46, 47)],
		1, Terrain.CAMP, 0.1)
	for site: Vector2 in _cf_campsites():
		_ellipse(site.x, site.y, 1.6, 1.0, Terrain.CAMP, 0.1)
	# The Tuolumne Grove lot on the west side of the Tioga Road, and the old
	# road down north off the top edge.
	fill(57, 15, 64, 18, Terrain.PARKING)
	_path([Vector2(58, 15), Vector2(57, 9), Vector2(TUOLUMNE_TRAIL_X, 4), Vector2(TUOLUMNE_TRAIL_X, -1)], 2, Terrain.TRAIL, 0.2)
	# The NatureBridge campus, east of the Tioga Road near the lot.
	_ellipse(76.0, 16.0, 4.5, 2.0, Terrain.CAMP, 0.2, [Terrain.FOREST])
	_path([Vector2(68, 16), Vector2(72, 16)], 1, Terrain.TRAIL)
	# The Merced Grove lot on the south side of the road, far west, and the
	# old Coulterville Road down south off the bottom edge.
	fill(6, 44, 14, 46, Terrain.PARKING)
	_path([Vector2(MERCED_TRAIL_X, 46), Vector2(11, 52), Vector2(9, 58), Vector2(MERCED_TRAIL_X, 65)], 2, Terrain.TRAIL, 0.2)
	_mark_open()
	clear_trees(66, 32, 88, 44) # the store
	clear_trees(HILL.x - 5, HILL.y - 4, HILL.x + 12, HILL.y + 4) # the hilltop
	clear_trees(70, 13, 82, 19) # the campus


func _cf_campsites() -> Array[Vector2]:
	return [Vector2(42, 49), Vector2(37, 52), Vector2(36, 56), Vector2(42, 57), Vector2(49, 54), Vector2(50, 49)]


func _crane_flat() -> void:
	_crane_flat_layout()
	start_region("CraneFlat", "crane_flat", "Crane Flat", GEO_CRANE_FLAT)
	paint_ground()
	_save_ground_art("ground_crane_flat", 1961)
	_place_store()
	_place_lookout()
	_place_campground()
	_place_trailheads()
	_place_crane_flat_signs()
	_place_crane_flat_roads()
	_place_crane_flat_markers()
	_dress_crane_flat()
	_finish("crane_flat", 2.0)


func _place_store() -> void:
	_lit("CraneFlatStore", CF, "store", 78, 38, "Crane Flat Store",
		"Groceries, firewood, ice and camping supplies. There is no gas in Yosemite Valley: this is the nearest station to it, and its pumps take a card all night.")
	for i in 3:
		decor("GasPump%d" % i, EP + "gas_pump.png", foot(73 + i * 3, 40.6), Vector2(8, 4))
	for c: Array in [[71, 43, 4], [83, 43, 9], [86, 42, 1]]:
		decor("Car%d" % c[0], C + "car_%d.png" % c[2], foot(c[0], c[1]), Vector2(24, 12))
	decor("StoreBearBox", B + "bear_box.png", foot(84.5, 38.6), Vector2(14, 4))


func _place_lookout() -> void:
	_lit("CraneFlatLookout", CF, "lookout", HILL.x - 1, int(HILL.y) + 1, "Crane Flat Fire Lookout",
		"Built by the Park Service in 1931, a two-story lookout with windows all round. For decades a lookout lived up here all summer, watching for smoke. Fire crews still use the hilltop.")
	decor("Helicopter", CF + "helicopter.png", foot(HILL.x + 8, HILL.y + 1), Vector2(40, 6))
	decor("Windsock", CF + "windsock.png", foot(HILL.x + 13, HILL.y - 2), Vector2(4, 3))
	_info_sign("HelibaseSign", foot(HILL.x + 3, HILL.y + 4), "Crane Flat Helibase",
		"Home of Yosemite's helitack crew. Their helicopter flies firefighters to new fires and carries rescuers into the backcountry.")
	_info_sign("LookoutRoadSign", foot(43.5, 39), "Lookout Road",
		"A narrow road climbs a mile and a half to the Crane Flat Fire Lookout, at 6,645 feet. From its catwalk you can see west to the foothills and east to the Clark Range.")


func _place_campground() -> void:
	_info_sign("CampgroundSign", foot(47.5, 42.5), "Crane Flat Campground",
		"Loops of campsites in the firs south of the road. Store every scrap of food in the bear lockers, day and night.")
	var sites := _cf_campsites()
	for i in sites.size():
		var s: Vector2 = sites[i]
		decor("Tent%d" % i, B + "camp4_tent_dome_%d.png" % (i % 4), foot(s.x - 1.0, s.y - 0.5), Vector2(24, 6))
		decor("CampTable%d" % i, CF + "picnic_table.png", foot(s.x + 1.2, s.y + 0.6), Vector2(28, 6))
		decor("CampBearBox%d" % i, B + "bear_box.png", foot(s.x + 2.6, s.y - 0.6), Vector2(14, 4))
		decor("FireRing%d" % i, B + "camp4_fire_ring_cold.png", foot(s.x - 0.4, s.y + 1.2))


func _place_trailheads() -> void:
	_lit("TuolumneGroveToilet", CF, "vault_toilet", 62.5, 14, "Vault Toilet", "A vault toilet at the trailhead.")
	_info_sign("TuolumneGroveSign", foot(59.5, 14), "Tuolumne Grove",
		"About two dozen giant sequoias, a mile down the old Big Oak Flat Road. It's 500 feet down to the grove, and every one of them back up again.")
	_lit("CampusHall", CF, "campus_hall", 76, 15, "NatureBridge Crane Flat Campus",
		"School groups stay here for a week of field science in the forest. The buildings began as a camp for crews fighting white pine blister rust on the sugar pines.")
	_lit("CampusCabin", CF, "campus_cabin", 82, 18, "Campus Cabin", "Bunks for the students and their teachers.")
	_lit("MercedGroveToilet", CF, "vault_toilet", 14.5, 44, "Vault Toilet", "A vault toilet at the trailhead.")
	_info_sign("MercedGroveSign", foot(7.5, 46.5), "Merced Grove",
		"The smallest and quietest of Yosemite's three groves: about twenty sequoias, a mile and a half down the old Coulterville Road. The walk back up is the hard part.")


func _place_crane_flat_signs() -> void:
	_info_sign("CraneFlatSign", foot(76, 28), "Crane Flat",
		"A meadow at about 6,200 feet, named in the 1850s for the cranes, probably sandhill cranes, that stopped here. Bears graze it in spring, great gray owls hunt it at dusk, and in winter it's a place to ski and snowshoe.")
	_info_sign("TiogaRoadSign", foot(68, 34), "Tioga Road",
		"Highway 120 east: across the high country to Tuolumne Meadows, then over Tioga Pass at nearly 10,000 feet. Snow closes it past the Tuolumne Grove from about November until late May or June.")
	_info_sign("BigOakFlatWestSign", foot(18, 41), "Big Oak Flat Road",
		"Highway 120 goes on west past the Big Oak Flat Entrance, out of the park to Groveland and the gold country. Just inside the entrance, Evergreen Road turns north for Hetch Hetchy.")
	_info_sign("ValleySign", foot(73.5, 47), "Big Oak Flat Road",
		"Down to Yosemite Valley, 16 miles, through three tunnels in the canyon wall.")


func _place_crane_flat_roads() -> void:
	_long_road("BigOakFlatRoadDown", tile_pos(82.5, CH - 0.5), Vector2(48, 12), "Big Oak Flat Road", "big_oak_flat_junction", "north", 20, 9.2)
	# West toward the Big Oak Flat Entrance, where Evergreen Road turns off
	# north to Hetch Hetchy (build_hetch_hetchy.gd).
	_long_road("BigOakFlatRoadWest", tile_pos(-0.5, 42.5), Vector2(12, 48), "Evergreen Road and Hetch Hetchy Road", "hetch_hetchy", "road_in", 35, 16.0)
	# The Tioga Road east: the drive to Tuolumne (its closure and lock hold
	# as on the map), with its first stop on the way.
	_drive_on("TiogaRoad", tile_pos(CW - 0.5, 10.5), Vector2(12, 48), "Tioga Road", "tuolumne_meadows", TIOGA_MINUTES, TIOGA_MILES)
	_exits.get_node("TiogaRoad").set("stop_region", TIOGA_STOP_REGION)
	_exits.get_node("TiogaRoad").set("stop_spawn", TIOGA_STOP_SPAWN)
	# The old roads down into the groves: seams.
	region_exit("OldBigOakFlatRoad", tile_pos(TUOLUMNE_TRAIL_X + 0.5, -0.5), Vector2(64, 16), "Old Big Oak Flat Road, to the Tuolumne Grove",
		"tuolumne_grove", "crane_flat")
	region_exit("CoultervilleRoad", tile_pos(MERCED_TRAIL_X + 0.5, CH - 0.5), Vector2(64, 16), "Old Coulterville Road, to the Merced Grove",
		"merced_grove", "crane_flat")


func _place_crane_flat_markers() -> void:
	marker("arrival", 68, 42.5)
	marker("store", 78, 40)
	marker("south", 82.5, CH - 2)
	marker("east", CW - 3, 10.5)
	# (beside the road, not on it: within 200 px of the way back, but walking
	# on west after arriving from Hetch Hetchy doesn't carry you back out)
	marker("west", 4.5, 40)
	marker("meadow", 84, 25)
	marker("lookout", HILL.x + 2, HILL.y + 3)
	marker("campground", 42, 52)
	marker("tuolumne_grove", TUOLUMNE_TRAIL_X + 0.5, 2.5)
	marker("tuolumne_grove_trailhead", 60.5, 17)
	marker("merced_grove", MERCED_TRAIL_X + 0.5, CH - 2.5)
	marker("merced_grove_trailhead", 9.5, 45)
	marker("woods", 100, 46)
	place("Crane Flat", 82, 26, 14)
	place("Crane Flat Fire Lookout", HILL.x + 2, HILL.y + 1, 9)
	place("Crane Flat Campground", 43, 53, 8, false)
	place("Crane Flat Store", 78, 40, 6, false)
	place("Tuolumne Grove Trailhead", 60, 16, 4, false)
	place("Merced Grove Trailhead", 10, 45, 4, false)


func _dress_crane_flat() -> void:
	_reserve_entities(1, 3)
	var all := Rect2i(0, 0, w, h)
	_fringe_trees([Terrain.FOREST], 3, 0.7, FIR_TABLE, 2, 22.0)
	_fringe_trees([Terrain.FIR], 3, 0.66, [["tree_white_fir", 3.0], ["tree_sugar_pine", 1.0], ["tree_ponderosa", 1.0], ["tree_snag", 0.2]], 2, 24.0)
	_fringe_trees([Terrain.MEADOW, Terrain.WET_MEADOW], 8, 0.2, [["tree_lodgepole", 3.0], ["tree_white_fir", 0.6]], 3, 60.0)
	_fringe_trees([Terrain.CAMP], 4, 0.25, [["tree_white_fir", 2.0], ["tree_sugar_pine", 1.0]], 1, 40.0)
	_scatter_decor("plant_wildflowers", [Terrain.MEADOW], 60, all, 1)
	_scatter_decor("plant_lupine", [Terrain.MEADOW], 16, all, 1)
	_scatter_decor("plant_tall_grass", [Terrain.MEADOW, Terrain.WET_MEADOW], 40, all, 1)
	_scatter_decor("plant_cornlily", [Terrain.WET_MEADOW], 16, all, 0)
	_scatter_decor("plant_fern", [Terrain.FOREST], 50, all, 1)
	_scatter_decor("plant_bracken", [Terrain.FOREST, Terrain.FIR], 30, all, 1)
	_scatter_decor("plant_shrub", [Terrain.FOREST, Terrain.FIR], 30, all, 2)
	_scatter_decor("plant_manzanita", [Terrain.GRANITE, Terrain.FIR], 14, all, 1)
	_scatter_decor("rock_granite", [Terrain.GRANITE], 12, all, 1)
	_scatter_decor("rock_granite", [Terrain.FOREST, Terrain.FIR], 14, all, 2)
	_scatter_decor("plant_mushrooms", [Terrain.FOREST], 8, all, 2)
	_scatter_decor("log_fallen", [Terrain.FOREST, Terrain.FIR], 12, all, 2)
	_scatter_decor("log_stump", [Terrain.FOREST], 6, all, 2)


# ================================================================ the groves

## A grove's old road: in from the edge facing Crane Flat, down through the
## forest to the trees.
func _grove_begin(seed_value: int) -> void:
	_begin(GW, GH, seed_value)


## Scatters [param n] more giant sequoias through [param zone], clear of the
## paths and of each other and of [param keep_out].
func _giants(zone: Rect2i, n: int, placed: Array[Vector2], keep_out: Array[Rect2]) -> void:
	var tries := 0
	var count := 0
	while count < n and tries < 800:
		tries += 1
		var p := Vector2(rng.randi_range(zone.position.x, zone.end.x), rng.randi_range(zone.position.y, zone.end.y))
		var t := Vector2i(p)
		if t.x < 2 or t.y < 6 or t.x > w - 3 or t.y > h - 2:
			continue
		if at(t.x, t.y) != Terrain.FOREST or no_trees[t.y * w + t.x] or _any_kind(t.x, t.y, [Terrain.TRAIL, Terrain.ROAD, Terrain.PAVED], 2):
			continue
		if placed.any(func(g: Vector2) -> bool: return g.distance_to(p) < 6.0) or keep_out.any(func(r: Rect2) -> bool: return r.has_point(p)):
			continue
		placed.append(p)
		_prop("tree_sequoia_giant_" + "abc"[rng.randi() % 3], foot(p.x, p.y), "Sequoia%d" % placed.size())
		count += 1


func _dress_grove() -> void:
	_reserve_entities(1, 3)
	var all := Rect2i(0, 0, w, h)
	_fringe_trees([Terrain.FOREST], 3, 0.6, GROVE_TABLE, 2, 24.0)
	_fringe_trees([Terrain.WET_MEADOW], 6, 0.3, [["tree_dogwood", 2.0], ["tree_alder", 1.0]], 1, 40.0)
	_scatter_decor("plant_fern", [Terrain.FOREST], 80, all, 1)
	_scatter_decor("plant_bracken", [Terrain.FOREST], 40, all, 1)
	_scatter_decor("plant_shrub", [Terrain.FOREST], 30, all, 2)
	_scatter_decor("plant_mushrooms", [Terrain.FOREST], 10, all, 2)
	_scatter_decor("plant_cornlily", [Terrain.WET_MEADOW], 8, all, 0)
	_scatter_decor("rock_mossy", [Terrain.FOREST], 12, all, 2)
	_scatter_decor("log_fallen", [Terrain.FOREST], 12, all, 2)
	_scatter_decor("log_stump", [Terrain.FOREST], 6, all, 2)


## A split-rail fence round a big tree's roots, with a gap on the path side.
func _root_fence(node_name: String, cx: float, base_y: float, half: int) -> void:
	for x in range(int(cx) - half, int(cx) + half + 1, 2):
		if absf(x - cx) < 1.5:
			continue
		decor("%sFence%d" % [node_name, x], WWS + "fence_h.png", foot(x, base_y + 1.5), Vector2(32, 4))


# ---------------------------------------------------------------- Tuolumne Grove

## The Tuolumne Grove (5,600 ft). North at the top: the Old Big Oak Flat
## Road comes down from the Crane Flat lot at the bottom edge, winding
## north and down through the firs, past Big Red at the grove's edge, and
## straight through the Dead Giant, a dead sequoia stump tunneled in 1878.
## A half-mile nature trail loops among the giants west of the road, past a
## fallen sequoia with its roots in the air and the picnic tables. The road
## goes on north off the top edge, five miles down to Hodgdon Meadow (closed).
const TG_ROAD := [Vector2(GROVE_ROAD_X, GH + 1), Vector2(GROVE_ROAD_X, 52), Vector2(46, 46), Vector2(44, 40), Vector2(40, 34),
	Vector2(41, 26), Vector2(43, 18), Vector2(46, 10), Vector2(48, 4), Vector2(48, -1)]
const DEAD_GIANT := Vector2(41, 26)
const TG_LOOP := [Vector2(40, 33), Vector2(33, 32), Vector2(26, 28), Vector2(22, 21), Vector2(25, 14), Vector2(32, 11), Vector2(39, 13),
	Vector2(43, 18)]


func _tuolumne_grove_layout() -> void:
	_grove_begin(1878)
	# A wet swale where a creek seeps through the grove.
	_ellipse(30.0, 20.0, 5.0, 3.0, Terrain.WET_MEADOW, 0.3)
	_path(TG_ROAD, 2, Terrain.TRAIL, 0.15)
	_path(TG_LOOP, 1, Terrain.TRAIL, 0.2)
	# The picnic ground beside the road where the loop begins.
	_ellipse(48.0, 33.0, 3.0, 2.0, Terrain.CAMP, 0.2)
	_mark_open()
	clear_trees(36, 22, 46, 30) # in front of the Dead Giant
	clear_trees(44, 30, 52, 36) # the picnic ground


func _tuolumne_grove() -> void:
	_tuolumne_grove_layout()
	start_region("TuolumneGrove", "tuolumne_grove", "Tuolumne Grove", GEO_TUOLUMNE_GROVE)
	paint_ground()
	_save_ground_art("ground_tuolumne_grove", 1878)
	# The Dead Giant, with the road through it: solid either side.
	var half := CraneFlatArt.TUNNEL.x / 2.0
	_solid("DeadGiant", CF + "dead_giant.png", foot(DEAD_GIANT.x + 0.5, DEAD_GIANT.y), [Rect2(-half - 16, -10, 16, 10), Rect2(half, -10, 16, 10)])
	_info_sign("DeadGiantSign", foot(DEAD_GIANT.x + 4, DEAD_GIANT.y + 1), "The Dead Giant",
		"This sequoia was already dead when a tunnel was cut through its stump in 1878, so stagecoaches on the Big Oak Flat Road could drive through. It was the first tunnel tree in Yosemite. Today you walk through it.")
	var placed: Array[Vector2] = [DEAD_GIANT]
	# Big Red, by the road where the grove begins.
	_prop("tree_sequoia_giant_a", foot(38, 40), "BigRed")
	placed.append(Vector2(38, 40))
	_info_sign("BigRedSign", foot(41.5, 41.5), "Big Red",
		"The first giant you meet, beside the old road. Its bark is up to two feet thick, spongy and full of tannin, so fire, rot and insects hardly touch it.")
	_prop("tree_fallen_monarch", foot(30, 24), "FallenGiant")
	_info_sign("FallenGiantSign", foot(24, 25), "A Fallen Giant",
		"A sequoia's roots go down only a few feet but spread more than a hundred feet wide. When this one fell, it pulled up a plate of earth taller than you.")
	_info_sign("ConesSign", foot(26, 16), "Cones and Fire",
		"A sequoia's cones are the size of a hen's egg, and stay green and shut on the branches for up to twenty years. A fire's heat dries them, and they rain seeds like oat flakes onto the bare, burned ground, where seedlings grow best. Douglas squirrels cut cones too.")
	_info_sign("GroveSign", foot(46, 47), "Tuolumne Grove",
		"About two dozen mature giant sequoias. Joseph Walker's party, crossing the Sierra in 1833, probably passed this grove or the Merced Grove: the first big trees any outsider wrote about.")
	_info_sign("OldRoadSign", foot(GROVE_ROAD_X + 3, GH - 5), "Old Big Oak Flat Road",
		"A toll wagon road that reached the Valley floor in July 1874. Cars drove this stretch, one way downhill, until 1993. Now it's for walking: about a mile down to the grove, and 500 feet to climb back.")
	for i in 3:
		decor("PicnicTable%d" % i, CF + "picnic_table.png", foot(46.5 + i * 2.2, 32.5 + (i % 2) * 1.4), Vector2(28, 6))
	_root_fence("BigRed", 38, 40, 4)
	# The rest of the grove, west of the road and round the loop, and a few east.
	_giants(Rect2i(18, 8, 36, 30), 16, placed, [Rect2(24, 22, 12, 4), Rect2(36, 22, 10, 8), Rect2(44, 30, 8, 6)])
	_giants(Rect2i(50, 10, 14, 26), 4, placed, [])
	region_exit("ToCraneFlat", tile_pos(GROVE_ROAD_X + 0.5, GH - 0.5), Vector2(64, 16), "Old Big Oak Flat Road, up to Crane Flat",
		"crane_flat", "tuolumne_grove")
	_road_out("ToHodgdonMeadow", tile_pos(48.5, -0.5), Vector2(64, 16), "Old Big Oak Flat Road",
		"The old road goes on down five miles to Hodgdon Meadow, near the Big Oak Flat Entrance. It's closed to cars, and a long walk back up.")
	marker("arrival", GROVE_ROAD_X + 0.5, GH - 3)
	marker("crane_flat", GROVE_ROAD_X + 0.5, GH - 2.5)
	marker("dead_giant", DEAD_GIANT.x + 0.5, DEAD_GIANT.y + 2)
	marker("big_red", 41, 42)
	marker("loop", 27, 14)
	marker("picnic", 48, 34)
	marker("woods", 66, 44)
	place("Tuolumne Grove", 36, 24, 18)
	place("The Dead Giant", DEAD_GIANT.x, DEAD_GIANT.y, 3, false)
	_dress_grove()
	_finish("tuolumne_grove", 2.0)


# ---------------------------------------------------------------- Merced Grove

## The Merced Grove (5,500 ft), the smallest and quietest of the three. The
## old Coulterville Road comes in from the Crane Flat lot at the top edge:
## nearly level for a while, then past the gate where the left fork goes
## steadily down south into the grove, the first giants crowded right beside
## the road, and the log ranger station of 1935 in a clearing among them.
## The road goes on south off the bottom edge, toward Foresta (closed).
const MG_ROAD := [Vector2(GROVE_ROAD_X, -1), Vector2(GROVE_ROAD_X, 6), Vector2(48, 12), Vector2(52, 18), Vector2(48, 26), Vector2(42, 32),
	Vector2(38, 40), Vector2(40, 48), Vector2(44, GH + 1)]
## The right fork at the gate, along the ridge and off the east edge.
const MG_FORK := [Vector2(52, 18), Vector2(64, 20), Vector2(76, 19), Vector2(GW + 1, 20)]
const CABIN := Vector2(30, 44)


func _merced_grove_layout() -> void:
	_grove_begin(1935)
	_ellipse(CABIN.x, CABIN.y - 1.0, 7.0, 4.0, Terrain.MEADOW, 0.3)
	_ellipse(58.0, 46.0, 5.0, 3.0, Terrain.WET_MEADOW, 0.3)
	_path(MG_ROAD, 2, Terrain.TRAIL, 0.15)
	_path(MG_FORK, 1, Terrain.TRAIL, 0.15)
	_path([Vector2(39, 42), Vector2(CABIN.x + 3, CABIN.y + 1)], 1, Terrain.TRAIL, 0.1)
	_mark_open()
	clear_trees(int(CABIN.x) - 6, int(CABIN.y) - 5, int(CABIN.x) + 6, int(CABIN.y) + 3)


func _merced_grove() -> void:
	_merced_grove_layout()
	start_region("MercedGrove", "merced_grove", "Merced Grove", GEO_MERCED_GROVE)
	paint_ground()
	_save_ground_art("ground_merced_grove", 1935)
	_lit("MercedGroveRangerStation", CF, "ranger_cabin", CABIN.x, int(CABIN.y), "Merced Grove Ranger Station",
		"A log cabin the Park Service built in 1935 beside the Coulterville Road, where rangers once checked the cars coming in. Later superintendents kept it as a quiet summer retreat. It's locked now, and on the National Register of Historic Places.")
	decor("Gate", CF + "gate.png", foot(54.5, 17.5), Vector2(4, 3))
	_info_sign("GateSign", foot(50, 15), "The Fork",
		"Left, the old road goes down into the Merced Grove. Right, it follows the ridge on toward Foresta.")
	_info_sign("CoultervilleSign", foot(GROVE_ROAD_X + 3, 4), "Old Coulterville Road",
		"The first wagon road into Yosemite Valley, opened June 17, 1874, a month ahead of the Big Oak Flat Road. Its builders ran it through this grove. A mile and a half down to the trees, and 500 feet back up.")
	_info_sign("MercedGroveSign", foot(44, 36), "Merced Grove",
		"About twenty giant sequoias, the smallest of Yosemite's three groves. It isn't on the Merced River, but on a ridge above its canyon. Sequoias grow naturally only in about seventy-five groves, all on the Sierra's western slope.")
	# The first cluster: six giants crowded beside the road.
	var placed: Array[Vector2] = []
	for p: Vector2 in [Vector2(34, 36), Vector2(36, 31), Vector2(46, 38), Vector2(47, 31), Vector2(32, 26), Vector2(45, 44)]:
		placed.append(p)
		_prop("tree_sequoia_giant_" + "abc"[placed.size() % 3], foot(p.x, p.y), "Cluster%d" % placed.size())
	_info_sign("ClusterSign", foot(40.5, 37), "Six Together",
		"The grove begins with these six, so close beside the road their trunks almost touch it. Sequoias are the biggest trees on Earth by volume, though not the tallest or the oldest.")
	_giants(Rect2i(14, 26, 54, 30), 12, placed, [Rect2(CABIN.x - 7, CABIN.y - 6, 14, 9)])
	placed.append(CABIN)
	region_exit("ToCraneFlat", tile_pos(GROVE_ROAD_X + 0.5, -0.5), Vector2(64, 16), "Old Coulterville Road, up to Crane Flat",
		"crane_flat", "merced_grove")
	_road_out("ToForestaFork", tile_pos(GW - 0.5, 20.5), Vector2(12, 48), "Old Coulterville Road",
		"The old road follows the ridge on toward Foresta. It's closed to cars and a long way round.")
	_road_out("ToForesta", tile_pos(44.5, GH - 0.5), Vector2(64, 16), "Old Coulterville Road",
		"The old road goes on down out of the grove toward Foresta and the Merced canyon. It's closed to cars, and a long walk back up.")
	marker("arrival", GROVE_ROAD_X + 0.5, 2.5)
	marker("crane_flat", GROVE_ROAD_X + 0.5, 2)
	marker("ranger_station", CABIN.x + 3, CABIN.y + 1.5)
	marker("cluster", 40, 36)
	marker("fork", 50, 18)
	marker("woods", 68, 38)
	place("Merced Grove", 40, 36, 18)
	place("Merced Grove Ranger Station", CABIN.x, CABIN.y, 4, false)
	_dress_grove()
	_finish("merced_grove", 2.0)
