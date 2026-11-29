extends "res://tools/hubs/build_glacier_point.gd"
## Builds the Valley's north rim, four maps in Glacier Point's look (its rim
## trees, smooth granite and red fir duff). Run tools/hubs/rebuild_north_rim.sh,
## which runs this:
##
##   godot --headless --path . res://tools/hubs/build_north_rim.tscn
##
## and then moves the scenes and the art onto the game's 32px grid.
##
## - yosemite_falls_trail: the Yosemite Falls Trail from behind Camp 4 (a
##   trail post at the bottom, a door from Camp 4 in the Village's doors
##   overlay), up the oak switchbacks to Columbia Rock (5,031 ft), along the
##   traverse where Upper Yosemite Fall comes into view, and up the gully west
##   of the fall to the rim. The map is the south-facing slope itself, so the
##   cliffs either side of the gully are faces we look at, and the fall drops
##   down the screen beside the trail.
## - yosemite_point: the rim at the top of the falls (about 6,500 ft): the
##   top-out junction, the railed overlook at the lip, the footbridge over
##   Yosemite Creek, and Yosemite Point (6,936 ft) east of the falls, with
##   Lost Arrow Spire off its west side. Trails leave north up Yosemite Creek,
##   west for Eagle Peak, and east for North Dome. The falls trail joins its
##   south edge through a notch in the rim (the head of the gully), so the
##   two maps meet on land.
## - eagle_peak: inland west through Eagle Peak Meadows to the spur out to
##   Eagle Peak (7,779 ft, the top of the Three Brothers), then on to the
##   broad granite summit of El Capitan (7,569 ft).
## - north_dome: east across Indian Canyon Creek to the Indian Ridge
##   junction: south down onto North Dome (7,542 ft) facing Half Dome across
##   Tenaya Canyon, north up the ridge to Indian Rock's arch, and east toward
##   Snow Creek.
##
## On the rim maps the Valley is south, toward the camera: past the rim the
## map falls away to a granite face, haze and a small far-off Valley floor
## (north_rim_art.gd). The views of Half Dome and the south rim are in the
## scenic viewers (BinocularView).

const NorthRimArt = preload("res://tools/hubs/north_rim_art.gd")
const FoothillFlora = preload("res://tools/hubs/foothill_flora_art.gd")
const NR := "res://assets/sprites/north_rim/"

const SNOW_CREEK_SCENE := "res://scenes/regions/snow_creek.tscn"
const YOSEMITE_CREEK_SCENE := "res://scenes/regions/yosemite_creek.tscn"

# The falls trail.
const AW := 48
const AH := 96
## The column where the falls trail leaves its top edge (yosemite_point's
## column B_NOTCH_X): yosemite_point column = this map's column + A_TO_B.
const A_TOP_X := 20
const A_TO_B := 14
## The walls either side of the gully meet the top edge here (columns).
const A_WEST_TOP := 6
const A_EAST_TOP := 38
## Upper Yosemite Fall's column, and the row of its foot.
const FALL_X := 43
const FALL_FOOT := 50

# Yosemite Point.
const BW := 110
const BH := 56
const B_NOTCH_X := 34
## The rim's row at the maps' shared west and east edges (eagle_peak and
## north_dome keep it there too), and the rows the trails cross them on.
const EDGE_RIM := 44
const WEST_ROW := 16
const EAST_ROW := 30
const CREEK_X := 57

# Eagle Peak.
const CW := 120
const CH := 56

# North Dome.
const DW := 120
const DH := 64

## [x, first drop row] for each rim map; columns past the last point keep it.
const RIM_B := [[0, 44], [3, 44], [9, 45], [13, 46], [A_TO_B, 46], [A_TO_B + A_WEST_TOP - 1, 46],
	[A_TO_B + A_WEST_TOP, BH], [A_TO_B + A_EAST_TOP - 1, BH], [A_TO_B + A_EAST_TOP, 45], [61, 45], [64, 44],
	[72, 43], [80, 43], [85, 45], [89, 49], [94, 51], [98, 50], [101, 46], [104, 44], [BW, 44]]
const RIM_C := [[0, 46], [6, 47], [12, 49], [20, 50], [28, 48], [34, 44], [44, 43], [54, 44], [58, 47],
	[62, 51], [66, 53], [70, 51], [74, 47], [78, 44], [100, 44], [CW, 44]]
const RIM_D := [[0, 44], [3, 44], [12, 45], [24, 44], [40, 46], [56, 47], [62, 50], [66, 56], [70, 60],
	[80, 62], [90, 60], [96, 55], [100, 50], [106, 48], [DW, 47]]

var mask := PackedByteArray()


func _ready() -> void:
	print("== North rim art")
	load_flora()
	NorthRimArt.new().save_all()
	import_assets()
	_build_falls_trail()
	_build_yosemite_point()
	_build_eagle_peak()
	_build_north_dome()
	print("Done")
	get_tree().quit()


## Glacier Point's flora plus the foothill trees (canyon live oak for the
## falls trail's lower switchbacks).
func load_flora() -> void:
	super.load_flora()
	FoothillFlora.new().save_all()
	_trunks = _trunks.duplicate()
	_trunks.merge(FoothillFlora.TRUNKS)
	_flora_files = _flora_files.duplicate()
	_flora_files.append_array(FoothillFlora.FILES)
	var extra: Dictionary = _flora_consts.get("EXTRA_FOOTPRINTS", {}).duplicate()
	extra.merge(FoothillFlora.EXTRA_FOOTPRINTS)
	_flora_consts = _flora_consts.duplicate()
	_flora_consts["EXTRA_FOOTPRINTS"] = extra


# ---------------------------------------------------------------- shared

func _m(x: int, y: int) -> bool:
	if x < 0 or x >= w or y < 0 or y >= h:
		return false
	return mask[y * w + x] == 1


func _begin(width: int, height: int, base: int, seed_value: int) -> void:
	w = width
	h = height
	init_grid(w, h, base)
	rng.seed = seed_value
	noise.seed = seed_value
	noise.frequency = 0.09
	mask.resize(w * h)
	mask.fill(0)


## Marks the drop past a south rim: rows from [param rim] down. The edge
## columns keep the rim exactly, so the neighbors meet.
func _south_drop(rim: Array) -> void:
	for x in w:
		var wobble := 0.0 if x < 3 or x >= w - 3 else noise.get_noise_1d(x * 4.0) * 0.8
		var r := _rim(rim, x)
		if r >= h:
			continue
		for y in h:
			if y >= r + wobble:
				mask[y * w + x] = 1


## Scrub and rock along the lip, like Glacier Point's rims.
func _rim_scrub(over: Array) -> void:
	for y in h:
		for x in w:
			if _m(x, y) or not at(x, y) in over:
				continue
			var near := 0
			for r in range(1, 4):
				if _m(x, y + r) or _m(x - r, y) or _m(x + r, y):
					near = r
					break
			if near > 0 and near + noise.get_noise_2d(x * 2.0, y * 2.0) * 3.0 < 3.0:
				put(x, y, Terrain.SCRUB)


## Puts the cliff back over everything painted on the drop and keeps trees
## off paths, water and the lip.
func _finish_grid() -> void:
	for k in w * h:
		if mask[k]:
			kind[k] = Terrain.CLIFF
	for k in w * h:
		if kind[k] in [Terrain.TRAIL, Terrain.CREEK, Terrain.RIVER, Terrain.BRIDGE, Terrain.CLIFF, Terrain.FALLS]:
			no_trees[k] = 1
	# Nothing tall on the two rows above a drop, so no tree hangs over it.
	for y in h:
		for x in w:
			if not _m(x, y) and (_m(x, y + 1) or _m(x, y + 2)):
				no_trees[y * w + x] = 1


## A rail of granite blocks along the lip of land at [param x0]..[param x1],
## rows [param y0]..[param y1]: on each land tile with the drop below it.
func _south_rail(x0: int, y0: int, x1: int, y1: int, prefix: String) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if _m(x, y) or not _m(x, y + 1):
				continue
			decor("%s%d_%d" % [prefix, x, y], G + "rim_wall_h.png", Vector2(x * T + T / 2.0, (y + 1) * T - 1), Vector2(16, 4))


func _viewer(node_name: String, at_tile: Vector2, view: String) -> void:
	var viewer := decor(node_name, G + "viewer.png", foot(at_tile.x, at_tile.y), Vector2(6, 4))
	viewer.set_script(load("res://scripts/objects/scenic_viewer.gd"))
	viewer.set("view", view)
	viewer.set("facing", PI / 2.0)
	_hitbox(viewer, Vector2(14, 22))


## A label on the map for something seen, not walked to.
func _label(label: String, x: float, y: float) -> void:
	var p := Marker2D.new()
	p.set_script(load("res://scripts/world/place.gd"))
	p.name = label.replace(" ", "").replace("'", "")
	p.position = tile_pos(x, y)
	p.set("display_name", label)
	p.set("radius", 0.0)
	p.set("show_banner", false)
	p.set("show_on_map", true)
	_places.add_child(p)


func _edge_exit(exit_name: String, x: int, y: int, label: String, target: String, spawn: String) -> void:
	var size := Vector2(12, 48)
	if y == 0 or y == h - 1:
		size = Vector2(48, 12)
	region_exit(exit_name, tile_pos(x, y), size, label, target, spawn)


## The drop's picture, hung over the cliff tiles.
func _drop_art(file_name: String, face_h: int, river_row: float, seed_value: int, wall_x0 := -1, wall_x1 := -1) -> void:
	var im := NorthRimArt.new().drop_south(mask, w, h, face_h, int(river_row * T), seed_value, wall_x0 * T, wall_x1 * T)
	im.save_png(ProjectSettings.globalize_path(NR + file_name + ".png"))
	import_assets()
	_backdrop(file_name, Vector2.ZERO, -8, NR)


func _finish(region_id: String, scene: String, forage: float) -> void:
	place_blockers()
	add_forage(region_id, forage)
	for child in _root.get_children():
		_own(child, _root)
	pack(_root, scene)


func _rim_trees(fir_keep: float) -> void:
	_reserve_entities(1, 3)
	_fringe_trees([Terrain.FIR], 3, fir_keep, [["gp_red_fir", 3.0], ["gp_jeffrey", 4.0], ["tree_white_fir", 1.5], ["gp_lodgepole", 0.8], ["gp_snag", 0.4]], 1, 22.0)
	_fringe_trees([Terrain.SCRUB], 5, 0.3, [["gp_jeffrey", 2.0], ["gp_snag", 0.5]], 1, 30.0)
	_fringe_trees([Terrain.GRANITE], 8, 0.2, [["gp_jeffrey", 1.0]], 1, 40.0)
	var all := Rect2i(0, 0, w, h)
	_scatter_decor("plant_manzanita", [Terrain.SCRUB, Terrain.GRANITE], w * h / 90, all, 1)
	_scatter_decor("plant_shrub", [Terrain.SCRUB, Terrain.FIR], w * h / 200, all, 1)
	_scatter_decor("rock_granite", [Terrain.GRANITE, Terrain.SCRUB], w * h / 110, all, 1)
	_scatter_decor("log_fallen", [Terrain.FIR], w * h / 700, all, 2)
	_scatter_decor("log_stump", [Terrain.FIR], w * h / 1400, all, 1)
	_scatter_decor("plant_wildflowers", [Terrain.MEADOW, Terrain.SCRUB], w * h / 400, all, 1)
	_scatter_decor("plant_cornlily", [Terrain.MEADOW, Terrain.WET_MEADOW], w * h / 700, all, 0)
	_scatter_decor("plant_fern", [Terrain.WET_MEADOW], w * h / 1200, all, 0)


# ---------------------------------------------------------------- the falls trail

## The wall west of the gully: its last column, per row.
func _a_west(y: int) -> int:
	if y < 4:
		return A_WEST_TOP - 1
	if y >= 58:
		return -1
	return int(round(5.0 + noise.get_noise_1d(y * 3.0) * 2.5 + (2.0 if y > 46 else 0.0)))


## The wall east of the gully, under Upper Fall: its first column, per row.
func _a_east(y: int) -> int:
	if y < 4:
		return A_EAST_TOP
	if y > 60:
		return AW
	var col := 37.5 + noise.get_noise_1d(y * 3.0 + 70.0) * 1.8
	# Below the fall's foot the wall gives out into the talus fan.
	if y > FALL_FOOT + 2:
		col += (y - FALL_FOOT - 2) * 1.4
	return int(round(col))


const A_LOWER := [Vector2(24, 95), Vector2(24, 90), Vector2(31, 87), Vector2(14, 84), Vector2(30, 80), Vector2(12, 76),
	Vector2(28, 72), Vector2(13, 68), Vector2(20, 65)]
const A_COLUMBIA := [Vector2(20, 65), Vector2(15, 62), Vector2(12, 61)]
const A_TRAVERSE := [Vector2(20, 65), Vector2(27, 61), Vector2(33, 57), Vector2(34, 53)]
const A_GULLY := [Vector2(34, 53), Vector2(14, 49), Vector2(31, 45), Vector2(12, 41), Vector2(31, 37), Vector2(12, 33),
	Vector2(29, 29), Vector2(12, 25), Vector2(28, 21), Vector2(13, 17), Vector2(27, 13), Vector2(16, 9),
	Vector2(A_TOP_X, 5), Vector2(A_TOP_X, 0)]


func _falls_trail_layout() -> void:
	_begin(AW, AH, Terrain.SCRUB, 2425)
	for y in AH:
		for x in AW:
			if x <= _a_west(y) or x >= _a_east(y):
				mask[y * AW + x] = 1
	# The oak flat behind Camp 4 at the foot, the scrub-and-oak slope, and
	# higher up red fir and Jeffrey pine in the gully.
	fill(0, 86, AW - 1, AH - 1, Terrain.FOREST)
	for y in range(80, 86):
		for x in AW:
			if noise.get_noise_2d(x * 2.0, y * 2.0) > (y - 83) * 0.15:
				put(x, y, Terrain.FOREST)
	fill(0, 0, AW - 1, 18, Terrain.FIR)
	for x in AW:
		for y in range(18, 24):
			if noise.get_noise_2d(x * 2.0, y * 2.0) * 3.0 + 21.0 > y:
				put(x, y, Terrain.FIR)
	# Granite ribs in the gully, the talus under the walls, and the talus
	# fan east of the traverse, down toward the Middle Cascades.
	for rib: Array in [[22, 40, 3, 2], [18, 30, 2, 2], [24, 22, 3, 1], [10, 52, 2, 2], [26, 47, 2, 1]]:
		_ellipse(rib[0], rib[1], rib[2], rib[3], Terrain.GRANITE, 0.35, [Terrain.SCRUB, Terrain.FIR])
	for y in range(56, 82):
		for x in range(36, AW):
			if noise.get_noise_2d(x * 1.5, y * 1.5) * 4.0 + 38.0 + (y - 56) * 0.25 < x:
				put(x, y, Terrain.TALUS)
	for y in range(57, 66):
		for x in range(0, 8):
			if x < 6 - (y - 57) * 0.6 + noise.get_noise_2d(x * 3.0, y * 3.0) * 2.0:
				put(x, y, Terrain.TALUS)
	# Columbia Rock: a granite knob on the west side, above the switchbacks.
	_ellipse(12, 61, 5, 3, Terrain.GRANITE, 0.2, [Terrain.SCRUB, Terrain.TALUS, Terrain.FOREST])
	# The foot of Upper Fall: its pool, and the Middle Cascades running off
	# the east edge.
	_ellipse(FALL_X, FALL_FOOT + 1, 3, 2, Terrain.RIVER, 0.2)
	_path([Vector2(FALL_X, FALL_FOOT + 1), Vector2(FALL_X + 2, 56), Vector2(AW - 2, 60), Vector2(AW + 1, 62)], 2, Terrain.RIVER, 0.4)
	for y in range(FALL_FOOT - 4, FALL_FOOT + 6):
		for x in range(FALL_X - 7, AW):
			var e := pow((x + 0.5 - FALL_X) / 6.0, 2.0) + pow((y + 0.5 - FALL_FOOT - 1.5) / 3.6, 2.0)
			e += noise.get_noise_2d(x * 2.0, y * 2.0) * 0.4
			if e < 1.0:
				mask[y * AW + x] = 0
				if at(x, y) != Terrain.RIVER:
					put(x, y, Terrain.TALUS)

	_path(A_LOWER, 1, Terrain.TRAIL, 0.25)
	_path(A_COLUMBIA, 1, Terrain.TRAIL, 0.2)
	_path(A_TRAVERSE, 1, Terrain.TRAIL, 0.25)
	_path(A_GULLY, 1, Terrain.TRAIL, 0.2)
	for k in AW * AH:
		if mask[k] and kind[k] != Terrain.RIVER:
			kind[k] = Terrain.CLIFF
	# The top rows match yosemite_point's bottom rows exactly.
	for y in 3:
		for x in AW:
			if not mask[y * AW + x]:
				put(x, y, Terrain.TRAIL if x == A_TOP_X else Terrain.FIR)
	for k in AW * AH:
		if kind[k] in [Terrain.TRAIL, Terrain.CLIFF, Terrain.RIVER, Terrain.TALUS]:
			no_trees[k] = 1
	clear_trees(7, 55, 18, 64) # Columbia Rock
	clear_trees(A_TOP_X - 3, 0, A_TOP_X + 3, 4) # the seam
	clear_trees(20, 88, 28, AH - 1) # the trail post


func _build_falls_trail() -> void:
	_falls_trail_layout()
	start_region("YosemiteFallsTrail", "yosemite_falls_trail", "Yosemite Falls Trail", Vector2(-119.6000, 37.7470))
	_root.hub_id = "yosemite_valley"
	# 3.6 miles and 2,700 feet up.
	_root.walk_minutes = 150
	paint_ground()
	_save_ground_art("ground_yosemite_falls_trail", 2425)
	var im := NorthRimArt.new().walls(mask, AW, AH, 2425)
	im.save_png(ProjectSettings.globalize_path(NR + "falls_trail_walls.png"))
	import_assets()
	_backdrop("falls_trail_walls", Vector2.ZERO, -8, NR)
	# Upper Yosemite Fall, down the east wall from the top edge to its pool.
	var fall := _animation("UpperYosemiteFall", "upper_yosemite_fall", 10.0, Vector2(FALL_X * T + T / 2.0 - 17.0, -6.0), -7, NR)
	fall.scale = Vector2(1.0, (FALL_FOOT * T + 14.0) / 760.0)
	_animation("UpperYosemiteMist", "upper_yosemite_mist", 6.0, Vector2(FALL_X * T + T / 2.0 - 32.0, (FALL_FOOT - 1) * T - 6.0), -6, NR)
	_ambient("UpperFallSpray", "mist", Vector2(FALL_X * T + T / 2.0, (FALL_FOOT + 1) * T), Vector2(4, 2))

	# Columbia Rock.
	for x in range(8, 17):
		decor("ColumbiaRail%d" % x, G + "rim_wall_h.png", Vector2(x * T + T / 2.0, 64 * T - 1), Vector2(16, 4))
	_viewer("ColumbiaRockViewer", Vector2(12, 61), "columbia_rock")
	_info_sign("ColumbiaRockSign", foot(15, 62), "Columbia Rock",
		"5,031 feet, a mile up and a thousand feet above the Valley floor. Half Dome is up the Valley to the east, Sentinel Rock straight across, and Camp 4 and the Lodge are in the trees below.")
	_info_sign("FallsTrailSign", foot(27, 91), "Yosemite Falls Trail",
		"Built 1873 to 1877 by John Conway, who charged a toll to ride to the top. 3.6 miles and 2,700 feet to the rim at the top of the falls, one of the oldest trails in the park. Carry water: there is none until the creek at the top.")
	_info_sign("UpperFallSign", foot(31, 58), "Upper Yosemite Fall",
		"Here the trail dips and the fall comes into view: 1,430 feet in one leap, the upper of its three drops (2,425 feet in all, with the Middle Cascades and Lower Fall). It roars in May and June and is often dry by September.")
	_info_sign("GullySign", foot(30, 46), "The gully",
		"From here the trail climbs the steep cleft west of the fall in tight switchbacks, more than a mile of them, to the rim. Mind the loose rock and the ice in shade on spring mornings.")
	decor("TrailPostTop", G + "trail_post.png", foot(A_TOP_X + 2, 5), Vector2(4, 3))
	for b: Array in [[16, 52], [28, 50], [9, 44], [33, 40], [10, 28], [30, 25], [24, 70], [9, 80], [34, 78], [18, 74]]:
		_prop(_pick("rock_granite"), foot(b[0], b[1]))

	# Down at the foot: the trail post back to Camp 4, and the way up north.
	_trail_door("CampFourTrail", foot(24, 92), "Down to Camp 4", "yosemite_village", "falls_trailhead", 0)
	_edge_exit("ToYosemitePoint", A_TOP_X, 0, "The rim, at the top of the falls", "yosemite_point", "south")

	marker("trailhead", 24, 89)
	marker("arrival", 24, 89)
	marker("north", A_TOP_X, 3)
	marker("columbia_rock", 15, 63)
	marker("upper_fall_view", 32, 56)
	marker("gully", 22, 40)
	place("Columbia Rock", 12, 61, 4)
	place("Yosemite Falls Trail switchbacks", 22, 78, 9)
	place("Upper Yosemite Fall view", 32, 56, 4)
	_label("Upper Yosemite Fall", FALL_X, 24)
	_label("Middle Cascades", 46, 58)

	_reserve_entities(1, 3)
	_fringe_trees([Terrain.FOREST], 3, 0.6, [["tree_black_oak", 2.0], ["tree_live_oak", 3.0], ["tree_ponderosa", 1.5], ["tree_incense_cedar", 1.5]], 1, 22.0)
	_fringe_trees([Terrain.SCRUB], 4, 0.45, [["tree_live_oak", 5.0], ["tree_black_oak", 1.0], ["tree_ponderosa", 0.8], ["tree_incense_cedar", 0.6]], 1, 24.0)
	_fringe_trees([Terrain.FIR], 3, 0.5, [["gp_jeffrey", 3.0], ["tree_white_fir", 2.0], ["gp_red_fir", 1.0], ["gp_snag", 0.3]], 1, 24.0)
	var all := Rect2i(0, 0, AW, AH)
	_scatter_decor("plant_manzanita", [Terrain.SCRUB], 36, all, 1)
	_scatter_decor("plant_chamise", [Terrain.SCRUB], 14, all, 1)
	_scatter_decor("plant_toyon", [Terrain.SCRUB, Terrain.FOREST], 8, all, 1)
	_scatter_decor("plant_shrub", [Terrain.SCRUB, Terrain.FOREST, Terrain.FIR], 20, all, 1)
	_scatter_decor("rock_granite", [Terrain.SCRUB, Terrain.GRANITE], 30, all, 1)
	_scatter_decor("rock_mossy", [Terrain.FOREST], 6, all, 1)
	_scatter_decor("plant_fern", [Terrain.FOREST], 8, all, 1)
	_finish("yosemite_falls_trail", "res://scenes/regions/yosemite_falls_trail.tscn", 1.2)


# ---------------------------------------------------------------- Yosemite Point

const B_CREEK := [Vector2(CREEK_X + 3, 0), Vector2(CREEK_X + 1, 12), Vector2(CREEK_X - 2, 24), Vector2(CREEK_X, 34), Vector2(CREEK_X, 46)]
const B_UP := [Vector2(B_NOTCH_X, BH), Vector2(B_NOTCH_X, 50), Vector2(30, 46), Vector2(36, 42), Vector2(36, 38)]
const B_EAST := [Vector2(36, 38), Vector2(46, 34), Vector2(54, 31), Vector2(62, 31), Vector2(72, 35), Vector2(84, 40),
	Vector2(92, 45), Vector2(94, 48)]
const B_OVERLOOK := [Vector2(46, 34), Vector2(50, 39), Vector2(54, 43)]
const B_NORTH := [Vector2(36, 38), Vector2(40, 28), Vector2(46, 18), Vector2(52, 8), Vector2(53, 0)]
const B_WEST := [Vector2(44, 21), Vector2(32, 18), Vector2(18, 16), Vector2(0, WEST_ROW)]
const B_DOME := [Vector2(72, 35), Vector2(86, 33), Vector2(98, 31), Vector2(BW, EAST_ROW)]


func _yosemite_point_layout() -> void:
	_begin(BW, BH, Terrain.FIR, 6936)
	_south_drop(RIM_B)
	_rim_scrub([Terrain.FIR])
	# The head of the gully, where the falls trail comes up: granite and fir.
	for rib: Array in [[28, 50, 3, 2], [42, 48, 3, 2], [24, 53, 2, 1]]:
		_ellipse(rib[0], rib[1], rib[2], rib[3], Terrain.GRANITE, 0.35, [Terrain.FIR, Terrain.SCRUB])
	# Yosemite Point's granite, the slabs by the creek, and a few in the woods.
	_ellipse(94, 46, 9, 5, Terrain.GRANITE, 0.2, [Terrain.FIR, Terrain.SCRUB])
	for slab: Array in [[52, 40, 4, 3], [62, 38, 3, 3], [53, 22, 2, 3], [64, 14, 3, 2], [20, 30, 3, 2], [80, 22, 3, 2], [100, 36, 3, 2]]:
		_ellipse(slab[0], slab[1], slab[2], slab[3], Terrain.GRANITE, 0.4, [Terrain.FIR, Terrain.SCRUB])
	_ellipse(24, 8, 6, 3, Terrain.MEADOW, 0.3, [Terrain.FIR])
	_ellipse(24, 8, 3, 2, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	# Yosemite Creek to the lip, with the footbridge just upstream.
	_path(B_CREEK, 2, Terrain.RIVER, 0.5)
	_path(B_UP, 1, Terrain.TRAIL, 0.2)
	_path(B_EAST, 1, Terrain.TRAIL, 0.3)
	_path(B_OVERLOOK, 1, Terrain.TRAIL, 0.2)
	_path(B_NORTH, 1, Terrain.TRAIL, 0.3)
	_path(B_WEST, 1, Terrain.TRAIL, 0.3)
	_path(B_DOME, 1, Terrain.TRAIL, 0.3)
	for x in range(CREEK_X - 4, CREEK_X + 5):
		for y in range(30, 33):
			if at(x, y) in [Terrain.RIVER, Terrain.TRAIL]:
				put(x, y, Terrain.BRIDGE)
	# The overlook: a granite shelf at the lip on the west bank.
	_ellipse(54, 44, 3, 1.5, Terrain.GRANITE, 0.1, [Terrain.FIR, Terrain.SCRUB, Terrain.TRAIL])
	_finish_grid()
	# The bottom rows match the falls trail's top rows exactly.
	for y in range(BH - 3, BH):
		for x in range(A_TO_B + A_WEST_TOP, A_TO_B + A_EAST_TOP):
			put(x, y, Terrain.TRAIL if x == B_NOTCH_X else Terrain.FIR)
	clear_trees(B_NOTCH_X - 3, BH - 5, B_NOTCH_X + 3, BH - 1)
	clear_trees(0, WEST_ROW - 2, 4, WEST_ROW + 2)
	clear_trees(BW - 5, EAST_ROW - 2, BW - 1, EAST_ROW + 2)
	clear_trees(86, 40, 102, 50) # Yosemite Point
	clear_trees(48, 38, 58, 46) # the overlook


func _build_yosemite_point() -> void:
	_yosemite_point_layout()
	start_region("YosemitePoint", "yosemite_point", "Top of Yosemite Falls", Vector2(-119.5960, 37.7565))
	_root.hub_id = "yosemite_valley"
	_root.walk_minutes = 30
	paint_ground()
	_save_ground_art("ground_yosemite_point", 6936)
	_drop_art("yosemite_point_drop", 112, 52.0, 6936, A_TO_B - 1, A_TO_B + AW + 1)
	# Yosemite Creek over the lip, and on down the face to the falls trail.
	_animation("YosemiteCreekFall", "yosemite_creek_fall", 10.0, Vector2(CREEK_X * T + T - 6.0, 45 * T), -7, NR)
	var lower := _animation("UpperYosemiteFallTop", "upper_yosemite_fall", 10.0,
		Vector2((A_TO_B + FALL_X) * T + T / 2.0 - 17.0, 48 * T), -7, NR)
	lower.scale = Vector2(1.0, ((BH - 48) * T + 8.0) / 760.0)
	_backdrop("lost_arrow", Vector2(87 * T, 47 * T + 6), -7, NR)

	_south_rail(50, 41, 55, 45, "OverlookRail")
	_south_rail(87, 44, 101, 51, "PointRail")
	_viewer("YosemitePointViewer", Vector2(95, 48), "yosemite_point")
	_info_sign("FallsTopSign", foot(51, 42), "Top of Yosemite Falls",
		"Yosemite Creek slides over the lip here and falls 2,425 feet to the Valley in three drops, the tallest waterfall in North America. Stay behind the rail: the polished granite by the water is slick, and people have been swept over.")
	_info_sign("FootbridgeSign", foot(52, 29), "Yosemite Creek footbridge",
		"The bridge crosses just above the falls. Upstream the creek drains the granite basin as far as the Tioga Road; by late summer it is a trickle between pools, and the fall goes dry.")
	_info_sign("YosemitePointSign", foot(90, 44), "Yosemite Point",
		"6,936 feet, east of the falls. Below the railing to the west stands Lost Arrow Spire, a free-standing granite blade 200 feet tall, climbed first in 1946 by roping across from the rim. Across the Valley: Sentinel Rock and Glacier Point, with Half Dome up-canyon.")
	_info_sign("JunctionSign", foot(38, 38), "Trail junction",
		"East: the overlook, the footbridge, Yosemite Point and on to North Dome. North and west: up Yosemite Creek, and the Eagle Peak trail through the meadows to Eagle Peak and El Capitan. South: back down the switchbacks to Camp 4.")
	decor("TrailPostJunction", G + "trail_post.png", foot(34, 38), Vector2(4, 3))
	decor("TrailPostEagle", G + "trail_post.png", foot(42, 22), Vector2(4, 3))
	for b: Array in [[48, 37], [60, 40], [70, 42], [26, 44], [44, 50], [80, 30], [98, 42], [62, 26], [30, 24]]:
		_prop(_pick("rock_granite"), foot(b[0], b[1]))

	_edge_exit("ToFallsTrail", B_NOTCH_X, BH - 1, "Yosemite Falls Trail, down the switchbacks to Camp 4", "yosemite_falls_trail", "north")
	_edge_exit("ToEaglePeak", 0, WEST_ROW, "Eagle Peak Trail, west to Eagle Peak and El Capitan", "eagle_peak", "east")
	_edge_exit("ToNorthDome", BW - 1, EAST_ROW, "North Dome Trail, east to North Dome", "north_dome", "west")
	if ResourceLoader.exists(YOSEMITE_CREEK_SCENE):
		_trail_door("YosemiteCreekTrail", foot(51, 3), "Yosemite Creek Trail, north up the creek to the Tioga Road",
			"yosemite_creek", "falls_trail", 200, "tioga_road")

	marker("arrival", 36, 40)
	marker("south", B_NOTCH_X, BH - 4)
	marker("west", 2, WEST_ROW)
	marker("east", BW - 3, EAST_ROW)
	marker("yosemite_creek_trail", 50, 5)
	marker("overlook", 53, 42)
	marker("footbridge", 50, 31)
	marker("yosemite_point", 93, 45)
	marker("junction", 36, 39)
	place("Top of Yosemite Falls", 54, 42, 5)
	place("Yosemite Creek footbridge", CREEK_X, 31, 4)
	place("Yosemite Point", 94, 46, 6)
	_label("Lost Arrow Spire", 88, 50)
	_label("Yosemite Creek", CREEK_X + 1, 12)
	_rim_trees(0.7)
	_finish("yosemite_point", "res://scenes/regions/yosemite_point.tscn", 1.5)


# ---------------------------------------------------------------- Eagle Peak

const C_TRAIL := [Vector2(CW, WEST_ROW), Vector2(104, 16), Vector2(94, 14), Vector2(84, 16), Vector2(74, 20), Vector2(68, 22)]
const C_SPUR := [Vector2(68, 22), Vector2(67, 32), Vector2(66, 42), Vector2(66, 48)]
const C_WEST := [Vector2(68, 22), Vector2(54, 25), Vector2(42, 28), Vector2(30, 34), Vector2(20, 41)]
const C_ON := [Vector2(20, 41), Vector2(12, 34), Vector2(6, 28)]


func _eagle_peak_layout() -> void:
	_begin(CW, CH, Terrain.FIR, 7779)
	_south_drop(RIM_C)
	_rim_scrub([Terrain.FIR])
	# Eagle Peak Meadows, with a creek through them.
	_ellipse(90, 18, 11, 5, Terrain.MEADOW, 0.35, [Terrain.FIR])
	_ellipse(91, 19, 6, 2.5, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	_path([Vector2(96, 0), Vector2(92, 10), Vector2(90, 20), Vector2(86, 30), Vector2(84, 44)], 1, Terrain.CREEK, 0.6)
	# Eagle Peak's summit knob over the Three Brothers, and El Capitan's
	# broad summit slab, sloping gently south to the edge.
	_ellipse(66, 47, 6, 5, Terrain.GRANITE, 0.2, [Terrain.FIR, Terrain.SCRUB])
	_ellipse(18, 43, 15, 7, Terrain.GRANITE, 0.25, [Terrain.FIR, Terrain.SCRUB])
	_ellipse(26, 36, 6, 3, Terrain.GRANITE, 0.4, [Terrain.FIR, Terrain.SCRUB])
	for slab: Array in [[44, 36, 3, 2], [56, 32, 3, 2], [108, 30, 3, 2], [76, 34, 2, 2], [36, 18, 3, 2], [8, 20, 3, 2]]:
		_ellipse(slab[0], slab[1], slab[2], slab[3], Terrain.GRANITE, 0.4, [Terrain.FIR, Terrain.SCRUB])
	_path(C_TRAIL, 1, Terrain.TRAIL, 0.3)
	_path(C_SPUR, 1, Terrain.TRAIL, 0.25)
	_path(C_WEST, 1, Terrain.TRAIL, 0.3)
	_path(C_ON, 1, Terrain.TRAIL, 0.3)
	_finish_grid()
	clear_trees(CW - 5, WEST_ROW - 2, CW - 1, WEST_ROW + 2)
	clear_trees(60, 42, 72, 52) # Eagle Peak
	clear_trees(6, 37, 32, 49) # El Capitan


func _build_eagle_peak() -> void:
	_eagle_peak_layout()
	start_region("EaglePeak", "eagle_peak", "Eagle Peak", Vector2(-119.6211, 37.7517))
	_root.hub_id = "yosemite_valley"
	# Three miles from the falls to Eagle Peak, and on to El Capitan.
	_root.walk_minutes = 120
	paint_ground()
	_save_ground_art("ground_eagle_peak", 7779)
	_drop_art("eagle_peak_drop", 120, 52.0, 7779)

	_viewer("EaglePeakViewer", Vector2(66, 47), "eagle_peak")
	_viewer("ElCapitanViewer", Vector2(16, 46), "el_capitan_summit")
	_info_sign("EaglePeakSign", foot(63, 44), "Eagle Peak",
		"7,779 feet, the top of the Three Brothers and the highest point on the Valley's north rim. The two lower brothers step down below you toward Leidig Meadow; the Valley's people called them Pompompasus, mountains playing leap-frog.")
	_info_sign("ElCapitanSign", foot(22, 40), "El Capitan",
		"7,569 feet. From the Valley it is a 3,000-foot wall; from here it is a broad dome of granite you can walk across, sloping gently to an edge you should not go near. Climbers topping out on the Nose and the Salathe come up over that edge.")
	_info_sign("MeadowsSign", foot(98, 13), "Eagle Peak Meadows",
		"A wet meadow of corn lilies and shooting stars in the red fir, fed by snowmelt. The trail runs through it, a mile back from the rim, before the spur turns south to the peak.")
	_info_sign("OnWestSign", foot(7, 28), "El Capitan Trail",
		"On west, eight miles through the forest past Ribbon Creek to Tamarack Flat and the Big Oak Flat Road. Not maintained this far in winter.")
	decor("TrailPostSpur", G + "trail_post.png", foot(70, 21), Vector2(4, 3))
	for b: Array in [[64, 44], [69, 49], [12, 44], [24, 46], [30, 40], [50, 30], [100, 24], [80, 40]]:
		_prop(_pick("rock_granite"), foot(b[0], b[1]))

	_edge_exit("ToYosemitePoint", CW - 1, WEST_ROW, "Eagle Peak Trail, east to the top of Yosemite Falls", "yosemite_point", "west")

	marker("arrival", 110, WEST_ROW)
	marker("east", CW - 3, WEST_ROW)
	marker("eagle_peak", 66, 45)
	marker("el_capitan", 18, 42)
	marker("meadows", 88, 18)
	marker("spur", 68, 24)
	place("Eagle Peak", 66, 47, 6)
	place("Eagle Peak Meadows", 90, 18, 8)
	place("El Capitan summit", 18, 43, 9)
	_label("Three Brothers", 70, 54)
	_rim_trees(0.72)
	_finish("eagle_peak", "res://scenes/regions/eagle_peak.tscn", 1.5)


# ---------------------------------------------------------------- North Dome

const D_TRAIL := [Vector2(0, EAST_ROW), Vector2(12, 28), Vector2(24, 24), Vector2(34, 22), Vector2(48, 19), Vector2(62, 17), Vector2(70, 16)]
const D_DOME := [Vector2(70, 16), Vector2(73, 28), Vector2(77, 40), Vector2(80, 50), Vector2(80, 55)]
const D_RIDGE := [Vector2(70, 16), Vector2(67, 10), Vector2(64, 7)]
const D_NORTH := [Vector2(67, 10), Vector2(72, 4), Vector2(74, 0)]
const D_EAST := [Vector2(70, 16), Vector2(84, 19), Vector2(98, 20), Vector2(112, 20)]


func _north_dome_layout() -> void:
	_begin(DW, DH, Terrain.FIR, 7542)
	_south_drop(RIM_D)
	_rim_scrub([Terrain.FIR])
	# North Dome: bare granite, round and smooth, out on its promontory.
	_ellipse(80, 50, 15, 10, Terrain.SCRUB, 0.3, [Terrain.FIR])
	_ellipse(80, 51, 12, 9, Terrain.GRANITE, 0.15, [Terrain.FIR, Terrain.SCRUB])
	# Indian Ridge, granite along its crest up to the arch.
	_ellipse(62, 6, 9, 4, Terrain.GRANITE, 0.3, [Terrain.FIR, Terrain.SCRUB])
	for slab: Array in [[20, 36, 3, 2], [44, 32, 3, 2], [96, 34, 4, 3], [108, 30, 3, 2], [56, 30, 2, 2], [90, 8, 3, 2]]:
		_ellipse(slab[0], slab[1], slab[2], slab[3], Terrain.GRANITE, 0.4, [Terrain.FIR, Terrain.SCRUB])
	# Indian Canyon Creek, crossed on stones.
	_path([Vector2(30, 0), Vector2(32, 12), Vector2(29, 24), Vector2(31, 36), Vector2(30, 48)], 1, Terrain.CREEK, 0.6)
	_ellipse(29, 23, 3, 2, Terrain.WET_MEADOW, 0.3, [Terrain.FIR])
	_path(D_TRAIL, 1, Terrain.TRAIL, 0.3)
	_path(D_DOME, 1, Terrain.TRAIL, 0.25)
	_path(D_RIDGE, 1, Terrain.TRAIL, 0.25)
	_path(D_NORTH, 1, Terrain.TRAIL, 0.3)
	_path(D_EAST, 1, Terrain.TRAIL, 0.3)
	_finish_grid()
	clear_trees(0, EAST_ROW - 2, 4, EAST_ROW + 2)
	clear_trees(66, 40, 95, DH - 1) # the dome
	clear_trees(54, 2, 68, 10) # the arch
	clear_trees(108, 17, DW - 1, 23) # the Snow Creek post


func _build_north_dome() -> void:
	_north_dome_layout()
	start_region("NorthDome", "north_dome", "North Dome", Vector2(-119.5493, 37.7627))
	_root.hub_id = "yosemite_valley"
	# About four miles from Yosemite Point to the dome.
	_root.walk_minutes = 120
	paint_ground()
	_save_ground_art("ground_north_dome", 7542)
	_drop_art("north_dome_drop", 120, 58.0, 7542)

	var arch := decor("IndianRockArch", NR + "indian_rock_arch.png", foot(61, 6), Vector2(0, 0))
	_footprint_shape(arch, "WestFoot", Rect2(-34, -6, 14, 6))
	_footprint_shape(arch, "EastFoot", Rect2(20, -6, 14, 6))
	_viewer("NorthDomeViewer", Vector2(80, 54), "north_dome")
	_info_sign("NorthDomeSign", foot(76, 46), "North Dome",
		"7,542 feet, a smooth granite dome on the north rim straight across Tenaya Canyon from Half Dome's face. Below you are the Royal Arches and Washington Column; the Ahwahnee is in the trees at their foot.")
	_info_sign("IndianRockSign", foot(66, 9), "Indian Rock",
		"A natural granite arch on Indian Ridge, one of very few in the Sierra: frost and water pried loose the sheets of rock under it and left the span.")
	_info_sign("IndianCanyonSign", foot(27, 26), "Indian Canyon Creek",
		"The creek runs south to the rim and down Indian Canyon, the old route the Ahwahneechee used in and out of the Valley.")
	_info_sign("PorcupineSign", foot(76, 3), "Porcupine Creek",
		"North up Indian Ridge and through the forest, about five miles, to the Porcupine Creek trailhead on the Tioga Road.")
	decor("TrailPostRidge", G + "trail_post.png", foot(72, 15), Vector2(4, 3))
	for b: Array in [[74, 44], [86, 48], [84, 56], [20, 34], [50, 26], [100, 28], [60, 12]]:
		_prop(_pick("rock_granite"), foot(b[0], b[1]))

	_edge_exit("ToYosemitePoint", 0, EAST_ROW, "North Dome Trail, west to Yosemite Point and the top of the falls", "yosemite_point", "east")
	if ResourceLoader.exists(SNOW_CREEK_SCENE):
		_trail_door("SnowCreekTrail", foot(112, 19), "Trail east to Snow Creek", "snow_creek", "north_dome_trail", 75)

	marker("arrival", 6, EAST_ROW)
	marker("west", 2, EAST_ROW)
	marker("snow_creek_trail", 110, 21)
	marker("north_dome", 80, 50)
	marker("indian_rock", 64, 9)
	marker("junction", 70, 18)
	marker("indian_canyon", 30, 25)
	place("North Dome", 80, 51, 9)
	place("Indian Rock", 61, 6, 5)
	place("Indian Canyon Creek", 30, 24, 4)
	_label("Royal Arches", 60, 58)
	_label("Washington Column", 96, 60)
	_rim_trees(0.7)
	_finish("north_dome", "res://scenes/regions/north_dome.tscn", 1.5)
