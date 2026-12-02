extends "res://tools/hubs/build_outer_hub.gd"
## Builds the John Muir Trail's walk up Lyell Canyon from Tuolumne Meadows
## to Donohue Pass, the park's boundary, as two areas joined by a seam:
##
## Lyell Canyon (lyell_canyon), about 8,700 to 9,000 feet. North is at the
## top; the canyon is squeezed (its eight flat miles gain only about 300
## feet). The trail comes in on the west edge from Tuolumne Meadows (a seam:
## the Lodge's map lies beside it, the Dana and Lyell forks already crossed
## on their footbridges and the Rafferty Creek trail left behind). It runs
## east-south-east through lodgepoles for a few miles, then bends
## south-south-east up the long, flat canyon: the Lyell Fork meandering
## slow and clear through its sedge meadow to the trail's east, the trail
## always on the west bank. On the east side, Mammoth Peak and the serrated
## Kuna Crest; on the west, Potter Point and Amelia Earhart Peak. Ireland
## Creek comes in from the west, where the trail to Ireland Lake and
## Evelyn Lake leaves for Vogelsang (a trail post); the first campsites
## past the four-mile no-camping zone are just beyond it. At the canyon's
## head Kuna Creek pours down the east wall, the Lyell Fork camp sits under
## the lodgepoles, and the trail goes on south off the edge.
##
## Upper Lyell Fork and Donohue Pass (donohue_pass), about 9,000 to 11,056
## feet, the last mile and a half nearer true scale: switchbacks up the
## headwall's west side beside the cascading Lyell Fork, through lodgepole
## and hemlock thinning to whitebark; the plank footbridge across to the east
## bank at about 9,650 feet with campsites; the upper tarn at about 10,200
## feet where Lyell climbers camp; Mount Lyell (13,114 ft) and its glacier to
## the south-south-west with Mount Maclure just west of it, reached by a
## climbers' path over the outlet and the moraine; and the trail on up
## treeless slabs east-south-east to Donohue Pass, a broad saddle of pale
## granite with snowmelt pools under Donohue Peak. Past the boundary sign
## the trail goes on into the Ansel Adams Wilderness: here the map ends.
##
## Run tools/hubs/rebuild_lyell.sh to draw the art (lyell_art.gd), build,
## migrate onto the 32px grid, paint native 32px ground, dress wild clutter,
## and make normal maps and water cells.

const LyellArt = preload("res://tools/hubs/lyell_art.gd")
const LY := "res://assets/sprites/lyell/"

# ---------------------------------------------------------------- Lyell Canyon

const CANYON_GEO := Vector2(-119.2950, 37.8230)
const CW := 94
const CH := 160
## Where the trail from Tuolumne Meadows crosses the west edge.
const CANYON_ENTRY_Y := 8
## Where the trail and the river leave the south edge for the headwall.
const CANYON_EXIT_X := 64
const CANYON_RIVER_X := 70
## The canyon's middle line, north to south (the river runs near it).
const CENTER := [Vector2(34, -1), Vector2(44, 18), Vector2(59, 34), Vector2(68, 48), Vector2(71, 70),
	Vector2(72, 110), Vector2(71, 140), Vector2(70, 161)]
## The Lyell Fork, flowing north down the canyon and away north off the
## edge toward the Lodge, in lazy oxbows through the meadow.
const LYELL_FORK := [Vector2(CANYON_RIVER_X, 161), Vector2(72, 150), Vector2(75, 140), Vector2(71, 131),
	Vector2(74, 122), Vector2(70, 113), Vector2(75, 104), Vector2(72, 96), Vector2(76, 88), Vector2(71, 80),
	Vector2(75, 70), Vector2(72, 60), Vector2(68, 50), Vector2(63, 40), Vector2(58, 33), Vector2(50, 26),
	Vector2(46, 18), Vector2(42, 10), Vector2(41, -1)]
const CANYON_TRAIL := [Vector2(-1, CANYON_ENTRY_Y), Vector2(8, 8.5), Vector2(18, 12), Vector2(28, 20),
	Vector2(38, 29), Vector2(45, 38), Vector2(55, 47), Vector2(58, 58), Vector2(60, 72), Vector2(60, 86),
	Vector2(59, 98), Vector2(61, 112), Vector2(60, 126), Vector2(62, 140), Vector2(63, 150),
	Vector2(CANYON_EXIT_X, 161)]
const IRELAND_CREEK := [Vector2(-1, 84), Vector2(4, 87), Vector2(16, 89), Vector2(30, 91), Vector2(44, 92),
	Vector2(56, 93), Vector2(66, 94), Vector2(73, 95)]
const IRELAND_Y := 82
const KUNA_CREEK := [Vector2(85, 139), Vector2(80, 140), Vector2(76, 141)]
## Each canyon wall peak: [tile x of its foot's center, tile row of its foot].
const CANYON_PEAKS := {
	"mammoth_peak": Vector2(94, 44),
	"kuna_crest": Vector2(95, 116),
	"potter_point": Vector2(16, 66),
	"amelia_earhart_peak": Vector2(20, 128),
}

# ---------------------------------------------------------------- the pass

const PASS_GEO := Vector2(-119.2620, 37.7560)
const PW := 110
const PH := 112
const PASS_ENTRY_X := 40
const PASS_RIVER_X := 46
const FOOTBRIDGE_Y := 32
const TARN := Vector2(54, 58)
const PASS_Y := 74
const PASS_PEAKS := {
	"mount_lyell": Vector2(38, 102),
	"mount_maclure": Vector2(9, 98),
	"donohue_peak": Vector2(98, 62),
}
## The Lyell Fork down the headwall: from the tarn's outlet north, to the
## footbridge, then cascading down to the canyon floor.
const UPPER_FORK := [Vector2(56, 53), Vector2(55, 46), Vector2(54, 39), Vector2(53, FOOTBRIDGE_Y),
	Vector2(51, 24), Vector2(49, 16), Vector2(47, 8), Vector2(PASS_RIVER_X, -1)]
## The glacier's meltwater, from the snout down to the tarn.
const MELT := [Vector2(42, 88), Vector2(44, 80), Vector2(48, 72), Vector2(51, 64), Vector2(53, 61)]
const PASS_TRAIL := [Vector2(PASS_ENTRY_X, -1), Vector2(40, 3), Vector2(34, 6), Vector2(42, 9), Vector2(35, 13),
	Vector2(44, 16), Vector2(38, 21), Vector2(46, 25), Vector2(48, 30), Vector2(52, FOOTBRIDGE_Y),
	Vector2(57, 33), Vector2(60, 38), Vector2(61, 45), Vector2(63, 52), Vector2(66, 58), Vector2(72, 63),
	Vector2(80, 67), Vector2(88, 70), Vector2(95, 72.5), Vector2(102, PASS_Y), Vector2(110, PASS_Y)]
## The climbers' path: off the trail at the tarn, over the outlet on
## stepping stones, round the tarn's west shore and up the moraine, east of
## Lyell's base, to the foot of the glacier.
const CLIMBERS := [Vector2(61, 50), Vector2(57, 50.5), Vector2(52, 51), Vector2(46, 55), Vector2(44, 62),
	Vector2(50, 70), Vector2(58, 78), Vector2(64, 88), Vector2(64, 98), Vector2(62, 104), Vector2(52, 106),
	Vector2(42, 106)]


func _ready() -> void:
	print("== Lyell art")
	LyellArt.new().save_lyell()
	load_flora()
	import_assets()
	print("== Lyell Canyon")
	_lyell_canyon()
	print("== Donohue Pass")
	_donohue_pass()
	print("Done")
	get_tree().quit()


## The canyon's middle column at row [param y].
func _center(y: float) -> float:
	for i in CENTER.size() - 1:
		var a: Vector2 = CENTER[i]
		var b: Vector2 = CENTER[i + 1]
		if y >= a.y and y <= b.y:
			return lerpf(a.x, b.x, (y - a.y) / maxf(0.001, b.y - a.y))
	return CENTER[-1].x


## A peak's solid base: rock under its foot, talus round it.
func _peak_base(at_t: Vector2, size: Vector3i) -> void:
	var rx := size.x * 0.46 / T
	var depth := size.z * 0.82 / T
	for y in range(int(at_t.y - depth), int(at_t.y) + 1):
		var f := (at_t.y - y) / depth
		var half := rx * sqrt(maxf(0.0, 1.0 - f * f * 0.5))
		for x in range(int(at_t.x - half) - 1, int(at_t.x + half) + 2):
			if x >= 0 and x < w and y >= 0 and y < h:
				put(x, y, Terrain.TALUS if y >= int(at_t.y) - 1 else Terrain.CLIFF)


func _bridge_crossings(water_before: PackedInt32Array) -> void:
	for y in h:
		for x in w:
			if at(x, y) == Terrain.TRAIL and water_before[y * w + x] in [Terrain.CREEK, Terrain.RIVER]:
				put(x, y, Terrain.BRIDGE)


## A low mat of whitebark krummholz, its foot at tile (x, y).
func _krummholz(x: float, y: float) -> void:
	var node_name := "Krummholz%d_%d" % [int(x), int(y)]
	if _entities.has_node(node_name):
		return
	decor(node_name, LY + "krummholz_%d.png" % (int(absf(x * 7.0 + y * 13.0)) % 3), foot(x, y), Vector2(30, 6))


func _snow(x: float, y: float, cut: int) -> void:
	var snow := Sprite2D.new()
	snow.name = "SnowPatch%d_%d" % [int(x), int(y)]
	snow.texture = texture(LY + "snow_patch_%d.png" % cut)
	snow.position = tile_pos(x, y)
	snow.z_index = -8
	_root.add_child(snow)


## Dresses the unwalkable granite of the walls, seen from above: whitebark
## pines and krummholz in the cracks, boulders, and late snow lying in the
## hollows ([param snow] of the tries).
func _dress_rock(tries: int, snow: float) -> void:
	for i in tries:
		var tx := rng.randi_range(1, w - 2)
		var ty := rng.randi_range(1, h - 2)
		if at(tx, ty) != Terrain.CLIFF or _any_kind(tx, ty, [Terrain.TALUS, Terrain.MEADOW, Terrain.TRAIL, Terrain.RIVER, Terrain.CREEK], 2):
			continue
		var roll := rng.randf()
		if roll < snow:
			_snow(tx, ty, rng.randi_range(0, 2))
		elif roll < snow + 0.35:
			_krummholz(tx, ty)
		elif roll < snow + 0.5:
			_prop("tree_whitebark", foot(tx, ty), "WallPine%d_%d" % [tx, ty])
		else:
			_prop(_pick("rock_granite"), foot(tx, ty), "WallRock%d_%d" % [tx, ty])


# ================================================================ Lyell Canyon

func _canyon_layout() -> void:
	init_grid(CW, CH, Terrain.SUBALPINE)
	rng.seed = 1871
	noise.seed = 1871
	noise.frequency = 0.08
	for y in h:
		var c := _center(y)
		var n := noise.get_noise_1d(y * 3.0) * 3.0
		var n2 := noise.get_noise_1d(y * 3.0 + 400.0) * 3.0
		# the meadow on the canyon floor, widening as the canyon opens
		var half := 3.0 + clampf((y - 10.0) / 40.0, 0.0, 1.0) * 8.0
		for x in range(int(c - half + n), int(c + half + n2) + 1):
			put(x, y, Terrain.MEADOW)
		# the walls: none at the canyon's mouth by the Lodge, rising south
		if y > 26:
			var west := c - 26.0 + n
			fill(0, y, int(west), y, Terrain.TALUS)
			fill(0, y, int(west - 4.0), y, Terrain.CLIFF)
		if y > 18:
			var east := c + 17.0 + n2
			fill(int(east), y, w - 1, y, Terrain.TALUS)
			fill(int(east + 3.0), y, w - 1, y, Terrain.CLIFF)
	# wetter sedge along the river, and the deep green pools in the bends
	for p: Array in [[74, 140, 3, 5], [73, 122, 3, 6], [74, 104, 3, 5], [74, 86, 3, 6], [74, 66, 3, 5], [70, 44, 4, 3]]:
		_ellipse(p[0], p[1], p[2], p[3], Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	# granite slabs and erratics in the forest and on the canyon floor
	for s: Array in [[24, 10, 4, 2], [56, 26, 3, 2], [54, 70, 3, 2], [52, 118, 3, 2], [66, 152, 3, 2], [86, 30, 3, 2]]:
		_ellipse(s[0], s[1], s[2], s[3], Terrain.GRANITE, 0.4, [Terrain.SUBALPINE])
	# Ireland Creek's side canyon, opening the west wall, its lodgepoles
	for y in range(IRELAND_Y - 4, IRELAND_Y + 14):
		for x in range(0, int(_center(y) - 12.0)):
			if at(x, y) in [Terrain.CLIFF, Terrain.TALUS]:
				put(x, y, Terrain.SUBALPINE)
	for y in [IRELAND_Y - 5, IRELAND_Y + 14]:
		for x in range(0, int(_center(y) - 26.0)):
			put(x, y, Terrain.TALUS)
	# the peaks on the walls
	for m: String in CANYON_PEAKS:
		_peak_base(CANYON_PEAKS[m], LyellArt.LY_PEAKS[m])
	# the water: the Lyell Fork, Ireland Creek, Kuna Creek off the east wall
	_water(LYELL_FORK, 2, Terrain.RIVER, 0.25)
	_water(IRELAND_CREEK, 1, Terrain.CREEK, 0.15)
	_water(KUNA_CREEK, 1, Terrain.CREEK, 0.15)
	var water_before := kind.duplicate()
	# the trail, always on the river's west bank
	_path(CANYON_TRAIL, 1, Terrain.TRAIL, 0.25)
	# the Ireland Lake trail west up Ireland Creek's north side
	_path([Vector2(59.5, IRELAND_Y + 5), Vector2(50, IRELAND_Y + 3), Vector2(40, IRELAND_Y + 2), Vector2(28, IRELAND_Y + 1),
		Vector2(14, IRELAND_Y), Vector2(3, IRELAND_Y)], 1, Terrain.TRAIL, 0.25)
	_bridge_crossings(water_before)
	# the camps: Ireland Creek's, the first past the four miles, and the
	# Lyell Fork camp at the canyon's head
	_ellipse(51, 99, 4.0, 2.2, Terrain.CAMP, 0.3, [Terrain.SUBALPINE, Terrain.MEADOW])
	_ellipse(56, 147, 4.0, 2.2, Terrain.CAMP, 0.3, [Terrain.SUBALPINE, Terrain.MEADOW])
	_mark_open()
	clear_trees(0, CANYON_ENTRY_Y - 4, 6, CANYON_ENTRY_Y + 4)
	clear_trees(CANYON_EXIT_X - 4, CH - 6, CANYON_EXIT_X + 8, CH - 1)
	clear_trees(0, IRELAND_Y - 3, 6, IRELAND_Y + 3)
	clear_trees(46, 95, 56, 102)
	clear_trees(51, 143, 61, 150)


func _lyell_canyon() -> void:
	_canyon_layout()
	start_region("LyellCanyon", "lyell_canyon", "Lyell Canyon", CANYON_GEO)
	_root.hub_id = "tuolumne_meadows"
	_root.walk_minutes = 137
	# the river's current runs north, downstream, through most of the canyon
	_root.set_meta("water_flow", Vector2(0.0, -6.0))
	paint_ground()
	_save_ground_art("ground_lyell_canyon", 1871)
	for m: String in CANYON_PEAKS:
		var at_t: Vector2 = CANYON_PEAKS[m]
		decor(m.to_pascal_case(), LY + m + ".png", Vector2(at_t.x * T + T / 2.0, at_t.y * T))
	_canyon_signs()
	_canyon_exits()
	_canyon_markers()
	_canyon_dress()
	_finish("lyell_canyon", 1.0)


func _canyon_signs() -> void:
	_info_sign("LyellCanyonSign", foot(6, CANYON_ENTRY_Y + 1.5), "Lyell Canyon",
		"The John Muir Trail and the Pacific Crest Trail, one path here, heading for Donohue Pass, about 11 miles on. The Dana and Lyell forks are crossed behind you, on their footbridges by the Lodge, and the Rafferty Creek trail has gone off south to Vogelsang.")
	_info_sign("NoCampingSign", foot(30, 21.5), "No camping",
		"No camping within four trail miles of Tuolumne Meadows. The first sites are past Ireland Creek. Food goes in a bear canister: they're required, and the bears of Lyell Canyon are famous for knowing it.")
	_info_sign("LyellForkSign", foot(54, 56), "Lyell Fork of the Tuolumne",
		"The river slides slow and clear over sand and granite through miles of sedge meadow, in green pools under undercut banks. It begins on the Lyell Glacier, at the head of the canyon.")
	_info_sign("MammothPeakSign", foot(62, 44), "Mammoth Peak",
		"12,117 feet, the north end of the Kuna Crest. It hides Mount Lyell: you won't see the park's highest peak until the canyon's head.")
	_info_sign("PotterPointSign", foot(46, 74), "Potter Point",
		"The granite knob on the canyon's west rim, above the lodgepoles.")
	sign_prop("IrelandJunctionSign", LY + "junction_canyon.png", foot(57, IRELAND_Y + 4), Vector2(8, 4), "Trail junction",
		"Steel signs where Ireland Creek comes in: north back down the canyon to Tuolumne Meadows; south on the John Muir Trail to Donohue Pass; west up Ireland Creek to Ireland Lake, and over to Evelyn Lake and Vogelsang.")
	_info_sign("IrelandCreekSign", foot(62, IRELAND_Y + 12), "Ireland Creek",
		"Down from Ireland Lake, under Amelia Earhart Peak's north side. The trail up it climbs steeply through the forest; no lake shows from down here.")
	_info_sign("KunaCrestSign", foot(66, 112), "Kuna Crest",
		"The long, toothed wall of the canyon's east side, dark granodiorite, Kuna Peak at its south end near 13,000 feet. Snow lies in its chutes all summer.")
	_info_sign("AmeliaEarhartSign", foot(52, 128), "Amelia Earhart Peak",
		"About 11,974 feet, on the canyon's west wall, named for the flyer Amelia Earhart.")
	sign_prop("CanyonHeadSign", LY + "junction_head.png", foot(60, 138), Vector2(8, 4), "Lyell Fork",
		"The head of Lyell Canyon, about 9,000 feet: the flat miles end here. Kuna Creek pours down the east wall, and the trail starts to climb the headwall to the Lyell Fork footbridge and Donohue Pass. Mount Lyell and Mount Maclure show over the head of the canyon at last.")
	_ambient("KunaCreekSpray", "mist", foot(84, 139), Vector2(12, 8))
	for b: Array in [[22, 14], [46, 30], [56, 64], [56, 90], [64, 118], [58, 132], [66, 152], [10, 40], [86, 24]]:
		_prop(_pick("rock_granite"), foot(b[0], b[1]))
	# The Lyell Fork: trout in the slow pools.
	var fish := Node2D.new()
	fish.name = "LyellForkWater"
	fish.set_script(load("res://scripts/fishing/fishing_water.gd"))
	fish.position = foot(70, 104)
	fish.set("kind", "hole")
	fish.set("size", Vector2(120, 96))
	fish.set("title", "Lyell Fork")
	_entities.add_child(fish)
	# the camps
	var ireland := instance_scene("res://scenes/objects/backcountry_camp.tscn", foot(51, 99), "IrelandCreekCamp")
	ireland.set("wake_spot", "ireland_creek_camp")
	ireland.set("place_name", "Lyell Canyon")
	var head := instance_scene("res://scenes/objects/backcountry_camp.tscn", foot(56, 147), "LyellForkCamp")
	head.set("wake_spot", "lyell_fork_camp")
	head.set("place_name", "Lyell Fork")


func _canyon_exits() -> void:
	# Back to Tuolumne Meadows off the west edge (a seam: the Lodge's map
	# lies beside this one), and on up the headwall off the south edge (a
	# seam too).
	region_exit("ToTuolumne", tile_pos(0, CANYON_ENTRY_Y), Vector2(16, 64), "John Muir Trail, to Tuolumne Meadows", "tuolumne_meadows", "lyell_canyon_trail")
	region_exit("ToDonohuePass", tile_pos(CANYON_EXIT_X, CH - 1), Vector2(64, 16), "John Muir Trail, up the headwall toward Donohue Pass", "donohue_pass", "north")
	# Up Ireland Creek, past Ireland Lake's spur and Evelyn Lake, and down to
	# Vogelsang's camp: a trail post where the trail leaves the west edge.
	if ResourceLoader.exists("res://scenes/regions/vogelsang.tscn"):
		_trail_door("IrelandCreekTrail", foot(2.5, IRELAND_Y - 1), "Ireland Creek Trail, over by Evelyn Lake to Vogelsang",
			"vogelsang", "evelyn_lake_trail", 200, "tioga_road")


func _canyon_markers() -> void:
	marker("arrival", 3, CANYON_ENTRY_Y)
	marker("west", 3, CANYON_ENTRY_Y)
	marker("south", CANYON_EXIT_X, CH - 3)
	marker("ireland_creek_trail", 5, IRELAND_Y + 1.5)
	marker("ireland_junction", 58, IRELAND_Y + 6)
	marker("ireland_creek_camp", 51, 101)
	marker("lyell_fork_camp", 56, 149)
	marker("meadow", 64, 100)
	marker("canyon_head", 62, 140)
	place("Lyell Canyon", 62, 90, 40)
	place("Lyell Fork", 72, 104, 8)
	place("Ireland Creek", 40, IRELAND_Y + 6, 8)
	place("Lyell Fork Camp", 57, 146, 6)
	place("Kuna Crest", 86, 110, 8, false)
	place("Mammoth Peak", 92, 40, 7, false)


func _canyon_dress() -> void:
	_reserve_entities(1, 3)
	# no late snow on the canyon's walls: at 8,900 ft in summer it is long
	# gone (the snow patches lie up at Donohue Pass)
	_dress_rock(260, 0.0)
	var all := Rect2i(0, 0, w, h)
	_fringe_trees([Terrain.SUBALPINE], 2, 0.62, [["tree_lodgepole", 6.0], ["tree_snag", 0.3]], 1, 20.0)
	_fringe_trees([Terrain.MEADOW], 9, 0.1, [["tree_lodgepole", 1.0]], 2, 70.0)
	_fringe_trees([Terrain.TALUS], 5, 0.25, [["tree_whitebark", 1.0]], 1, 30.0)
	_scatter_decor("plant_willow_low", [Terrain.WET_MEADOW, Terrain.MEADOW], 26, all, 0)
	_scatter_decor("plant_tall_grass", [Terrain.MEADOW, Terrain.WET_MEADOW], 34, all, 0)
	_scatter_decor("plant_wildflowers", [Terrain.MEADOW], 18, all, 1)
	_scatter_decor("plant_lupine", [Terrain.MEADOW], 12, all, 1)
	_scatter_decor("plant_paintbrush", [Terrain.MEADOW, Terrain.GRANITE], 10, all, 1)
	_scatter_decor("rock_granite", [Terrain.GRANITE], 20, all, 1)
	_scatter_decor("rock_granite", [Terrain.SUBALPINE], 16, all, 1)
	_scatter_decor("log_fallen", [Terrain.SUBALPINE], 14, all, 2)
	_scatter_decor("plant_shrub", [Terrain.SUBALPINE], 10, all, 2)


# ================================================================ Donohue Pass

func _pass_layout() -> void:
	init_grid(PW, PH, Terrain.SUBALPINE)
	rng.seed = 1872
	noise.seed = 1872
	noise.frequency = 0.08
	for y in h:
		for x in w:
			var n := noise.get_noise_2d(x * 1.3, y * 1.3) * 6.0
			if y > 34 + n:
				var g := noise.get_noise_2d(x * 2.6 + 300.0, y * 2.6)
				put(x, y, Terrain.ALPINE if g > -0.1 else Terrain.GRANITE)
	# the headwall: steep rock either side of the trail's slot and the cascade
	for y in range(0, 34):
		var west := int(26.0 + noise.get_noise_1d(y * 4.0) * 3.0)
		fill(0, y, west, y, Terrain.TALUS)
		fill(0, y, west - 4, y, Terrain.CLIFF)
		var east := int(66.0 + noise.get_noise_1d(y * 4.0 + 50.0) * 3.0)
		fill(east, y, w - 1, y, Terrain.TALUS)
		fill(east + 4, y, w - 1, y, Terrain.CLIFF)
	# the footbridge camp's bench on the east bank
	_ellipse(60, 30, 5.0, 3.0, Terrain.SUBALPINE, 0.3, [Terrain.TALUS, Terrain.ALPINE, Terrain.GRANITE])
	# granite slabs, sedge in the hollows
	for s: Array in [[70, 44, 8, 5], [84, 56, 10, 6], [30, 46, 8, 6], [78, 82, 9, 7], [92, 86, 8, 6], [20, 70, 8, 6]]:
		_ellipse(s[0], s[1], s[2], s[3], Terrain.GRANITE, 0.35, [Terrain.ALPINE, Terrain.SUBALPINE])
	for m: Array in [[62, 42, 3, 2], [46, 50, 4, 2], [66, 62, 3, 2], [36, 60, 4, 2]]:
		_ellipse(m[0], m[1], m[2], m[3], Terrain.MEADOW, 0.35, [Terrain.ALPINE, Terrain.SUBALPINE, Terrain.GRANITE])
	# the upper tarn, and the moraine under the glacier
	_ellipse(TARN.x, TARN.y, 7.0, 4.0, Terrain.LAKE, 0.2)
	_ellipse(48, 86, 18.0, 8.0, Terrain.SCREE, 0.35, [Terrain.ALPINE, Terrain.GRANITE])
	for x in range(26, 76):
		for y in range(78, 96):
			if at(x, y) == Terrain.SCREE and noise.get_noise_2d(x * 3.0, y * 3.0) > 0.15:
				put(x, y, Terrain.ALPINE)
	# Donohue Pass: a broad saddle of pale slabs and boulders with pools
	_ellipse(100, PASS_Y, 10.0, 7.0, Terrain.GRANITE, 0.3)
	_ellipse(96.5, PASS_Y + 5.0, 2.2, 1.3, Terrain.LAKE, 0.2)
	_ellipse(103.0, PASS_Y - 4.5, 1.8, 1.1, Terrain.LAKE, 0.2)
	_ellipse(88.0, PASS_Y + 6.0, 2.6, 1.6, Terrain.LAKE, 0.2)
	# the peaks are solid rock behind their feet
	for m: String in PASS_PEAKS:
		_peak_base(PASS_PEAKS[m], LyellArt.LY_PEAKS[m])
	# the south edge under the peaks, and the basin's rim round to the pass
	for x in w:
		var depth := int(3.0 + noise.get_noise_1d(x * 3.0 + 9.0) * 1.5)
		fill(x, h - depth, x, h - 1, Terrain.CLIFF)
	for y in range(34, h):
		var wd := int(2.5 + noise.get_noise_1d(y * 3.0 + 70.0) * 2.0)
		fill(0, y, wd + 2, y, Terrain.TALUS)
		fill(0, y, wd, y, Terrain.CLIFF)
		if y < PASS_Y - 8 or y > PASS_Y + 8:
			var ed := int(2.5 + noise.get_noise_1d(y * 3.0 + 130.0) * 2.0)
			fill(w - 3 - ed, y, w - 1, y, Terrain.TALUS)
			fill(w - 1 - ed, y, w - 1, y, Terrain.CLIFF)
	# the water
	_water(UPPER_FORK, 1, Terrain.RIVER, 0.1)
	_water(MELT, 1, Terrain.CREEK, 0.1)
	# the outlet just below the tarn: shallow, over stepping stones
	_path([Vector2(55, 54), Vector2(56, 49)], 1, Terrain.CREEK, 0.0)
	var water_before := kind.duplicate()
	_path(PASS_TRAIL, 1, Terrain.TRAIL, 0.2)
	_path(CLIMBERS, 1, Terrain.TRAIL, 0.3)
	_bridge_crossings(water_before)
	# the climbers' crossing at the outlet is a rock-hop, not a bridge
	for y in range(48, 54):
		for x in range(53, 60):
			if at(x, y) == Terrain.BRIDGE and water_before[y * w + x] == Terrain.CREEK:
				put(x, y, Terrain.CREEK)
	# a walkable apron of moraine in front of the glacier's snout
	for x in range(22, 66):
		for y in range(103, 108):
			if at(x, y) in [Terrain.CLIFF, Terrain.TALUS]:
				put(x, y, Terrain.SCREE if y == 107 else Terrain.ALPINE)
	_ellipse(60, 31, 3.5, 1.8, Terrain.CAMP, 0.3, [Terrain.SUBALPINE])
	_ellipse(64, 56, 3.0, 1.6, Terrain.CAMP, 0.3, [Terrain.ALPINE, Terrain.GRANITE, Terrain.MEADOW])
	_mark_open()
	clear_trees(PASS_ENTRY_X - 6, 0, PASS_ENTRY_X + 8, 6)
	clear_trees(55, 27, 66, 34)


func _donohue_pass() -> void:
	_pass_layout()
	start_region("DonohuePass", "donohue_pass", "Donohue Pass", PASS_GEO)
	_root.hub_id = "tuolumne_meadows"
	_root.walk_minutes = 90
	_root.set_meta("water_flow", Vector2(0.0, -8.0))
	paint_ground()
	_save_ground_art("ground_donohue_pass", 1872)
	for m: String in PASS_PEAKS:
		var at_t: Vector2 = PASS_PEAKS[m]
		decor(m.to_pascal_case(), LY + m + ".png", Vector2(at_t.x * T + T / 2.0, at_t.y * T))
	for s: Array in [[70, 70, 0], [84, 92, 1], [92, 80, 2], [30, 74, 1], [76, 96, 0], [102, 66, 2], [16, 60, 0], [58, 92, 2], [94, 56, 1]]:
		_snow(s[0], s[1], s[2])
	_pass_signs()
	_pass_exits()
	_pass_markers()
	_pass_dress()
	_finish("donohue_pass", 1.0)


func _pass_signs() -> void:
	# the footbridge, lying over the cascade where the trail crosses
	var cols := []
	for x in range(46, 60):
		if at(x, FOOTBRIDGE_Y) == Terrain.BRIDGE or at(x, FOOTBRIDGE_Y + 1) == Terrain.BRIDGE:
			cols.append(x)
	if not cols.is_empty():
		var bridge := _backdrop("footbridge_ew", Vector2(cols[0] * T - 8, FOOTBRIDGE_Y * T - 4), -7, LY)
		if bridge:
			bridge.scale.x = float((cols[-1] - cols[0] + 1) * T + 16) / bridge.texture.get_width()
	_ambient("LyellCascadeSpray", "mist", foot(PASS_RIVER_X + 2, 14), Vector2(10, 18))
	_info_sign("HeadwallSign", foot(37, 4), "The headwall",
		"The trail climbs out of Lyell Canyon in switchbacks beside the Lyell Fork, which comes down the headwall in cascades. Mountain hemlock joins the lodgepoles here, then whitebark pine.")
	_info_sign("FootbridgeSign", foot(58, 34.5), "Lyell Fork footbridge",
		"About 9,650 feet. The trail crosses to the east bank here, by the campsites on the bench. No campfires from here up: above 9,600 feet the wood is too slow to grow back.")
	var bridge_camp := instance_scene("res://scenes/objects/backcountry_camp.tscn", foot(61, 31), "FootbridgeCamp")
	bridge_camp.set("wake_spot", "footbridge_camp")
	bridge_camp.set("place_name", "the Lyell Fork footbridge")
	var tarn_camp := instance_scene("res://scenes/objects/backcountry_camp.tscn", foot(64, 56), "TarnCamp")
	tarn_camp.set("wake_spot", "tarn_camp")
	tarn_camp.set("place_name", "the upper Lyell Fork")
	_info_sign("TarnSign", foot(63, 51), "Upper Lyell Fork",
		"A cold tarn at about 10,200 feet, the last water before the pass, where climbers camp for Mount Lyell. Pikas whistle from the talus, and the marmots will be into anything you leave out.")
	_info_sign("LyellSign", foot(66, 100), "Mount Lyell",
		"13,114 feet, the highest point in Yosemite. Its north side holds the Lyell Glacier: the big west lobe and a little east one, split by a rib of rock. Muir found it moving in 1871; since a 2012 survey it has stopped, and it shrinks every summer.")
	_info_sign("MaclureSign", foot(26, 104), "Mount Maclure",
		"About 12,880 feet, just west of Lyell, with its own small glacier. In 1872 John Muir drove stakes across the Maclure ice and came back weeks later to find them carried downhill: proof that the Sierra's glaciers were alive.")
	_info_sign("ClimbersPathSign", foot(55, 48), "Climbers' path",
		"A boot path, not a trail: over the outlet on the stones, around the tarn and up the moraine to the foot of the Lyell Glacier. Ice axe and crampons from here.")
	_info_sign("DonohuePeakSign", foot(86, 64), "Donohue Peak",
		"12,023 feet, north of the pass. Pass and peak are named for Sergeant Donohue of the U.S. Cavalry, who patrolled the park in its army years and was the first to take a horse over the pass.")
	sign_prop("BoundarySign", LY + "boundary_sign.png", foot(103, PASS_Y - 1.5), Vector2(60, 4), "Donohue Pass",
		"11,056 feet, on the Sierra crest's shoulder: the edge of Yosemite National Park. Beyond lie the Inyo National Forest and the Ansel Adams Wilderness, and the trail drops toward Island Pass and Thousand Island Lake, six miles on.")
	for b: Array in [[38, 40], [64, 44], [72, 54], [86, 62], [94, 76], [100, 82], [78, 72], [30, 64], [60, 84], [70, 100], [96, 68]]:
		_prop(_pick("rock_granite"), foot(b[0], b[1]))
	var fish := Node2D.new()
	fish.name = "TarnWater"
	fish.set_script(load("res://scripts/fishing/fishing_water.gd"))
	fish.position = foot(TARN.x - 4, TARN.y + 2)
	fish.set("kind", "hole")
	fish.set("size", Vector2(120, 60))
	fish.set("title", "Upper Lyell Fork tarn")
	_entities.add_child(fish)


func _pass_exits() -> void:
	region_exit("ToLyellCanyon", tile_pos(PASS_ENTRY_X, -0.5), Vector2(64, 16), "John Muir Trail, down to Lyell Canyon", "lyell_canyon", "south")
	_road_out("DonohuePassEast", tile_pos(PW - 1, PASS_Y), Vector2(16, 64), "Donohue Pass",
		"Past the boundary sign the trail drops into the Ansel Adams Wilderness, toward Island Pass and Thousand Island Lake. That's beyond the park, and beyond this map: you turn back here, with the whole of Lyell Canyon below you.")


func _pass_markers() -> void:
	marker("arrival", PASS_ENTRY_X, 2.5)
	marker("north", PASS_ENTRY_X, 2.5)
	marker("footbridge_camp", 61, 33)
	marker("tarn_camp", 64, 58)
	marker("upper_tarn", 62, 53)
	marker("lyell_glacier", 50, 105.5)
	marker("donohue_pass", 100, PASS_Y)
	place("Donohue Pass", 100, PASS_Y, 9)
	place("Upper Lyell Fork", TARN.x, TARN.y, 10)
	place("Lyell Fork footbridge", 54, FOOTBRIDGE_Y, 5)
	place("Mount Lyell", 38, 98, 10)
	place("Lyell Glacier", 46, 104, 6)
	place("Mount Maclure", 9, 94, 6, false)
	place("Donohue Peak", 98, 58, 6, false)


func _pass_dress() -> void:
	_reserve_entities(1, 3)
	_dress_rock(120, 0.45)
	var all := Rect2i(0, 0, w, h)
	# lodgepoles on the headwall, thinning out above the footbridge
	_fringe_trees([Terrain.SUBALPINE], 2, 0.55, [["tree_lodgepole", 5.0], ["tree_whitebark", 1.5], ["tree_snag", 0.3]], 1, 20.0)
	for child in _entities.get_children():
		var sprite := child.get_node_or_null("Sprite") as Sprite2D
		if sprite and sprite.texture and "tree_" in sprite.texture.resource_path.get_file() and child.position.y > 40 * T:
			_entities.remove_child(child)
			child.free()
	for i in 200:
		var tx := rng.randi_range(4, w - 5)
		var ty := rng.randi_range(30, 70)
		if not at(tx, ty) in [Terrain.ALPINE, Terrain.SUBALPINE, Terrain.GRANITE] or no_trees[ty * w + tx] == 1:
			continue
		if _any_kind(tx, ty, [Terrain.TRAIL, Terrain.CAMP, Terrain.LAKE, Terrain.CREEK, Terrain.RIVER, Terrain.CLIFF, Terrain.TALUS], 1):
			continue
		if ty > 56 and rng.randf() < 0.7:
			continue
		_krummholz(tx, ty)
	_scatter_decor("plant_tall_grass", [Terrain.MEADOW], 10, all, 0)
	_scatter_decor("plant_paintbrush", [Terrain.MEADOW, Terrain.ALPINE], 10, all, 1)
	_scatter_decor("plant_lupine", [Terrain.MEADOW, Terrain.ALPINE], 8, all, 1)
	_scatter_decor("rock_granite", [Terrain.GRANITE], 50, all, 1)
	_scatter_decor("rock_granite", [Terrain.ALPINE], 50, all, 1)
	_scatter_decor("rock_granite", [Terrain.SCREE], 20, all, 1, false)
	_scatter_decor("log_fallen", [Terrain.SUBALPINE], 4, all, 2)
