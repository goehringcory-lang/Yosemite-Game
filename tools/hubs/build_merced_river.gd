extends "res://tools/hubs/build_wilderness.gd"
## Builds the Merced River (merced_river), the Merced River trail from the
## east end of Little Yosemite Valley up past Lost Valley and Bunnell
## Cascade to Echo Valley, about 6,100 to 7,000 feet: a wilderness section
## (build_wilderness.gd) in place of most of the old 190-minute trail door
## between Little Yosemite Valley and Echo Valley.
##
## North is at the top; the river runs west. The trail comes in on the west
## edge from Little Yosemite Valley (a trail post down the last stretch to
## its camp), follows the north bank through fir and Jeffrey pine to Lost
## Valley, a little flat of sand, meadow and big trees, and on to Bunnell
## Cascade, where the river slides white down a granite chute. Above the
## cascade the canyon pinches into a gorge, and the trail climbs onto a
## ledge blasted across the granite of the north wall, high over the
## river, before dropping to the upper flats and the slides below Echo
## Valley, out on the east edge (a seam: Echo Creek's map lies beside this
## one, its west edge on this one's east). Moraine Dome stands on the north
## wall at the west end (37.743 N, 119.490 W, north of the river at the head
## of Little Yosemite Valley); the north wall steps up toward Clouds Rest.
##
## Off the trail: Lost Valley's sandy beach, the slabs beside Bunnell
## Cascade, a view straight down into the gorge from the ledge, a tarn on a
## granite bench up the north wall, and the river's upper slides.
##
## Run tools/hubs/rebuild_wilderness.sh merced_river.
##
## Hand-edited since (geography check, PR #395): the real trail crosses to
## the south bank on a footbridge just above Bunnell Cascade, follows a
## ledge blasted across the south wall over the gorge, and crosses back on
## a second footbridge below Echo Valley (tiles 84,59-62 and 126,54-57). The
## TRAIL list below still draws the old north-wall route, so a rebuild would
## undo that: redraw the trail from the scene, or edit TRAIL first.

const RiverArt = preload("res://tools/hubs/merced_river_art.gd")
const MR := "res://assets/sprites/merced_river/"

const GEO := Vector2(-119.4800, 37.7400)
const W := 170
const H := 84
## Where the trail leaves the west edge (a trail post to Little Yosemite
## Valley) and crosses the east edge into Echo Creek (lines up with Echo
## Creek's Merced River trail on its west edge).
const WEST_Y := 40
const EAST_Y := 44
const PEAKS := {
	"moraine_dome": Vector2(19, 10.5),
	"canyon_wall": Vector2(102, 16),
}
const TRAIL := [Vector2(-1, WEST_Y), Vector2(10, 40), Vector2(22, 44), Vector2(34, 48), Vector2(44, 50),
	Vector2(56, 52), Vector2(64, 54), Vector2(70, 54), Vector2(74, 50), Vector2(79, 47), Vector2(75, 44),
	Vector2(81, 41), Vector2(88, 39), Vector2(98, 37), Vector2(108, 38), Vector2(116, 40), Vector2(122, 44),
	Vector2(130, 47), Vector2(140, 47), Vector2(150, 46), Vector2(160, 45), Vector2(W + 1, EAST_Y)]
## The Merced, in off Echo Creek's map (lines up with it there) and west down
## to Little Yosemite Valley.
const RIVER := [Vector2(W + 1, 51), Vector2(160, 52), Vector2(148, 54), Vector2(136, 53), Vector2(124, 56),
	Vector2(112, 58), Vector2(100, 58), Vector2(88, 60), Vector2(78, 61), Vector2(68, 62), Vector2(60, 60),
	Vector2(48, 61), Vector2(36, 62), Vector2(24, 61), Vector2(12, 60), Vector2(-1, 60)]
## A snowmelt creek down the north wall.
const SIDE_CREEK := [Vector2(132, 18), Vector2(131, 28), Vector2(132, 38), Vector2(134, 46), Vector2(136, 53)]
const LOST_VALLEY := Vector2(42, 54)
const CASCADE := Vector2(72, 61)
const BENCH := Vector2(58, 24)


func _ready() -> void:
	print("== Merced River art")
	RiverArt.new().save_merced_river()
	load_flora()
	import_assets()
	print("== Merced River")
	_mr_build()
	print("Done")
	get_tree().quit()


func _mr_layout() -> void:
	init_grid(W, H, Terrain.FIR)
	rng.seed = 1971
	noise.seed = 1971
	noise.frequency = 0.08
	# The walls: the north wall under Moraine Dome and toward Clouds Rest,
	# the south wall under Bunnell Point, open where the trail and river go out.
	_edge_wall("north", 0, w, 4.0, 2.0)
	_edge_wall("south", 0, w, 4.0, 2.0)
	_edge_wall("west", 0, WEST_Y - 5, 3.0, 1.5)
	_edge_wall("west", 64, h, 3.0, 1.5)
	_edge_wall("east", 0, EAST_Y - 5, 3.0, 1.5)
	_edge_wall("east", 56, h, 3.0, 1.5)
	# Granite: the north wall's lower slabs, the cascade's chute, the gorge,
	# the ledge, the bench and the upper slides.
	_ellipse(100.0, 30.0, 34.0, 10.0, Terrain.GRANITE, 0.3, [Terrain.FIR])
	_ellipse(BENCH.x, BENCH.y, 10.0, 6.0, Terrain.GRANITE, 0.3, [Terrain.FIR])
	_ellipse(CASCADE.x, CASCADE.y, 8.0, 5.0, Terrain.GRANITE, 0.25, [Terrain.FIR])
	_ellipse(100.0, 59.0, 26.0, 7.0, Terrain.GRANITE, 0.25, [Terrain.FIR])
	_ellipse(146.0, 55.0, 12.0, 4.0, Terrain.GRANITE, 0.25, [Terrain.FIR])
	_ellipse(150.0, 70.0, 14.0, 6.0, Terrain.GRANITE, 0.3, [Terrain.FIR])
	# The gorge: walls each side of the river above the cascade.
	for i in range(RIVER.size() - 1):
		var a: Vector2 = RIVER[i]
		var b: Vector2 = RIVER[i + 1]
		if a.x > 122.0 or b.x < 80.0:
			continue
		for s in 10:
			var p := a.lerp(b, s / 10.0)
			for side: int in [-4, 4]:
				var y := int(p.y) + side + int(noise.get_noise_1d(p.x * 3.0) * 1.5)
				put(int(p.x), y, Terrain.CLIFF)
				put(int(p.x), y + signi(side), Terrain.TALUS)
	# Lost Valley: a sandy, grassy flat under big trees, and the upper flats
	# below Echo Valley.
	_ellipse(LOST_VALLEY.x, LOST_VALLEY.y, 14.0, 5.0, Terrain.MEADOW, 0.25, [Terrain.FIR])
	_ellipse(LOST_VALLEY.x - 10.0, 58.0, 6.0, 2.0, Terrain.SAND, 0.2, [Terrain.MEADOW, Terrain.FIR])
	_ellipse(154.0, 49.0, 10.0, 3.0, Terrain.MEADOW, 0.25, [Terrain.FIR, Terrain.GRANITE])
	_ellipse(16.0, 48.0, 6.0, 3.0, Terrain.MEADOW, 0.25, [Terrain.FIR])
	# The water.
	_tarn(BENCH.x, BENCH.y, 3.0, 1.8)
	_water(SIDE_CREEK, 1, Terrain.CREEK, 0.15)
	_water(RIVER, 2, Terrain.RIVER, 0.3)
	for m: String in PEAKS:
		_peak_base(PEAKS[m], RiverArt.MR_PEAKS[m])
	var water_before := kind.duplicate()
	_path(TRAIL, 1, Terrain.TRAIL, 0.25)
	# Faint paths: down to Lost Valley's beach, onto the cascade's slabs, up
	# the north wall to the bench, down to the upper slides.
	_use_trail([Vector2(30, 46), Vector2(30, 51), Vector2(31, 55)], 0.5)
	_use_trail([Vector2(66, 54), Vector2(68, 56), Vector2(69, 58)], 0.6)
	_use_trail([Vector2(62, 52), Vector2(62, 44), Vector2(60, 36), Vector2(58, 30)], 0.4)
	_use_trail([Vector2(142, 47), Vector2(143, 50), Vector2(144, 52)], 0.6)
	_bridge_crossings(water_before)
	# The campsites in the trees above Bunnell Cascade.
	_ellipse(58.0, 49.0, 3.0, 2.0, Terrain.CAMP, 0.3, [Terrain.FIR, Terrain.MEADOW, Terrain.GRANITE])
	_mark_open()
	clear_trees(0, WEST_Y - 4, 6, WEST_Y + 4)
	clear_trees(w - 6, EAST_Y - 4, w - 1, EAST_Y + 4)
	clear_trees(55, 47, 61, 51)


func _mr_build() -> void:
	_mr_layout()
	start_region("MercedRiver", "merced_river", "Merced River", GEO)
	_root.hub_id = "yosemite_valley"
	_root.walk_minutes = 170
	# The river runs west, down to Little Yosemite Valley.
	_root.set_meta("water_flow", Vector2(-5.0, 0.0))
	paint_ground()
	_save_ground_art("ground_merced_river", 1971)
	_peak_sprites(PEAKS, MR)
	_mr_signs()
	_mr_exits()
	_mr_markers()
	_mr_dress()
	_finish("merced_river", 1.0)


func _mr_signs() -> void:
	_info_sign("LostValleySign", foot(48, 49), "Lost Valley",
		"A little flat of sand and grass in the canyon, under big Jeffrey pines and white fir: Little Yosemite Valley's smaller cousin, carved by the same glacier. Back down the canyon on this side of the river, Moraine Dome.")
	sign_prop("BunnellSign", MR + "lost_valley_sign.png", foot(65, 52), Vector2(8, 4), "Merced River Trail",
		"Steel signs by Bunnell Cascade: east, up the canyon to Echo Valley and Merced Lake; west, down to Little Yosemite Valley and on to Happy Isles.")
	_info_sign("BunnellCascadeSign", foot(68, 56), "Bunnell Cascade",
		"The Merced slides white down a long granite chute. Above here the canyon pinches into a gorge and the trail climbs onto the north wall to get past it.")
	_info_sign("LedgeSign", foot(96, 36), "The blasted ledge",
		"Trail crews drilled and blasted this shelf across the granite, high over the gorge, where there was no other way up the canyon. Watch your step: it's a long way down to the river.")
	_info_sign("UpperFlatsSign", foot(150, 45), "Below Echo Valley",
		"The canyon opens again into flats of fir and pine. Ahead, Echo Creek comes in from the north, and the trail up the Merced goes on to Merced Lake.")
	_ambient("CascadeSpray", "mist", foot(CASCADE.x, CASCADE.y), Vector2(10, 6))
	_ambient("GorgeSpray", "mist", foot(100, 58), Vector2(16, 4))
	_ambient("SlidesSpray", "mist", foot(146, 54), Vector2(10, 4))
	for b: Array in [[8, 34], [20, 52], [52, 44], [86, 50], [118, 48], [128, 40], [158, 40], [164, 52],
			[40, 40], [70, 40], [110, 50], [140, 66], [20, 68], [60, 70], [90, 70], [124, 72]]:
		_prop(_pick("rock_granite"), foot(b[0], b[1]))
	_fishing("LostValleyWater", "the Merced", LOST_VALLEY.x - 6.0, 60.0, Vector2(160, 48))
	_fishing("CascadeWater", "Bunnell Cascade", CASCADE.x - 4.0, 61.0, Vector2(80, 48))
	_fishing("UpperFlatsWater", "the Merced", 154.0, 52.0, Vector2(128, 48))
	_camp("BunnellCamp", "Bunnell Cascade", "bunnell_camp", 58, 49)


func _mr_exits() -> void:
	# East up the canyon into Echo Valley: a seam, Echo Creek's map lying
	# beside this one.
	region_exit("ToEchoValley", tile_pos(W - 0.5, EAST_Y), Vector2(16, 64),
		"Merced River Trail, up to Echo Valley", "echo_creek", "merced_river_trail").set("closure", "tioga_road")
	# The last stretch down to Little Yosemite Valley's camp: a trail post.
	_trail_door("LittleYosemiteTrail", foot(1.5, WEST_Y - 1), "Merced River Trail, down to Little Yosemite Valley",
		"little_yosemite_valley", "merced_lake_trail", 20)


func _mr_markers() -> void:
	marker("arrival", 4, WEST_Y + 0.5)
	marker("west", 4, WEST_Y + 0.5)
	marker("east", W - 3, EAST_Y)
	marker("bunnell_cascade", 66, 55)
	place("Lost Valley", LOST_VALLEY.x, LOST_VALLEY.y, 12)
	place("Bunnell Cascade", CASCADE.x, CASCADE.y, 6)
	place("Merced Gorge", 100, 58, 14)
	_wild_spot("lost_valley_beach", "Lost Valley Beach", 35, 59, 4)
	_wild_spot("cascade_slabs", "Bunnell Cascade Slabs", 74, 63, 4)
	_wild_spot("gorge_view", "Over the Gorge", 104, 44, 4)
	_wild_spot("bench_tarn", "North Wall Tarn", BENCH.x + 5.0, BENCH.y - 1.0, 5)
	_wild_spot("upper_slides", "The Upper Slides", 151, 51, 5)


func _mr_dress() -> void:
	_reserve_entities(1, 3)
	_dress_rock(200, 0.0)
	var all := Rect2i(0, 0, w, h)
	_fringe_trees([Terrain.FIR], 2, 0.44, [["tree_white_fir", 3.0], ["tree_ponderosa", 2.0], ["tree_incense_cedar", 0.8], ["tree_sugar_pine", 0.4], ["tree_snag", 0.3]], 1, 22.0)
	_fringe_trees([Terrain.GRANITE], 7, 0.12, [["tree_ponderosa", 1.0], ["tree_lodgepole", 0.4]], 0, 40.0)
	_fringe_trees([Terrain.MEADOW], 10, 0.08, [["tree_ponderosa", 1.0], ["tree_white_fir", 0.6]], 2, 70.0)
	_scatter_decor("plant_willow_low", [Terrain.SAND, Terrain.MEADOW], 22, all, 0)
	_scatter_decor("plant_tall_grass", [Terrain.MEADOW], 24, all, 0)
	_scatter_decor("plant_wildflowers", [Terrain.MEADOW], 12, all, 1)
	_scatter_decor("rock_granite", [Terrain.GRANITE], 34, all, 1)
	_scatter_decor("rock_granite", [Terrain.FIR], 16, all, 1)
	_scatter_decor("rock_river", [Terrain.SAND], 12, all, 0)
	_scatter_decor("log_fallen", [Terrain.FIR, Terrain.MEADOW], 18, all, 2)
	_scatter_decor("plant_manzanita", [Terrain.GRANITE, Terrain.FIR], 22, all, 1)
	_scatter_decor("plant_shrub", [Terrain.FIR], 14, all, 2)
