extends "res://tools/hubs/build_outer_hub.gd"
## Builds Clouds Rest (9,926 feet, 37.7676 N 119.4897 W): the Sunrise Trail
## from Tenaya Lake to the Sunrise Lakes junction, the Forsyth Trail south
## through the woods, and the Clouds Rest Trail up the north-east ridge to
## the summit, the highest point above Yosemite Valley, and down its south
## face toward Little Yosemite Valley.
##
## North is at the top, squeezed so it can be walked. The Sunrise Trail comes
## up the switchbacks from Tenaya Lake to the north edge and the junction
## flat on the end of a ridge (about 9,200 feet). The Sunrise Lakes trail goes
## east from there, to the Sunrise Lakes and Sunrise High Sierra Camp; the
## Forsyth Trail goes south: down a granite slope, past a small meadow and its
## stream, boulders, a pond, two more stream crossings and a mile of level
## lodgepole woods to a flat where people camp and the Clouds Rest Trail
## branches off. The Forsyth bends east from there and goes down into Sunrise
## Creek. The Clouds Rest Trail climbs west through red fir and western white
## pine, out onto open slabs with Jeffrey pines, and up the knife-edge: the
## ridge runs north-east to south-west, a few strides wide, stacked granite
## plates with the north-west face falling away 4,500 feet into Tenaya Canyon
## on the right and steep broken slabs on the left, to the summit at its
## south-west end. From the top the trail drops down the south face toward the
## John Muir Trail and Little Yosemite Valley; the ridge goes on west toward
## the Quarter Domes and Half Dome, with no trail.
##
## The north-west of the map is the canyon: the drop
## (assets/sprites/clouds_rest/clouds_rest_view.png) shows the painting of
## the view west (clouds_rest_vista_art.gd): Half Dome from above and behind,
## Mount Watkins across the canyon, the Valley far off, Tenaya Lake up the
## canyon and Mount Hoffmann.
##
## Every way out is a long trail (a timed RegionDoor). Run
## tools/hubs/rebuild_clouds_rest.sh to build, move onto the 32px grid, paint
## native 32px ground, dress wild clutter, and make normal maps and water
## cells.

const VistaArt = preload("res://tools/hubs/clouds_rest_vista_art.gd")
const CR := "res://assets/sprites/clouds_rest/"
const GEO := Vector2(-119.4897, 37.7676)
const W := 100
const H := 72
## Tenaya Canyon: the drop, everything north-west of this line.
const CANYON := [Vector2(-1, -1), Vector2(42, -1), Vector2(44, 12), Vector2(48, 24), Vector2(52, 33), Vector2(51.3, 43.4),
	Vector2(43.3, 48.2), Vector2(35.3, 52.8), Vector2(27.3, 57.4), Vector2(21.8, 60.6), Vector2(12, 61.6), Vector2(-1, 62.6)]
## The knife-edge's crest, north-east to the summit at its south-west end.
const RIDGE := [Vector2(52, 44.6), Vector2(44, 49.4), Vector2(36, 54), Vector2(28, 58.6), Vector2(22.5, 61.8)]
const SUMMIT := Vector2(22.5, 61.8)
## The Sunrise Lakes junction flat and the Clouds Rest junction.
const SUNRISE_JCT := Vector2(76, 6)
const CR_JCT := Vector2(74, 42)
## The meadow's stream and the two crossed lower down, all running west
## toward the canyon.
const STREAMS := [
	[Vector2(100, 17), Vector2(90, 19), Vector2(82, 20), Vector2(74, 21), Vector2(64, 22), Vector2(56, 23)],
	[Vector2(100, 29), Vector2(92, 30), Vector2(84, 31), Vector2(76, 30), Vector2(68, 31), Vector2(60, 33)],
	[Vector2(100, 35), Vector2(91, 36), Vector2(82, 36.5), Vector2(74, 36), Vector2(66, 37), Vector2(58, 39)],
]
const POND := Vector2(84, 26)

var drop := PackedByteArray()


func _ready() -> void:
	print("== Clouds Rest art")
	VistaArt.new().save_clouds_rest_vista()
	load_flora()
	import_assets()
	print("== Clouds Rest")
	_clouds_rest()
	print("Done")
	get_tree().quit()


# ---------------------------------------------------------------- the trees

## Glacier Point's red fir and Jeffrey pine (glacier_art.gd) beside the
## Ahwahnee flora's lodgepoles and whitebarks.
func _variants(prefix: String) -> Array:
	if prefix.begins_with("gp_"):
		return GlacierArt.GP_TREES.filter(func(n: String) -> bool: return n.begins_with(prefix))
	return super._variants(prefix)


func _prop(sprite_name: String, at_pos: Vector2, node_name := "") -> StaticBody2D:
	if not sprite_name.begins_with("gp_"):
		return super._prop(sprite_name, at_pos, node_name)
	var body := decor(node_name if node_name != "" else sprite_name.to_pascal_case() + str(_entities.get_child_count()),
		G + sprite_name + ".png", at_pos, GlacierArt.GP_TRUNKS.get(sprite_name, Vector2(4, 3)))
	(body.get_node("Sprite") as Sprite2D).offset.y += 2
	return body


# ---------------------------------------------------------------- layout

func _ridge_dist(p: Vector2) -> float:
	var best := 1e9
	for i in RIDGE.size() - 1:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, RIDGE[i], RIDGE[i + 1])))
	return best


func _layout() -> void:
	init_grid(W, H, Terrain.SUBALPINE)
	rng.seed = 9926
	noise.seed = 9926
	noise.frequency = 0.1
	# Red fir and western white pine on the climb west, and lower on the
	# south face; manzanita and huckleberry oak on the sunny slabs.
	_ellipse(56.0, 46.0, 14.0, 9.0, Terrain.FIR, 0.3, [Terrain.SUBALPINE])
	_ellipse(40.0, 68.0, 22.0, 6.0, Terrain.FIR, 0.3, [Terrain.SUBALPINE])
	_ellipse(30.0, 64.0, 14.0, 6.0, Terrain.SCRUB, 0.3, [Terrain.SUBALPINE, Terrain.FIR])
	_ellipse(48.0, 56.0, 12.0, 6.0, Terrain.SCRUB, 0.3, [Terrain.SUBALPINE, Terrain.FIR])
	_ellipse(10.0, 67.0, 10.0, 5.0, Terrain.SCRUB, 0.3, [Terrain.SUBALPINE])
	# Granite: the slope below the junction, the open slabs up to the ridge,
	# the whole ridge and summit, and slabs west toward the Quarter Domes.
	_ellipse(77.0, 12.0, 6.0, 4.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE])
	_ellipse(52.0, 40.0, 7.0, 5.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE, Terrain.FIR])
	_ellipse(46.0, 51.0, 9.0, 5.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE, Terrain.FIR, Terrain.SCRUB])
	_ellipse(14.0, 64.0, 8.0, 3.0, Terrain.GRANITE, 0.3, [Terrain.SUBALPINE, Terrain.SCRUB])
	for y in h:
		for x in w:
			if _ridge_dist(Vector2(x, y)) < 4.5 + noise.get_noise_2d(x * 3.0, y * 3.0) * 1.2:
				put(x, y, Terrain.GRANITE)
	# The small meadow on the Forsyth Trail, and the pond's grassy margin.
	_ellipse(80.0, 20.0, 7.0, 3.5, Terrain.MEADOW, 0.3, [Terrain.SUBALPINE])
	_ellipse(81.0, 20.0, 4.0, 2.0, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	_ellipse(POND.x, POND.y, 5.0, 3.2, Terrain.MEADOW, 0.25, [Terrain.SUBALPINE])
	_ellipse(POND.x, POND.y, 3.4, 2.0, Terrain.LAKE, 0.2, [Terrain.MEADOW])
	# The jumbled boulders below the meadow.
	_ellipse(70.0, 25.0, 3.0, 2.0, Terrain.GRANITE, 0.4, [Terrain.SUBALPINE])
	# The streams, west toward the canyon.
	for s: Array in STREAMS:
		_water(s, 1, Terrain.CREEK, 0.2)
	# The knife-edge's south-east flank: steep broken slabs, not walkable,
	# so the crest is a narrow way with a drop on either hand.
	for y in h:
		for x in w:
			var p := Vector2(x, y)
			var d := _ridge_dist(p)
			if x > 26 and x < 49 and d > 2.0 and d < 5.0 and _below_ridge(p):
				put(x, y, Terrain.TALUS)
	# Tenaya Canyon: the north-west face drops away past the rim.
	for y in h:
		for x in w:
			var p := Vector2(x + 0.5 + noise.get_noise_2d(x * 4.0, y * 4.0) * 0.6, y + 0.5)
			if Geometry2D.is_point_in_polygon(p, PackedVector2Array(CANYON)):
				put(x, y, Terrain.CLIFF)
	# The Sunrise Trail in from Tenaya Lake to the junction flat.
	_path([Vector2(76, -1), Vector2(75, 3), SUNRISE_JCT], 1, Terrain.TRAIL, 0.2)
	# The Sunrise Lakes trail east.
	_path([SUNRISE_JCT, Vector2(84, 5), Vector2(92, 3.5), Vector2(100, 3)], 1, Terrain.TRAIL, 0.3)
	# The Forsyth Trail south: down the slope, through the meadow, past the
	# boulders and the pond, across the streams and through the woods.
	_path([SUNRISE_JCT, Vector2(77, 10), Vector2(76, 15), Vector2(78, 19), Vector2(76, 24), Vector2(79, 28),
		Vector2(78, 32), Vector2(75, 36), Vector2(76, 39), CR_JCT], 1, Terrain.TRAIL, 0.3)
	# The Forsyth goes on east, down toward Sunrise Creek.
	_path([CR_JCT, Vector2(80, 45), Vector2(88, 48), Vector2(95, 52), Vector2(100, 53)], 1, Terrain.TRAIL, 0.3)
	# The Clouds Rest Trail: west and up, onto the ridge, along the crest.
	_path([CR_JCT, Vector2(68, 46), Vector2(63, 44), Vector2(58, 47), Vector2(54, 44), RIDGE[0]], 1, Terrain.TRAIL, 0.25)
	_path(RIDGE, 1, Terrain.TRAIL, 0.1)
	# Down the south face in switchbacks.
	_path([SUMMIT, Vector2(26, 63.5), Vector2(22, 65.5), Vector2(28, 67), Vector2(24, 69), Vector2(29, 71), Vector2(29, 73)], 1, Terrain.TRAIL, 0.2)
	_mark_open()
	clear_trees(70, 0, 82, 10) # the junction flat
	clear_trees(90, 0, 99, 7) # the Sunrise Lakes trail east
	clear_trees(68, 38, 80, 46) # the Clouds Rest junction and its campsites
	clear_trees(94, 49, 99, 56) # the Forsyth east
	clear_trees(18, 58, 30, 66) # the summit
	clear_trees(25, 68, 33, 71) # the trail south
	drop.resize(W * H)
	for k in W * H:
		drop[k] = 1 if kind[k] == Terrain.CLIFF else 0


## Whether [param p] is on the south-east side of the ridge's crest.
func _below_ridge(p: Vector2) -> bool:
	for i in RIDGE.size() - 1:
		var a: Vector2 = RIDGE[i]
		var b: Vector2 = RIDGE[i + 1]
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		if p.distance_to(a.lerp(b, t)) < 5.5:
			return (b - a).cross(p - a) < 0.0
	return false


# ---------------------------------------------------------------- scene

func _clouds_rest() -> void:
	_layout()
	start_region("CloudsRest", "clouds_rest", "Clouds Rest", GEO)
	_root.hub_id = "tuolumne_meadows"
	paint_ground()
	_save_ground_art("ground_clouds_rest", 9926)
	_place_view()
	_place_ridge()
	_place_signs()
	_place_trails()
	_place_markers()
	_dress_clouds_rest()
	_finish("clouds_rest", 1.5)


## The drop past the rim shows the painting of the view west, sliding a
## little as you walk the ridge: Half Dome from the summit end, Mount Watkins
## and the canyon from the north-east end.
func _place_view() -> void:
	var im := GlacierArt.new().view_below(drop, W, H)
	im.save_png(ProjectSettings.globalize_path(CR + "clouds_rest_view.png"))
	import_assets()
	_vista(_backdrop("clouds_rest_view", Vector2.ZERO, -8, CR), CR + "vista.png", Vector2(240, 1708), Vector2(0, 300), Vector2(0.7, 0.08), [])


func _place_ridge() -> void:
	# Stacked granite plates along the knife-edge and on the summit.
	for b: Array in [[47, 48], [41, 51.5], [38, 54.2], [33, 55.6], [30, 58.2], [25, 60.4], [21, 61], [20, 63], [24, 63.4], [44, 51.4]]:
		_prop(_pick("rock_granite"), foot(b[0], b[1]))
	# A few stunted pines in the cracks: Jeffrey and western white pine on the
	# ridge, low whitebarks by the summit.
	for t: Array in [[49, 46.6, "gp_jeffrey"], [43, 52.8, "gp_jeffrey"], [26.5, 62.6, "tree_whitebark"], [19.5, 63.2, "tree_whitebark"], [34, 57.6, "gp_jeffrey"]]:
		_prop(_pick(t[2]), foot(t[0], t[1]))
	# The campsites on the flat at the Clouds Rest junction: primitive, just
	# cleared ground among the lodgepoles.
	var camp := instance_scene("res://scenes/objects/backcountry_camp.tscn", foot(71, 44), "CloudsRestCamp")
	camp.set("wake_spot", "camp")
	camp.set("place_name", "Clouds Rest junction")


func _place_signs() -> void:
	_info_sign("SunriseJunctionSign", foot(78.5, 7.5), "Trail Junction",
		"North: Tenaya Lake, 2.5 miles, down the switchbacks. East: the Sunrise Lakes and Sunrise High Sierra Camp. South: the Forsyth Trail, toward Clouds Rest, 4.5 miles.")
	_info_sign("PondSign", foot(88, 28.5), "A Pond in the Woods",
		"A shallow snowmelt pond with a grassy margin, on the level stretch of the Forsyth Trail. In July the mosquitoes find you before you find it.")
	_info_sign("CloudsRestJunctionSign", foot(76.5, 44), "Clouds Rest Trail",
		"West: Clouds Rest, 2 miles and a thousand feet up. East: the Forsyth Trail, down into Sunrise Creek to the John Muir Trail.")
	_info_sign("KnifeEdgeSign", foot(55, 45.5), "The Ridge",
		"From here the trail follows the crest to the summit: a few strides of granite wide in places, with Tenaya Canyon 4,500 feet straight down on the right. Not a place to be in a thunderstorm; turn back if clouds build.")


func _place_trails() -> void:
	_trail_door("SunriseTrailNorth", foot(76, 1),
		"Sunrise Trail, down the switchbacks to Tenaya Lake",
		"tenaya_lake", "sunrise_trailhead", 60, "tioga_road")
	# East along the ridge and past the three Sunrise Lakes: a seam into the
	# Sunrise Lakes wilderness section (tools/hubs/build_sunrise_lakes.gd),
	# whose map lies beside this one's east edge.
	region_exit("SunriseLakesTrail", tile_pos(W - 0.5, 3), Vector2(16, 64),
		"Sunrise Lakes Trail, east past the three Sunrise Lakes to Sunrise High Sierra Camp", "sunrise_lakes", "west")
	_trail_door("ForsythTrail", foot(98.5, 53),
		"Forsyth Trail, down into Sunrise Creek and up the John Muir Trail to Sunrise High Sierra Camp",
		"sunrise_camp", "jmt_south", 150, "tioga_road")
	_trail_door("CloudsRestTrailSouth", foot(29, 71.4),
		"Clouds Rest Trail, down the south face to the John Muir Trail and Little Yosemite Valley",
		"little_yosemite_valley", "half_dome_trail", 120, "tioga_road")


func _place_markers() -> void:
	marker("arrival", 76, 4.5)
	marker("north", 76, 4.5)
	marker("sunrise_lakes_trail", 97, 3)
	marker("forsyth_trail", 95, 51.5)
	marker("south", 28.5, 69)
	marker("camp", 70, 42.5)
	marker("junction", 74, 40.5)
	marker("pond", 84, 30)
	marker("ridge", 50, 45.6)
	marker("summit", 22.5, 61.8)
	place("Clouds Rest", 23, 61, 5)
	place("Sunrise Lakes Junction", 76, 7, 5)
	place("Forsyth Trail", 80, 26, 8)
	place("Clouds Rest Junction", 73, 42, 5)
	place("The Knife-Edge", 38, 53, 7)
	place("Tenaya Canyon", 24, 28, 18)


## Lodgepoles on the north approach and through the Forsyth woods, red fir
## on the climb west and low on the south face, Jeffrey pines and manzanita
## on the open slabs, and nothing much on the ridge.
func _dress_clouds_rest() -> void:
	_reserve_entities(1, 3)
	var all := Rect2i(0, 0, w, h)
	_fringe_trees([Terrain.SUBALPINE], 2, 0.62, [["tree_lodgepole", 6.0], ["gp_red_fir", 1.2], ["tree_snag", 0.4]], 1, 20.0)
	_fringe_trees([Terrain.FIR], 3, 0.6, [["gp_red_fir", 5.0], ["tree_white_fir", 1.0], ["gp_jeffrey", 1.0], ["gp_snag", 0.3]], 1, 22.0)
	_fringe_trees([Terrain.SCRUB], 5, 0.35, [["gp_jeffrey", 2.0], ["gp_red_fir", 0.4]], 1, 30.0)
	_fringe_trees([Terrain.MEADOW], 8, 0.15, [["tree_lodgepole", 1.0]], 1, 44.0)
	_scatter_decor("plant_manzanita", [Terrain.SCRUB, Terrain.GRANITE], 40, all, 1)
	_scatter_decor("plant_shrub", [Terrain.SCRUB, Terrain.FIR], 20, all, 2)
	_scatter_decor("rock_granite", [Terrain.GRANITE], 40, all, 1)
	_scatter_decor("rock_granite", [Terrain.SUBALPINE, Terrain.FIR], 16, all, 2)
	_scatter_decor("plant_tall_grass", [Terrain.MEADOW, Terrain.WET_MEADOW], 20, all, 0)
	_scatter_decor("plant_cornlily", [Terrain.WET_MEADOW, Terrain.MEADOW], 10, all, 0)
	_scatter_decor("plant_lupine", [Terrain.MEADOW, Terrain.SUBALPINE], 12, all, 1)
	_scatter_decor("plant_willow_low", [Terrain.WET_MEADOW], 8, all, 0)
	_scatter_decor("log_fallen", [Terrain.SUBALPINE, Terrain.FIR], 12, all, 2)
	_scatter_decor("log_stump", [Terrain.SUBALPINE], 4, all, 2)
	_scatter_decor("plant_mushrooms", [Terrain.FIR], 5, all, 2)
	for s: Array in STREAMS:
		_river_rocks(s, 4)
