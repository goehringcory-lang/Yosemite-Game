extends "res://tools/hubs/build_outer_hub.gd"
## Builds the high country east of Tuolumne Meadows, up the Tioga Road to
## the park's east gate at Tioga Pass (9,943 feet), as three areas:
##
## tioga_pass: north is at the top. The Tioga Road comes in off the west
## edge from Tuolumne Meadows (a seam: that map's east edge lies beside
## this one at the road) and climbs east-north-east through lodgepoles
## beside the Dana Fork, crossing it on a low bridge in the first stretch so
## the river runs on along the road's south side, as it really does. Low
## stone guard walls line the road. Then the road bends north up the west
## side of Dana Meadows, the long sedge meadow with its kettle ponds and the
## Dana Fork's headwaters, under the rust-red mass of Mount Dana to the east
## and Mount Gibbs to the south-east, with the grey Kuna Crest and Mammoth
## Peak due south. The Mono Pass trailhead is on the road's east side about
## 1.4 miles below the pass; its trail fords the Dana Fork and heads south-
## east. At the top, just inside the gate, the Gaylor Lakes trailhead lot on
## the west side; the 1931 stone-and-log entrance station, its kiosk and the
## gate piers; the unmaintained use trail east up Mount Dana; and the road
## going on over the pass and out of the park, down Lee Vining Canyon.
##
## gaylor_lakes: north at the top. The trail from the entrance station
## climbs in from the south-east corner to the saddle under Gaylor Peak,
## drops west to Middle Gaylor Lake, follows its inlet north to Upper Gaylor
## Lake at the peak's west foot, and climbs on north to the Great Sierra
## Mine on Tioga Hill: the roofless stone cabin and the fenced shafts of a
## silver mine of the 1880s that never paid, on the crest at the park's
## boundary, looking north to Mount Conness and White Mountain.
##
## mono_pass: north at the top. The trail comes in off the north edge from
## Dana Meadows and climbs south up Parker Pass Creek between the Kuna Crest
## (west) and Mount Gibbs (north-east), past a ruined log cabin, to the
## junction for Spillway Lake (west, under the crest) and on to the Parker
## Pass junction, where it turns east to Mono Pass (10,604 feet) and little
## Summit Lake, between Mount Gibbs and Mount Lewis, at the park's eastern
## boundary. The silvered log cabins of the Golden Crown mine stand on a
## spur just south of the pass. Bloody Canyon drops away east, out of the
## park.
##
## Run tools/hubs/rebuild_tioga.sh to draw the art (tioga_art.gd), build all
## three, migrate onto the 32px grid, paint native 32px ground, dress wild
## clutter, and generate normal maps and water cells.

const TiogaArt = preload("res://tools/hubs/tioga_art.gd")
const TG := "res://assets/sprites/tioga/"
const VG := "res://assets/sprites/vogelsang/"
const ML := "res://assets/sprites/may_lake/"
const TM := "res://assets/sprites/tuolumne/"

# ---------------------------------------------------------------- tioga_pass

const GEO_TIOGA := Vector2(-119.2950, 37.8930) # the area's middle; data/park/geo_pins.json pins its real spots
const TP_W := 140
const TP_H := 90
## The row the Tioga Road leaves the west edge, beside Tuolumne Meadows'
## east edge (its exit TiogaRoadEast is at row 45.5 of that map).
const TP_ROAD_Y := 70
const TP_ROAD := [Vector2(-1, 70), Vector2(14, 70), Vector2(30, 67), Vector2(48, 64), Vector2(66, 60),
	Vector2(82, 54), Vector2(94, 47), Vector2(100, 40), Vector2(103, 30), Vector2(105, 20),
	Vector2(107, 10), Vector2(108, -1)]
## The Dana Fork: down Dana Meadows from the pass as a creek, then west along
## the road's south side, under the road bridge, and off the west edge north
## of the road into Tuolumne Meadows (where it comes in at row 38).
const DANA_CREEK := [Vector2(113, 14), Vector2(110, 22), Vector2(112, 30), Vector2(113, 38), Vector2(110, 46), Vector2(108, 52)]
const DANA_FORK := [Vector2(108, 52), Vector2(100, 57), Vector2(88, 61), Vector2(72, 65), Vector2(54, 69),
	Vector2(36, 73), Vector2(22, 74), Vector2(14, 71), Vector2(8, 66), Vector2(-1, 63)]
const MONO_TRAIL := [Vector2(103, 44), Vector2(110, 48), Vector2(116, 55), Vector2(119, 64), Vector2(121, 76), Vector2(123, 89)]
const GAYLOR_TRAIL := [Vector2(96, 13), Vector2(92, 9), Vector2(88, 5), Vector2(86, 2)]
const DANA_TRAIL := [Vector2(110, 9), Vector2(118, 10), Vector2(126, 12), Vector2(133, 14), Vector2(140, 14)]
## Each peak's foot: [tile x of its center, tile row].
const TP_PEAKS := {
	"mount_dana": Vector2(130, 34),
	"mount_gibbs": Vector2(138, 72),
	"mammoth_peak": Vector2(98, 90),
}

# ---------------------------------------------------------------- gaylor_lakes

const GEO_GAYLOR := Vector2(-119.2680, 37.9220)
const GL_W := 100
const GL_H := 70
const GL_ENTRY := Vector2(88, 64)
const GL_TRAIL := [Vector2(92, 70), Vector2(88, 64), Vector2(84, 58), Vector2(80, 52), Vector2(76, 47),
	Vector2(70, 48), Vector2(62, 50), Vector2(58, 46), Vector2(60, 38), Vector2(62, 32), Vector2(64, 26),
	Vector2(68, 18), Vector2(68, 12)]
const MIDDLE_GAYLOR := Vector2(46, 51)
const UPPER_GAYLOR := Vector2(56, 24)
const MINE := Vector2(68, 9)
const GL_PEAKS := {
	"gaylor_peak": Vector2(82, 36),
}

# ---------------------------------------------------------------- mono_pass

const GEO_MONO := Vector2(-119.2320, 37.8580)
const MP_W := 100
const MP_H := 80
const MP_ENTRY_X := 24
const MP_TRAIL := [Vector2(24, -1), Vector2(26, 6), Vector2(30, 14), Vector2(32, 22), Vector2(33, 30),
	Vector2(36, 38), Vector2(42, 46), Vector2(48, 50), Vector2(58, 50), Vector2(68, 48), Vector2(76, 47),
	Vector2(84, 48), Vector2(92, 47), Vector2(100, 47)]
const PARKER_CREEK := [Vector2(44, 80), Vector2(42, 66), Vector2(38, 56), Vector2(34, 44), Vector2(30, 32),
	Vector2(27, 20), Vector2(22, 10), Vector2(20, -1)]
const SUMMIT_LAKE := Vector2(80, 44)
const SPILLWAY := Vector2(14, 50)
const MP_PEAKS := {
	"mount_gibbs": Vector2(74, 26),
	"mount_lewis": Vector2(86, 76),
}


func _ready() -> void:
	print("== Tioga art")
	TiogaArt.new().save_tioga()
	load_flora()
	import_assets()
	print("== Tioga Pass")
	_tioga_pass()
	print("== Gaylor Lakes")
	_gaylor_lakes()
	print("== Mono Pass")
	_mono_pass()
	print("Done")
	get_tree().quit()


## Lays solid rock under each peak sprite, with talus at its foot.
func _peak_rock(peaks: Dictionary) -> void:
	for m: String in peaks:
		var at_t: Vector2 = peaks[m]
		var size: Vector3i = TiogaArt.TG_PEAKS[m]
		var rx := size.x * 0.46 / T
		var depth := size.z * 1.6 / T
		for y in range(int(at_t.y - depth), int(at_t.y) + 1):
			var f := (at_t.y - y) / depth
			var half := rx * sqrt(maxf(0.0, 1.0 - f * f * 0.5))
			for x in range(int(at_t.x - half) - 1, int(at_t.x + half) + 2):
				if x >= 0 and x < w and y >= 0 and y < h:
					put(x, y, Terrain.TALUS if y >= int(at_t.y) - 1 else Terrain.CLIFF)


func _place_peak_sprites(peaks: Dictionary) -> void:
	for m: String in peaks:
		var at_t: Vector2 = peaks[m]
		decor(m.to_pascal_case(), TG + m + ".png", Vector2(at_t.x * T + T / 2.0, at_t.y * T))


## A low mat of whitebark krummholz (Vogelsang's sprites), its foot at tile (x, y).
func _krummholz(x: float, y: float) -> void:
	var cut := int(absf(x * 7.0 + y * 13.0)) % 3
	if _entities.has_node("Krummholz%d_%d" % [int(x), int(y)]):
		return
	decor("Krummholz%d_%d" % [int(x), int(y)], VG + "krummholz_%d.png" % cut, foot(x, y), Vector2(30, 6))


func _snow_patches(spots: Array) -> void:
	for s: Array in spots:
		var snow := Sprite2D.new()
		snow.name = "SnowPatch%d_%d" % [s[0], s[1]]
		snow.texture = texture(VG + "snow_patch_%d.png" % s[2])
		snow.position = tile_pos(s[0], s[1])
		snow.z_index = -8
		_root.add_child(snow)


func _krummholz_scatter(n: int, area: Rect2i, kinds: Array) -> void:
	for i in n:
		var tx := rng.randi_range(area.position.x, area.end.x - 1)
		var ty := rng.randi_range(area.position.y, area.end.y - 1)
		if tx < 2 or ty < 2 or tx >= w - 2 or ty >= h - 2:
			continue
		if not at(tx, ty) in kinds or no_trees[ty * w + tx] == 1:
			continue
		if _any_kind(tx, ty, [Terrain.TRAIL, Terrain.ROAD, Terrain.PARKING, Terrain.LAKE, Terrain.CREEK, Terrain.RIVER, Terrain.CLIFF, Terrain.TALUS], 1):
			continue
		_krummholz(tx, ty)


func _label(text: String, x: float, y: float) -> void:
	var p := Marker2D.new()
	p.set_script(load("res://scripts/world/place.gd"))
	p.name = text.replace(" ", "").replace("'", "")
	p.position = tile_pos(x, y)
	p.set("display_name", text)
	p.set("radius", 0.0)
	p.set("show_banner", false)
	p.set("show_on_map", true)
	_places.add_child(p)


func _fish(node_name: String, at_tile: Vector2, size: Vector2, title: String, fish_kind := "hole") -> void:
	var fish := Node2D.new()
	fish.name = node_name
	fish.set_script(load("res://scripts/fishing/fishing_water.gd"))
	fish.position = foot(at_tile.x, at_tile.y)
	fish.set("kind", fish_kind)
	fish.set("size", size)
	fish.set("title", title)
	_entities.add_child(fish)


# ================================================================ tioga_pass

func _tp_layout() -> void:
	init_grid(TP_W, TP_H, Terrain.SUBALPINE)
	rng.seed = 1883
	noise.seed = 1883
	noise.frequency = 0.1
	# Granite slabs through the lodgepoles in the lower, western part.
	for slab: Array in [[20, 52, 6, 3], [42, 50, 5, 3], [60, 44, 7, 4], [30, 82, 6, 3], [64, 80, 5, 3], [8, 40, 4, 3],
			[78, 30, 6, 4], [48, 30, 5, 3], [84, 74, 5, 3]]:
		_ellipse(slab[0], slab[1], slab[2], slab[3], Terrain.GRANITE, 0.35, [Terrain.SUBALPINE])
	# Up toward the pass the trees thin out: open fell-field and rock on the
	# slopes of Gaylor Peak and Dana, north of the meadows and along the top.
	for y in range(0, 24):
		for x in range(78, TP_W):
			var g := noise.get_noise_2d(x * 1.5, y * 1.5) + (24.0 - y) / 30.0 + (x - 78.0) / 120.0
			if g > 0.35:
				put(x, y, Terrain.ALPINE)
	# Dana Meadows: a long sedge meadow east of the road, wet along the creek,
	# with kettle ponds left by the ice.
	_ellipse(111.0, 32.0, 8.0, 19.0, Terrain.MEADOW, 0.25, [Terrain.SUBALPINE, Terrain.ALPINE, Terrain.GRANITE])
	_ellipse(108.0, 50.0, 6.0, 4.0, Terrain.MEADOW, 0.3, [Terrain.SUBALPINE])
	_ellipse(112.0, 30.0, 4.0, 14.0, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	for p: Array in [[116, 24, 2.2, 1.4], [115, 40, 2.6, 1.6], [108, 36, 1.8, 1.2], [117, 46, 1.6, 1.0]]:
		_ellipse(p[0], p[1], p[2] + 1.0, p[3] + 0.8, Terrain.WET_MEADOW, 0.2, [Terrain.MEADOW, Terrain.SUBALPINE, Terrain.ALPINE])
		_ellipse(p[0], p[1], p[2], p[3], Terrain.LAKE, 0.15)
	# A tarn on the bench below Dana, by the use trail.
	_ellipse(124.0, 16.0, 2.4, 1.4, Terrain.LAKE, 0.15)
	# The peaks.
	_peak_rock(TP_PEAKS)
	# The Dana Fork.
	_water(DANA_CREEK, 1, Terrain.CREEK, 0.2)
	_water(DANA_FORK, 2, Terrain.RIVER, 0.4)
	var water_before := kind.duplicate()
	# The Tioga Road, the two trailhead lots, the trails.
	_path(TP_ROAD, 2, Terrain.ROAD)
	fill(94, 11, 101, 16, Terrain.PARKING) # Gaylor Lakes trailhead
	fill(98, 42, 104, 46, Terrain.PARKING) # Mono Pass trailhead
	_path(GAYLOR_TRAIL, 1, Terrain.TRAIL, 0.25)
	_path(MONO_TRAIL, 1, Terrain.TRAIL, 0.25)
	_path(DANA_TRAIL, 1, Terrain.TRAIL, 0.3)
	# The road bridge over the Dana Fork; the trail fords the creek.
	for y in h:
		for x in w:
			var was: int = water_before[y * w + x]
			if at(x, y) == Terrain.ROAD and was == Terrain.RIVER:
				put(x, y, Terrain.BRIDGE)
			elif at(x, y) == Terrain.TRAIL and was == Terrain.CREEK:
				put(x, y, Terrain.CREEK)
	_mark_open()
	clear_trees(0, TP_ROAD_Y - 4, 6, TP_ROAD_Y + 4) # the road in from the seam
	clear_trees(92, 2, 116, 18) # the gate, the station, the Gaylor lot
	clear_trees(96, 40, 106, 48) # the Mono Pass lot
	clear_trees(TP_W - 4, 11, TP_W, 17) # the Dana use trail out


func _tioga_pass() -> void:
	_tp_layout()
	start_region("TiogaPass", "tioga_pass", "Tioga Pass", GEO_TIOGA)
	# In the high country with Tuolumne Meadows: its hub.
	_root.hub_id = "tuolumne_meadows"
	# Seven miles of road and 1,300 feet of climbing from the Lodge to the gate.
	_root.walk_minutes = 120
	paint_ground()
	_save_ground_art("ground_tioga_pass", 1883)
	_place_peak_sprites(TP_PEAKS)
	_place_gate()
	_place_tp_road()
	_place_tp_meadows()
	_place_tp_exits()
	_place_tp_markers()
	_dress_tp()
	_finish("tioga_pass", 1.0)


## The entrance station, its kiosk and the gate piers at the top of the road,
## the Gaylor Lakes lot, and the use trail east up Mount Dana.
func _place_gate() -> void:
	_lit("EntranceStation", TG, "entrance_station", 100.5, 9, "Tioga Pass Entrance Station",
		"The park's east gate, 9,943 feet up: the highest road pass in California. The little stone-and-log station was built in 1931. Rangers here take fees, hand out maps, and close the gate when the snow comes, usually in November; the road opens again in late May or June, once the plows have dug it out.")
	var kiosk := decor("Kiosk", TG + "kiosk.png", foot(110.5, 12), Vector2(26, 10))
	var kg := Sprite2D.new()
	kg.name = "KioskGlow"
	kg.texture = texture(TG + "kiosk_glow.png")
	kg.centered = false
	var ktex := (kiosk.get_node("Sprite") as Sprite2D).texture
	kg.position = kiosk.position - Vector2(ktex.get_width() / 2.0, ktex.get_height())
	kg.z_index = 4
	kg.set_script(load("res://scripts/world/night_glow.gd"))
	kg.set("strength", 0.8)
	_root.add_child(kg)
	decor("GatePierWest", TG + "gate_pier.png", foot(105.0, 4), Vector2(14, 6))
	decor("GatePierEast", TG + "gate_pier.png", foot(110.5, 4), Vector2(14, 6))
	_info_sign("TiogaPassSign", foot(104, 3), "Tioga Pass, elevation 9,943 feet",
		"The crest of the Sierra Nevada, and the park's east boundary. From here the Tioga Road drops 3,000 feet in a dozen miles, past Tioga Lake and Ellery Lake (both outside the park, both dammed), down Lee Vining Canyon to Mono Lake. East of the pass the streams run to the Great Basin and never reach the sea.")
	for i in 4:
		decor("FoodLocker%d" % i, VG + "bear_box.png", foot(94.5 + i * 2.0, 10), Vector2(28, 8))
	decor("VaultToilet", ML + "vault_toilet.png", foot(93.0, 17), Vector2(36, 10))
	for car: Array in [[96, 15.6, 3], [99.5, 15.6, 7]]:
		decor("Car%d" % int(car[0]), C + "car_%d.png" % car[2], foot(car[0], car[1]), Vector2(24, 12))
	decor("GaylorTrailPost", TG + "sign_gaylor.png", foot(92.5, 12), Vector2(6, 4))
	_info_sign("GaylorTrailheadSign", foot(97, 17), "Gaylor Lakes Trailhead",
		"A short, steep trail: 600 feet up in the first half mile to a saddle under Gaylor Peak, then down to Middle Gaylor Lake and on to Upper Gaylor Lake and the stone cabin of the Great Sierra Mine. Two miles one way, all above 10,000 feet: go slowly, and turn back if a storm builds.")
	decor("DanaTrailPost", TG + "sign_dana.png", foot(112.5, 8), Vector2(6, 4))
	_info_sign("DanaTrailSign", foot(115, 9), "Mount Dana",
		"13,061 feet, the second-highest peak in the park after Mount Lyell. No built trail: an unmaintained use trail climbs 3,100 feet in about three miles, past tarns and flower slopes to a plateau, then up loose red talus to a summit that looks down on Mono Lake. Start early; be off the top before the afternoon storms.")
	_info_sign("BighornSign", foot(127, 9), "Sierra Nevada bighorn sheep",
		"An endangered sheep of the high crest. A few bands range around Mount Gibbs and Mount Dana; if you see one, keep well back and let it go its way.")


## Along the road: the stone guard walls, the bridge, the Dana Fork, and signs.
func _place_tp_road() -> void:
	for wall: Array in [[24, 66.2], [38, 63.6], [56, 60.6], [72, 56.4], [88, 49.2]]:
		decor("RoadWall%d" % int(wall[0]), TG + "road_wall.png", foot(wall[0], wall[1]), Vector2(60, 6))
	# Stone walls along the road where it bridges the Dana Fork.
	decor("BridgeWallNorth", TG + "road_wall.png", foot(12.5, 68.6), Vector2(60, 6))
	decor("BridgeWallSouth", TG + "road_wall.png", foot(12.5, 72.4), Vector2(60, 6))
	_info_sign("TiogaRoadSign", foot(40, 69), "The Tioga Road",
		"The first road over the pass was the Great Sierra Wagon Road, built by Chinese and Euro-American crews in 1883 to haul machinery to the Great Sierra Mine above the pass. The mine failed within a year; the road was bought for the park in 1915, and rebuilt to its present line in 1961.")
	_info_sign("DanaForkSign", foot(60, 66), "Dana Fork of the Tuolumne",
		"The river beside the road starts as snowmelt in Dana Meadows and on Mount Dana's slopes, and joins the Lyell Fork at Tuolumne Meadows to become the Tuolumne River.")
	_info_sign("ToTuolumneSign", foot(6, 73), "Tuolumne Meadows",
		"West along the road: the Tuolumne Meadows Lodge, the store and the campground, about seven miles below the pass.")


func _place_tp_meadows() -> void:
	_info_sign("DanaMeadowsSign", foot(104, 34), "Dana Meadows",
		"About 9,700 feet: a long sedge meadow along the head of the Dana Fork, its kettle ponds left where blocks of glacier ice melted out. Belding's ground squirrels whistle from their burrows here all summer, and the meadow is white with snow eight months of the year. Mount Dana rises to the east, Mount Gibbs to the southeast, and the gray Kuna Crest with Mammoth Peak to the south.")
	_info_sign("MonoPassTrailheadSign", foot(100, 47.5), "Mono Pass Trailhead",
		"The trail fords the Dana Fork and climbs southeast up Parker Pass Creek, past old miners' cabins, to Mono Pass on the park's east boundary: about four miles and 1,000 feet. Spillway Lake and Parker Pass branch off on the way.")
	decor("MonoTrailPost", TG + "sign_mono.png", foot(105.5, 43), Vector2(6, 4))
	for i in 2:
		decor("MonoFoodLocker%d" % i, VG + "bear_box.png", foot(100.5 + i * 2.0, 48.2), Vector2(28, 8))
	decor("MonoCar", C + "car_5.png", foot(102, 45.6), Vector2(24, 12))
	_info_sign("MammothPeakSign", foot(96, 76), "Mammoth Peak and the Kuna Crest",
		"12,117 feet, the north end of the Kuna Crest: gray granodiorite, like the domes of Tuolumne, while Dana and Gibbs across the meadows are the much older, rust-red metamorphic rock of the Sierra crest.")
	_info_sign("MountGibbsSign", foot(124, 58), "Mount Gibbs",
		"12,773 feet, the long rust-brown mountain south of Dana, named for the Harvard chemist Oliver Wolcott Gibbs. Mono Pass lies on its south side.")
	_fish("DanaForkWater", Vector2(70, 67), Vector2(200, 50), "Dana Fork", "river")
	_snow_patches([[124, 20, 0], [134, 18, 2], [118, 52, 1], [130, 52, 0], [86, 82, 1], [108, 74, 2]])


func _place_tp_exits() -> void:
	# West down the Tioga Road to Tuolumne Meadows (a seam: that map's east
	# edge lies beside this one at the road).
	region_exit("TiogaRoadWest", tile_pos(0, TP_ROAD_Y + 0.5), Vector2(16, 40), "Tioga Road, to Tuolumne Meadows", "tuolumne_meadows", "east")
	# Over the pass and out of the park.
	_road_out("TiogaRoadEast", tile_pos(108, -0.5), Vector2(64, 16), "Tioga Road, to Lee Vining",
		"The road drops east over the pass, past Tioga Lake and Ellery Lake and down Lee Vining Canyon to Mono Lake. That's outside the park: turn back for now.")
	# Up the trail to the Gaylor Lakes, and south-east to Mono Pass.
	_trail_door("GaylorLakesTrail", foot(86.5, 3), "Trail up to the Gaylor Lakes and the Great Sierra Mine",
		"gaylor_lakes", "trailhead", 30, "tioga_road")
	_trail_door("MonoPassTrail", foot(123.0, 87), "Mono Pass Trail, up Parker Pass Creek to Mono Pass",
		"mono_pass", "north", 60, "tioga_road")
	# The use trail up Mount Dana leaves the map to the east.
	_road_out("DanaUseTrail", tile_pos(TP_W - 0.5, 14), Vector2(16, 64), "Mount Dana use trail",
		"The use trail climbs on east, steep and loose, toward Mount Dana's summit plateau 2,500 feet above. Not today: that's a dawn start, and the clouds are already building over the crest.")


func _place_tp_markers() -> void:
	marker("arrival", 4, TP_ROAD_Y + 2.5)
	marker("west", 2, TP_ROAD_Y + 0.5)
	marker("entrance_station", 104.5, 11)
	marker("gaylor_trailhead", 90, 9)
	marker("mono_pass_trailhead", 101, 43.5)
	marker("mono_pass_trail", 121.5, 84)
	marker("dana_meadows", 106, 30)
	marker("dana_trail", 120, 11)
	marker("dana_fork", 60, 67)
	place("Tioga Pass", 107, 4, 8)
	place("Tioga Pass Entrance Station", 104, 10, 6, false)
	place("Dana Meadows", 111, 32, 14)
	place("Mono Pass Trailhead", 101, 44, 5, false)
	place("Gaylor Lakes Trailhead", 96, 13, 5, false)
	place("Dana Fork", 50, 69, 16)
	_label("Mount Dana", 130, 24)
	_label("Mount Gibbs", 138, 64)
	_label("Mammoth Peak", 98, 82)


func _dress_tp() -> void:
	_reserve_entities(1, 3)
	var all := Rect2i(0, 0, w, h)
	_fringe_trees([Terrain.SUBALPINE], 2, 0.6, [["tree_lodgepole", 6.0], ["tree_whitebark", 0.8], ["tree_snag", 0.3]], 1, 20.0)
	_fringe_trees([Terrain.GRANITE], 6, 0.25, [["tree_whitebark", 1.5], ["tree_lodgepole", 1.5]], 0, 40.0)
	_fringe_trees([Terrain.MEADOW], 9, 0.06, [["tree_lodgepole", 1.0]], 2, 90.0)
	# Near the pass the lodgepoles give way to whitebark krummholz.
	for child in _entities.get_children():
		var sprite := child.get_node_or_null("Sprite") as Sprite2D
		if sprite and sprite.texture and "tree_" in sprite.texture.resource_path.get_file() \
				and child.position.x > 88 * T and child.position.y < 20 * T:
			_entities.remove_child(child)
			child.free()
	_krummholz_scatter(140, Rect2i(80, 0, 60, 26), [Terrain.ALPINE, Terrain.SUBALPINE, Terrain.GRANITE])
	_krummholz_scatter(40, Rect2i(112, 40, 28, 40), [Terrain.SUBALPINE, Terrain.GRANITE, Terrain.ALPINE])
	_scatter_decor("plant_willow_low", [Terrain.WET_MEADOW], 30, all, 0)
	_scatter_decor("plant_tall_grass", [Terrain.MEADOW, Terrain.WET_MEADOW], 40, all, 0)
	_scatter_decor("plant_wildflowers", [Terrain.MEADOW], 18, all, 1)
	_scatter_decor("plant_lupine", [Terrain.MEADOW, Terrain.ALPINE], 18, all, 1)
	_scatter_decor("plant_paintbrush", [Terrain.MEADOW, Terrain.ALPINE, Terrain.GRANITE], 16, all, 1)
	_scatter_decor("plant_cornlily", [Terrain.WET_MEADOW], 8, all, 0)
	_scatter_decor("rock_granite", [Terrain.GRANITE, Terrain.ALPINE], 50, all, 1)
	_scatter_decor("rock_granite", [Terrain.SUBALPINE, Terrain.MEADOW], 24, all, 1)
	_scatter_decor("rock_river", [Terrain.SAND], 10, all, 0)
	_scatter_decor("log_fallen", [Terrain.SUBALPINE], 14, all, 2)
	_scatter_decor("log_stump", [Terrain.SUBALPINE], 5, all, 2)
	_scatter_decor("plant_shrub", [Terrain.SUBALPINE, Terrain.ALPINE], 16, all, 2)


# ================================================================ gaylor_lakes

func _gl_layout() -> void:
	init_grid(GL_W, GL_H, Terrain.ALPINE)
	rng.seed = 1878
	noise.seed = 1878
	noise.frequency = 0.1
	# Scattered lodgepole and whitebark low in the south-east, by the trailhead.
	_ellipse(92.0, 68.0, 14.0, 8.0, Terrain.SUBALPINE, 0.35, [Terrain.ALPINE])
	# Rock: talus and broken outcrops through the fell-field, more of it up
	# on the crest along the north and down the west side.
	for y in GL_H:
		for x in GL_W:
			var n := noise.get_noise_2d(x * 1.2, y * 1.2)
			if n > 0.42:
				put(x, y, Terrain.TALUS if n > 0.55 else Terrain.GRANITE)
	for x in GL_W:
		var depth := int(2.0 + noise.get_noise_1d(x * 2.0 + 30.0) * 1.5)
		if absi(x - int(MINE.x)) > 8:
			fill(x, 0, x, depth, Terrain.TALUS)
	for y in GL_H:
		var wd := int(3.0 + noise.get_noise_1d(y * 2.0 + 60.0) * 2.0)
		fill(0, y, wd, y, Terrain.TALUS)
	# Alpine turf: patches of sedge and flowers through the fell-field.
	for y in GL_H:
		for x in GL_W:
			if at(x, y) == Terrain.ALPINE and noise.get_noise_2d(x * 0.8 + 300.0, y * 0.8) > 0.12:
				put(x, y, Terrain.MEADOW)
	# Middle Gaylor Lake, with a sedge shore, and its outlet west.
	_ellipse(MIDDLE_GAYLOR.x, MIDDLE_GAYLOR.y, 15.0, 8.0, Terrain.MEADOW, 0.3, [Terrain.ALPINE, Terrain.GRANITE])
	_ellipse(MIDDLE_GAYLOR.x, MIDDLE_GAYLOR.y, 12.0, 5.5, Terrain.LAKE, 0.2)
	_water([Vector2(34, 52), Vector2(24, 56), Vector2(14, 60), Vector2(6, 64)], 1, Terrain.CREEK, 0.2)
	# Upper Gaylor Lake at the peak's west foot, and the inlet down to the
	# middle lake.
	_ellipse(UPPER_GAYLOR.x, UPPER_GAYLOR.y, 10.0, 5.5, Terrain.MEADOW, 0.3, [Terrain.ALPINE, Terrain.GRANITE, Terrain.TALUS])
	_ellipse(UPPER_GAYLOR.x, UPPER_GAYLOR.y, 7.5, 3.6, Terrain.LAKE, 0.2)
	_water([Vector2(56, 28), Vector2(54, 34), Vector2(52, 40), Vector2(50, 45)], 1, Terrain.CREEK, 0.2)
	_ellipse(53.0, 38.0, 3.0, 5.0, Terrain.WET_MEADOW, 0.3, [Terrain.ALPINE, Terrain.MEADOW])
	# The peak.
	_peak_rock(GL_PEAKS)
	var water_before := kind.duplicate()
	_path(GL_TRAIL, 1, Terrain.TRAIL, 0.25)
	for y in h:
		for x in w:
			if at(x, y) == Terrain.TRAIL and water_before[y * w + x] == Terrain.CREEK:
				put(x, y, Terrain.CREEK)
	_mark_open()
	clear_trees(80, 56, GL_W, GL_H)
	clear_trees(58, 2, 78, 14)


func _gaylor_lakes() -> void:
	_gl_layout()
	start_region("GaylorLakes", "gaylor_lakes", "Gaylor Lakes", GEO_GAYLOR)
	_root.hub_id = "tuolumne_meadows"
	paint_ground()
	_save_ground_art("ground_gaylor_lakes", 1878)
	_place_peak_sprites(GL_PEAKS)
	_place_mine()
	_place_gl_lakes()
	_trail_door("TrailToTiogaPass", foot(GL_ENTRY.x + 2.0, GL_ENTRY.y + 2.0), "Trail down to Tioga Pass",
		"tioga_pass", "gaylor_trailhead", 30, "tioga_road")
	marker("arrival", GL_ENTRY.x, GL_ENTRY.y)
	marker("trailhead", GL_ENTRY.x, GL_ENTRY.y)
	marker("saddle", 76, 47.5)
	marker("middle_gaylor", 60, 52)
	marker("upper_gaylor", 63, 27)
	marker("great_sierra_mine", MINE.x, MINE.y + 2.5)
	place("Gaylor Lakes", 52, 40, 26)
	place("Middle Gaylor Lake", MIDDLE_GAYLOR.x, MIDDLE_GAYLOR.y, 12)
	place("Upper Gaylor Lake", UPPER_GAYLOR.x, UPPER_GAYLOR.y, 8)
	place("Great Sierra Mine", MINE.x, MINE.y, 7)
	_label("Gaylor Peak", 82, 30)
	_dress_gl()
	_finish("gaylor_lakes", 0.6)


func _place_mine() -> void:
	sign_prop("GreatSierraCabin", TG + "great_sierra_cabin.png", foot(MINE.x, MINE.y), Vector2(66, 12), "Great Sierra Mine",
		"The stone cabin of the Great Sierra Consolidated Silver Company, on Tioga Hill at about 10,700 feet. In 1881-84 miners camped up here at 'Dana City', sinking shafts after a silver lode, and in the winter of 1882 they dragged 16,000 pounds of machinery over the crest from Lundy on sleds. The ore was never rich enough. The company quit in 1884 without shipping a pound of silver; the road it built became the Tioga Road.")
	decor("MineShaft0", TG + "mine_shaft.png", foot(MINE.x + 9.0, MINE.y - 1.0), Vector2(46, 14))
	decor("MineShaft1", TG + "mine_shaft.png", foot(MINE.x - 10.0, MINE.y + 2.0), Vector2(46, 14))
	decor("Tailings0", TG + "tailings.png", foot(MINE.x + 4.0, MINE.y + 4.0), Vector2(40, 8))
	decor("Tailings1", TG + "tailings.png", foot(MINE.x - 5.0, MINE.y - 2.5), Vector2(40, 8))
	_info_sign("ShaftSign", foot(MINE.x - 6.0, MINE.y + 4.5), "Open mine shafts",
		"Old shafts drop straight down behind these rails. Stay outside the fences, and leave everything where it lies: the cabin and its scattered iron are protected history.")
	_info_sign("CrestViewSign", foot(MINE.x + 2.0, MINE.y + 6.0), "The view north",
		"From the crest at the mine: Mount Conness and White Mountain to the north-northwest, North Peak between them, and the Saddlebag Lake country outside the park below. The park boundary runs along this hill.")


func _place_gl_lakes() -> void:
	_info_sign("SaddleSign", foot(74, 49.5), "Gaylor saddle",
		"About 10,500 feet: the top of the steep climb from the pass. Gaylor Peak is just above to the north; below you, Middle Gaylor Lake, and on clear days the Cathedral Range far to the south-west.")
	_info_sign("MiddleGaylorSign", foot(60, 54), "Middle Gaylor Lake",
		"10,335 feet, in an open alpine basin above the trees. Brook trout cruise its clear shallows; Belding's ground squirrels and marmots work the meadow round it.")
	_info_sign("UpperGaylorSign", foot(64, 29), "Upper Gaylor Lake",
		"About 10,500 feet, tucked in against Gaylor Peak's west foot. The trail climbs on north up the slope to the old stone cabin of the Great Sierra Mine.")
	_info_sign("PikaSign", foot(70, 40), "Pikas",
		"That squeak from the talus is a pika, a little round-eared cousin of the rabbit, gathering grass and flowers into hay piles under the rocks for the winter. It can't stand heat: warming summers are pushing pikas higher up the mountains.")
	_fish("MiddleGaylorWater", Vector2(MIDDLE_GAYLOR.x + 4.0, MIDDLE_GAYLOR.y + 4.0), Vector2(220, 80), "Middle Gaylor Lake")
	_fish("UpperGaylorWater", Vector2(UPPER_GAYLOR.x, UPPER_GAYLOR.y + 3.0), Vector2(120, 50), "Upper Gaylor Lake")
	_snow_patches([[78, 22, 0], [88, 18, 1], [24, 30, 2], [36, 12, 0], [90, 40, 2]])


func _dress_gl() -> void:
	_reserve_entities(1, 3)
	var all := Rect2i(0, 0, w, h)
	_fringe_trees([Terrain.SUBALPINE], 3, 0.4, [["tree_whitebark", 3.0], ["tree_lodgepole", 2.0]], 1, 24.0)
	_krummholz_scatter(120, Rect2i(4, 30, 96, 40), [Terrain.ALPINE, Terrain.GRANITE, Terrain.SUBALPINE])
	_krummholz_scatter(20, Rect2i(4, 4, 96, 26), [Terrain.ALPINE])
	_scatter_decor("plant_tall_grass", [Terrain.MEADOW, Terrain.WET_MEADOW], 20, all, 0)
	_scatter_decor("plant_willow_low", [Terrain.WET_MEADOW], 8, all, 0)
	_scatter_decor("plant_lupine", [Terrain.MEADOW, Terrain.ALPINE], 16, all, 1)
	_scatter_decor("plant_paintbrush", [Terrain.MEADOW, Terrain.ALPINE], 14, all, 1)
	_scatter_decor("plant_wildflowers", [Terrain.MEADOW], 10, all, 1)
	_scatter_decor("rock_granite", [Terrain.ALPINE, Terrain.GRANITE], 70, all, 1)
	_scatter_decor("plant_shrub", [Terrain.ALPINE], 10, all, 2)


# ================================================================ mono_pass

func _mp_layout() -> void:
	init_grid(MP_W, MP_H, Terrain.SUBALPINE)
	rng.seed = 1852
	noise.seed = 1852
	noise.frequency = 0.1
	# Above about 10,200 feet, open fell-field: everything but the creek's
	# lower valley in the north-west.
	for y in MP_H:
		for x in MP_W:
			var g := noise.get_noise_2d(x * 1.3, y * 1.3) + (x - 30.0) / 50.0 + (y - 30.0) / 70.0
			if g > 0.2:
				put(x, y, Terrain.ALPINE)
	# Alpine turf: patches of sedge and flowers through the fell-field.
	for y in MP_H:
		for x in MP_W:
			if at(x, y) == Terrain.ALPINE and noise.get_noise_2d(x * 0.8 + 300.0, y * 0.8) > 0.15:
				put(x, y, Terrain.MEADOW)
	# The Kuna Crest down the west side: cliff and talus.
	for y in MP_H:
		var wd := int(4.0 + noise.get_noise_1d(y * 1.5 + 11.0) * 2.5 + smoothstep(30.0, 70.0, y) * 2.0)
		fill(0, y, wd + 2, y, Terrain.TALUS)
		fill(0, y, wd, y, Terrain.CLIFF)
	# Meadow strips along Parker Pass Creek.
	_ellipse(30.0, 22.0, 6.0, 12.0, Terrain.MEADOW, 0.3, [Terrain.SUBALPINE, Terrain.ALPINE])
	_ellipse(38.0, 52.0, 6.0, 8.0, Terrain.MEADOW, 0.3, [Terrain.SUBALPINE, Terrain.ALPINE])
	_ellipse(29.0, 20.0, 3.0, 7.0, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	# Spillway Lake under the crest, and Summit Lake on the pass.
	_ellipse(SPILLWAY.x, SPILLWAY.y, 7.0, 4.5, Terrain.MEADOW, 0.3, [Terrain.SUBALPINE, Terrain.ALPINE, Terrain.TALUS])
	_ellipse(SPILLWAY.x, SPILLWAY.y, 5.0, 3.0, Terrain.LAKE, 0.2)
	_ellipse(SUMMIT_LAKE.x, SUMMIT_LAKE.y, 5.0, 3.0, Terrain.MEADOW, 0.3, [Terrain.ALPINE, Terrain.SUBALPINE])
	_ellipse(SUMMIT_LAKE.x, SUMMIT_LAKE.y - 0.5, 3.6, 2.0, Terrain.LAKE, 0.2)
	# Outcrops through the fell-field.
	for slab: Array in [[60, 62, 5, 3], [52, 36, 4, 3], [90, 30, 4, 4], [66, 70, 4, 2], [20, 70, 4, 3]]:
		_ellipse(slab[0], slab[1], slab[2], slab[3], Terrain.GRANITE, 0.35, [Terrain.ALPINE, Terrain.SUBALPINE])
	_peak_rock(MP_PEAKS)
	_water(PARKER_CREEK, 1, Terrain.CREEK, 0.2)
	_water([Vector2(SPILLWAY.x + 5.0, SPILLWAY.y), Vector2(26, 46), Vector2(34, 44)], 1, Terrain.CREEK, 0.15)
	var water_before := kind.duplicate()
	_path(MP_TRAIL, 1, Terrain.TRAIL, 0.25)
	# Spurs: west to Spillway Lake, south toward Parker Pass, and south from
	# the pass to the Golden Crown cabins.
	_path([Vector2(36, 40), Vector2(28, 44), Vector2(21, 48)], 1, Terrain.TRAIL, 0.2)
	_path([Vector2(46, 50), Vector2(47, 58), Vector2(46, 68), Vector2(48, 81)], 1, Terrain.TRAIL, 0.25)
	_path([Vector2(78, 47), Vector2(79, 52), Vector2(78, 57)], 1, Terrain.TRAIL, 0.15)
	for y in h:
		for x in w:
			if at(x, y) == Terrain.TRAIL and water_before[y * w + x] == Terrain.CREEK:
				put(x, y, Terrain.CREEK)
	_mark_open()
	clear_trees(MP_ENTRY_X - 4, 0, MP_ENTRY_X + 4, 6)
	clear_trees(70, 40, 100, 62)
	clear_trees(32, 20, 40, 28)


func _mono_pass() -> void:
	_mp_layout()
	start_region("MonoPass", "mono_pass", "Mono Pass", GEO_MONO)
	_root.hub_id = "tuolumne_meadows"
	paint_ground()
	_save_ground_art("ground_mono_pass", 1852)
	_place_peak_sprites(MP_PEAKS)
	_place_mp_cabins()
	_place_mp_signs()
	_place_mp_exits()
	_dress_mp()
	_finish("mono_pass", 0.6)


func _place_mp_cabins() -> void:
	sign_prop("ParkerCreekCabin", TG + "log_cabin_0.png", foot(37.5, 25), Vector2(54, 10), "A miner's cabin",
		"The walls of a log cabin from the mining rush of the late 1870s and 1880s, its roof fallen in. Prospectors came over Mono Pass from the east, up Bloody Canyon, after silver and gold in the rust-red rock of the crest.")
	sign_prop("GoldenCrownCabin0", TG + "log_cabin_1.png", foot(76.0, 58), Vector2(54, 10), "Golden Crown cabins",
		"The cabins of the Golden Crown mine, built about 1880 of whitebark-pine logs hauled up to 10,600 feet, now weathered silver. Snow lies here into July; the miners wintered over. Look, but leave every nail where it lies.")
	decor("GoldenCrownCabin1", TG + "log_cabin_0.png", foot(82.5, 59.5), Vector2(54, 10))
	decor("GoldenCrownCabin2", TG + "log_cabin_1.png", foot(79.0, 63.5), Vector2(54, 10))
	decor("GoldenCrownTailings", TG + "tailings.png", foot(86.0, 63), Vector2(40, 8))


func _place_mp_signs() -> void:
	_info_sign("MonoPassSign", foot(85, 50.5), "Mono Pass, elevation 10,604 feet",
		"The old trail over the crest, used for thousands of years by the Mono Lake Paiute (Kutzadika'a) and the people of the Yosemite side to trade obsidian, salt, pine nuts and acorns. Bloody Canyon, named for what its sharp rocks did to the miners' animals, drops away east from here out of the park. Mount Gibbs is to the north, Mount Lewis to the south.")
	_info_sign("SummitLakeSign", foot(74, 43), "Summit Lake",
		"A small, cold lake right on the pass, the last water before Bloody Canyon. It drains west, to the Tuolumne.")
	decor("SpillwayPost", TG + "sign_spillway.png", foot(37.5, 39.5), Vector2(6, 4))
	decor("ParkerPost", TG + "sign_parker.png", foot(45.5, 48.5), Vector2(6, 4))
	_info_sign("SpillwayJunctionSign", foot(38.5, 41.5), "Spillway Lake junction",
		"The spur west follows the creek up to Spillway Lake, under the gray wall of the Kuna Crest.")
	_info_sign("SpillwayLakeSign", foot(20, 54.5), "Spillway Lake",
		"About 10,450 feet, at the foot of the Kuna Crest. Its outlet tumbles down into Parker Pass Creek. No trail goes over the crest: Lyell Canyon is on the other side.")
	_info_sign("ParkerJunctionSign", foot(48.5, 53), "Parker Pass junction",
		"South: Parker Pass (about 11,100 feet) and the Ansel Adams Wilderness beyond. East: Mono Pass, a mile on.")
	_info_sign("ParkerCreekSign", foot(28, 12), "Parker Pass Creek",
		"The trail follows this creek up from the Dana Fork, through the last lodgepoles and whitebark pines and onto open alpine meadow.")
	_info_sign("KunaCrestSign", foot(12, 30), "Kuna Crest",
		"The long gray granite ridge west of the trail, running south from Mammoth Peak. Lyell Canyon lies beyond it.")
	_fish("SpillwayLakeWater", Vector2(SPILLWAY.x + 2.0, SPILLWAY.y + 3.0), Vector2(120, 50), "Spillway Lake")
	_snow_patches([[60, 30, 1], [90, 36, 0], [92, 60, 2], [16, 64, 1], [56, 72, 0], [70, 34, 2]])


func _place_mp_exits() -> void:
	_trail_door("TrailToDanaMeadows", foot(MP_ENTRY_X - 1.5, 1.5), "Mono Pass Trail, back down to Dana Meadows and the Tioga Road",
		"tioga_pass", "mono_pass_trail", 60, "tioga_road")
	_road_out("BloodyCanyon", tile_pos(MP_W - 0.5, 47), Vector2(16, 64), "Bloody Canyon",
		"The old trail drops 3,000 feet east down Bloody Canyon, steep and rough, past the Sardine Lakes toward Mono Lake. That's outside the park: turn back.")
	_road_out("ParkerPassTrail", tile_pos(48, MP_H - 0.5), Vector2(64, 16), "Parker Pass trail",
		"The trail climbs south to Parker Pass and out of the park into the Ansel Adams Wilderness. Another day.")
	marker("arrival", MP_ENTRY_X, 3.5)
	marker("north", MP_ENTRY_X, 3.5)
	marker("cabin", 37, 27)
	marker("spillway_junction", 37, 41)
	marker("spillway_lake", SPILLWAY.x + 6.0, SPILLWAY.y + 3.0)
	marker("parker_junction", 47, 51)
	marker("mono_pass", 84, 48.5)
	marker("golden_crown", 79, 60)
	place("Mono Pass", 84, 47, 8)
	place("Summit Lake", SUMMIT_LAKE.x, SUMMIT_LAKE.y, 5)
	place("Spillway Lake", SPILLWAY.x, SPILLWAY.y, 7)
	place("Golden Crown Cabins", 79, 60, 6)
	place("Parker Pass Creek", 30, 20, 10)
	_label("Mount Gibbs", 74, 14)
	_label("Mount Lewis", 86, 66)
	_label("Kuna Crest", 4, 40)


func _dress_mp() -> void:
	_reserve_entities(1, 3)
	var all := Rect2i(0, 0, w, h)
	_fringe_trees([Terrain.SUBALPINE], 3, 0.45, [["tree_lodgepole", 3.0], ["tree_whitebark", 3.0], ["tree_snag", 0.3]], 1, 22.0)
	_krummholz_scatter(160, Rect2i(4, 10, 96, 70), [Terrain.ALPINE, Terrain.GRANITE, Terrain.SUBALPINE])
	_scatter_decor("plant_tall_grass", [Terrain.MEADOW, Terrain.WET_MEADOW], 24, all, 0)
	_scatter_decor("plant_willow_low", [Terrain.WET_MEADOW, Terrain.MEADOW], 12, all, 0)
	_scatter_decor("plant_lupine", [Terrain.MEADOW, Terrain.ALPINE], 16, all, 1)
	_scatter_decor("plant_paintbrush", [Terrain.MEADOW, Terrain.ALPINE], 14, all, 1)
	_scatter_decor("plant_wildflowers", [Terrain.MEADOW], 10, all, 1)
	_scatter_decor("rock_granite", [Terrain.ALPINE, Terrain.GRANITE], 60, all, 1)
	_scatter_decor("log_fallen", [Terrain.SUBALPINE], 5, all, 2)
	_scatter_decor("plant_shrub", [Terrain.ALPINE], 10, all, 2)
