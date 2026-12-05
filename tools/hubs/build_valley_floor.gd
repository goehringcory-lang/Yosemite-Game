extends AhwahneeStyle
## Builds the Valley floor between the hand-made areas, in the Ahwahnee look:
## four small areas of their own (El Capitan Meadow, Tunnel View, Happy Isles
## and Mirror Lake) and the short trail scenes that join every area to its
## neighbors. Each place is in one scene only; the trails between them are
## for walking, like the Stoneman Meadow trail.
##
##  [drive: Tenaya Lake, Tuolumne] - Crane Flat
##                                 |  (Big Oak Flat Road, Highway 120)
##       [drive: El Portal] - Big Oak Flat Road Junction
##                                         |
##   [drive: Wawona] - Tunnel View     El Capitan Meadow
##                          |            :    |
##                   Bridalveil Fall ....:  Leidig Meadow
##                          |   (El Capitan Bridge)
##                          |                 |
##                   Four Mile Trailhead - Yosemite Village - Ahwahnee Meadow - The Ahwahnee
##                                            |
##                                     Housekeeping Camp - Curry Village
##                                                              |
##                     Tenaya Creek (North Pines) ------------------ Mirror Lake
##                         |  (Clark's Bridge)          |
##                                Upper Pines - Happy Isles
##                                                  |                              :
##             (Mist Trail, John Muir Trail) Little Yosemite Valley    (a cairn) Crow's Camp
##                                                  |
##                               (Half Dome Trail)  Half Dome: Sub Dome, the cables, the summit
##
## Every road keeps its heading: leave a scene by its west edge and you come
## in at the east edge of the next. The wall of the Valley is always at the
## top of a scene ("behind"), as in Curry Village, whichever side of the
## Valley it really is; so El Capitan Bridge, which crosses the Merced
## between the two, is at the bottom of both. It is in El Capitan Meadow
## only, leaving by the bottom edge: in Bridalveil Fall the road down to it
## ends at the river, so there is one bridge and you cross it once. Run tools/hubs/rebuild_valley_floor.sh, which runs
##
##   godot --headless --path . res://tools/hubs/build_valley_floor.tscn
##
## and then moves the scenes and the art onto the game's 32px grid. It
## rewrites the scenes listed in SCENES, the walls and falls in
## assets/sprites/valley/ (valley_land_art.gd), Tunnel View's view, and the
## painted grounds in assets/sprites/ahwahnee/. Put story NPCs and climbs in
## scenes/story/content/<region>.tscn (placed by Marker name), not in the
## region scenes, so a rebuild keeps them.
##
## To rebuild only some of them while working on one, name them in ONLY:
##
##   ONLY=mirror_lake,crows_camp tools/hubs/rebuild_valley_floor.sh

const ValleyLandArt = preload("res://tools/hubs/valley_land_art.gd")
const ValleyArt = preload("res://tools/hubs/valley_art.gd")
const Camp4Art = preload("res://tools/hubs/camp4_art.gd")
const CrowArt = preload("res://tools/hubs/crow_art.gd")
const GlacierArt = preload("res://tools/hubs/glacier_art.gd")

const V := "res://assets/sprites/valley/"
const B := "res://assets/sprites/buildings/"
const G := "res://assets/sprites/glacier/"
## Curry Village's pictures are already on the 32px grid: give their
## footprints by hand, at the builder's 16px scale.
const C := "res://assets/sprites/curry/"
const DIR := "res://scenes/regions/"
const SCENES := ["el_capitan_meadow", "tunnel_view", "happy_isles", "mirror_lake", "leidig_meadow",
	"four_mile_trailhead", "bridalveil_fall", "housekeeping_camp", "ahwahnee_meadow", "upper_pines", "tenaya_creek", "crows_camp",
	"big_oak_flat_junction", "little_yosemite_valley", "half_dome", "southside_woods"]

const FOREST_TABLE := [["tree_ponderosa", 4.0], ["tree_incense_cedar", 3.5], ["tree_black_oak", 2.5], ["tree_white_fir", 1.2], ["tree_dogwood", 1.0]]
## The forest above Nevada Fall, at 6,000 to 7,000 feet: white fir, sugar
## pine, incense cedar and Jeffrey pine (drawn as ponderosa), a few lodgepole.
const HIGH_FOREST_TABLE := [["tree_white_fir", 4.0], ["tree_sugar_pine", 2.0], ["tree_incense_cedar", 2.0], ["tree_ponderosa", 1.5], ["tree_lodgepole", 1.0]]

## The fall's center in pixels (16px scale), or NO_FALL.
const NO_FALL := -10000


func _ready() -> void:
	print("== Valley floor art")
	ValleyArt.new().save_all()
	Camp4Art.new().save_all()
	GlacierArt.new().save_all()
	CrowArt.new().save_all()
	load_flora()
	import_assets()
	var builds := {
		"el_capitan_meadow": _el_capitan_meadow, "leidig_meadow": _leidig_meadow,
		"four_mile_trailhead": _four_mile_trailhead, "bridalveil_fall": _bridalveil_fall,
		"tunnel_view": _tunnel_view, "ahwahnee_meadow": _ahwahnee_meadow,
		"housekeeping_camp": _housekeeping_camp, "upper_pines": _upper_pines,
		"happy_isles": _happy_isles, "tenaya_creek": _tenaya_creek,
		"mirror_lake": _mirror_lake, "crows_camp": _crows_camp,
		"big_oak_flat_junction": _big_oak_flat_junction,
		"little_yosemite_valley": _little_yosemite_valley, "half_dome": _half_dome,
		"southside_woods": _southside_woods,
	}
	var only := OS.get_environment("ONLY").split(",", false)
	for id: String in builds:
		if only.is_empty() or id in only:
			(builds[id] as Callable).call()
	print("Done")
	get_tree().quit()


# ================================================================ helpers

func _begin(width: int, height: int, seed_value: int) -> void:
	init_grid(width, height, Terrain.FOREST)
	rng.seed = seed_value
	noise.seed = seed_value
	noise.frequency = 0.1


## The wall of the Valley across the top: solid rock down to about
## [param depth] rows (ragged), then a band of talus.
func _wall(depth: float, ragged := 2.0, talus := 2) -> void:
	for x in w:
		var base := int(depth + noise.get_noise_1d(x * 3.0) * ragged)
		fill(x, 0, x, base, Terrain.CLIFF)
		fill(x, base + 1, x, base + talus + int(absf(noise.get_noise_1d(x * 5.0 + 40.0)) * 2.0), Terrain.TALUS)


## The first walkable row under the wall at column [param x]: where a climb's
## sign stands.
func _foot_of_wall(x: int) -> int:
	var y := 0
	while y < h - 1 and at(x, y) in [Terrain.CLIFF, Terrain.TALUS, Terrain.FALLS]:
		y += 1
	return y


## A river or creek through [param points] (tiles), [param width] wide, with
## gravel bars along its banks.
func _water(points: Array, width: int, type := Terrain.RIVER, bars := 0.6) -> void:
	_path(points, width, type, 0.8)
	if bars <= 0.0:
		return
	for y in h:
		for x in w:
			if at(x, y) in [Terrain.FOREST, Terrain.MEADOW] and _any_kind(x, y, [type], 1) and rng.randf() < bars:
				put(x, y, Terrain.SAND)


## A footbridge or road bridge over the water between rows y0 and y1 at
## column x (as [param width] columns).
func _bridge(x: int, y0: int, y1: int, width := 2) -> void:
	for y in range(y0, y1 + 1):
		for dx in width:
			if at(x + dx, y) in [Terrain.RIVER, Terrain.CREEK, Terrain.SAND, Terrain.LAKE]:
				put(x + dx, y, Terrain.BRIDGE)


## A two-lane road down column [param x] from row [param y0] to the bottom
## edge, laid as a bridge deck wherever it crosses water.
func _road_bridge(x: int, y0: int) -> void:
	for y in range(y0, h):
		for dx in 2:
			put(x + dx, y, Terrain.BRIDGE if at(x + dx, y) in [Terrain.RIVER, Terrain.SAND] else Terrain.ROAD)


## Keeps trees off water, roads, walls and anything built.
func _mark_open() -> void:
	no_trees.resize(w * h)
	for y in h:
		for x in w:
			if at(x, y) in [Terrain.RIVER, Terrain.LAKE, Terrain.CREEK, Terrain.BRIDGE, Terrain.TRAIL, Terrain.ROAD,
					Terrain.PARKING, Terrain.PAVED, Terrain.SAND, Terrain.CLIFF, Terrain.TALUS, Terrain.FALLS, Terrain.CAMP]:
				no_trees[y * w + x] = 1


## Draws the wall picture for the cliff outline (valley_land_art.gd), and the
## fall down its gully if it has one.
func _place_wall(prefix: String, seed_offset: int, fall_cx := NO_FALL, fall_rows := 0, fall_name := "") -> void:
	var prof := PackedInt32Array()
	prof.resize(w * T)
	for x in w:
		var rows := 0
		while rows < h and kind[rows * w + x] in [Terrain.CLIFF, Terrain.FALLS]:
			rows += 1
		for px_ in T:
			prof[x * T + px_] = rows * T
	var art := ValleyLandArt.new()
	art.seed_offset = seed_offset
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(V))
	if fall_cx == NO_FALL:
		art.village_wall(prof, fall_cx).save_png(ProjectSettings.globalize_path(V + prefix + "_wall.png"))
	else:
		art.save_village(prof, fall_cx, V, prefix, fall_rows * T)
	import_assets()
	_backdrop(prefix + "_wall", Vector2.ZERO, -8, V)
	if fall_cx != NO_FALL:
		_animation(fall_name, prefix + "_fall", 8.0, Vector2(fall_cx - ValleyLandArt.FALL_W / 2.0, 0), -7, V)
		_animation(fall_name + "Mist", prefix + "_mist", 5.0, Vector2(fall_cx - 32, fall_rows * T - 28 + 6), -6, V)
		_ambient(fall_name + "Spray", "mist", Vector2(fall_cx, fall_rows * T + 4), Vector2(28, 6))


## A road off the map that opens the park map to drive somewhere.
func _drive_exit(exit_name: String, at_pos: Vector2, size: Vector2, label: String, travel_to: String) -> void:
	region_exit(exit_name, at_pos, size, label, "", "").set("travel_to", travel_to)


## A road that drives straight on to another hub, without the map: a fork in
## the road, where the way you turn is the choice. [param minutes] and
## [param miles] are what is left of the drive from here.
func _drive_on(exit_name: String, at_pos: Vector2, size: Vector2, label: String, drive_to: String, minutes: int, miles: float) -> void:
	var exit := region_exit(exit_name, at_pos, size, label, "", "")
	exit.set("drive_to", drive_to)
	exit.set("minutes", minutes)
	exit.set("miles", miles)


## A road some way to the next region: the clock moves on by the drive.
func _long_road(exit_name: String, at_pos: Vector2, size: Vector2, label: String, target_region: String, target_spawn: String,
		minutes: int, miles: float) -> void:
	var exit := region_exit(exit_name, at_pos, size, label, target_region, target_spawn)
	exit.set("minutes", minutes)
	exit.set("miles", miles)


## A trail into another region, with its trailhead sign: interact to walk it.
## A trail up out of the Valley. One up to Glacier Point opens with the hub
## (once you've climbed the Apron, like the Ledge Trail) and shuts in winter
## with [param closure], a key of Park.SEASONAL.
func _trail_door(node_name: String, at_pos: Vector2, label: String, target_region: String, target_spawn: String, minutes: int,
		closure := "", locked_text := "", needs_hub := "") -> void:
	var door := instance_scene("res://scenes/objects/region_door.tscn", at_pos, node_name)
	door.set("label", label)
	door.set("target_region", target_region)
	door.set("target_spawn", target_spawn)
	door.set("minutes", minutes)
	door.set("closure", closure)
	if locked_text != "":
		door.set("needs_hub", needs_hub if needs_hub != "" else target_region)
		door.set("locked_text", locked_text)


## The forest, the meadows, the water's edge and the talus, dressed like the
## Ahwahnee grounds.
func _dress(meadow_flowers := 60, forest_floor := 60, forest_table: Array = FOREST_TABLE) -> void:
	_reserve_entities(1, 3)
	var all := Rect2i(0, 0, w, h)
	_fringe_trees([Terrain.FOREST], 3, 0.7, forest_table, 2, 22.0)
	_fringe_trees([Terrain.MEADOW, Terrain.WET_MEADOW], 8, 0.3, [["tree_black_oak", 3.0], ["tree_dogwood", 1.0], ["tree_ponderosa", 0.8]], 3, 60.0)
	_fringe_trees([Terrain.TALUS], 5, 0.4, [["tree_incense_cedar", 2.0], ["tree_snag", 0.6], ["tree_white_fir", 1.0]], 0, 30.0)
	_fringe_trees([Terrain.SAND], 6, 0.5, [["tree_willow", 1.0]], 0, 44.0)
	_fringe_trees([Terrain.SCRUB], 6, 0.35, [["tree_black_oak", 1.0], ["tree_ponderosa", 1.0]], 1, 40.0)
	_scatter_decor("plant_wildflowers", [Terrain.MEADOW], meadow_flowers, all, 1)
	_scatter_decor("plant_lupine", [Terrain.MEADOW], meadow_flowers / 4, all, 1)
	_scatter_decor("plant_tall_grass", [Terrain.MEADOW, Terrain.WET_MEADOW], meadow_flowers / 2, all, 1)
	_scatter_decor("plant_cornlily", [Terrain.WET_MEADOW], 10, all, 0)
	_scatter_decor("plant_cattails", [Terrain.SAND, Terrain.WET_MEADOW], 10, all, 0)
	_scatter_decor("plant_fern", [Terrain.FOREST], forest_floor, all, 1)
	_scatter_decor("plant_bracken", [Terrain.FOREST], forest_floor / 2, all, 1)
	_scatter_decor("plant_shrub", [Terrain.FOREST, Terrain.MEADOW], forest_floor / 2, all, 2)
	_scatter_decor("plant_manzanita", [Terrain.SCRUB], 30, all, 1)
	_scatter_decor("plant_mushrooms", [Terrain.FOREST], 6, all, 2)
	_scatter_decor("rock_granite", [Terrain.MEADOW, Terrain.FOREST, Terrain.SAND, Terrain.SCRUB], 16, all, 2)
	_scatter_decor("rock_mossy", [Terrain.FOREST], 8, all, 2)
	_scatter_decor("rock_river", [Terrain.SAND], 14, all, 0)
	_scatter_decor("log_fallen", [Terrain.FOREST, Terrain.MEADOW], 5, all, 2)
	_scatter_decor("log_stump", [Terrain.FOREST], 5, all, 2)
	_scatter_decor("tree_snag", [Terrain.FOREST], 2, all, 3)


## Rocks in the water, breaking the current, along [param points].
func _river_rocks(points: Array, n: int) -> void:
	for i in n:
		var a: Vector2 = points[rng.randi_range(0, points.size() - 2)]
		var b: Vector2 = points[points.find(a) + 1]
		var p := a.lerp(b, rng.randf())
		var c := Vector2i(p)
		if at(c.x, c.y) != Terrain.RIVER:
			continue
		_prop(_pick("rock_river"), Vector2(p.x * T + rng.randf_range(-4, 4), p.y * T + 12.0))


## Curry Village's tent cabins (32px pictures), on a numbered deck each.
func _tent_cabin(x: float, y: int, variant: int) -> void:
	decor("TentCabin%d" % variant, C + "tent_cabin_%d.png" % variant, foot(x, y), Vector2(40, 10))


func _finish(region_id: String, forage_scale: float) -> void:
	place_blockers()
	add_forage(region_id, forage_scale)
	for child in _root.get_children():
		_own(child, _root)
	pack(_root, DIR + region_id + ".tscn")
	print("  ", region_id)


# ================================================================ El Capitan Meadow

## El Capitan over its meadow, Northside Drive along its foot, and the
## Merced. The Nose starts at the toe of the buttress; the Nutcracker is on
## Manure Pile Buttress to the east. The road west leaves the Valley, down to
## the fork at the Big Oak Flat Road junction.
func _el_capitan_meadow() -> void:
	_begin(80, 46, 1958)
	_wall(10.0, 1.5, 3)
	# El Capitan's toe pushes out in the middle.
	for x in range(30, 50):
		var bulge := int(2.5 * (1.0 - absf(x - 40) / 10.0))
		fill(x, 0, x, 11 + bulge, Terrain.CLIFF)
		fill(x, 12 + bulge, x, 13 + bulge, Terrain.TALUS)
	_ellipse(42.0, 30.0, 27.0, 7.5, Terrain.MEADOW, 0.25)
	_ellipse(56.0, 31.0, 7.0, 3.0, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	# At the east end the river swings north toward Leidig Meadow, clear of
	# Four Mile's top edge (the south-side map below the corner).
	var river := [Vector2(-1, 40), Vector2(14, 41), Vector2(30, 39), Vector2(46, 41), Vector2(62, 40), Vector2(72, 39), Vector2(81, 37)]
	_water(river, 3)
	var road := [Vector2(-1, 21), Vector2(20, 21), Vector2(40, 20), Vector2(60, 21), Vector2(81, 21)]
	_path(road, 2, Terrain.ROAD)
	# Turnouts where climbers park and look up, and the trail to the Nose.
	fill(24, 18, 32, 19, Terrain.PARKING)
	_path([Vector2(40, 19), Vector2(40, 16), Vector2(40, _foot_of_wall(40))], 1, Terrain.TRAIL, 0.4)
	_path([Vector2(64, 20), Vector2(66, 17), Vector2(66, _foot_of_wall(66))], 1, Terrain.TRAIL, 0.4)
	# A path out into the meadow, to the river.
	_path([Vector2(48, 22), Vector2(47, 30), Vector2(45, 37)], 1, Terrain.TRAIL, 0.6)
	# El Capitan Bridge, over the Merced to Southside Drive, and Pohono Bridge
	# at the west end, where Southside Drive crosses back.
	_road_bridge(72, 23)
	_road_bridge(18, 23)
	_mark_open()

	start_region("ElCapitanMeadow", "el_capitan_meadow", "El Capitan Meadow", Vector2(-119.6370, 37.7230))
	paint_ground()
	_save_ground_art("ground_el_capitan_meadow", 1958)
	_place_wall("el_capitan", 101)
	_info_sign("ElCapitanSign", foot(36, 21) + Vector2(0, -2), "El Capitan",
		"El Capitan rises about 3,000 feet from the Valley floor. Climbers first reached the top by the Nose in 1958, after 47 days of climbing spread over 16 months.")
	_info_sign("MeadowSign", foot(50, 23), "El Capitan Meadow",
		"Stand here with binoculars and look for climbers on the wall: tiny colored dots on the Nose, some of them days into their climb. At night their headlamps glow on the face.")
	_info_sign("MercedSign", foot(46, 37), "The Merced River",
		"The Merced flows from the high country through the Valley and on to the San Joaquin River. Congress named it a Wild and Scenic River in 1987.")
	shuttle("ShuttleElCapitan", "El Capitan Meadow", foot(22, 23))
	_dress(80, 50)
	marker("arrival", 30, 22)
	marker("shuttle", 22, 24)
	marker("east", 77, 21.5)
	marker("west", 2, 21.5)
	marker("meadow", 46, 30)
	marker("the_nose", 40, _foot_of_wall(40))
	marker("nutcracker", 66, _foot_of_wall(66))
	marker("el_cap_bridge", 72.5, 44)
	marker("pohono_bridge", 18.5, 44)
	place("El Capitan Meadow", 42, 30, 20)
	place("El Capitan", 40, 5, 0)
	region_exit("ToLeidigMeadow", tile_pos(79.5, 21.5), Vector2(12, 48), "Northside Drive east", "leidig_meadow", "west")
	region_exit("ToElCapBridge", tile_pos(72.5, 45.5), Vector2(48, 12), "El Capitan Bridge, to Southside Drive", "bridalveil_fall", "el_cap_bridge")
	region_exit("ToPohonoBridge", tile_pos(18.5, 45.5), Vector2(48, 12), "Pohono Bridge, to Southside Drive", "bridalveil_fall", "pohono")
	region_exit("NorthsideDriveWest", tile_pos(-0.5, 21.5), Vector2(12, 48), "Northside Drive west, to the Big Oak Flat Road junction",
		"big_oak_flat_junction", "east")
	_finish("el_capitan_meadow", 2.0)


# ================================================================ Big Oak Flat Road Junction

## A fork in the road below the Valley, in the Merced's canyon: El Portal
## Road (Highway 140) goes straight on west down the river to El Portal, and
## Big Oak Flat Road (Highway 120) turns right and climbs up out of the
## canyon to Crane Flat. Each way is a road on, not the map: the way you
## turn is the choice.
func _big_oak_flat_junction() -> void:
	_begin(64, 36, 1874)
	_wall(7.0, 2.0, 2)
	# The ravine Big Oak Flat Road climbs up the north wall in.
	for x in range(34, 52):
		var keep := int(absf(x - 42.5) * 1.1)
		for y in range(keep, _foot_of_wall(x)):
			put(x, y, Terrain.FOREST)
		if keep > 0 and keep < 9:
			fill(x, keep, x, keep + 1, Terrain.TALUS)
	var river := [Vector2(-1, 31), Vector2(18, 32), Vector2(40, 30), Vector2(65, 31)]
	_water(river, 3)
	_path([Vector2(-1, 23), Vector2(20, 23), Vector2(40, 22), Vector2(65, 21)], 2, Terrain.ROAD)
	_path([Vector2(40, 22), Vector2(41, 16), Vector2(42, 9), Vector2(42, -1)], 2, Terrain.ROAD)
	# A turnout at the fork, by the signs.
	fill(46, 23, 53, 24, Terrain.PARKING)
	_ellipse(14.0, 27.0, 8.0, 2.5, Terrain.MEADOW, 0.3)
	_mark_open()

	start_region("BigOakFlatJunction", "big_oak_flat_junction", "Big Oak Flat Road Junction", Vector2(-119.6690, 37.7213))
	paint_ground()
	_save_ground_art("ground_big_oak_flat_junction", 1874)
	_place_wall("merced_canyon", 112)
	_info_sign("JunctionSign", foot(47, 22), "Big Oak Flat Road Junction",
		"Straight on, El Portal Road (Highway 140) follows the Merced down its canyon to El Portal. Turn right for Big Oak Flat Road (Highway 120): up the canyon wall to Crane Flat, where the Tioga Road leaves for Tuolumne Meadows.")
	_info_sign("BigOakFlatSign", foot(44, 17), "Big Oak Flat Road",
		"A wagon road from the gold country reached the Valley this way in 1874. The road you drive today was built in 1940, through three tunnels blasted in the canyon wall.")
	_info_sign("ElPortalRoadSign", foot(10, 24), "El Portal Road",
		"Highway 140, the All-Year Highway, opened in 1926 along the old railroad grade beside the Merced. It runs lowest and warmest of the roads into the park, so it stays open all winter.")
	decor("Car50", C + "car_6.png", foot(50, 24), Vector2(24, 12))
	_dress(40, 60)
	_river_rocks(river, 5)
	marker("arrival", 30, 22.5)
	marker("east", 61, 21.5)
	marker("west", 2, 23.5)
	marker("north", 42.5, 2)
	place("Big Oak Flat Road Junction", 40, 22, 10)
	place("Merced River Canyon", 30, 31, 0)
	region_exit("ToElCapitan", tile_pos(63.5, 21.5), Vector2(12, 48), "Northside Drive, back into the Valley", "el_capitan_meadow", "west")
	_long_road("BigOakFlatRoad", tile_pos(42.5, -0.5), Vector2(48, 12), "Big Oak Flat Road", "crane_flat", "south", 20, 9.2)
	_drive_on("ElPortalRoad", tile_pos(-0.5, 23.5), Vector2(12, 48), "El Portal Road", "el_portal", 15, 8.0)
	_finish("big_oak_flat_junction", 2.0)


# Crane Flat and its groves are built by build_crane_flat.gd.


# ================================================================ Leidig Meadow

## Northside Drive between El Capitan and Camp 4: Leidig Meadow under the
## Three Brothers, and the Merced beyond it.
func _leidig_meadow() -> void:
	_begin(64, 36, 1869)
	_wall(6.0, 2.0, 2)
	_ellipse(30.0, 22.0, 18.0, 6.0, Terrain.MEADOW, 0.3)
	_ellipse(22.0, 24.0, 6.0, 2.5, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	var river := [Vector2(-1, 31), Vector2(16, 30), Vector2(32, 32), Vector2(48, 30), Vector2(65, 31)]
	_water(river, 3)
	_path([Vector2(-1, 14), Vector2(20, 14), Vector2(40, 13), Vector2(65, 14)], 2, Terrain.ROAD)
	_path([Vector2(52, 15), Vector2(50, 22), Vector2(46, 28)], 1, Terrain.TRAIL, 0.6)
	# The El Capitan Picnic Area at the west end, between the road and the river.
	_path([Vector2(7, 15), Vector2(7, 28)], 1, Terrain.TRAIL, 0.5)
	_mark_open()
	clear_trees(2, 16, 14, 26)
	# Wahhoga, just west of Camp 4 between the road and the wall: its
	# roundhouse, the Wilson Cabin and umachas stand here (story overlay
	# scenes/story/content/leidig_meadow.tscn), so keep the woods off them.
	clear_trees(42, 8, 58, 13)

	start_region("LeidigMeadow", "leidig_meadow", "Leidig Meadow", Vector2(-119.6000, 37.7410))
	paint_ground()
	_save_ground_art("ground_leidig_meadow", 1869)
	_place_wall("three_brothers", 102)
	_info_sign("LeidigSign", foot(28, 15), "Leidig Meadow",
		"Named for the Leidigs, who ran a hotel near here in the 1870s. Across the meadow: the Three Brothers to the north, and Sentinel Rock and Glacier Point to the south.")
	_info_sign("ThreeBrothersSign", foot(12, 15), "Three Brothers",
		"Three peaks stepping up one behind another, the highest Eagle Peak. In 1987 a rockfall here sent a cloud of granite dust across the Valley and closed Northside Drive.")
	_picnic_tables("ElCapPicnic", [[5, 19], [10, 18], [9, 22]])
	_info_sign("ElCapPicnicSign", foot(4, 16), "El Capitan Picnic Area",
		"Tables under the pines between Northside Drive and the Merced, with El Capitan filling the sky to the west. Bring binoculars: the climbers on the Nose are tiny colored dots.")
	shuttle("ShuttleElCapPicnic", "El Capitan Picnic Area", foot(17, 16))
	marker("shuttle", 17, 14.5)
	marker("picnic", 7, 20)
	_dress(70, 50)
	_river_rocks(river, 6)
	marker("arrival", 30, 14.5)
	marker("east", 61, 14.5)
	marker("west", 2, 14.5)
	marker("meadow", 30, 22)
	marker("river_bank", 46, 28)
	place("Leidig Meadow", 45, 22.5, 16)
	place("Three Brothers", 30, 2, 0)
	place("El Capitan Picnic Area", 7, 20, 5)
	place("Wahhoga", 49.5, 10.5, 5)
	region_exit("ToVillage", tile_pos(63.5, 14.5), Vector2(12, 48), "Yosemite Village and Camp 4", "yosemite_village", "west_road")
	region_exit("ToElCapitan", tile_pos(-0.5, 14.5), Vector2(12, 48), "El Capitan Meadow", "el_capitan_meadow", "east")
	_finish("leidig_meadow", 2.0)


# ================================================================ Four Mile Trailhead

## The wall of the Valley across the bottom, for an area on the Valley's
## south side (ValleyAtlas puts it below the north side's area, the Merced
## between): solid rock up from the bottom edge for about [param depth] rows
## (ragged), and a band of talus above it. Seen from the north side, a south
## wall shows its top, not a face, so it has no wall picture.
func _south_wall(depth: float, ragged := 2.0, talus := 2) -> void:
	for x in w:
		var top := h - 1 - int(depth + noise.get_noise_1d(x * 3.0 + 300.0) * ragged)
		fill(x, top, x, h - 1, Terrain.CLIFF)
		fill(x, top - talus - int(absf(noise.get_noise_1d(x * 5.0 + 340.0)) * 2.0), x, top - 1, Terrain.TALUS)


## The last walkable row above a south wall at column [param x] (where a
## climb's sign stands).
func _foot_of_south_wall(x: int) -> int:
	var y := h - 1
	while y > 0 and at(x, y) in [Terrain.CLIFF, Terrain.TALUS, Terrain.FALLS]:
		y -= 1
	return y


## Southside Drive west of the Village, under Sentinel Rock, on the Valley's
## south side: Leidig Meadow and the Merced lie just north of it (the map
## above in the ValleyAtlas), Sentinel Beach is on the river's south bank at
## the top, the road runs along under it, and the Four Mile Trail sets off
## south across the flat to the foot of the wall, where it starts its
## switchbacks up toward Glacier Point. Sentinel Creek comes down out of its
## gully in the wall in spring and runs north to the river.
func _four_mile_trailhead() -> void:
	_begin(64, 36, 1872)
	_south_wall(6.0, 2.0, 2)
	_ellipse(18.0, 15.0, 9.0, 3.0, Terrain.MEADOW, 0.3)
	_ellipse(52.0, 18.0, 6.0, 2.5, Terrain.MEADOW, 0.3)
	# Sentinel Fall's foot: the creek out of the gully in the wall.
	var fall_x := 14
	for y in range(_foot_of_south_wall(fall_x) + 1, h):
		put(fall_x, y, Terrain.FALLS)
	_water([Vector2(fall_x, _foot_of_south_wall(fall_x)), Vector2(13, 22), Vector2(14, 12), Vector2(14, 4), Vector2(12, -1)], 1, Terrain.CREEK, 0.0)
	# Sentinel Beach: the sandy south bank of the Merced, at the top edge
	# (the river itself is Leidig Meadow's, just over the edge).
	_ellipse(48.0, 0.5, 9.0, 2.0, Terrain.SAND)
	_ellipse(24.0, 0.0, 6.0, 1.2, Terrain.SAND)
	# Southside Drive: at the Village end it meets the Village's road where
	# it runs off its west edge (rows 1-2 here); west it swings south of the beach.
	_path([Vector2(-1, 6), Vector2(20, 6), Vector2(40, 5), Vector2(54, 2), Vector2(65, 1)], 2, Terrain.ROAD)
	# The trailhead's pullout south of the road, and the trail across the
	# flat to the foot of the wall.
	fill(26, 8, 34, 10, Terrain.PARKING)
	_path([Vector2(30, 10), Vector2(31, 18), Vector2(32, _foot_of_south_wall(32))], 1, Terrain.TRAIL, 0.4)
	_path([Vector2(46, 5), Vector2(46, 14), Vector2(46, _foot_of_south_wall(46))], 1, Terrain.TRAIL, 0.4)
	_path([Vector2(48, 3), Vector2(48, 1)], 1, Terrain.TRAIL)
	_mark_open()

	# Room for Valley shuttle stop 11.
	clear_trees(35, 6, 39, 9)
	# and the way east into Southside Woods, through the woods at the edge
	clear_trees(59, 24, 63, 26)

	start_region("FourMileTrailhead", "four_mile_trailhead", "Four Mile Trailhead", Vector2(-119.6030, 37.7330))
	paint_ground()
	_save_ground_art("ground_four_mile_trailhead", 1872)
	_trail_door("FourMileTrail", foot(32, _foot_of_south_wall(32) - 1), "Four Mile Trail, up the switchbacks toward Glacier Point", "union_point", "switchbacks_top", 120,
		"four_mile_trail", "The Four Mile Trail climbs 3,200 feet in switchbacks up the wall to Glacier Point. The rim is still ahead of you: climb the Glacier Point Apron first, and the way up opens.")
	# It opens with Glacier Point (the hub at the top), not Union Point.
	_root.find_child("FourMileTrail", true, false).set("needs_hub", "glacier_point")
	_info_sign("FourMileSign", foot(28, 8), "Four Mile Trail",
		"Up to Glacier Point in switchbacks along the wall, past Union Point: 4.8 miles and 3,200 feet of climbing. The toll trail built in 1872 was four miles, and the name stuck.")
	_info_sign("SentinelRockSign", foot(44, 7), "Sentinel Rock",
		"A granite obelisk 3,000 feet above the Valley, up the south wall to the east, above the Chapel. Climbers reach its north face from here, up the Four Mile Trail: the Steck-Salathé route, a classic of 1950, climbs the Narrows and the Flying Buttress.")
	_info_sign("SentinelFallSign", foot(16, 8), "Sentinel Fall",
		"Sentinel Creek drops nearly 2,000 feet in steps beside Sentinel Rock, then runs north across the flat to the Merced. It runs in spring and is gone by midsummer.")
	# (named as they were when the beach was in this map's own river bend)
	for t: Array in [[45, 2, 47], [51, 2, 53]]:
		decor("PicnicTable%d" % t[2], B + "camp4_table.png", foot(t[0], t[1]), Vector2(30, 8))
	_dress(40, 60)
	shuttle("ShuttleFourMile", "Four Mile Trailhead", foot(37, 8))
	marker("shuttle", 37, 7.5)
	marker("arrival", 36, 6.5)
	marker("east", 61, 2.5)
	marker("west", 2, 6.5)
	marker("trailhead", 30, 9)
	# Down from Glacier Point you come out by the trail's sign at the foot of the wall.
	marker("four_mile_trail", 32, _foot_of_south_wall(32) - 2)
	marker("steck_salathe", 46, _foot_of_south_wall(46))
	marker("beach", 48, 1)
	marker("sentinel_creek", 15, 12)
	place("Four Mile Trailhead", 30, 9, 8)
	place("Sentinel Beach", 9, 1.5, 7)
	place("Sentinel Creek", 15, 14, 5)
	region_exit("ToVillage", tile_pos(63.5, 1.5), Vector2(12, 48), "Yosemite Village", "yosemite_village", "southside_west")
	region_exit("ToBridalveil", tile_pos(-0.5, 6.5), Vector2(12, 48), "Bridalveil Fall", "bridalveil_fall", "east")
	# East through the woods under the wall (Southside Woods, below the Village).
	marker("southside_woods", 62.0, 25.0)
	region_exit("ToSouthsideWoods", Vector2(2048, 816), Vector2(24, 48), "Southside Woods", "southside_woods", "west")
	_finish("four_mile_trailhead", 2.0)


# ================================================================ Bridalveil Fall

## The west end of the Valley's south side, under the south wall: the Merced
## is El Capitan Meadow's, just over the top edge, with El Capitan Bridge
## landing at the top near the east end and Cathedral Beach upstream of it.
## Southside Drive comes in from Four Mile along the river, swings down past
## the El Capitan pullouts and over Bridalveil Creek's braided channels to the
## junction just north of the fall, then runs on west-northwest by Bridalveil
## Meadow and Fern Spring to Pohono Bridge (back over the river, top left).
## Wawona Road climbs off the west edge along the foot of the wall toward
## Tunnel View. Bridalveil Fall drops down the wall at the bottom, with the
## Leaning Tower west of it and Cathedral Rocks and Spires to the east.
const BV_FALL_X := 25
const BV_FALL_ROWS := 10

func _bridalveil_fall() -> void:
	_begin(64, 48, 1851)
	# The south wall: low at the west where Wawona Road climbs along it,
	# deep at the fall's gully and under Cathedral Rocks.
	for x in w:
		var depth := 7.0
		if x < 8:
			depth = 5.0
		elif absi(x - BV_FALL_X) <= 4:
			depth = float(BV_FALL_ROWS) + 1.0
		elif x >= 30 and x <= 48:
			depth = 9.0
		var top := h - 1 - int(depth + noise.get_noise_1d(x * 3.0 + 300.0) * 1.5)
		fill(x, top, x, h - 1, Terrain.CLIFF)
		fill(x, top - 2 - int(absf(noise.get_noise_1d(x * 5.0 + 340.0)) * 2.0), x, top - 1, Terrain.TALUS)
	for y in range(_foot_of_south_wall(BV_FALL_X) + 1, h):
		put(BV_FALL_X, y, Terrain.FALLS)
	# Bridalveil Meadow by Fern Spring, and the sandy south bank of the Merced.
	_ellipse(12.0, 16.0, 8.0, 6.0, Terrain.MEADOW, 0.3)
	_ellipse(14.0, 17.0, 3.0, 2.0, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	_ellipse(46.0, 18.0, 6.0, 3.0, Terrain.MEADOW, 0.3)
	_ellipse(32.0, 0.5, 22.0, 1.6, Terrain.SAND)
	# Cathedral Beach, upstream of the bridge.
	_ellipse(61.0, 1.0, 5.0, 2.6, Terrain.SAND)
	# Bridalveil Creek: out of the fall's plunge pool, braiding north to the river.
	var creek_a := [Vector2(BV_FALL_X, _foot_of_south_wall(BV_FALL_X)), Vector2(27, 32), Vector2(31, 24), Vector2(33, 14), Vector2(34, 6), Vector2(35, -1)]
	var creek_b := [Vector2(27, 32), Vector2(30, 27), Vector2(34, 21), Vector2(36, 12), Vector2(38, 5), Vector2(38, -1)]
	_water(creek_a, 1, Terrain.CREEK, 0.3)
	_water(creek_b, 1, Terrain.CREEK, 0.2)
	var creek := {}
	for y in h:
		for x in w:
			if at(x, y) == Terrain.CREEK:
				creek[Vector2i(x, y)] = true
	# Southside Drive, east to west: from Four Mile along the river, down
	# past the pullouts and over the creek to the junction, then on to
	# Pohono Bridge. The road to El Capitan Bridge leaves it near the east end.
	_path([Vector2(65, 3.5), Vector2(57, 4), Vector2(48, 8), Vector2(38, 18), Vector2(28, 27), Vector2(20, 32)], 2, Terrain.ROAD)
	_path([Vector2(20, 32), Vector2(13, 26), Vector2(7, 16), Vector2(3, 7), Vector2(2, -1)], 2, Terrain.ROAD)
	fill(56, 0, 57, 4, Terrain.ROAD)
	# Wawona Road, up along the foot of the wall to Tunnel View.
	_path([Vector2(20, 32), Vector2(12, 36), Vector2(5, 38.5), Vector2(-1, 38.5)], 2, Terrain.ROAD)
	# The fall's lot off Wawona Road and the paved walk to the viewing platform.
	fill(16, 33, 22, 34, Terrain.PARKING)
	_path([Vector2(22, 34), Vector2(24, _foot_of_south_wall(24))], 1, Terrain.PAVED, 0.0)
	# The El Capitan view pullouts.
	fill(41, 10, 46, 11, Terrain.PARKING)
	# Trails to the foot of Cathedral Rocks and the Spires.
	_path([Vector2(40, 17), Vector2(40, _foot_of_south_wall(40))], 1, Terrain.TRAIL, 0.4)
	_path([Vector2(52, 6), Vector2(54, 20), Vector2(54, _foot_of_south_wall(54))], 1, Terrain.TRAIL, 0.4)
	_path([Vector2(58, 4), Vector2(61, 2)], 1, Terrain.TRAIL)
	# Trails cross the creek on little footbridges; the roads run over it on
	# culverts.
	for c: Vector2i in creek:
		if at(c.x, c.y) in [Terrain.TRAIL, Terrain.PAVED]:
			put(c.x, c.y, Terrain.BRIDGE)
	_mark_open()
	clear_trees(56, 0, 63, 5)
	clear_trees(0, 36, 6, 41)

	start_region("BridalveilFall", "bridalveil_fall", "Bridalveil Fall", Vector2(-119.6490, 37.7170))
	paint_ground()
	_save_ground_art("ground_bridalveil_fall", 1851)
	# Bridalveil Fall down the south wall, drawn upside down: the wall rises
	# toward the bottom of the screen on this side, so the water falls up the
	# screen to the talus.
	# Its foot is where the falls tiles meet the plunge pool.
	var fall_cx := BV_FALL_X * T + T / 2
	var fall_foot := (_foot_of_south_wall(BV_FALL_X) + 1) * T
	var falls := _animation("BridalveilFall", "cathedral_fall", 8.0, Vector2(fall_cx - ValleyLandArt.FALL_W / 2.0, fall_foot + BV_FALL_ROWS * T), -7, V)
	falls.scale = Vector2(1, -1)
	var mist := _animation("BridalveilFallMist", "cathedral_mist", 5.0, Vector2(fall_cx - 32, fall_foot + 11), -6, V)
	mist.scale = Vector2(1, -1)
	_ambient("BridalveilFallSpray", "mist", Vector2(fall_cx, fall_foot - 2), Vector2(28, 6))
	_info_sign("BridalveilSign", foot(23, _foot_of_south_wall(23) - 2), "Bridalveil Fall",
		"Bridalveil Fall drops 620 feet and flows all year. On windy days its spray blows sideways across the cliff. The Ahwahneechee called it Pohono.")
	_info_sign("LeaningTowerSign", foot(12, 34), "Leaning Tower",
		"The overhanging buttress west of Bridalveil Fall leans out past vertical for most of its 1,000 feet. Its west face was first climbed in 1961, almost all on bolts and pitons.")
	_info_sign("CathedralSign", foot(42, 24), "Cathedral Rocks",
		"Three buttresses stepping up the south wall, with Higher and Lower Cathedral Spires standing free beside them. The Higher Spire was first climbed in 1934 by the Sierra Club's first rock climbers.")
	_info_sign("FernSpringSign", foot(5, 11), "Fern Spring",
		"A little spring under the trees by Southside Drive, said to be the smallest waterfall in the park: a foot high, and it runs all year.")
	_info_sign("ElCapViewSign", foot(44, 12), "El Capitan",
		"Across the river, El Capitan fills the sky. From these pullouts you can follow the Nose and the Salathe Wall all the way up.")
	_picnic_tables("CathedralBeach", [[60, 5], [62, 4], [59, 7]])
	_info_sign("CathedralBeachSign", foot(58, 5), "Cathedral Beach",
		"A picnic area and a sandy beach on the Merced, with Cathedral Rocks straight above and El Capitan across the river. In late summer the river runs slow and shallow enough to wade.")
	shuttle("ShuttleCathedralBeach", "Cathedral Beach", foot(51, 9))
	marker("shuttle", 51, 8)
	marker("cathedral_beach", 61, 3)
	_dress(30, 70)
	marker("arrival", 20, 34)
	marker("east", 61, 3.5)
	marker("west", 2, 38.5)
	marker("fall_base", BV_FALL_X - 1, _foot_of_south_wall(BV_FALL_X - 1) - 1)
	marker("cathedral_spire", 54, _foot_of_south_wall(54))
	# Off El Capitan Bridge, on the road down to Southside Drive.
	marker("el_cap_bridge", 56.5, 2)
	# Off Pohono Bridge, on Southside Drive's west end.
	marker("pohono", 2.5, 2)
	place("Bridalveil Fall", BV_FALL_X, 36, 9)
	place("Leaning Tower", 14, 44, 0)
	place("Cathedral Rocks", 40, 44, 0)
	place("Cathedral Beach", 61, 2, 6)
	place("Bridalveil Meadow", 12, 16, 7)
	region_exit("ToFourMile", tile_pos(63.5, 3.5), Vector2(12, 48), "Southside Drive east", "four_mile_trailhead", "west")
	region_exit("ToTunnelView", tile_pos(-0.5, 38.5), Vector2(12, 48), "Wawona Road, up to Tunnel View", "tunnel_view", "east")
	region_exit("ToElCapitan", tile_pos(56.5, -0.5), Vector2(48, 12), "El Capitan Bridge, to Northside Drive", "el_capitan_meadow", "el_cap_bridge")
	region_exit("ToPohonoBridge", tile_pos(2.5, -0.5), Vector2(48, 12), "Pohono Bridge, to Northside Drive", "el_capitan_meadow", "pohono_bridge")
	_finish("bridalveil_fall", 2.0)


# ================================================================ Tunnel View

const TV_W := 64
const TV_H := 44
## The view itself is the title painting (El Capitan, Half Dome and
## Bridalveil Fall from right here), seen through the drop with the vista
## shader: the camera's top-left at the overlook shows the painting from
## row TV_VISTA_OFFSET.y, so the valley floor meets the rim.
const TV_VISTA := "res://assets/ui/title_background.png"
const TV_VISTA_ANCHOR := Vector2(592, 418)
const TV_VISTA_OFFSET := Vector2(0, 150)
const TV_VISTA_PARALLAX := Vector2(0.0, 0.2)
## Bridalveil Fall in the painting (scripts/ui/title_screen.gd's FALL_TOP and
## FALL_BOTTOM, on the painting's 960x540).
const TV_VISTA_FALLS := [[Vector2(763, 294), Vector2(743, 372), Vector2(2, 2)]]

var _tv_drop := PackedByteArray()


func _tv_is_drop(x: int, y: int) -> bool:
	return _tv_drop[clampi(y, 0, TV_H - 1) * TV_W + clampi(x, 0, TV_W - 1)] == 1


## The overlook at the east portal of the Wawona Tunnel: the Valley below to
## the north, the stone wall and the lot, and the tunnel through the ridge.
func _tunnel_view() -> void:
	_begin(TV_W, TV_H, 1933)
	_tv_drop.resize(TV_W * TV_H)
	for x in TV_W:
		var rim := 19 + int(noise.get_noise_1d(x * 2.0) * 2.0)
		for y in rim:
			_tv_drop[y * TV_W + x] = 1
			put(x, y, Terrain.CLIFF)
	# The ridge the tunnel runs through, along the bottom.
	for x in TV_W:
		var top := TV_H - 6 + int(noise.get_noise_1d(x * 3.0 + 90.0) * 1.5)
		fill(x, top, x, TV_H - 1, Terrain.TALUS)
	# Chaparral on the slopes either side, the lot in the middle.
	_ellipse(8.0, 28.0, 9.0, 7.0, Terrain.SCRUB, 0.4)
	_ellipse(56.0, 29.0, 9.0, 7.0, Terrain.SCRUB, 0.4)
	fill(20, 22, 46, 30, Terrain.PARKING)
	fill(22, 20, 44, 21, Terrain.PAVED)
	# Wawona Road: in from the east, past the lot, into the tunnel to the
	# southwest.
	_path([Vector2(65, 32), Vector2(50, 32), Vector2(30, 33), Vector2(14, 34), Vector2(6, 37), Vector2(4, TV_H - 6)], 2, Terrain.ROAD)
	for y in range(TV_H - 7, TV_H):
		fill(3, y, 6, y, Terrain.ROAD)
	_path([Vector2(54, 31), Vector2(58, _foot_of_talus(58))], 1, Terrain.TRAIL, 0.4)
	_mark_open()

	start_region("TunnelView", "tunnel_view", "Tunnel View", Vector2(-119.6772, 37.7156))
	paint_ground()
	_save_ground_art("ground_tunnel_view", 1933)
	var im := GlacierArt.new().view_below(_tv_drop, TV_W, TV_H)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(V))
	im.save_png(ProjectSettings.globalize_path(V + "tunnel_view_below.png"))
	import_assets()
	_vista(_backdrop("tunnel_view_below", Vector2.ZERO, -8, V), TV_VISTA, TV_VISTA_ANCHOR, TV_VISTA_OFFSET, TV_VISTA_PARALLAX, TV_VISTA_FALLS)
	# The stone wall along the edge.
	for y in range(15, 23):
		for x in range(20, 47):
			if _tv_is_drop(x, y):
				continue
			if _tv_is_drop(x, y - 1):
				decor("RimWall%d_%d" % [x, y], G + "rim_wall_h.png", Vector2(x * T + T / 2.0, y * T + 5), Vector2(16, 4))
	_info_sign("TunnelViewSign", foot(33, 21), "Tunnel View",
		"This view opened with the Wawona Tunnel in 1933. El Capitan stands on the left, Bridalveil Fall on the right, and Half Dome in the distance.")
	_info_sign("WawonaTunnelSign", foot(10, 35), "Wawona Tunnel",
		"Four-fifths of a mile through the granite of Turtleback Dome, the longest highway tunnel in California when it opened in 1933.")
	instance_scene("res://scenes/objects/travel_point.tscn", foot(24, 29), "Travel_TunnelViewParking").set("label", "Tunnel View Parking")
	var cars := [[22, 25], [26, 25], [30, 25], [38, 25], [42, 25], [28, 29], [40, 29]]
	for i in cars.size():
		var car: Array = cars[i]
		decor("Car%d_%d" % [car[0], car[1]], C + "car_%d.png" % ((i * 5 + 3) % 12), foot(car[0], car[1]), Vector2(24, 12))
	_dress(10, 30)
	_scatter_decor("plant_manzanita", [Terrain.SCRUB], 30, Rect2i(0, 0, TV_W, TV_H), 1)
	marker("arrival", 34, 27)
	marker("east", 61, 32.5)
	marker("overlook", 33, 21)
	marker("separate_reality", 58, _foot_of_talus(58))
	place("Tunnel View", 33, 24, 14)
	place("El Capitan", 14, 9, 0)
	place("Half Dome", 31, 3, 0)
	place("Bridalveil Fall", 48, 12, 0)
	region_exit("ToBridalveil", tile_pos(63.5, 32.5), Vector2(12, 48), "Wawona Road, down to the Valley", "bridalveil_fall", "west")
	_drive_exit("WawonaTunnel", tile_pos(4.5, TV_H - 0.5), Vector2(64, 12), "Wawona Tunnel: Wawona Road and Glacier Point Road", "wawona")
	_finish("tunnel_view", 1.5)


## The first walkable row above the talus along the bottom, at column x.
func _foot_of_talus(x: int) -> int:
	var y := h - 1
	while y > 0 and at(x, y) == Terrain.TALUS:
		y -= 1
	return y


# ================================================================ Ahwahnee Meadow

## Northside Drive east of the Village, across Ahwahnee Meadow with its big
## black oaks (they drop acorns), under the Royal Arches side of the Valley.
## The columns the clinic and the school stand on in Ahwahnee Meadow.
## The Merced through Ahwahnee Meadow (tiles), along its south edge.
const AHWAHNEE_MEADOW_RIVER := [Vector2(-1, 29), Vector2(18, 30), Vector2(38, 32), Vector2(65, 32)]
const CLINIC_X := 6
const SCHOOL_X := 16


## Campsites (a tent, a picnic table and a bear box each) at [param sites]
## ([x, y] tiles), named [param prefix]0, 1, ...
func _campsites(prefix: String, sites: Array) -> void:
	var tents := ["camp4_tent_dome_0", "camp4_tent_canvas", "camp4_tent_dome_1", "camp4_tent_dome_2", "camp4_tent_dome_3", "camp4_tent_dome_0"]
	for i in sites.size():
		var s: Array = sites[i]
		var tent: String = tents[i % tents.size()]
		decor("%sTent%d" % [prefix, i], B + tent + ".png", foot(s[0], s[1] - 1), Vector2(28, 8))
		if _has(tent + "_glow", B):
			var tex := texture(B + tent + ".png")
			_glow(tent + "_glow", foot(s[0], s[1] - 1) - Vector2(tex.get_width() / 2.0, tex.get_height()), 1.0, B)
		decor("%sTable%d" % [prefix, i], B + "camp4_table.png", foot(s[0] + 2, s[1] + 1), Vector2(30, 8))
		decor("%sBearBox%d" % [prefix, i], B + "bear_box.png", foot(s[0] - 2, s[1] + 1), Vector2(14, 6))


## Picnic tables at [param spots] ([x, y] tiles), with a bear box by the first.
func _picnic_tables(prefix: String, spots: Array) -> void:
	for i in spots.size():
		var s: Array = spots[i]
		decor("%sTable%d" % [prefix, i], B + "camp4_table.png", foot(s[0], s[1]), Vector2(30, 8))
	var first: Array = spots[0]
	decor(prefix + "BearBox", B + "bear_box.png", foot(first[0] - 3, first[1]), Vector2(14, 6))


## One of the Valley's buildings (valley_art.gd) on tile row [param base_y],
## centered on [param tile_x]: solid, with its sign, and its windows lit at dusk.
func _valley_building(prop_name: String, sprite_name: String, tile_x: float, base_y: int, title: String, text: String) -> void:
	var tex := texture(B + sprite_name + ".png")
	building(prop_name, B + sprite_name + ".png", tile_x, base_y, title, text, 0, 0, 0.38)
	if _has(sprite_name + "_glow", B):
		_glow(sprite_name + "_glow", Vector2(tile_x * T + T / 2.0 - tex.get_width() / 2.0, base_y * T - tex.get_height()), 1.0, B)


func _ahwahnee_meadow() -> void:
	_begin(64, 36, 1927)
	_wall(6.0, 2.0, 2)
	_ellipse(34.0, 22.0, 20.0, 6.0, Terrain.MEADOW, 0.3)
	_ellipse(42.0, 24.0, 6.0, 2.0, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	_path([Vector2(-1, 15), Vector2(20, 15), Vector2(44, 14), Vector2(65, 15)], 2, Terrain.ROAD)
	# The Merced along the meadow's south side, on from the Village's river
	# (row 29 at the Village's east edge) toward Stoneman Bridge; Housekeeping
	# Camp's beach is its far bank, in the map below (ValleyAtlas).
	_water(AHWAHNEE_MEADOW_RIVER, 3, Terrain.RIVER, 0.5)
	_path([Vector2(-1, 26), Vector2(30, 27), Vector2(65, 27)], 1, Terrain.TRAIL, 0.6)
	_path([Vector2(22, 16), Vector2(26, 22), Vector2(30, 27)], 1, Terrain.TRAIL, 0.6)
	# The Yosemite Medical Clinic stands on the north side of the road at the
	# Village end, just east of Degnan's (the NPS Yosemite Guide's Village
	# map), with the Valley School beside it: level ground under the talus.
	fill(CLINIC_X - 4, 11, SCHOOL_X + 4, 14, Terrain.FOREST)
	_mark_open()
	# Room under the oaks, and round the clinic and the school.
	for o: Vector2i in [Vector2i(14, 21), Vector2i(24, 25), Vector2i(50, 19), Vector2i(58, 24)]:
		clear_trees(o.x - 3, o.y - 3, o.x + 3, o.y + 1)
	clear_trees(CLINIC_X - 4, 9, SCHOOL_X + 4, 14)

	start_region("AhwahneeMeadow", "ahwahnee_meadow", "Ahwahnee Meadow", Vector2(-119.5790, 37.7470))
	paint_ground()
	_save_ground_art("ground_ahwahnee_meadow", 1927)
	_place_wall("royal_arches", 105)
	var oaks := [Vector2i(14, 21), Vector2i(24, 25), Vector2i(50, 19), Vector2i(58, 24)]
	for i in oaks.size():
		instance_scene("res://scenes/objects/black_oak.tscn", foot(oaks[i].x, oaks[i].y), "BlackOak%d" % (i + 1))
	_info_sign("AhwahneeMeadowSign", foot(30, 16), "Ahwahnee Meadow",
		"The Ahwahneechee lived in villages along the Valley's meadows, gathering acorns from the black oaks. Park staff now burn the meadows now and then, as they did, to keep the conifers from taking over.")
	_info_sign("BlackOakSign", foot(18, 24), "California Black Oak",
		"The oaks drop their acorns in fall. Ground and leached in running water, they were the Valley's main food.")
	_valley_building("MedicalClinic", "medical_clinic", CLINIC_X, 14, "Yosemite Medical Clinic",
		"The Valley's clinic, just east of Degnan's: a small pharmacy and X-ray, and a paramedic ambulance on call day and night. In an emergency, call 911.")
	_valley_building("ValleySchool", "valley_school", SCHOOL_X, 14, "Yosemite Valley School",
		"A small public school for the children of the families who live and work in the Valley, with the Royal Arches for a backdrop.")
	_dress(70, 50)
	marker("clinic", CLINIC_X, 15.5)
	marker("school", SCHOOL_X, 15.5)
	place("Yosemite Medical Clinic", CLINIC_X, 13, 4)
	place("Yosemite Valley School", SCHOOL_X, 13, 4)
	marker("arrival", 30, 15.5)
	marker("west", 2, 15.5)
	marker("east", 61, 15.5)
	_river_rocks(AHWAHNEE_MEADOW_RIVER, 5)
	marker("meadow", 34, 22)
	marker("river_bank", 34, 28.5)
	marker("oaks", 18, 24)
	place("Ahwahnee Meadow", 34, 22, 18)
	# Church Bowl, the wall behind the clinic; the Royal Arches start above the hotel.
	place("Church Bowl", 11.5, 2.5, 0)
	region_exit("ToVillage", tile_pos(-0.5, 15.5), Vector2(12, 48), "Yosemite Village", "yosemite_village", "east_road")
	region_exit("ToAhwahnee", tile_pos(63.5, 15.5), Vector2(12, 48), "The Ahwahnee", "the_ahwahnee", "west_road")
	_finish("ahwahnee_meadow", 2.0)


# ================================================================ Housekeeping Camp

## Southside Drive east of the Village, on the Valley's south side:
## Housekeeping Camp's canvas-roofed cabins stand on the Merced's south bank
## (the river is Ahwahnee Meadow's, just over the top edge: ValleyAtlas),
## with their beach at the water; the road comes in from the Village at the
## top and swings south of the camp on its way to Curry Village; south of
## it the woods run up to the foot of the wall.
func _housekeeping_camp() -> void:
	_begin(64, 36, 1926)
	_south_wall(5.0, 1.5, 2)
	# The beach: the sand along the river's south bank, at the top edge.
	_ellipse(34.0, 0.0, 12.0, 2.0, Terrain.SAND)
	_ellipse(12.0, 0.0, 5.0, 1.2, Terrain.SAND)
	# Southside Drive: meets the Village's road where it runs off its east
	# edge (rows 3-4 here), then runs south of the camp.
	_path([Vector2(-1, 3), Vector2(6, 3), Vector2(12, 11), Vector2(30, 12), Vector2(50, 11), Vector2(65, 11)], 2, Terrain.ROAD)
	fill(14, 3, 50, 9, Terrain.CAMP)
	_path([Vector2(28, 10), Vector2(28, 9)], 2, Terrain.TRAIL)
	_path([Vector2(34, 3), Vector2(34, 1)], 1, Terrain.TRAIL)
	_ellipse(40.0, 20.0, 8.0, 3.0, Terrain.MEADOW, 0.3)
	_mark_open()

	# Room for Valley shuttle stop 12.
	clear_trees(18, 13, 22, 15)
	# The LeConte Memorial Lodge (the Sierra Club's 1903 granite lodge, now
	# the Yosemite Conservation Heritage Center) stands across the road
	# from the camp, under Glacier Point: the lodge, its sign and its host
	# are in the story overlay (scenes/story/content/housekeeping_camp.tscn),
	# so keep the woods off it and walk a path round its east side.
	clear_trees(33, 17, 41, 26)
	_path([Vector2(40.5, 13), Vector2(40.5, 23.5), Vector2(38.5, 24.3), Vector2(37, 24)], 1, Terrain.TRAIL)

	start_region("HousekeepingCamp", "housekeeping_camp", "Housekeeping Camp", Vector2(-119.5800, 37.7420))
	paint_ground()
	_save_ground_art("ground_housekeeping_camp", 1926)
	var n := 0
	for row: int in [5, 9]:
		for col in range(16, 50, 6):
			_tent_cabin(col + (2 if row == 9 else 0), row, (n * 11 + 4) % 64)
			n += 1
	# (named as they were before the camp moved up onto the river bank)
	for b: Array in [[20, 7, 16], [32, 7, 28], [44, 7, 40]]:
		decor("BearBox%d" % b[2], B + "bear_box.png", foot(b[0], b[1]), Vector2(14, 6))
	_info_sign("HousekeepingSign", foot(26, 11), "Housekeeping Camp",
		"Canvas-roofed cabins with concrete walls on the south bank of the Merced, rented since the 1920s for campers who brought their own bedding and cooked for themselves.")
	_dress(20, 50)
	shuttle("ShuttleHousekeeping", "Housekeeping Camp", foot(20, 15))
	marker("shuttle", 20, 13.5)
	marker("arrival", 30, 13.5)
	marker("west", 2, 3.5)
	marker("east", 61, 11.5)
	marker("camp", 28, 6)
	marker("beach", 34, 1)
	place("Housekeeping Camp", 30, 6, 14)
	place("Housekeeping Beach", 34, 1, 6)
	place("LeConte Memorial Lodge", 37, 21, 5)
	region_exit("ToVillage", tile_pos(-0.5, 3.5), Vector2(12, 48), "Yosemite Village", "yosemite_village", "southside_east")
	region_exit("ToCurry", tile_pos(63.5, 11.5), Vector2(12, 48), "Curry Village", "curry_village", "west_road")
	# West through the woods under the wall (Southside Woods, below the Village).
	marker("southside_woods", 1.0, 26.0)
	region_exit("ToSouthsideWoods", Vector2(0, 848), Vector2(24, 48), "Southside Woods", "southside_woods", "east")
	_finish("housekeeping_camp", 2.0)


# ================================================================ Upper Pines

## The campground between Curry Village and Happy Isles: sites in the pines,
## each with its tent, picnic table and bear box.
## Lower Pines' sites, between the road and the river in the Upper Pines scene.
const LOWER_PINES_SITES := [[8, 22], [15, 22], [21, 22], [27, 22], [38, 22], [44, 22], [50, 22], [57, 22]]
## The column of Lower Pines' shuttle stop (Valley shuttle stop 18).
const LOWER_PINES_STOP_X := 32


func _upper_pines() -> void:
	# On the Valley's south side, as Curry Village and Housekeeping are
	# (the ValleyAtlas): the Merced along the top, with North Pines over it,
	# Lower Pines between the river and the road, and Upper Pines south of
	# the road toward the wall below Glacier Point along the bottom.
	_begin(64, 48, 1964)
	_south_wall(5.0, 1.5, 2)
	_path([Vector2(-1, 27), Vector2(20, 26), Vector2(44, 27), Vector2(65, 26)], 2, Terrain.ROAD)
	var river := [Vector2(-1, 12), Vector2(30, 12), Vector2(65, 12)]
	_water(river, 4)
	# Tenaya Creek comes in from North Pines (Tenaya Creek, the map above)
	# and meets the Merced here, west of Clark's Bridge.
	_water([Vector2(7, -1), Vector2(7, 6), Vector2(8, 11)], 2, Terrain.CREEK, 0.3)
	# From Clark's Bridge north into North Pines.
	_path([Vector2(32.5, 10), Vector2(32.5, -1)], 2, Terrain.TRAIL, 0.2)
	var sites := [[10, 42], [18, 43], [26, 41], [34, 43], [42, 42], [50, 43], [14, 35], [24, 34], [36, 35], [46, 34], [54, 36]]
	for s: Array in LOWER_PINES_SITES + sites:
		fill(s[0] - 2, s[1] - 2, s[0] + 3, s[1] + 1, Terrain.CAMP)
	_path([Vector2(8, 29), Vector2(8, 39), Vector2(56, 39), Vector2(56, 29)], 1, Terrain.TRAIL, 0.3)
	# Lower Pines' loop, and a path on down to the river.
	_path([Vector2(12, 25), Vector2(12, 18), Vector2(52, 18), Vector2(52, 25)], 1, Terrain.TRAIL, 0.3)
	_path([Vector2(32, 18), Vector2(32, 16)], 1, Terrain.TRAIL, 0.4)
	_mark_open()

	# Room for Valley shuttle stop 18.
	clear_trees(LOWER_PINES_STOP_X - 2, 23, LOWER_PINES_STOP_X + 2, 25)

	# Room for Valley shuttle stop 15.
	clear_trees(18, 29, 22, 31)

	start_region("UpperPines", "upper_pines", "Upper Pines", Vector2(-119.5650, 37.7350))
	paint_ground()
	_save_ground_art("ground_upper_pines", 1964)
	_campsites("", sites)
	_campsites("LowerPines", LOWER_PINES_SITES)
	_info_sign("LowerPinesSign", foot(14, 25), "Lower Pines",
		"The campground between the road and the Merced, under ponderosa pines, with Half Dome up the Valley and the river a short walk from the sites. Clark's Bridge crosses to North Pines.")
	_info_sign("UpperPinesSign", foot(10, 30), "Upper Pines",
		"The Valley's biggest campground, under ponderosa pines and incense cedars. Keep every scrap of food in the bear box: black bears here know what a cooler looks like.")
	_dress(10, 60)
	shuttle("ShuttleUpperPines", "Upper Pines Campground", foot(20, 30))
	marker("shuttle", 20, 28.5)
	shuttle("ShuttleLowerPines", "Lower Pines Campground", foot(LOWER_PINES_STOP_X, 25))
	marker("shuttle_lower_pines", LOWER_PINES_STOP_X, 27)
	marker("lower_pines", 32, 21)
	marker("river_bank", 32, 16.5)
	place("Lower Pines", 32, 21, 12)
	# Clark's Bridge (laid by tools/seams/river_crossings.py) over to the gravel bar on the far bank.
	place("Clark's Bridge", 32.5, 13, 2.5)
	place("Pines Gravel Bar", 37, 7, 4)
	marker("arrival", 30, 27.5)
	marker("west", 2, 27.5)
	marker("east", 61, 27.5)
	marker("campground", 30, 37)
	place("Upper Pines", 30, 37, 16)
	region_exit("ToCurry", tile_pos(-0.5, 27.5), Vector2(12, 48), "Curry Village", "curry_village", "east_road")
	region_exit("ToHappyIsles", tile_pos(63.5, 27.5), Vector2(12, 48), "Happy Isles", "happy_isles", "west")
	marker("north", 32.5, 2)
	region_exit("ToTenayaCreek", tile_pos(32.5, -0.5), Vector2(48, 12), "Clark's Bridge, to North Pines and the stables", "tenaya_creek", "clarks_bridge")
	_finish("upper_pines", 2.0)


# ================================================================ Happy Isles

## The south-east corner of the Valley, where the Merced comes north out of
## its canyon between the Glacier Point side (south-west) and the foot of
## Grizzly Peak and Half Dome (east), splits round the two small islands,
## and turns west past the Pines. On the west bank: the shuttle stop and the
## Nature Center; the road crosses the river just below the isles to the
## trailhead, where the Mist Trail and the John Muir Trail set off south up
## the canyon, and the loop road runs north along the east bank toward
## Tenaya Creek and Mirror Lake. The map is open to the north (Tenaya Creek
## is the map above in the ValleyAtlas) and to the west (Upper Pines).
func _happy_isles() -> void:
	_begin(72, 48, 1915)
	# The Glacier Point side along the bottom, broken where the river and the
	# trail come up the canyon.
	for x in w:
		if x >= 35 and x <= 54:
			continue
		var top := h - 1 - int(6.0 + noise.get_noise_1d(x * 3.0 + 300.0) * 2.0)
		fill(x, top, x, h - 1, Terrain.CLIFF)
		fill(x, top - 2 - int(absf(noise.get_noise_1d(x * 5.0 + 340.0)) * 2.0), x, top - 1, Terrain.TALUS)
	# The foot of Grizzly Peak and Half Dome along the east edge.
	for y in h:
		var left := w - int(5.0 + noise.get_noise_1d(y * 3.0 + 500.0) * 1.5)
		fill(left, y, w - 1, y, Terrain.CLIFF)
		fill(left - 2 - int(absf(noise.get_noise_1d(y * 5.0 + 540.0)) * 2.0), y, left - 1, y, Terrain.TALUS)
	# The Merced: north out of the canyon, round the isles, west past the Pines.
	var main := [Vector2(46, 48), Vector2(45, 43), Vector2(42, 36), Vector2(40, 29), Vector2(40, 22), Vector2(40, 16)]
	_water(main, 3)
	var lower := [Vector2(40, 16), Vector2(37, 13), Vector2(28, 12), Vector2(-1, 12)]
	_water(lower, 4)
	var side := [Vector2(45, 40), Vector2(50, 33), Vector2(49, 25), Vector2(42, 21)]
	_water(side, 2)
	# Footbridges from the west bank onto the isles, and on to the east bank.
	_footbridge_ew(37, 44, 26)
	_footbridge_ew(38, 45, 33)
	_footbridge_ew(46, 53, 29)
	# The road from Upper Pines, past the shuttle stop, over the Happy Isles
	# bridge below the isles, and north along the east bank (the loop road).
	var water := kind.duplicate()
	_path([Vector2(-1, 27), Vector2(18, 27), Vector2(28, 26), Vector2(33, 21), Vector2(34, 18), Vector2(48, 18)], 2, Terrain.ROAD)
	_path([Vector2(48, 18), Vector2(54, 15), Vector2(56, 10), Vector2(56, -1)], 2, Terrain.ROAD)
	for i in w * h:
		if kind[i] == Terrain.ROAD and water[i] in [Terrain.RIVER, Terrain.CREEK]:
			kind[i] = Terrain.BRIDGE
	# The trailhead at the east end of the bridge, and the trail south up the
	# east bank into the canyon.
	_path([Vector2(48, 20), Vector2(53, 24), Vector2(54, 32), Vector2(52, 40), Vector2(51, 47)], 1, Terrain.TRAIL, 0.3)
	# Paths from the stop to the Nature Center and the footbridges.
	_path([Vector2(28, 28), Vector2(30, 31), Vector2(36, 31)], 1, Terrain.TRAIL, 0.3)
	_path([Vector2(31, 26), Vector2(36, 26)], 1, Terrain.TRAIL, 0.3)
	_mark_open()

	start_region("HappyIsles", "happy_isles", "Happy Isles", Vector2(-119.5585, 37.7325))
	paint_ground()
	_save_ground_art("ground_happy_isles", 1915)
	var mist_foot := foot(50, 43)
	_trail_door("MistTrail", mist_foot, "Mist Trail, up past Vernal and Nevada Falls", "illilouette", "nevada_fall_top", 150,
		"mist_trail", "The Mist Trail climbs past Vernal and Nevada Falls, and the Panorama Trail runs on along the rim to Glacier Point. The rim is still ahead of you: climb the Glacier Point Apron first, and the way up opens.", "glacier_point")
	_info_sign("HappyIslesSign", foot(47, 20), "Happy Isles",
		"The John Muir Trail starts here and runs about 211 miles to the summit of Mount Whitney. The Mist Trail shares its first mile and a half, up the canyon to the south.")
	_info_sign("MistTrailSign", foot(54, 27), "Mist Trail",
		"Up the Merced past Vernal Fall, 600 granite steps wet with spray, and on to the top of Nevada Fall. From there the Panorama Trail runs along the rim to Glacier Point.")
	_info_sign("NatureCenterSign", foot(30, 32), "Happy Isles Art and Nature Center",
		"A little stone building by the river, with exhibits on the Valley's animals, plants and rocks, and art classes in summer.")
	_info_sign("RockfallSign", foot(24, 36), "The 1996 rockfall",
		"In July 1996 a slab of granite the size of a building broke off the wall above, on the Glacier Point side, and hit the ground at over 250 miles an hour. Its air blast flattened a thousand trees around the Nature Center.")
	shuttle("ShuttleHappyIsles", "Happy Isles", foot(24, 25))
	_dress(20, 70)
	_river_rocks(main, 10)
	marker("arrival", 20, 27)
	marker("shuttle", 24, 26)
	marker("west", 2, 27.5)
	marker("north", 56.5, 2)
	marker("panorama", 51, 41)
	marker("isles", 44, 30)
	var snake_x := w - 1
	while snake_x > 0 and at(snake_x, 30) in [Terrain.CLIFF, Terrain.TALUS]:
		snake_x -= 1
	marker("snake_dike", snake_x, 30)
	place("Happy Isles", 44, 28, 14)
	place("Half Dome", 69, 8, 0)
	region_exit("ToUpperPines", tile_pos(-0.5, 27.5), Vector2(12, 48), "Upper Pines and Curry Village", "upper_pines", "east")
	region_exit("ToTenayaCreek", tile_pos(56.5, -0.5), Vector2(48, 12), "North to Tenaya Creek and Mirror Lake", "tenaya_creek", "south")
	_finish("happy_isles", 2.0)


## A footbridge across water running north-south: bridge tiles along rows
## [param y] and y+1 from column [param x0] to [param x1], over the water and
## its gravel bars.
func _footbridge_ew(x0: int, x1: int, y: int) -> void:
	for x in range(x0, x1 + 1):
		for dy in 2:
			if at(x, y + dy) in [Terrain.RIVER, Terrain.CREEK, Terrain.SAND]:
				put(x, y + dy, Terrain.BRIDGE)


# ================================================================ Tenaya Creek

## North of the Merced at the east end of the Valley, under the Royal Arches'
## east end and Washington Column: North Pines in the wedge between the
## Merced and Tenaya Creek, the stables north-east of Clark's Bridge, and the
## loop road from Happy Isles (the map below in the ValleyAtlas, at its
## east end) to the Mirror Lake junction, where the road to Mirror Lake
## crosses Tenaya Creek and runs on north-east under the wall. Tenaya Creek
## comes down from Mirror Lake (east), runs west along the north side of the
## stables and North Pines, and turns south into the Merced at North Pines'
## west tip (in Upper Pines, the map below at the west end).
## North Pines' sites, between the creek and the Merced.
const NORTH_PINES_SITES := [[15, 22], [22, 21], [28, 22], [15, 29], [22, 30], [28, 29]]


func _tenaya_creek() -> void:
	_begin(134, 36, 1851 + 3)
	_wall(5.0, 2.0, 3)
	var creek := [Vector2(135, 11), Vector2(126, 11.5), Vector2(118, 13), Vector2(100, 15), Vector2(80, 16), Vector2(60, 15),
		Vector2(42, 14), Vector2(24, 15), Vector2(12, 19), Vector2(8, 27), Vector2(7, 37)]
	_water(creek, 2, Terrain.CREEK, 0.4)
	_ellipse(78.0, 21.0, 10.0, 2.5, Terrain.MEADOW, 0.3)
	# North Pines: campsites between the creek and the river.
	for s: Array in NORTH_PINES_SITES:
		fill(s[0] - 2, s[1] - 2, s[0] + 3, s[1] + 1, Terrain.CAMP)
	# The stables' yard, north-east of Clark's Bridge.
	_ellipse(46.0, 21.0, 7.0, 2.5, Terrain.CAMP, 0.2)
	var water := kind.duplicate()
	# The loop road: up from Happy Isles to the Mirror Lake junction, west to
	# the stables; and from the junction over Tenaya Bridge toward Mirror Lake.
	_path([Vector2(118, 37), Vector2(118, 25), Vector2(100, 25), Vector2(70, 25), Vector2(52, 24), Vector2(40, 24)], 2, Terrain.ROAD)
	_path([Vector2(118, 25), Vector2(118, 9)], 2, Terrain.ROAD)
	for i in w * h:
		if kind[i] == Terrain.ROAD and water[i] in [Terrain.RIVER, Terrain.CREEK]:
			kind[i] = Terrain.BRIDGE
	# On to Mirror Lake as a trail (the paved road ends for cars here).
	_path([Vector2(119, 9), Vector2(124, 8.5), Vector2(135, 8.5)], 2, Terrain.TRAIL)
	# From Clark's Bridge north to the stables, and the campground loop.
	_path([Vector2(32.5, 37), Vector2(32.5, 28), Vector2(36, 25), Vector2(40, 24)], 2, Terrain.TRAIL, 0.2)
	_path([Vector2(31, 26), Vector2(12, 26), Vector2(12, 24)], 1, Terrain.TRAIL, 0.3)
	_mark_open()

	start_region("TenayaCreek", "tenaya_creek", "Tenaya Creek", Vector2(-119.5600, 37.7420))
	paint_ground()
	_save_ground_art("ground_tenaya_creek", 1854)
	_place_wall("tenaya", 109)
	_campsites("NorthPines", NORTH_PINES_SITES)
	decor("StablesBarn", B + "stables_barn.png", foot(44, 20), Vector2(100, 12))
	decor("StablesCorralBack", B + "stables_corral_back.png", foot(52, 21), Vector2(64, 8))
	decor("StablesCorralFront", B + "stables_corral_front.png", foot(52, 23), Vector2(64, 6))
	_info_sign("StablesSign", foot(40, 22), "The Valley stables",
		"The park's mules and horses live here, the pack strings that carry supplies to the High Sierra Camps and the trail crews' camps all summer.")
	_info_sign("NorthPinesSign", foot(31, 24), "North Pines",
		"A campground in the pines between the Merced and Tenaya Creek, which meet at its west end. Clark's Bridge crosses the river to Lower Pines.")
	_info_sign("TenayaCreekSign", foot(84, 19), "Tenaya Creek",
		"Tenaya Creek comes down Tenaya Canyon from Tenaya Lake, named for the Ahwahneechee leader Tenaya, through Mirror Lake and into the Merced at North Pines. It runs between Half Dome and Washington Column.")
	_info_sign("MirrorLakeJunctionSign", foot(116, 24), "Mirror Lake junction",
		"North over Tenaya Bridge: the road to Mirror Lake, a mile up the canyon. South: Happy Isles and the Mist Trail. West: the stables and North Pines.")
	shuttle("ShuttleNorthPines", "North Pines and the stables", foot(38, 22))
	_dress(30, 80)
	_scatter_decor("rock_granite", [Terrain.FOREST], 20, Rect2i(0, 6, 134, 30), 1)
	marker("arrival", 100, 25)
	marker("shuttle", 38, 23)
	marker("east", 131, 8.5)
	marker("south", 118.5, 34)
	marker("clarks_bridge", 32.5, 34)
	marker("creek", 84, 17)
	place("Tenaya Creek", 84, 17, 14)
	marker("north_pines", 21, 26)
	place("North Pines", 21, 26, 10)
	region_exit("ToHappyIsles", tile_pos(118.5, 35.5), Vector2(48, 12), "South to Happy Isles", "happy_isles", "north")
	region_exit("ToUpperPines", tile_pos(32.5, 35.5), Vector2(48, 12), "Clark's Bridge, to Lower Pines", "upper_pines", "north")
	region_exit("ToMirrorLake", tile_pos(133.5, 8.5), Vector2(12, 48), "Mirror Lake", "mirror_lake", "west")
	_finish("tenaya_creek", 2.0)


# ================================================================ Mirror Lake

## Tenaya Creek's shallow lake under Half Dome and Mount Watkins, filling
## in with sand; a meadow by midsummer. Washington Column (Astroman) is on
## the wall.
func _mirror_lake() -> void:
	_begin(72, 44, 1880)
	_wall(10.0, 2.0, 3)
	_ellipse(38.0, 25.0, 15.0, 6.0, Terrain.WET_MEADOW, 0.25)
	_ellipse(38.0, 24.0, 12.0, 4.5, Terrain.LAKE, 0.2)
	_water([Vector2(73, 22), Vector2(56, 23), Vector2(50, 24)], 2, Terrain.CREEK, 0.3)
	_water([Vector2(26, 26), Vector2(18, 32), Vector2(10, 38), Vector2(-1, 40)], 2, Terrain.CREEK, 0.3)
	_ellipse(38.0, 31.0, 14.0, 2.0, Terrain.SAND, 0.3)
	_path([Vector2(-1, 37), Vector2(16, 36), Vector2(24, 33), Vector2(52, 32), Vector2(60, 26), Vector2(62, 18)], 2, Terrain.TRAIL, 0.4)
	_path([Vector2(14, 34), Vector2(12, _foot_of_wall(12))], 1, Terrain.TRAIL, 0.4)
	_bridge(14, 33, 38, 2)
	# Past the cairn, a faint use trail along the gravel of the creek bank,
	# east into the boulders: the way to Crow's Camp.
	_path([Vector2(61, 25), Vector2(65, 26), Vector2(69, 25), Vector2(73, 25)], 2, Terrain.SAND, 0.3)
	# Both sides of the loop run on east off the edge into Tenaya Canyon
	# (laid on the finished map by tools/seams/mirror_lake_loop.py).
	_path([Vector2(62, 18), Vector2(72, 18)], 2, Terrain.TRAIL)
	_path([Vector2(56, 31), Vector2(72, 31)], 2, Terrain.TRAIL)
	_mark_open()

	start_region("MirrorLake", "mirror_lake", "Mirror Lake", Vector2(-119.5480, 37.7460))
	paint_ground()
	_save_ground_art("ground_mirror_lake", 1880)
	_place_wall("mirror_lake", 110)
	_info_sign("MirrorLakeSign", foot(30, 33), "Mirror Lake",
		"Tenaya Creek forms this seasonal lake below Half Dome. It is slowly filling with sand and gravel, and by late summer it is often a meadow.")
	_info_sign("WashingtonColumnSign", foot(16, 33), "Washington Column",
		"The granite pillar beside the Royal Arches. Astroman climbs its east face: when John Bachar, Ron Kauk and John Long freed it in 1975, it was the hardest long free climb in the world.")
	shuttle("ShuttleMirrorLake", "Mirror Lake Trailhead", foot(6, 36))
	sign_prop("Cairn", B + "crow_cairn.png", foot(62, 24), Vector2(12, 5), "A cairn",
		"Five flat stones stacked knee high beside the trail, where nothing needs marking. Past it, a faint path follows Tenaya Creek upstream into the boulders.")
	_dress(30, 60)
	marker("arrival", 10, 37)
	marker("shuttle", 6, 37)
	marker("west", 2, 37.5)
	marker("lakeshore", 38, 31)
	marker("astroman", 12, _foot_of_wall(12))
	marker("cairn", 68, 25.5)
	place("Mirror Lake", 38, 25, 14)
	place("Half Dome", 50, 3, 0)
	region_exit("ToTenayaCreek", tile_pos(-0.5, 37.5), Vector2(12, 48), "Tenaya Creek, to North Pines and the stables", "tenaya_creek", "east")
	# The loop goes on up Tenaya Canyon (build_tenaya_canyon.gd), both
	# sides of it straight off the east edge; Crow's Camp is reached from
	# there now (the strips of trail to the edge are laid above).
	marker("tenaya_canyon", 69, 18)
	marker("tenaya_canyon_south", 69, 31)
	region_exit("ToTenayaCanyon", tile_pos(71.5, 18), Vector2(12, 48), "Tenaya Canyon", "tenaya_canyon", "west")
	region_exit("ToTenayaCanyonSouth", tile_pos(71.5, 31), Vector2(12, 48), "Tenaya Canyon, the south side of the loop", "tenaya_canyon", "south_loop")
	_finish("mirror_lake", 2.0)


# ================================================================ Crow's Camp

## A secret: past the cairn at the end of the Tenaya Canyon trail (and the
## first one, at Mirror Lake), a use trail climbs along Tenaya
## Creek and threads up through a field of fallen boulders to a little camp
## under a granite overhang, with a bear box and a fire ring. Crow lives
## here (scenes/story/content/crows_camp.tscn). Not on any map.
func _crows_camp() -> void:
	_begin(48, 34, 1975)
	_wall(6.0, 2.0, 3)
	var creek := [Vector2(-1, 29), Vector2(14, 28), Vector2(28, 26), Vector2(40, 23), Vector2(49, 19)]
	_water(creek, 2, Terrain.CREEK, 0.5)
	# The boulder field: talus everywhere between the creek and the wall...
	for y in range(9, 26):
		for x in range(2, 47):
			if at(x, y) == Terrain.FOREST and noise.get_noise_2d(x * 2.0, y * 2.0) > -0.25:
				put(x, y, Terrain.TALUS)
	# ...but the camp's clearing under the overhang, and the one way up to it:
	# a winding ribbon of granite slab between the blocks.
	_ellipse(37.0, 13.0, 7.0, 3.0, Terrain.CAMP, 0.15)
	var way := [Vector2(-1, 25), Vector2(5, 25), Vector2(9, 22), Vector2(15, 21), Vector2(19, 18),
		Vector2(25, 17), Vector2(28, 14), Vector2(33, 13)]
	_path(way, 2, Terrain.GRANITE, 0.2)
	_mark_open()
	for y in h:
		for x in w:
			if at(x, y) == Terrain.GRANITE:
				no_trees[y * w + x] = 1

	start_region("CrowsCamp", "crows_camp", "Crow's Camp", Vector2(-119.5310, 37.7550))
	paint_ground()
	_save_ground_art("ground_crows_camp", 1975)
	_place_wall("crows_camp", 111)
	decor("Overhang", B + "crow_overhang.png", foot(37, 10), Vector2(CrowArt.OVERHANG_BASE, 14))
	decor("BearBox", B + "bear_box.png", foot(32, 12), Vector2(14, 6))
	var ring := decor("FireRing", B + "camp4_fire_ring.png", foot(39, 14) + Vector2(0, Camp4Art.FIRE_INSET), Vector2(22, 6))
	animate(ring, Camp4Art.FIRE_FRAMES, 8.0)
	night_light(ring, Vector2(0, -10), 60.0, 0.9, 0.35)
	ambient(ring, "sparks", Vector2(0, -14), Vector2(3, 1))
	ambient(ring, "smoke", Vector2(0, -18), Vector2(2, 1))
	decor("Stump", S + _pick("log_stump") + ".png", foot(42, 14), Vector2(10, 5))
	sign_prop("Cairn", B + "crow_cairn.png", foot(4, 23), Vector2(12, 5), "Another cairn",
		"The same five flat stones. Someone wants a few people to find the way, and not many.")
	# Big blocks crowding the slab, so the way up feels like a squeeze.
	var blocks := 0
	for i in way.size() - 1:
		var a: Vector2 = way[i]
		var b: Vector2 = way[i + 1]
		for k in 3:
			var p := a.lerp(b, (k + 0.5) / 3.0) + Vector2(0, -3 if (i + k) % 2 == 0 else 3)
			var c := Vector2i(p)
			if c.x < 1 or c.x >= w - 1 or at(c.x, c.y) != Terrain.TALUS:
				continue
			if (i + k) % 3 == 0:
				decor("Boulder%d" % blocks, B + "camp4_boulder.png", foot(p.x, p.y), Vector2(48, 12))
			else:
				_prop(_pick("rock_granite"), foot(p.x, p.y))
			blocks += 1
	_scatter_decor("rock_granite", [Terrain.TALUS], 30, Rect2i(0, 8, w, 20), 1)
	_scatter_decor("rock_mossy", [Terrain.FOREST], 8, Rect2i(0, 0, w, h), 1)
	_dress(10, 40)
	marker("arrival", 2, 25.5)
	marker("west", 2, 25.5)
	marker("camp", 36, 14)
	place("Crow's Camp", 37, 13, 8, false)
	# Past the cairn at the end of the trail in Tenaya Canyon
	# (build_tenaya_canyon.gd): the faint path comes in at this edge.
	region_exit("ToTenayaCanyon", tile_pos(-0.5, 25.5), Vector2(12, 48), "Back down Tenaya Creek", "tenaya_canyon", "cairn")
	_finish("crows_camp", 1.0)


# ================================================================ Little Yosemite Valley

## Above Nevada Fall the Merced runs slow and sandy through a flat valley in
## the fir forest, under the granite back of Half Dome and Liberty Cap: the
## backcountry camp at the end of the first day out. The Mist Trail comes in
## from the west, beside the river; the Half Dome Trail leaves from the
## north-east, up through the forest.
func _little_yosemite_valley() -> void:
	_begin(64, 40, 1875)
	_wall(6.0, 2.0, 3)
	var river := [Vector2(65, 31), Vector2(50, 33), Vector2(34, 31), Vector2(18, 34), Vector2(-1, 33)]
	_water(river, 3, Terrain.RIVER, 0.7)
	_ellipse(46.0, 27.0, 9.0, 2.5, Terrain.MEADOW, 0.3)
	_ellipse(14.0, 15.0, 6.0, 2.0, Terrain.MEADOW, 0.3)
	# The camp: a clearing of sand and duff, and the trail through it.
	_ellipse(30.0, 22.0, 8.0, 3.5, Terrain.CAMP, 0.2)
	_path([Vector2(-1, 27), Vector2(10, 26), Vector2(22, 23), Vector2(38, 21), Vector2(50, 17), Vector2(56, _foot_of_wall(56) + 1)], 1, Terrain.TRAIL, 0.5)
	_mark_open()
	# No trees in the clearing round the fire ring and the tent site.
	for y in range(16, 30):
		for x in range(20, 41):
			no_trees[y * w + x] = 1

	start_region("LittleYosemiteValley", "little_yosemite_valley", "Little Yosemite Valley", Vector2(-119.5135, 37.7317))
	paint_ground()
	_save_ground_art("ground_little_yosemite_valley", 1875)
	_place_wall("little_yosemite", 112)
	_trail_door("MistTrailDown", foot(4, 26), "Mist Trail, down past Nevada and Vernal Falls to Happy Isles", "happy_isles", "jmt", 150)
	_trail_door("HalfDomeTrail", foot(57, _foot_of_wall(57) + 1), "Half Dome Trail, up through the forest to Sub Dome", "half_dome", "trailhead", 90)
	# Up Sunrise Creek on the John Muir Trail and over the high trail to Echo
	# Valley (build_echo_creek.gd).
	_trail_door("SunriseCreekTrail", foot(52, 14), "John Muir Trail, up Sunrise Creek and over the high trail to Echo Valley", "echo_creek", "high_trail", 150)
	# Up the canyon into the Merced River wilderness section
	# (build_merced_river.gd), on toward Echo Valley and Merced Lake.
	_trail_door("MercedLakeTrail", foot(61, 26), "Merced River Trail, up the canyon toward Lost Valley, Echo Valley and Merced Lake", "merced_river", "west", 20)
	_info_sign("LittleYosemiteSign", foot(24, 21), "Little Yosemite Valley",
		"6,100 feet. Above Nevada Fall the Merced runs slow and sandy through a little valley of its own, carved by the same glaciers as the big one below. Half Dome's back rises over the north side. Backpackers camp here on the way to the Dome and the high country.")
	_info_sign("FoodStorageSign", foot(36, 21), "Bears and your food",
		"Black bears know this camp. Every scrap of food, trash and anything that smells (toothpaste too) goes in a bear canister at night, set well away from your tent. A bear that gets people's food once keeps coming back for it.")
	_info_sign("NevadaFallSign", foot(8, 29), "Nevada Fall",
		"Just downstream the Merced pours 594 feet over a granite lip. Liberty Cap stands over the fall on the north side, smooth and bare.")
	var fire := instance_scene("res://scenes/story/station.tscn", foot(28, 22), "CampFireRing")
	fire.set("station", "campfire")
	fire.set("display_name", "Backcountry fire ring")
	fire.set("texture", texture(B + "camp4_fire_ring.png"))
	fire.set("frames", Camp4Art.FIRE_FRAMES)
	fire.set("fps", 8.0)
	fire.set("ground_inset", Camp4Art.FIRE_INSET)
	fire.set("body_size", Vector2(24, 8))
	fire.set("reach_size", Vector2(28, 16))
	ambient(fire, "smoke", Vector2(0, -16), Vector2(2, 1))
	for stump in [Vector2(-24, 2), Vector2(24, 6)]:
		_prop("log_stump", foot(28, 22) + stump)
	var camp := instance_scene("res://scenes/objects/backcountry_camp.tscn", foot(34, 22), "BackcountryCamp")
	camp.set("wake_spot", "camp")
	_dress(40, 60, HIGH_FOREST_TABLE)
	_river_rocks(river, 8)
	marker("arrival", 6, 26.5)
	marker("jmt", 6, 26.5)
	marker("camp", 32, 23.5)
	marker("half_dome_trail", 55, _foot_of_wall(55) + 2.5)
	marker("river", 30, 29)
	marker("merced_lake_trail", 60, 27.5)
	marker("high_trail", 51, 16.5)
	place("Little Yosemite Valley", 30, 22, 14)
	place("Liberty Cap", 10, 3, 0)
	place("Half Dome", 46, 3, 0)
	_finish("little_yosemite_valley", 1.5)


# ================================================================ Half Dome

## The back of Half Dome, from Sub Dome to the summit, top to bottom: the
## lip of the northwest face along the top edge, the summit (big, and nearly
## flat), the steep granite back with the cables up it, the saddle at their
## foot, the bare granite steps of Sub Dome, and the forest the trail comes
## up through from Little Yosemite Valley. The cables are the only way
## between the saddle and the summit (HalfDomeCables, in the story overlay).
## The Diving Board juts out from the shoulder on the west; Snake Dike tops
## out on the summit's west side.
func _half_dome() -> void:
	_begin(56, 64, 1875 + 8842)
	# Granite everywhere above the forest, steep (cliff) except where it's
	# walked on: the summit and the saddle and Sub Dome below the cables.
	fill(0, 0, w - 1, 44, Terrain.CLIFF)
	_ellipse(28.0, 9.0, 21.0, 7.5, Terrain.GRANITE, 0.15, [Terrain.CLIFF])
	fill(0, 0, w - 1, 1, Terrain.CLIFF)
	_ellipse(28.0, 42.0, 15.0, 5.0, Terrain.GRANITE, 0.2, [Terrain.CLIFF])
	_ellipse(28.0, 47.0, 11.0, 4.0, Terrain.GRANITE, 0.2)
	# The shoulder out west to the Diving Board.
	_path([Vector2(16, 42), Vector2(10, 40), Vector2(5, 38)], 3, Terrain.GRANITE, 0.2)
	# The trail up through the forest and the switchbacks up Sub Dome.
	_path([Vector2(31, 65), Vector2(32, 58), Vector2(27, 54), Vector2(31, 50), Vector2(26, 47), Vector2(30, 44), Vector2(28, 41)], 1, Terrain.TRAIL, 0.3)
	_mark_open()
	for y in h:
		for x in w:
			if at(x, y) == Terrain.GRANITE:
				no_trees[y * w + x] = 1

	start_region("HalfDome", "half_dome", "Half Dome", Vector2(-119.5332, 37.7459))
	paint_ground()
	_save_ground_art("ground_half_dome", 8842)
	_trail_door("TrailDown", foot(33, 61), "Half Dome Trail, down to Little Yosemite Valley", "little_yosemite_valley", "half_dome_trail", 75)
	_info_sign("SummitSign", foot(34, 8), "Half Dome",
		"8,842 feet, and nearly flat on top: about 13 acres of bare granite. The northwest face drops 2,000 feet from the lip, straight down to Tenaya Canyon. George Anderson stood here first, in October 1875, at the top of the eyebolts he drilled up the back.")
	_info_sign("VisorSign", foot(22, 3), "The Visor",
		"The lip of the face juts out over the drop here like the brim of a cap. Stay back from the edge: there's nothing below it for 2,000 feet.")
	_info_sign("CablesSign", foot(33, 41), "The cables",
		"Two steel cables on posts, 400 feet up the back of the Dome at about 45 degrees, with a wooden board across the rock at each pair of posts. The Sierra Club put up the first cables in 1919, following the line of George Anderson's eyebolts. Rangers put the posts up in late May and take them down in October. Never go up in a storm: the cables draw lightning.")
	_info_sign("SubDomeSign", foot(20, 47), "Sub Dome",
		"Granite steps cut and stacked up the bare back of Sub Dome, the last climb before the cables. A ranger checks permits at its foot in summer.")
	_scatter_decor("rock_granite", [Terrain.GRANITE], 18, Rect2i(0, 0, w, h), 1)
	_dress(10, 50, HIGH_FOREST_TABLE)
	marker("arrival", 31, 60)
	marker("trailhead", 31, 60)
	marker("cables_foot", 28, 40)
	marker("summit", 28, 15)
	marker("snake_dike_top", 12, 10)
	marker("diving_board", 7, 39.5)
	place("Half Dome", 28, 9, 18)
	place("Sub Dome", 28, 46, 8)
	place("The Diving Board", 7, 39, 5)
	_finish("half_dome", 0.5)


# ================================================================ Southside Woods

## The woods on the Valley's south side, between Southside Drive (the
## Village's road, just over the top edge: ValleyAtlas) and the foot of the
## south wall: Four Mile Trailhead lies to the west and Housekeeping Camp to
## the east, and no road comes in; you walk in from any of them. The Old
## Village stood in the clearing off Sentinel Bridge, and the Valley Loop
## Trail runs along under the wall.
func _southside_woods() -> void:
	_begin(120, 32, 1864)
	_south_wall(5.5, 1.5, 2)
	# The Old Village's clearing, and a smaller meadow toward Housekeeping.
	_ellipse(40.0, 9.0, 14.0, 4.0, Terrain.MEADOW, 0.25)
	_ellipse(88.0, 12.0, 8.0, 3.0, Terrain.MEADOW, 0.3)
	_ellipse(20.0, 14.0, 5.0, 2.0, Terrain.MEADOW, 0.3)
	# The Valley Loop Trail along under the wall, off both ends into the
	# neighbours' woods, and the old road up from the clearing to Southside
	# Drive.
	var foot_row := func(x: int) -> int: return mini(_foot_of_south_wall(x) - 3, 22)
	_path([Vector2(-1, foot_row.call(0)), Vector2(24, foot_row.call(24)), Vector2(50, foot_row.call(50)),
		Vector2(76, foot_row.call(76)), Vector2(100, foot_row.call(100)), Vector2(120, foot_row.call(119))], 1, Terrain.TRAIL, 0.4)
	_path([Vector2(40, 10), Vector2(41, 4), Vector2(40, -1)], 1, Terrain.TRAIL, 0.4)
	_path([Vector2(40, 10), Vector2(46, 15), Vector2(50, foot_row.call(50))], 1, Terrain.TRAIL, 0.4)
	_mark_open()

	start_region("SouthsideWoods", "southside_woods", "Southside Woods", Vector2(-119.5880, 37.7380))
	paint_ground()
	_save_ground_art("ground_southside_woods", 1864)
	_info_sign("OldVillageSign", foot(37, 11), "The Old Village",
		"Yosemite's first village stood along this side of the river from the 1860s, with its hotels, store, studios and post office. In the 1920s the Park Service built a new village across the river, and the woods and meadow came back here.")
	_info_sign("LoopTrailSign", foot(52, foot_row.call(52) - 1), "Valley Loop Trail",
		"The Valley Loop Trail goes all the way around the Valley floor, much of it on old wagon roads in the woods along the foot of the walls. West, it passes Four Mile Trailhead; east, Housekeeping Camp.")
	_dress(50, 70)
	marker("arrival", 40, 10.5)
	marker("old_village", 40, 9)
	marker("west", 2, foot_row.call(2) + 0.5)
	marker("east", 117, foot_row.call(117) + 0.5)
	marker("loop_trail", 76, foot_row.call(76) + 0.5)
	place("Southside Woods", 70, 14, 30)
	place("Old Village Site", 40, 9, 9)
	# Sentinel Rock stands on the south wall above the Chapel.
	place("Sentinel Rock", 76.5, 28, 0)
	# Walking ways out along the whole edges shared with the neighbours
	# (seams): up to the Village's road, west to Four Mile, east to
	# Housekeeping.
	marker("village", 40, 1.0)
	region_exit("ToVillage", Vector2(1296, 0), Vector2(48, 12), "Yosemite Village", "yosemite_village", "southside_woods")
	region_exit("ToFourMile", Vector2(0, 704), Vector2(24, 48), "Four Mile Trailhead", "four_mile_trailhead", "southside_woods")
	region_exit("ToHousekeeping", Vector2(3840, 672), Vector2(24, 48), "Housekeeping Camp", "housekeeping_camp", "southside_woods")
	_finish("southside_woods", 2.0)
