extends "res://tools/hubs/build_outer_hub.gd"
## Builds the Mariposa Grove of Giant Sequoias, Yosemite's largest grove,
## four miles south of Wawona by Highway 41 and six by the trail.
## Run tools/hubs/rebuild_mariposa_grove.sh, which runs this:
##
##   godot --headless --path . res://tools/hubs/build_mariposa_grove.tscn
##
## and then moves the scene and the art onto the game's 32px grid, paints
## its ground, dresses it and draws its normal maps. Story NPCs and items go
## in scenes/story/content/mariposa_grove.tscn, and the cabin's door in
## scenes/story/doors/mariposa_grove.tscn, so a rebuild keeps them.
##
## North is at the top, and the real layout is kept, squeezed: the grove
## lies on a slope facing south-west, so the walk is uphill from the bottom
## left to the top right.
##
## - Highway 41 runs down the left edge: north to Wawona, south past the
##   South Entrance station to Oakhurst, out of the park.
## - The Welcome Plaza (2018) by the entrance, where cars stop now: its
##   lot, building and the shuttle. From it the shuttle road and, beside it,
##   the Washburn Trail (2 miles, 500 feet up, through pines killed by the
##   Washburn Fire of 2022) climb east to the grove's Arrival Area.
## - The lower grove, east of the Arrival Area: the Big Trees Loop round the
##   Fallen Monarch, on a boardwalk over a wet meadow; then the Grizzly Giant
##   Loop: the Bachelor and Three Graces, the Grizzly Giant, and just north
##   of it the California Tunnel Tree, which the trail walks through.
## - The Mariposa Grove Trail, the old road grade, north up the slope past
##   the Faithful Couple and the Clothespin Tree to the upper grove.
## - The upper grove: the Mariposa Grove Cabin (the museum, on the site of
##   Galen Clark's cabin) and the Columbia Tree beside it; the Guardians Loop
##   round the Telescope Tree, the fallen Wawona Tunnel Tree and the Galen
##   Clark Tree; and Wawona Point at the north tip, over the Wawona basin.
## - From the top, the trail down to Wawona leaves to the north-west.

const MariposaGroveArt = preload("res://tools/hubs/mariposa_grove_art.gd")
const WawonaArt = preload("res://tools/hubs/wawona_art.gd")
const WW := "res://assets/sprites/wawona/"
const MG := "res://assets/sprites/mariposa_grove/"
const GEO := Vector2(-119.6075, 37.5185)
const W := 150
const H := 110
## Highway 41's column.
const HWY := 7
## Where the giants grow: the lower grove and the upper grove.
const LOWER := Rect2i(58, 52, 70, 46)
const UPPER := Rect2i(84, 6, 60, 38)


func _ready() -> void:
	print("== Mariposa Grove art")
	MariposaGroveArt.new().save_mariposa_grove()
	load_flora()
	import_assets()
	print("== Mariposa Grove region")
	_grove()
	print("Done")
	get_tree().quit()


func _layout() -> void:
	init_grid(W, H, Terrain.FOREST)
	rng.seed = 1864
	noise.seed = 1864
	noise.frequency = 0.1
	# The Washburn Fire's scar on the slope above the trail: brush coming
	# back under the dead pines.
	_ellipse(38, 71, 14, 6, Terrain.SCRUB, 0.4)
	_ellipse(24, 96, 9, 6, Terrain.SCRUB, 0.35)
	# Small wet meadows where springs seep out of the slope: the one the Big
	# Trees Loop's boardwalk crosses, and others up the grove.
	_ellipse(68, 83, 6, 2.6, Terrain.WET_MEADOW, 0.25)
	_ellipse(80, 90, 4, 2, Terrain.WET_MEADOW, 0.3)
	_ellipse(116, 34, 5, 2.4, Terrain.WET_MEADOW, 0.3)
	_ellipse(128, 48, 4, 2, Terrain.WET_MEADOW, 0.3)
	_ellipse(120, 82, 5, 2.4, Terrain.MEADOW, 0.3)
	# Wawona Point: a granite knob at the grove's north tip, bare on top.
	_ellipse(80, 5, 8, 4.5, Terrain.GRANITE, 0.35)
	_ellipse(73, 3, 3, 2, Terrain.GRANITE, 0.4)
	# Highway 41.
	_path([Vector2(HWY, -1), Vector2(HWY, 40), Vector2(HWY + 1, 70), Vector2(HWY, 111)], 2, Terrain.ROAD)
	# The Welcome Plaza's lot and the spur in from the highway.
	_path([Vector2(HWY, 84), Vector2(12, 84)], 2, Terrain.ROAD)
	fill(9, 79, 27, 89, Terrain.PARKING)
	fill(13, 74, 24, 78, Terrain.PAVED)
	# The shuttle road up to the Arrival Area.
	_path([Vector2(27, 86), Vector2(34, 88), Vector2(42, 87), Vector2(48, 90), Vector2(55, 90)], 2, Terrain.ROAD)
	# The Washburn Trail, beside it and a little above.
	_path([Vector2(24, 76), Vector2(31, 76), Vector2(38, 78), Vector2(45, 81), Vector2(52, 84), Vector2(56, 85)], 1, Terrain.TRAIL, 0.3)
	# The Arrival Area: the shuttle's turnaround and the plaza by the restrooms.
	fill(54, 86, 64, 92, Terrain.PAVED)
	# The Big Trees Loop: a boardwalk over the wet meadow and back round the
	# Fallen Monarch.
	var walk := []
	for y in range(80, 87):
		for x in range(60, 77):
			walk.append(at(x, y) == Terrain.WET_MEADOW)
	_path([Vector2(64, 86), Vector2(66, 84), Vector2(74, 84)], 1, Terrain.TRAIL)
	for y in range(80, 87):
		for x in range(60, 77):
			if at(x, y) == Terrain.TRAIL and walk[(y - 80) * 17 + (x - 60)]:
				put(x, y, Terrain.BRIDGE)
	_path([Vector2(74, 84), Vector2(74, 79), Vector2(66, 77), Vector2(63, 80), Vector2(64, 86)], 1, Terrain.TRAIL, 0.2)
	# The Grizzly Giant Loop: up past the Bachelor and Three Graces to the
	# Grizzly Giant and through the Tunnel Tree, and back down the west side.
	_path([Vector2(74, 81), Vector2(82, 81), Vector2(90, 77), Vector2(97, 74), Vector2(102, 71), Vector2(107, 66),
		Vector2(108, 62), Vector2(108, 56)], 1, Terrain.TRAIL, 0.2)
	_path([Vector2(108, 56), Vector2(102, 57), Vector2(96, 62), Vector2(88, 70), Vector2(80, 76), Vector2(74, 79)], 1, Terrain.TRAIL, 0.3)
	# The Mariposa Grove Trail: the old road grade, north up the slope.
	_path([Vector2(108, 56), Vector2(104, 50), Vector2(101, 46), Vector2(97, 41), Vector2(96, 36), Vector2(99, 30)], 2, Terrain.TRAIL, 0.2)
	# The cabin's clearing.
	_ellipse(101, 27, 6, 3.2, Terrain.CAMP, 0.25, [Terrain.FOREST, Terrain.TRAIL])
	# The Guardians Loop round the upper grove.
	_path([Vector2(103, 25), Vector2(106, 20), Vector2(112, 17), Vector2(120, 18), Vector2(124, 14), Vector2(116, 10),
		Vector2(104, 10), Vector2(94, 12), Vector2(91, 17), Vector2(95, 22), Vector2(99, 25)], 1, Terrain.TRAIL, 0.25)
	# Out to Wawona Point.
	_path([Vector2(94, 12), Vector2(88, 9), Vector2(83, 6)], 1, Terrain.TRAIL, 0.2)
	# The trail down to Wawona, off to the north-west.
	_path([Vector2(88, 9), Vector2(78, 11), Vector2(66, 14), Vector2(54, 15), Vector2(42, 13), Vector2(30, 12)], 1, Terrain.TRAIL, 0.3)
	_mark_open()
	clear_trees(9, 72, 29, 91) # the plaza and its lot
	clear_trees(52, 84, 66, 94) # the Arrival Area
	clear_trees(95, 23, 107, 30) # the cabin's clearing
	clear_trees(68, 0, 92, 13) # Wawona Point and the view off it
	clear_trees(95, 67, 113, 76) # in front of the Grizzly Giant and the Tunnel Tree


func _grove() -> void:
	_layout()
	start_hub("MariposaGrove", "mariposa_grove", "Mariposa Grove", GEO)
	# Wawona's hub: its drives, its map pin, its trout and its weather.
	_root.hub_id = "wawona"
	paint_ground()
	_save_ground_art("ground_mariposa_grove", 1864)
	_place_entrance()
	_place_arrival()
	_place_lower_grove()
	_place_upper_grove()
	_place_point()
	_place_giants()
	_place_exits()
	_place_markers()
	_dress_grove()
	_finish("mariposa_grove", 3.0)


func _place_entrance() -> void:
	_lit("EntranceStation", MG, "entrance_station", HWY + 3.0, 96, "South Entrance",
		"Highway 41 enters the park here from Oakhurst and Fresno. Wawona is four miles on, the Valley thirty-five.")
	_lit("WelcomePlaza", WW, "welcome_plaza", 18.5, 78, "Mariposa Grove Welcome Plaza",
		"Cars stop here now. Since the grove reopened in 2018 the road up to the big trees is for the shuttle, and the old parking lot among them is gone, so their roots have room again. Walk up the Washburn Trail, two miles, or ride.")
	decor("GroveShuttle", WW + "grove_shuttle.png", foot(21, 88), Vector2(64, 10))
	instance_scene("res://scenes/objects/travel_point.tscn", foot(12.5, 80), "Travel_Mariposa_Grove_Welcome_Plaza").set("label", "Mariposa Grove Welcome Plaza")
	var CS_ := "res://assets/sprites/curry/"
	for c: Array in [[13.5, 82.6, 4], [15.5, 82.6, 9], [21.5, 82.6, 1], [13.5, 87.6, 6], [26, 87.6, 2]]:
		decor("Car%d" % (int(c[0]) * 100 + int(c[1])), CS_ + "car_%d.png" % c[2], foot(c[0], c[1]), Vector2(24, 12))
	_info_sign("Sign_Mariposa_Grove", foot(25, 77), "Mariposa Grove",
		"About 500 mature giant sequoias grow in this grove, the largest in Yosemite. With the Valley it was set aside in the Yosemite Grant of 1864, the first land the nation protected for everyone.")
	decor("WashburnTrailSign", MG + "trail_sign_plaza.png", foot(27, 75.5), Vector2(6, 4))
	_info_sign("Sign_Washburn_Trail", foot(28, 75), "Washburn Trail",
		"Two miles and about 500 feet up to the grove's Arrival Area. In July 2022 the Washburn Fire started beside this trail and burned nearly 5,000 acres; the black pines are its mark. The sequoias, thick-barked and cleared around by years of prescribed burns, came through.")


func _place_arrival() -> void:
	_lit("ArrivalRestrooms", MG, "arrival_restrooms", 60, 86, "Arrival Area",
		"Restrooms and water at the grove's Arrival Area, 5,600 feet up, where the shuttle turns around. The trails start here.")
	decor("ArrivalShuttle", WW + "grove_shuttle.png", foot(58, 91), Vector2(64, 10))
	decor("ArrivalTrailSign", MG + "trail_sign_arrival.png", foot(62.5, 92.5), Vector2(6, 4))
	_info_sign("Sign_Grove_Trails", foot(65, 92.5), "Grove trails",
		"Big Trees Loop: 0.3 mile, flat, around the Fallen Monarch. Grizzly Giant Loop: 2 miles, 300 feet up. Guardians Loop: 6.5 miles to the upper grove and the cabin. Wawona Point: 7 miles there and back, 1,200 feet up. Stay on the trails: a sequoia's roots run shallow and far.")


func _place_lower_grove() -> void:
	_prop("tree_fallen_monarch", foot(68, 79), "FallenMonarch")
	_info_sign("FallenMonarchSign", foot(70, 81), "The Fallen Monarch",
		"This sequoia fell hundreds of years ago, and its wood is so full of tannin that it has hardly rotted. In 1899 a troop of cavalry and their horses posed standing on top of it.")
	_prop("tree_sequoia_giant_a", foot(84, 78), "Bachelor")
	for i in 3:
		_prop("tree_sequoia_giant_c", foot(89.5 + i * 2.6, 75.5 + (i % 2) * 0.8), "ThreeGraces%d" % i)
	_info_sign("ThreeGracesSign", foot(87, 80), "The Bachelor and Three Graces",
		"Three sequoias grow so close their roots are bound together, and if one falls, all three will. The Bachelor stands a little apart.")
	_prop("tree_grizzly_giant", foot(101, 67), "GrizzlyGiant")
	_info_sign("Sign_Grizzly_Giant", foot(93.5, 71.5), "Grizzly Giant",
		"One of the oldest sequoias in the grove, some 2,000 to 3,000 years old, about 209 feet tall and 92 feet round. Its first limb, out over the trail, is thicker than most trees.")
	_prop("tree_tunnel", foot(108, 60), "CaliforniaTunnelTree")
	_info_sign("Sign_California_Tunnel_Tree", foot(111, 62), "California Tunnel Tree",
		"A tunnel was cut through this living sequoia in 1895 so stagecoaches could drive through. The tree is still alive, and you can walk through it.")
	# low post-and-rail fence round the Grizzly Giant's roots
	for x in range(95, 102, 2):
		decor("GrizzlyFence%d" % x, WW + "fence_h.png", foot(x, 70.2), Vector2(32, 4))


func _place_upper_grove() -> void:
	_mg_tree("FaithfulCouple", "tree_faithful_couple", 98.5, 47, [base_rect(Vector2(58, 12))])
	_info_sign("Sign_Faithful_Couple", foot(101, 49), "The Faithful Couple",
		"Two sequoias that grew up side by side until their trunks fused into one at the foot. Above it they still stand apart, each with its own crown.")
	_mg_tree("ClothespinTree", "tree_clothespin", 93, 39, [Rect2(-26, -10, 15, 10), Rect2(11, -10, 15, 10)])
	_info_sign("Sign_Clothespin_Tree", foot(96, 41), "Clothespin Tree",
		"Fire after fire burned into this tree's foot until it stood on two legs, with a gap seventy feet high and wide enough to drive through. It still lives.")
	_lit("GroveMuseum", MG, "grove_cabin", 101, 26, "Mariposa Grove Cabin",
		"A log cabin of 1930, on the site of the cabin Galen Clark built here in 1858, when he was the grove's first Guardian. Inside, a little museum of the big trees.")
	_prop("tree_sequoia_giant_a", foot(108, 28), "ColumbiaTree")
	_info_sign("Sign_Columbia_Tree", foot(110, 30), "Columbia Tree",
		"The tallest tree in the grove, about 285 feet, as high as a twenty-five story building.")
	_mg_tree("TelescopeTree", "tree_telescope", 106.5, 19, [base_rect(Vector2(40, 10))])
	_info_sign("Sign_Telescope_Tree", foot(103.5, 21), "Telescope Tree",
		"Fire hollowed this living tree from its foot to its top. Step in through the burned doorway and look up: the sky shows through the trunk, as at the end of a telescope.")
	_mg_tree("FallenWawonaTunnelTree", "tree_fallen_wawona_tunnel", 123, 15, [Rect2(-98, -16, 166, 14)])
	_info_sign("Sign_Wawona_Tunnel_Tree", foot(117, 18), "Fallen Wawona Tunnel Tree",
		"The most famous tree in the world, once. Its tunnel was cut in 1881 and stages and then cars drove through it for 88 years, until under a heavy load of snow in the winter of 1968 to 1969 it fell. Cutting the tunnel had weakened it.")
	_prop("tree_sequoia_giant_b", foot(90, 15), "GalenClarkTree")
	_info_sign("Sign_Galen_Clark_Tree", foot(92.5, 17), "Galen Clark Tree",
		"The first sequoia Galen Clark saw when he came on the grove in 1857. He counted the big trees, built his cabin among them, and kept them for the State for twenty-four years.")


func _mg_tree(node_name: String, sprite_name: String, x: float, y: float, feet: Array) -> void:
	var body := prop_body(node_name, MG + sprite_name + ".png", feet)
	(body.get_node("Sprite") as Sprite2D).offset.y += 3
	body.position = foot(x, y)
	_entities.add_child(body)


func _place_point() -> void:
	_info_sign("Sign_Wawona_Point", foot(78, 6), "Wawona Point",
		"6,810 feet, the top of the grove. Below to the north the whole Wawona basin: the meadow and the golf course, the hotel's white roofs, the South Fork winding west, and Wawona Dome above it all. The Chowchilla Mountains line the west.")
	decor("PointTrailSign", MG + "trail_sign_point.png", foot(86.5, 10.5), Vector2(6, 4))
	for b: Array in [[76, 3], [84, 4], [79, 8], [72, 5]]:
		_prop(_pick("rock_granite"), foot(b[0], b[1]))


## The giants, in clumps and alone, through the lower and upper groves, and
## a few on the slope between.
func _place_giants() -> void:
	var named: Array[Vector2] = [Vector2(84, 78), Vector2(89.5, 75.5), Vector2(92, 76.3), Vector2(94.7, 75.5), Vector2(101, 67),
		Vector2(108, 60), Vector2(98.5, 47), Vector2(93, 39), Vector2(108, 28), Vector2(106.5, 19), Vector2(90, 15), Vector2(101, 26)]
	var giants := named.duplicate()
	var keep_out := [Rect2(58, 75, 20, 14), Rect2(104, 56, 9, 12), Rect2(94, 62, 14, 12), Rect2(110, 8, 24, 13), Rect2(116, 12, 10, 5), Rect2(94, 22, 14, 7), Rect2(70, 0, 20, 10)]
	for zone: Array in [[LOWER, 18], [UPPER, 16], [Rect2i(92, 40, 30, 14), 5]]:
		var r: Rect2i = zone[0]
		var placed := 0
		var tries := 0
		while placed < int(zone[1]) and tries < 900:
			tries += 1
			var p := Vector2(rng.randi_range(r.position.x + 1, r.end.x - 2), rng.randi_range(r.position.y + 1, r.end.y - 1))
			var t := Vector2i(p)
			if t.x >= W - 2 or t.y >= H - 1:
				continue
			if not at(t.x, t.y) in [Terrain.FOREST] or no_trees[t.y * w + t.x] \
					or _any_kind(t.x, t.y, [Terrain.TRAIL, Terrain.PAVED, Terrain.ROAD, Terrain.BRIDGE, Terrain.CAMP], 2):
				continue
			# in clumps of two to four, with open forest between: near the
			# last one placed, or a new clump well away from the others
			if placed % 3 != 0 and giants.size() > named.size():
				var last: Vector2 = giants[-1]
				var a := rng.randf() * TAU
				p = (last + Vector2(cos(a), sin(a)) * rng.randf_range(3.2, 4.6)).round()
				t = Vector2i(p)
				if not r.has_point(t) or t.x >= W - 2 or t.y >= H - 1 or not at(t.x, t.y) in [Terrain.FOREST] or no_trees[t.y * w + t.x] \
						or _any_kind(t.x, t.y, [Terrain.TRAIL, Terrain.PAVED, Terrain.ROAD, Terrain.BRIDGE, Terrain.CAMP], 2):
					continue
				if giants.any(func(g: Vector2) -> bool: return g != last and g.distance_to(p) < 3.2):
					continue
			elif giants.any(func(g: Vector2) -> bool: return g.distance_to(p) < 9.0):
				continue
			if keep_out.any(func(k: Rect2) -> bool: return k.has_point(p)):
				continue
			giants.append(p)
			_prop("tree_sequoia_giant_" + "abc"[rng.randi() % 3], foot(p.x, p.y))
			placed += 1
	# young sequoias come up where the prescribed burns bared the soil
	for i in 10:
		var p := Vector2(rng.randi_range(LOWER.position.x, LOWER.end.x), rng.randi_range(LOWER.position.y, LOWER.end.y))
		var tp := Vector2i(p)
		if at(tp.x, tp.y) == Terrain.FOREST and not giants.any(func(g: Vector2) -> bool: return g.distance_to(p) < 5.0) \
				and not _any_kind(tp.x, tp.y, [Terrain.TRAIL, Terrain.PAVED, Terrain.ROAD, Terrain.BRIDGE], 2):
			_prop("tree_white_fir", foot(p.x, p.y))
	# pines killed by the Washburn Fire, along the trail
	for i in 14:
		var p := Vector2(rng.randi_range(26, 54), rng.randi_range(64, 82))
		var t := Vector2i(p)
		if at(t.x, t.y) in [Terrain.SCRUB, Terrain.FOREST] and not _any_kind(t.x, t.y, [Terrain.TRAIL, Terrain.ROAD], 1):
			_mg_tree("BurnedSnag%d" % i, "tree_burned_snag", p.x, p.y, [base_rect(Vector2(8, 5))])


func _place_exits() -> void:
	_long_road("Hwy41North", tile_pos(HWY + 0.5, -0.5), Vector2(64, 16), "Wawona Road north, to Wawona",
		"wawona", "grove_road", 10, 4.0)
	_road_out("Hwy41South", tile_pos(HWY + 0.5, H - 0.5), Vector2(64, 16), "Highway 41 south",
		"Highway 41 leaves the park at the South Entrance and winds down through the foothills to Oakhurst.")
	_trail_door("WawonaTrail", foot(30, 12.5), "Trail down to Wawona, 6 miles", "wawona", "grove_trail", 150)


func _place_markers() -> void:
	marker("arrival", 14, 85)
	marker("welcome_plaza", 19, 81)
	marker("hwy41_north", HWY + 2.5, 4)
	marker("wawona_trail", 33, 13.5)
	marker("washburn_trail", 40, 80)
	marker("arrival_area", 59, 89)
	marker("mariposa_grove", 59, 89)
	marker("fallen_monarch", 72, 84)
	marker("bachelor", 82, 82)
	marker("grizzly_giant", 99, 72)
	marker("tunnel_tree", 108, 64)
	marker("faithful_couple", 102, 50)
	marker("clothespin_tree", 97, 42)
	marker("cabin", 101, 29)
	marker("upper_grove", 112, 17)
	marker("wawona_point", 80, 7)
	marker("south_entrance", HWY + 3, 98)
	place("Mariposa Grove Welcome Plaza", 19, 82, 9)
	place("Washburn Trail", 40, 80, 10, false)
	place("Mariposa Grove", 92, 66, 30)
	place("Grizzly Giant", 101, 69, 4, false)
	place("California Tunnel Tree", 108, 61, 3, false)
	place("Faithful Couple", 98.5, 48, 3, false)
	place("Clothespin Tree", 93, 40, 3, false)
	place("Mariposa Grove Cabin", 101, 28, 5, false)
	place("Upper Grove", 110, 18, 16)
	place("Wawona Point", 80, 6, 7)
	place("South Entrance", HWY + 3, 96, 6, false)


## Sugar pine, white fir and incense cedar between the giants, dogwood under
## them, ponderosa and black oak lower down by the highway.
func _dress_grove() -> void:
	_reserve_entities(1, 3)
	var all := Rect2i(0, 0, w, h)
	_fringe_trees([Terrain.FOREST], 3, 0.6, [["tree_sugar_pine", 3.0], ["tree_white_fir", 3.0], ["tree_incense_cedar", 2.4],
		["tree_ponderosa", 1.2], ["tree_dogwood", 1.2], ["tree_black_oak", 0.4]], 2, 24.0)
	_fringe_trees([Terrain.SCRUB], 6, 0.25, [["tree_ponderosa", 1.0], ["tree_black_oak", 1.0]], 1, 40.0)
	_scatter_decor("plant_manzanita", [Terrain.SCRUB, Terrain.GRANITE], 30, all, 0)
	_scatter_decor("plant_chamise", [Terrain.SCRUB], 10, all, 0)
	_scatter_decor("plant_fern", [Terrain.FOREST], 90, all, 1)
	_scatter_decor("plant_bracken", [Terrain.FOREST], 50, all, 1)
	_scatter_decor("plant_shrub", [Terrain.FOREST], 30, all, 2)
	_scatter_decor("plant_lupine", [Terrain.FOREST, Terrain.MEADOW], 16, all, 1)
	_scatter_decor("plant_mushrooms", [Terrain.FOREST], 10, all, 2)
	_scatter_decor("plant_cornlily", [Terrain.WET_MEADOW], 12, all, 0)
	_scatter_decor("plant_tall_grass", [Terrain.WET_MEADOW, Terrain.MEADOW], 24, all, 0)
	_scatter_decor("plant_wildflowers", [Terrain.MEADOW], 12, all, 1)
	_scatter_decor("rock_granite", [Terrain.FOREST], 10, all, 2)
	_scatter_decor("rock_granite", [Terrain.GRANITE], 14, all, 1)
	_scatter_decor("log_fallen", [Terrain.FOREST], 14, all, 2)
	_scatter_decor("log_stump", [Terrain.FOREST, Terrain.SCRUB], 8, all, 2)
