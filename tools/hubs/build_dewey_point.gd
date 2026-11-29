extends "res://tools/hubs/build_glacier_point.gd"
## Builds the south rim west of Bridalveil Creek: the Pohono Trail along the
## edge past Stanford Point, Crocker Point and Dewey Point, with El Capitan
## straight across the Valley, in Glacier Point's look (its rim trees, smooth
## granite and red fir duff, and a painted view over the drop,
## dewey_vista_art.gd). Run tools/hubs/rebuild_glacier_road.sh, which runs
## this:
##
##   godot --headless --path . res://tools/hubs/build_dewey_point.tscn
##
## and moves the scene and the art onto the game's 32px grid. It writes
## scenes/regions/dewey_point.tscn, assets/sprites/glacier/dewey_point_view.png
## (the drop), assets/sprites/glacier/dewey_vista.png (the painting) and the
## painted ground assets/sprites/ahwahnee/ground_dewey_point.png.
##
## West to east along the rim, the trail climbing as it goes: Stanford Point
## (6,659 ft), Crocker Point (7,090 ft) and Dewey Point (7,385 ft), which juts
## out furthest, a bare granite prow with a detached block at its tip, and no
## railing. East of Dewey the McGurk Meadow trail comes up from the south
## and meets the Pohono, which then leaves the rim and drops south-east to
## the footbridge over Bridalveil Creek.
##
## - East edge: the McGurk Meadow trail walks straight across into
##   Bridalveil Creek (its west edge, by McGurk Meadow), no fade.
## - North-east: a trail post for the Pohono Trail on east over Bridalveil
##   Creek to Taft Point.
## - West: a trail post for the Pohono Trail down past Inspiration Point to
##   Tunnel View.

const DW := 110
const DH := 48
const DSCENE := "res://scenes/regions/dewey_point.tscn"
const DGEO := Vector2(-119.6600, 37.7020)
## The McGurk Meadow trail's row on this map's east edge, where it walks on
## into Bridalveil Creek.
const MCGURK_ROW := 40

## [x, first land row]: north of it the map drops away.
const DRIM := [[0, 14], [6, 12], [10, 8], [14, 6], [18, 8], [22, 13], [28, 16], [34, 14], [38, 9], [42, 6],
	[46, 6], [50, 10], [56, 16], [62, 17], [68, 14], [72, 9], [76, 5], [79, 3], [82, 3], [85, 6], [88, 12],
	[94, 16], [100, 18], [DW, 19]]

## The Pohono Trail, west to east, climbing toward Dewey and leaving the rim
## east of the McGurk junction for Bridalveil Creek.
const POHONO := [Vector2(2, 26), Vector2(8, 24), Vector2(14, 20), Vector2(22, 22), Vector2(30, 24), Vector2(38, 21),
	Vector2(44, 19), Vector2(52, 22), Vector2(62, 24), Vector2(72, 20), Vector2(80, 17), Vector2(88, 22),
	Vector2(96, 26), Vector2(103, 28)]
const MCGURK := [Vector2(88, 22), Vector2(90, 28), Vector2(94, 34), Vector2(100, 38), Vector2(DW - 1, MCGURK_ROW)]
const SPURS := [
	[Vector2(14, 20), Vector2(14, 13), Vector2(14, 8)], # Stanford Point
	[Vector2(44, 19), Vector2(44, 12), Vector2(44, 8)], # Crocker Point
	[Vector2(80, 17), Vector2(80, 10), Vector2(80, 6)], # Dewey Point
]

## The view: painting pixel 0 at the screen's left with the camera at the
## west edge. It is two miles off, so walking the rim barely moves it: just
## enough to bring El Capitan's prow round by Dewey Point.
const DVISTA_ANCHOR := Vector2(0, 0)
const DVISTA_OFFSET := Vector2(0, 0)
const DVISTA_PARALLAX := Vector2(0.009, 0.05)


func _ready() -> void:
	w = DW
	h = DH
	print("== Dewey Point")
	load_flora()
	import_assets()
	_build_dewey_point()
	print("Done")
	get_tree().quit()


func _d_drop(x: int, y: int) -> bool:
	if x < 0 or x >= DW:
		return false
	return drop[clampi(y, 0, DH - 1) * DW + x] == 1


func _dewey_layout() -> void:
	init_grid(DW, DH, Terrain.FIR)
	rng.seed = 1902
	noise.seed = 1902
	noise.frequency = 0.09
	drop.resize(DW * DH)
	drop.fill(0)
	for y in DH:
		for x in DW:
			var wobble := noise.get_noise_1d(x * 4.0) * 0.8
			if y < _rim(DRIM, x) + wobble:
				drop[y * DW + x] = 1
				put(x, y, Terrain.CLIFF)
	# Manzanita and huckleberry oak on the rocky ground along the rim.
	for y in DH:
		for x in DW:
			if _d_drop(x, y):
				continue
			var near := 0
			for r in range(1, 5):
				if _d_drop(x - r, y) or _d_drop(x + r, y) or _d_drop(x, y - r):
					near = r
					break
			if near > 0 and near + noise.get_noise_2d(x * 2.0, y * 2.0) * 3.0 < 3.5:
				put(x, y, Terrain.SCRUB)
	# The three points: bare granite prows, Dewey the biggest.
	_ellipse(14, 9, 5, 4, Terrain.GRANITE, 0.25, [Terrain.FIR, Terrain.SCRUB])
	_ellipse(44, 9, 6, 4, Terrain.GRANITE, 0.25, [Terrain.FIR, Terrain.SCRUB])
	_ellipse(80, 7, 8, 5, Terrain.GRANITE, 0.15, [Terrain.FIR, Terrain.SCRUB])
	for slab: Array in [[26, 30, 3, 2], [60, 30, 3, 2], [70, 36, 2, 2], [8, 36, 3, 2], [36, 40, 2, 1]]:
		_ellipse(slab[0], slab[1], slab[2], slab[3], Terrain.GRANITE, 0.4, [Terrain.FIR, Terrain.SCRUB])
	# A wet swale where a fork of Meadow Brook rises, south of Crocker Point.
	_ellipse(48, 36, 6, 3, Terrain.MEADOW, 0.3, [Terrain.FIR])
	_ellipse(48, 36, 3, 2, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	_path(POHONO, 1, Terrain.TRAIL, 0.3)
	_path(MCGURK, 1, Terrain.TRAIL, 0.3)
	for spur: Array in SPURS:
		_path(spur, 1, Terrain.TRAIL, 0.2)
	# A packed-dirt camp in the firs south of Crocker Point, back from the rim.
	_ellipse(36, 33, 3.5, 2.5, Terrain.CAMP, 0.2, [Terrain.FIR])
	_path([Vector2(38, 21), Vector2(37, 27), Vector2(36, 31)], 1, Terrain.TRAIL, 0.2)
	# The McGurk trail runs straight off the east edge on Bridalveil's row.
	fill(DW - 4, MCGURK_ROW, DW - 1, MCGURK_ROW, Terrain.TRAIL)

	for k in DW * DH:
		if drop[k]:
			kind[k] = Terrain.CLIFF
	for k in DW * DH:
		if kind[k] in [Terrain.TRAIL, Terrain.CREEK, Terrain.CLIFF, Terrain.CAMP]:
			no_trees[k] = 1
	clear_trees(9, 4, 19, 12) # Stanford Point
	clear_trees(38, 4, 50, 13) # Crocker Point
	clear_trees(72, 2, 88, 12) # Dewey Point
	clear_trees(DW - 6, MCGURK_ROW - 2, DW - 1, MCGURK_ROW + 2) # the seam
	clear_trees(0, 23, 5, 29) # the west trail post
	clear_trees(100, 25, 106, 31) # the east trail post
	clear_trees(32, 30, 40, 36) # the camp


func _build_dewey_point() -> void:
	_dewey_layout()
	start_region("DeweyPoint", "dewey_point", "Dewey Point", DGEO)
	_root.hub_id = "glacier_point"
	# The clock time walking it end to end takes (Region.walk_minutes).
	_root.walk_minutes = 45
	paint_ground()
	_save_ground_art("ground_dewey_point", 1902)
	_place_dewey_view()
	_place_dewey_points()
	_place_dewey_trails()
	_place_dewey_markers()
	_dress_dewey()
	place_blockers()
	add_forage("dewey_point", 1.5)
	for child in _root.get_children():
		_own(child, _root)
	pack(_root, DSCENE)


func _place_dewey_view() -> void:
	var im := GlacierArt.new().view_below(drop, DW, DH)
	im.save_png(ProjectSettings.globalize_path(G + "dewey_point_view.png"))
	var art = load("res://tools/hubs/dewey_vista_art.gd").new()
	(art.vista() as Image).save_png(ProjectSettings.globalize_path(G + "dewey_vista.png"))
	import_assets()
	var falls := []
	for f: Array in art.falls():
		falls.append([f[0] * 2.0, f[1] * 2.0, f[2] * 2.0])
	_vista(_backdrop("dewey_point_view", Vector2.ZERO, -8, G), G + "dewey_vista.png", DVISTA_ANCHOR, DVISTA_OFFSET, DVISTA_PARALLAX, falls)


func _place_dewey_points() -> void:
	_info_sign("StanfordPointSign", foot(16, 12), "Stanford Point",
		"6,659 feet. Look east along the rim: Bridalveil Fall pours off the hanging valley between Leaning Tower and the Cathedral Rocks, and El Capitan stands across the Valley. Below, the Merced runs west out of the Valley into its gorge.")
	_info_sign("CrockerPointSign", foot(47, 12), "Crocker Point",
		"7,090 feet, named for Charles Crocker, one of the railroad's Big Four. El Capitan's whole south-west face is across the gulf, and in spring Ribbon Fall drops 1,612 feet off the cliff just west of it, the longest single drop in the Valley.")
	_info_sign("DeweyPointSign", foot(83, 9), "Dewey Point",
		"7,385 feet, named for Admiral George Dewey. El Capitan is straight across, two miles off and only a little higher than you, with the Valley floor 3,400 feet straight down. There's no railing here: stay back from the edge.")
	_info_sign("PohonoTrailSign", foot(60, 26), "Pohono Trail",
		"Thirteen miles along the south rim, from Tunnel View to Glacier Point. Pohono is the Ahwahneechee name for Bridalveil Fall, often given as \"puffing wind\" for the way the wind blows its spray about.")
	# Dewey's detached block at the tip, and wind-twisted Jeffrey pines.
	decor("DeweyJeffrey", G + "sentinel_jeffrey.png", foot(76, 8), Vector2(12, 6))
	decor("CrockerJeffrey", G + "sentinel_jeffrey.png", foot(40, 9), Vector2(12, 6))
	for b: Array in [[81, 4], [83, 5], [78, 6], [12, 9], [17, 10], [46, 8], [42, 11], [86, 9], [74, 10], [64, 28], [24, 32]]:
		_prop(_pick("rock_granite"), foot(b[0], b[1]))
	# A backcountry camp in the firs south of Crocker Point, a legal mile back
	# from the rim's edge in spirit if not in tiles.
	var camp := instance_scene("res://scenes/objects/backcountry_camp.tscn", foot(36, 33), "DeweyPointCamp")
	camp.set("wake_spot", "camp")
	camp.set("place_name", "Crocker Point")
	decor("TrailPostMcGurk", G + "trail_post.png", foot(89, 23), Vector2(4, 3))


func _place_dewey_trails() -> void:
	# Straight across into Bridalveil Creek, along the McGurk Meadow trail.
	region_exit("McGurkMeadowTrail", tile_pos(DW - 0.5, MCGURK_ROW), Vector2(12, 48),
		"McGurk Meadow trail, to Glacier Point Road", "bridalveil_creek", "mcgurk_trail")
	# On east along the Pohono Trail, over Bridalveil Creek to Taft Point.
	_trail_door("PohonoTrailEast", foot(104, 28), "Pohono Trail, east over Bridalveil Creek to Taft Point",
		"taft_point", "west", 60)
	# Down the Pohono Trail past Inspiration Point to Tunnel View.
	_trail_door("PohonoTrailWest", foot(2, 26), "Pohono Trail, down past Inspiration Point to Tunnel View",
		"tunnel_view", "arrival", 60)


func _place_dewey_markers() -> void:
	marker("arrival", 86, 24)
	marker("east", DW - 3, MCGURK_ROW)
	marker("mcgurk_trail", DW - 3, MCGURK_ROW)
	marker("pohono_east", 102, 28)
	marker("west", 4, 26)
	marker("stanford_point", 14, 10)
	marker("crocker_point", 44, 10)
	marker("dewey_point", 80, 8)
	marker("camp", 37, 31)
	marker("swale", 48, 37)
	place("Stanford Point", 14, 9, 6)
	place("Crocker Point", 44, 9, 6)
	place("Dewey Point", 80, 7, 8)
	for label: Array in [["El Capitan", 70, 0], ["Ribbon Fall", 40, 0], ["Cathedral Rocks", 106, 6]]:
		var p := Marker2D.new()
		p.set_script(load("res://scripts/world/place.gd"))
		p.name = (label[0] as String).replace(" ", "")
		p.position = tile_pos(label[1], label[2])
		p.set("display_name", label[0])
		p.set("radius", 0.0)
		p.set("show_banner", false)
		p.set("show_on_map", true)
		_places.add_child(p)


func _dress_dewey() -> void:
	_reserve_entities(1, 3)
	_fringe_trees([Terrain.FIR], 3, 0.72, [["gp_red_fir", 5.0], ["gp_jeffrey", 2.0], ["gp_lodgepole", 1.0], ["gp_snag", 0.4], ["tree_white_fir", 1.0]], 1, 22.0)
	_fringe_trees([Terrain.SCRUB], 5, 0.4, [["gp_jeffrey", 2.0], ["gp_red_fir", 0.5], ["gp_snag", 0.5]], 1, 30.0)
	_fringe_trees([Terrain.GRANITE], 7, 0.2, [["gp_jeffrey", 1.0]], 1, 40.0)
	_fringe_trees([Terrain.MEADOW, Terrain.WET_MEADOW], 6, 0.25, [["gp_lodgepole", 1.0]], 1, 30.0)
	var all := Rect2i(0, 0, DW, DH)
	_scatter_decor("plant_manzanita", [Terrain.SCRUB], 60, all, 1)
	_scatter_decor("plant_shrub", [Terrain.SCRUB, Terrain.FIR], 40, all, 1)
	_scatter_decor("rock_granite", [Terrain.GRANITE, Terrain.SCRUB, Terrain.FIR], 50, all, 1)
	_scatter_decor("log_fallen", [Terrain.FIR], 12, all, 2)
	_scatter_decor("log_stump", [Terrain.FIR], 6, all, 1)
	_scatter_decor("plant_mushrooms", [Terrain.FIR], 6, all, 2)
	_scatter_decor("plant_wildflowers", [Terrain.MEADOW, Terrain.SCRUB], 16, all, 1)
	_scatter_decor("plant_lupine", [Terrain.MEADOW], 8, all, 1)
	_scatter_decor("plant_cornlily", [Terrain.WET_MEADOW], 6, all, 0)
	_scatter_decor("plant_paintbrush", [Terrain.GRANITE, Terrain.SCRUB], 12, all, 1)
