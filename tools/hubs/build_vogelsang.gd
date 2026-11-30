extends "res://tools/hubs/build_outer_hub.gd"
## Builds Vogelsang (about 10,300 feet), the highest of the High Sierra
## Camps, at the head of Fletcher Creek under Fletcher Peak, a long day's
## walk up Rafferty Creek from Tuolumne Meadows. Hike-in only: no road comes
## anywhere near.
##
## North is at the top, laid out from the map (1 tile is about 30 m, the
## approach squeezed): Rafferty Creek's long subalpine meadow comes in from
## the north edge (a seam: Tuolumne Meadows' south edge lies beside it, the
## trail from the Lodge walking straight on), and climbs to the flat granite
## saddle of Tuolumne Pass (9,992 ft) with its tarns. Boothe Lake, where the
## camp first stood in 1924, lies below the pass to the south-west. From the
## pass the trail drops south-west to the camp on its open slope: white
## canvas tent cabins among the boulders and krummholz, the stone kitchen
## with the canvas dining tent, the packers' hitch rail where the mule
## string unloads, and the steel junction sign. Fletcher Lake lies just east
## of the camp under Fletcher Peak's broad grey wall (11,410 ft), fed by
## the cascade from Townsley Lake; its outlet, Fletcher Creek, runs west
## along the camp's south edge and away south-west, the trail beside it, to
## Emeric Lake and Merced Lake (walked: the Fletcher Creek wilderness
## section lies beside the west edge). South of the
## camp a trail climbs over treeless slabs past Vogelsang Lake, under
## Vogelsang Peak's horn and snowfield (11,498 ft), to Vogelsang Pass.
##
## Run tools/hubs/rebuild_vogelsang.sh to draw the art, build, migrate onto
## the 32px grid, paint native 32px ground, dress wild clutter, and generate
## normal maps and water cells. Camp crews and the mule string are placed at
## runtime by the High Sierra Camps registry off this region's markers
## (data/park/high_sierra_camps/vogelsang.json): add no NPCs here.

const VogelsangArt = preload("res://tools/hubs/vogelsang_art.gd")
const VG := "res://assets/sprites/vogelsang/"
const TM := "res://assets/sprites/tuolumne/"
const GEO := Vector2(-119.3463, 37.7951)
const W := 100
const H := 124
## Where the trail from Tuolumne Meadows crosses the north edge.
const ENTRY_X := 58
## Where the Fletcher Creek trail to Merced Lake leaves the west edge.
const MERCED_Y := 92
## Each peak: [tile x of its foot's center, tile row of its foot].
const PEAK_AT := {
	"fletcher_peak": Vector2(80, 75),
	"vogelsang_peak": Vector2(36, 118),
}
const RAFFERTY := [Vector2(62, -1), Vector2(64, 8), Vector2(61, 16), Vector2(64, 24), Vector2(68, 30)]
const FLETCHER_CREEK := [Vector2(59, 60), Vector2(52, 67), Vector2(44, 70), Vector2(32, 73), Vector2(22, 80),
	Vector2(12, 88), Vector2(-1, 95)]
const TOWNSLEY := [Vector2(101, 44), Vector2(92, 47), Vector2(84, 50), Vector2(77, 52)]
const LAKE := Vector2(68, 53)
const CAMP := Vector2(44, 58)
## Tent cabins: [tile x, foot row, cut]. Scattered loosely up the slope among
## the boulders, as they stand, not in rows.
const TENTS := [[33, 58, 0], [37, 53.5, 1], [42, 50.5, 2], [48, 50, 0], [53, 52.5, 1], [54.5, 57.5, 2],
	[54, 62, 0], [31, 63, 1], [36, 67.5, 2], [51, 56.5, 1]]


func _ready() -> void:
	print("== Vogelsang art")
	VogelsangArt.new().save_vogelsang()
	load_flora()
	import_assets()
	print("== Vogelsang")
	_vogelsang()
	print("Done")
	get_tree().quit()


func _vg_layout() -> void:
	init_grid(W, H, Terrain.SUBALPINE)
	rng.seed = 1924
	noise.seed = 1924
	noise.frequency = 0.08
	# Above the pass the lodgepoles thin out; the camp's slope and everything
	# south of it is open granite with whitebark krummholz.
	for y in h:
		for x in w:
			var n := noise.get_noise_2d(x * 1.3, y * 1.3) * 6.0
			if y > 34 + n:
				# granite and gravel above the trees, the gravel in the hollows
				var g := noise.get_noise_2d(x * 2.6 + 300.0, y * 2.6)
				put(x, y, Terrain.ALPINE if g > -0.12 else Terrain.SUBALPINE)
	# Rafferty Creek's long meadow, and the ridges either side of it.
	_ellipse(60.0, 10.0, 12.0, 14.0, Terrain.MEADOW, 0.3)
	_ellipse(64.0, 24.0, 9.0, 7.0, Terrain.MEADOW, 0.3)
	_ellipse(61.0, 6.0, 5.0, 5.0, Terrain.WET_MEADOW, 0.3, [Terrain.MEADOW])
	for y in range(0, 40):
		var west := int(30.0 + noise.get_noise_1d(y * 4.0) * 4.0 + y * 0.1)
		fill(0, y, west - 3, y, Terrain.TALUS)
		fill(0, y, west - 6, y, Terrain.CLIFF)
		var east := int(84.0 + noise.get_noise_1d(y * 4.0 + 50.0) * 4.0)
		fill(east + 3, y, w - 1, y, Terrain.TALUS)
		fill(east + 6, y, w - 1, y, Terrain.CLIFF)
	# Tuolumne Pass: a flat granite saddle with two little tarns.
	_ellipse(66.0, 32.0, 10.0, 5.0, Terrain.GRANITE, 0.3)
	_ellipse(58.5, 32.5, 2.4, 1.5, Terrain.LAKE, 0.2)
	_ellipse(70.0, 31.5, 2.0, 1.3, Terrain.LAKE, 0.2)
	# Boothe Lake, below the pass to the south-west, in its meadow.
	_ellipse(42.0, 40.0, 9.0, 5.5, Terrain.MEADOW, 0.3, [Terrain.SUBALPINE, Terrain.ALPINE])
	_ellipse(42.0, 40.0, 6.0, 3.4, Terrain.LAKE, 0.2)
	# Granite slabs and benches everywhere above the trees.
	for s: Array in [[22, 48, 8, 5], [12, 62, 9, 6], [70, 42, 8, 4], [88, 60, 6, 6], [40, 84, 10, 6],
			[60, 90, 8, 6], [18, 104, 10, 7], [74, 104, 10, 8], [50, 112, 10, 6], [86, 40, 6, 4]]:
		_ellipse(s[0], s[1], s[2], s[3], Terrain.GRANITE, 0.35, [Terrain.ALPINE, Terrain.SUBALPINE])
	# The camp's slope: sedge and gravel between the boulders, trampled round
	# the tents and the kitchen.
	_ellipse(CAMP.x, CAMP.y, 15.0, 10.0, Terrain.SUBALPINE, 0.3, [Terrain.ALPINE, Terrain.GRANITE])
	for m: Array in [[38, 56, 3.5, 2.0], [50, 53, 3.0, 1.8], [33, 65, 3.0, 2.0], [54, 63, 2.5, 1.6], [42, 66, 3.0, 1.5]]:
		_ellipse(m[0], m[1], m[2], m[3], Terrain.MEADOW, 0.35, [Terrain.SUBALPINE])
	_ellipse(CAMP.x + 1.0, CAMP.y + 3.0, 6.0, 3.0, Terrain.CAMP, 0.25)
	_ellipse(32.0, 50.0, 5.0, 2.5, Terrain.CAMP, 0.25) # the packers' corral
	# The hikers' camp north of the lake.
	_ellipse(63.0, 41.5, 5.0, 2.4, Terrain.CAMP, 0.3, [Terrain.ALPINE, Terrain.GRANITE, Terrain.MEADOW, Terrain.SUBALPINE])
	# Fletcher Lake, its grassy north and west shore, and the talus apron
	# under Fletcher Peak on its south side.
	_ellipse(LAKE.x, LAKE.y, 12.0, 7.5, Terrain.MEADOW, 0.25, [Terrain.ALPINE, Terrain.GRANITE])
	_ellipse(LAKE.x, LAKE.y, 9.5, 5.2, Terrain.LAKE, 0.2)
	# Vogelsang Lake, in its cirque under the peak.
	_ellipse(42.0, 98.0, 9.0, 5.0, Terrain.GRANITE, 0.25)
	_ellipse(42.0, 98.0, 7.0, 3.6, Terrain.LAKE, 0.2)
	_ellipse(48.0, 92.0, 4.0, 2.0, Terrain.MEADOW, 0.3, [Terrain.GRANITE, Terrain.ALPINE])
	# The peaks are solid rock behind their feet, with talus round them.
	for m: String in PEAK_AT:
		var at_t: Vector2 = PEAK_AT[m]
		var size: Vector3i = VogelsangArt.PEAKS[m]
		var rx := size.x * 0.46 / T
		var depth := size.y * 0.82 / T
		for y in range(int(at_t.y - depth), int(at_t.y) + 1):
			var f := (at_t.y - y) / depth
			var half := rx * sqrt(maxf(0.0, 1.0 - f * f * 0.5))
			for x in range(int(at_t.x - half) - 1, int(at_t.x + half) + 2):
				if x >= 0 and x < w and y >= 0 and y < h:
					put(x, y, Terrain.TALUS if y >= int(at_t.y) - 1 else Terrain.CLIFF)
	# Townsley Lake's cascade into Fletcher Lake, Rafferty Creek north, and
	# Fletcher Creek out of the lake west past the camp and away south-west.
	_water(TOWNSLEY, 1, Terrain.CREEK, 0.15)
	_water(RAFFERTY, 1, Terrain.CREEK, 0.25)
	_water(FLETCHER_CREEK, 1, Terrain.CREEK, 0.25)
	_water([Vector2(42, 94), Vector2(46, 86), Vector2(48, 76), Vector2(46, 70)], 1, Terrain.CREEK, 0.15)
	# The south and west edges: the high wall of the basin.
	for x in w:
		var depth := int(3.0 + noise.get_noise_1d(x * 3.0 + 9.0) * 1.5)
		fill(x, h - depth, x, h - 1, Terrain.CLIFF)
	# ...and the rock rims of the basin down its west and east sides, open
	# where Fletcher Creek leaves west and Townsley Lake's creek comes in east.
	for y in range(40, h):
		var wd := int(2.5 + noise.get_noise_1d(y * 3.0 + 70.0) * 2.0)
		if y < 84 or y > 100:
			fill(0, y, wd + 2, y, Terrain.TALUS)
			fill(0, y, wd, y, Terrain.CLIFF)
		var ed := int(2.5 + noise.get_noise_1d(y * 3.0 + 130.0) * 2.0)
		if y < 40 or y > 49:
			fill(w - 3 - ed, y, w - 1, y, Terrain.TALUS)
			fill(w - 1 - ed, y, w - 1, y, Terrain.CLIFF)
	var water_before := kind.duplicate()
	# The trails. From the north edge up Rafferty Creek to Tuolumne Pass,
	# down to the camp, past the corral and the junction.
	_path([Vector2(ENTRY_X, -1), Vector2(ENTRY_X, 6), Vector2(57, 14), Vector2(60, 22), Vector2(63, 29),
		Vector2(64, 34), Vector2(58, 40), Vector2(50, 45), Vector2(44, 48.5), Vector2(38, 49.5)], 1, Terrain.TRAIL, 0.25)
	# The spur from the pass to Boothe Lake.
	_path([Vector2(61, 35), Vector2(52, 38), Vector2(47, 40)], 1, Terrain.TRAIL, 0.2)
	# Through the camp to the dining tent and on to the lake and hikers' camp.
	_path([Vector2(44, 48.5), Vector2(45, 55), Vector2(45, 61)], 1, Terrain.TRAIL, 0.15)
	_path([Vector2(45, 53), Vector2(54, 49), Vector2(59, 45), Vector2(63, 43)], 1, Terrain.TRAIL, 0.2)
	# Down Fletcher Creek to Merced Lake, off the west edge.
	_path([Vector2(40, 62), Vector2(36, 70), Vector2(28, 74.5), Vector2(19, 80), Vector2(10, 87),
		Vector2(4, MERCED_Y), Vector2(-1, MERCED_Y)], 1, Terrain.TRAIL, 0.2)
	# South over the creek, up the slabs past Vogelsang Lake to the pass.
	_path([Vector2(45, 61), Vector2(44, 72), Vector2(48, 82), Vector2(52, 92), Vector2(51, 102),
		Vector2(56, 110), Vector2(57, 117)], 1, Terrain.TRAIL, 0.25)
	# Footbridges back over the water the trails crossed.
	for y in h:
		for x in w:
			if at(x, y) == Terrain.TRAIL and water_before[y * w + x] == Terrain.CREEK:
				put(x, y, Terrain.BRIDGE)
	_mark_open()
	clear_trees(ENTRY_X - 4, 0, ENTRY_X + 4, 8) # the trail in from the north edge
	clear_trees(26, 44, 60, 72) # the camp
	clear_trees(58, 26, 74, 37) # Tuolumne Pass
	clear_trees(56, 38, 70, 45) # the hikers' camp


func _vogelsang() -> void:
	_vg_layout()
	start_region("Vogelsang", "vogelsang", "Vogelsang", GEO)
	_root.hub_id = "tuolumne_meadows"
	_root.walk_minutes = 150
	paint_ground()
	_save_ground_art("ground_vogelsang", 1924)
	_place_peaks()
	_place_camp()
	_place_lakes_and_signs()
	_place_trails_vg()
	_place_markers_vg()
	_dress_vg()
	_finish("vogelsang", 1.0)


func _place_peaks() -> void:
	for m: String in PEAK_AT:
		var at_t: Vector2 = PEAK_AT[m]
		decor(m.to_pascal_case(), VG + m + ".png", Vector2(at_t.x * T + T / 2.0, at_t.y * T))
	# Late snow lying in the hollows, on the ground.
	for s: Array in [[58, 70, 0], [92, 104, 1], [52, 106, 2], [20, 98, 1], [62, 112, 0], [84, 92, 2], [12, 70, 0]]:
		var snow := Sprite2D.new()
		snow.name = "SnowPatch%d_%d" % [s[0], s[1]]
		snow.texture = texture(VG + "snow_patch_%d.png" % s[2])
		snow.position = tile_pos(s[0], s[1])
		snow.z_index = -8
		_root.add_child(snow)


## The camp: the stone kitchen and dining tent at its middle, the guest tent
## cabins scattered up the slope round it, the packers' hitch rail and their
## unloaded boxes on the north-west side where the trail comes in, the
## restroom off to the west, and the steel junction sign.
func _place_camp() -> void:
	_lit("DiningTent", VG, "dining_tent", CAMP.x, int(CAMP.y + 3), "Dining tent and kitchen",
		"Breakfast and supper are served in the big canvas tent, at long tables, for everyone staying and for hikers who reserved a meal. The kitchen is the low stone building on its end: everything cooked here came up from Tuolumne on a mule.")
	_ambient("KitchenSmoke", "smoke", foot(CAMP.x - 4.6, CAMP.y - 0.6), Vector2(4, 2))
	for t: Array in TENTS:
		_tent(t[0], t[1], t[2])
	# Boulders and whitebark krummholz between the tents.
	for b: Array in [[35, 55.5], [40, 57], [46, 52.5], [51, 54], [57, 59.5], [29, 60], [34, 61.5], [39, 68], [50, 65], [57.5, 52]]:
		_prop(_pick("rock_granite"), foot(b[0], b[1]))
	for k: Array in [[30, 54], [44, 54.5], [50, 61], [38, 64.5], [56, 66], [58, 49], [27, 63]]:
		_krummholz(k[0], k[1])
	decor("HitchRail", VG + "hitch_rail.png", foot(33, 49.5), Vector2(90, 6))
	decor("PackBoxes", VG + "pack_boxes.png", foot(38.5, 63), Vector2(30, 8))
	decor("Woodpile", TM + "woodpile.png", foot(36, 61), Vector2(28, 8))
	decor("Restroom", VG + "restroom.png", foot(27, 56), Vector2(30, 10))
	sign_prop("JunctionSign", VG + "junction_steel.png", foot(40, 46.5), Vector2(8, 4), "Trail junction",
		"Steel signs at the camp: north over Tuolumne Pass and down Rafferty Creek to Tuolumne Meadows, 7.2 miles; south-west down Fletcher Creek past Emeric Lake to Merced Lake, 7.6 miles; south up to Vogelsang Pass, and on down Lewis Creek; east to Evelyn Lake and Ireland Lake.")
	sign_prop("CampSign", VG + "camp_sign.png", foot(48.5, 46), Vector2(60, 4), "Vogelsang High Sierra Camp",
		"Elevation 10,300 feet: the highest of the five High Sierra Camps. The camp began in 1924 down at Boothe Lake and has stood here on Fletcher Creek since 1940. Canvas tent cabins, a hot supper and breakfast, and no road for seven miles in any direction.")
	_info_sign("CorralSign", foot(29, 47.5), "Packers' hitch rail",
		"The mule string ties up here to unload: food, fuel and clean linen come up from the Tuolumne Meadows stables on the packers' backs and their mules', and the trash goes back down the same way.")
	# The hikers' camp north of the lake: steel bear boxes and a tent site.
	decor("BearBox1", VG + "bear_box.png", foot(60, 41), Vector2(30, 8))
	decor("BearBox2", VG + "bear_box.png", foot(66.5, 41.5), Vector2(30, 8))
	var camp := instance_scene("res://scenes/objects/backcountry_camp.tscn", foot(63, 43.5), "VogelsangHikersCamp")
	camp.set("wake_spot", "hikers_camp")
	camp.set("place_name", "Vogelsang")
	_info_sign("HikersCampSign", foot(57.5, 42.5), "Backpackers' camp",
		"Sites for hikers carrying their own tents, a short walk from the camp. Food goes in the steel bear boxes: the bears up here know what a backpack holds.")


func _tent(x: float, y: float, cut: int) -> void:
	var node_name := "TentCabin%d_%d" % [int(x), int(y)]
	var body := sign_prop(node_name, VG + "hsc_tent_%d.png" % cut, foot(x, y), Vector2(40, 10), "Vogelsang tent cabin",
		"A white canvas tent cabin on its plank platform: four beds with wool blankets, a wood stove and a candle lantern. Take a bed for the night? You'll wake up in camp.",
		"res://scripts/objects/hsc_guest_tent.gd")
	body.set("camp_id", "vogelsang")
	body.set("wake_spot", "camp")
	body.set("closed_text", "The camp is closed for the season: the canvas is struck and stowed, and the bare platform waits for the packers to bring it back up in July.")
	var tex := (body.get_node("Sprite") as Sprite2D).texture
	var g := Sprite2D.new()
	g.name = node_name + "Glow"
	g.texture = texture(VG + "hsc_tent_%d_glow.png" % cut)
	g.centered = false
	g.position = body.position - Vector2(tex.get_width() / 2.0, tex.get_height())
	g.z_index = 4
	g.set_script(load("res://scripts/world/night_glow.gd"))
	g.set("strength", 0.7)
	_root.add_child(g)


## A low mat of whitebark krummholz, its foot at tile (x, y).
func _krummholz(x: float, y: float) -> void:
	var cut := int(absf(x * 7.0 + y * 13.0)) % 3
	if _entities.has_node("Krummholz%d_%d" % [int(x), int(y)]):
		return
	decor("Krummholz%d_%d" % [int(x), int(y)], VG + "krummholz_%d.png" % cut, foot(x, y), Vector2(30, 6))


func _place_lakes_and_signs() -> void:
	_info_sign("FletcherLakeSign", foot(57, 50), "Fletcher Lake",
		"10,157 feet, with a grassy shore and the broad grey wall of Fletcher Peak rising 1,250 feet straight out of its south side. The cascade on the east side comes down from Townsley Lake.")
	_info_sign("FletcherPeakSign", foot(60, 61), "Fletcher Peak",
		"11,410 feet of granodiorite, square-shouldered and streaked dark by meltwater. Snow lies in its gullies well into August.")
	_info_sign("TuolumnePassSign", foot(60, 30), "Tuolumne Pass",
		"9,992 feet: the low saddle between the Tuolumne and the Merced. Rafferty Creek runs north from here to Tuolumne Meadows; south, the land falls to Fletcher Creek and the Merced.")
	_info_sign("BootheLakeSign", foot(49, 42), "Boothe Lake",
		"The first Vogelsang camp stood here in 1924, about 300 feet below today's camp. Named for Clyde Boothe, a park ranger.")
	_info_sign("RaffertyCreekSign", foot(55, 6), "Rafferty Creek",
		"The trail climbs gently for miles beside this creek, through lodgepoles and then long meadows, from the Lyell Fork near Tuolumne Meadows Lodge up to Tuolumne Pass.")
	_info_sign("VogelsangLakeSign", foot(52, 98), "Vogelsang Lake",
		"A cold lake in the cirque under Vogelsang Peak, above the trees. The trail climbs on past it to Vogelsang Pass.")
	_info_sign("VogelsangPassSign", foot(55, 116), "Vogelsang Pass",
		"About 10,680 feet, between Vogelsang and Fletcher Peaks. South, the Clark Range, Parsons Peak and Simmons Peak; the trail goes on down Lewis Creek to Merced Lake, 8.4 miles from camp.")
	_info_sign("VogelsangPeakSign", foot(48, 104), "Vogelsang Peak",
		"11,498 feet, named for Charles A. Vogelsang of the California Fish and Game Commission. A long snowfield lies under its north-east ridge into summer.")
	_info_sign("FletcherCreekSign", foot(26, 75), "Fletcher Creek",
		"Fletcher Lake's outlet, sliding over the slabs below camp and on down past Emeric Lake to the Merced River.")
	# Fletcher Lake: trout.
	var fish := Node2D.new()
	fish.name = "FletcherLakeWater"
	fish.set_script(load("res://scripts/fishing/fishing_water.gd"))
	fish.position = foot(LAKE.x - 6, LAKE.y + 2)
	fish.set("kind", "hole")
	fish.set("size", Vector2(150, 80))
	fish.set("title", "Fletcher Lake")
	_entities.add_child(fish)
	_ambient("TownsleyCascadeSpray", "mist", foot(80, 51), Vector2(14, 8))
	for b: Array in [[26, 46], [52, 46], [58, 63], [30, 68], [40, 76], [62, 84], [18, 54], [70, 38], [48, 108], [66, 100]]:
		_prop(_pick("rock_granite"), foot(b[0], b[1]))


func _place_trails_vg() -> void:
	# Rafferty Creek trail off the north edge, down to Tuolumne Meadows (a
	# seam: the Meadows' map lies beside this one).
	region_exit("ToTuolumne", tile_pos(ENTRY_X, -0.5), Vector2(64, 16), "Rafferty Creek Trail, to Tuolumne Meadows", "tuolumne_meadows", "rafferty_creek_trail")
	# Down Fletcher Creek past Emeric Lake toward Merced Lake: a seam into
	# the Fletcher Creek wilderness section (build_fletcher_creek.gd), whose
	# map lies beside this one's west edge. South over Vogelsang Pass and
	# down Lewis Creek: a trail post at the pass, into the same section.
	region_exit("MercedLakeTrail", tile_pos(-0.5, MERCED_Y), Vector2(16, 64),
		"Fletcher Creek Trail, down the meadows toward Emeric Lake and Merced Lake", "fletcher_creek", "east")
	if ResourceLoader.exists("res://scenes/regions/fletcher_creek.tscn"):
		_trail_door("LewisCreekTrail", foot(57.5, 118),
			"Lewis Creek Trail, over Vogelsang Pass and down Lewis Creek toward Merced Lake",
			"fletcher_creek", "lewis_creek_trail", 150, "tioga_road")
	# East past the hikers' camp to Evelyn Lake, over to Ireland Creek and
	# down it to the John Muir Trail in Lyell Canyon (build_lyell.gd).
	if ResourceLoader.exists("res://scenes/regions/lyell_canyon.tscn"):
		_trail_door("IrelandCreekTrail", foot(70, 42), "Evelyn Lake Trail, over to Ireland Creek and down to Lyell Canyon",
			"lyell_canyon", "ireland_creek_trail", 200, "tioga_road")


func _place_markers_vg() -> void:
	marker("arrival", ENTRY_X, 2.5)
	marker("north", ENTRY_X, 2.5)
	marker("camp", 45, 58)
	marker("dining_tent", 47.5, 62.5)
	marker("kitchen", 40, 62.5)
	marker("corral", 29, 51)
	marker("store", 45, 55)
	marker("hikers_camp", 63, 45)
	marker("fletcher_lake", 57, 52)
	marker("tuolumne_pass", 64, 34)
	marker("boothe_lake", 49, 41)
	marker("vogelsang_lake", 50, 96)
	marker("vogelsang_pass", 57, 116)
	marker("lewis_creek_trail", 56, 115.5)
	marker("merced_lake_trail", 3, MERCED_Y)
	marker("evelyn_lake_trail", 69, 44.5)
	place("Vogelsang High Sierra Camp", 44, 56, 12)
	place("Fletcher Lake", LAKE.x, LAKE.y, 10)
	place("Fletcher Peak", 80, 66, 10)
	place("Tuolumne Pass", 64, 32, 7)
	place("Boothe Lake", 42, 40, 7)
	place("Rafferty Creek", 60, 12, 10)
	place("Vogelsang Lake", 42, 98, 7)
	place("Vogelsang Pass", 57, 116, 6)


func _dress_vg() -> void:
	_reserve_entities(1, 3)
	var all := Rect2i(0, 0, w, h)
	# Lodgepoles up Rafferty Creek, thinning to whitebark krummholz above the pass.
	_fringe_trees([Terrain.SUBALPINE], 2, 0.6, [["tree_lodgepole", 6.0], ["tree_snag", 0.3]], 1, 20.0)
	_fringe_trees([Terrain.MEADOW], 9, 0.12, [["tree_lodgepole", 1.0]], 2, 70.0)
	# Above the pass, no tall trees: whitebark krummholz in low mats instead,
	# thinning out to nothing round Vogelsang Lake.
	for child in _entities.get_children():
		var sprite := child.get_node_or_null("Sprite") as Sprite2D
		if sprite and sprite.texture and "tree_" in sprite.texture.resource_path.get_file() and child.position.y > 38 * T:
			_entities.remove_child(child)
			child.free()
	for i in 220:
		var tx := rng.randi_range(4, w - 5)
		var ty := rng.randi_range(36, 100)
		if not at(tx, ty) in [Terrain.ALPINE, Terrain.SUBALPINE, Terrain.GRANITE] or no_trees[ty * w + tx] == 1:
			continue
		if _any_kind(tx, ty, [Terrain.TRAIL, Terrain.CAMP, Terrain.LAKE, Terrain.CREEK, Terrain.CLIFF, Terrain.TALUS], 1):
			continue
		if ty > 88 and rng.randf() < 0.75:
			continue
		_krummholz(tx, ty)
	_scatter_decor("plant_willow_low", [Terrain.WET_MEADOW, Terrain.MEADOW], 14, all, 0)
	_scatter_decor("plant_tall_grass", [Terrain.MEADOW, Terrain.WET_MEADOW], 18, all, 0)
	_scatter_decor("plant_wildflowers", [Terrain.MEADOW], 12, all, 1)
	_scatter_decor("plant_lupine", [Terrain.MEADOW, Terrain.ALPINE], 10, all, 1)
	_scatter_decor("plant_paintbrush", [Terrain.MEADOW, Terrain.ALPINE, Terrain.GRANITE], 12, all, 1)
	_scatter_decor("rock_granite", [Terrain.GRANITE], 40, all, 1)
	_scatter_decor("rock_granite", [Terrain.ALPINE], 40, all, 1)
	_scatter_decor("rock_granite", [Terrain.SUBALPINE], 10, all, 1)
	_scatter_decor("log_fallen", [Terrain.SUBALPINE], 6, all, 2)
	_scatter_decor("plant_shrub", [Terrain.ALPINE], 10, all, 2)
