extends Node
## Checks the road-side north and west of the park against the real place
## (NPS park and Tuolumne maps, USGS topo, the NPS driving table; checked with
## Fable on 2026-12-05): El Portal, the Big Oak Flat Road junction, Crane
## Flat and its groves, Hetch Hetchy, and the Tioga Road east from Crane Flat
## (White Wolf, Yosemite Creek, Ten Lakes, May Lake, Olmsted Point and Tenaya
## Lake, Tuolumne Meadows, Tioga Pass, Gaylor Lakes, Mono Pass).
## - every way out leaves by the side of the map the real neighbour lies on
##   (maps are drawn north-up: up is north);
## - inside each map the landmarks lie the right way round each other;
## - Tenaya Lake is drawn north-up with the road on the lake's north shore,
##   and May Lake Road climbs north from it into May Lake's south edge;
## - walking the Tioga Road from Tenaya Lake to Tuolumne Meadows (some 5
##   miles past East Beach) takes clock time.
## Run: godot --headless --path . res://tests/tioga_corridor_test.tscn
## Exit code is the number of failed checks.

## area -> exit (in Exits, or a door in the area or its story overlays) ->
## the sides of the map it may leave by ("n", "s", "e", "w"): the way the
## real road or trail heads from there.
const SIDES := {
	"el_portal": {"ElPortalRoad": "ne"}, # up the Merced to the junction
	"big_oak_flat_junction": {"BigOakFlatRoad": "nw", "ToElCapitan": "e", "ElPortalRoad": "w"},
	"crane_flat": {"BigOakFlatRoadDown": "se", "BigOakFlatRoadWest": "w", "TiogaRoad": "ne",
		"OldBigOakFlatRoad": "nw", "CoultervilleRoad": "sw"},
	"tuolumne_grove": {"ToCraneFlat": "se"},
	"merced_grove": {"ToCraneFlat": "ne"},
	"hetch_hetchy": {"HetchHetchyRoadOut": "w"}, # the road comes in past Mather from the west
	"white_wolf": {"TiogaRoadWest": "sw", "TiogaRoadEast": "se", "PateValleyTrail": "n", "TenLakesTrail": "ne"},
	"yosemite_creek": {"TiogaRoadWest": "w", "TiogaRoadEast": "e", "TenLakesTrail": "n", "YosemiteCreekTrail": "s"},
	"ten_lakes": {"WhiteWolfTrail": "sw", "YosemiteCreekTrail": "sw", "McGeeLakeTrail": "e"},
	"may_lake": {"MayLakeRoad": "s", "GlenAulinTrail": "n"},
	"tenaya_lake": {"TiogaRoadWest": "w", "TiogaRoadEast": "e", "MayLakeRoad": "n", "MurphyCreekTrail": "n"},
	"tuolumne_meadows": {"TiogaRoadWest": "w", "TiogaRoadEast": "e", "GlenAulinTrail": "n", "JMTSouth": "s",
		"RaffertyCreekTrail": "s", "LyellCanyonTrail": "e"},
	"tioga_pass": {"TiogaRoadWest": "w", "GaylorLakesTrail": "n", "MonoPassTrail": "se"},
	"gaylor_lakes": {"TrailToTiogaPass": "se"},
	"mono_pass": {"TrailToDanaMeadows": "nw"},
}
const OVERLAYS := ["res://scenes/story/doors/%s.tscn", "res://scenes/story/content/%s.tscn"]

var failures := 0
var _regions := {}


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	for id: String in SIDES:
		var region: Region = (load("res://scenes/regions/%s.tscn" % id) as PackedScene).instantiate()
		add_child(region)
		for path: String in OVERLAYS:
			if ResourceLoader.exists(path % id):
				region.add_child((load(path % id) as PackedScene).instantiate())
		_regions[id] = region
	await get_tree().process_frame
	_check_sides()
	_check_tenaya()
	_check_may_lake()
	_check_landmarks()
	get_tree().quit(failures)


func _exit_node(region: Region, exit_name: String) -> Node2D:
	var exits := region.get_node_or_null("Exits")
	if exits and exits.has_node(exit_name):
		return exits.get_node(exit_name) as Node2D
	return region.find_child(exit_name, true, false) as Node2D


## The side of the map a way out is on: the edge it's nearest.
func _side(region: Region, at: Vector2) -> String:
	var b := region.get_bounds()
	var gaps := {"n": at.y - b.position.y, "s": b.end.y - at.y, "w": at.x - b.position.x, "e": b.end.x - at.x}
	var best := "n"
	for side: String in gaps:
		if gaps[side] < gaps[best]:
			best = side
	return best


func _check_sides() -> void:
	for id: String in SIDES:
		var region: Region = _regions[id]
		for exit_name: String in SIDES[id]:
			var exit := _exit_node(region, exit_name)
			check(exit != null, "%s has its way out %s" % [id, exit_name])
			if exit == null:
				continue
			var at := region.to_local(exit.global_position)
			var side := _side(region, at)
			var want: String = SIDES[id][exit_name]
			check(side in want, "%s: %s leaves by the %s side (real way: %s)" % [id, exit_name, side, want])
	# Every way back by road lands where it should: the junction's El Portal
	# road and El Portal's road back meet.
	var junction: Region = _regions["big_oak_flat_junction"]
	var to_el_portal := _exit_node(junction, "ElPortalRoad") as RegionExit
	check(to_el_portal != null and to_el_portal.drive_to == "el_portal", "the junction's El Portal Road drives on down the Merced to El Portal")


func _check_tenaya() -> void:
	var tenaya: Region = _regions["tenaya_lake"]
	var road_y := tenaya.get_spawn("west").position.y
	var lake: Vector2 = tenaya.get_node("Places/TenayaLake").position
	check(road_y < lake.y, "Tenaya Lake: the Tioga Road runs along the lake's north shore (above it on the map)")
	check(tenaya.get_node("Places/PollyDome").position.y < road_y, "Tenaya Lake: Polly Dome rises north of the road")
	check(tenaya.get_node("Places/TenayaPeak").position.y > lake.y, "Tenaya Lake: Tenaya Peak stands south of the lake")
	check(tenaya.get_node("Places/TenayaCanyon").position.y > road_y and tenaya.get_node("Places/TenayaCanyon").position.x < lake.x,
			"Tenaya Lake: Tenaya Canyon drops away south-west, below Olmsted Point")
	check(not tenaya.has_node("TenayaLakeWall"), "Tenaya Lake: no cliff hangs along the top (the north side is Polly Dome's apron)")
	var olmsted := tenaya.get_spawn("olmsted_point").position
	var beach := tenaya.get_spawn("east_beach").position
	check(olmsted.x < lake.x and lake.x < beach.x, "Tenaya Lake: Olmsted Point west, then the lake, then East Beach")
	for door_name: String in ["SunriseLakesTrail", "SnowCreekTrail"]:
		var door := _exit_node(tenaya, door_name)
		check(door != null and tenaya.to_local(door.global_position).y > road_y,
				"Tenaya Lake: the %s leaves the road southward" % door_name)
	var junction: Vector2 = tenaya.get_node("Exits/MayLakeRoad").position
	check(junction.x < olmsted.x, "Tenaya Lake: May Lake Road turns off west of Olmsted Point")
	# about 5 miles of road from East Beach to Pothole Dome, walked over a seam
	check(tenaya.walk_minutes >= 60, "walking the Tioga Road from Tenaya Lake on to Tuolumne Meadows takes clock time (%d min)" % tenaya.walk_minutes)
	var east := tenaya.get_node("Exits/TiogaRoadEast") as RegionExit
	check(east.target_region == "tuolumne_meadows" and east.minutes == 0, "Tenaya Lake: the Tioga Road walks on east into Tuolumne Meadows (a seam)")


func _check_may_lake() -> void:
	var may: Region = _regions["may_lake"]
	var lake: Vector2 = may.get_node("Places/MayLake").position
	var trailhead := may.get_spawn("trailhead").position
	var road := may.get_node("Exits/MayLakeRoad") as RegionExit
	check(road.target_region == "tenaya_lake", "May Lake Road leads down to the Tioga Road at Tenaya Lake")
	check(road.position.y > trailhead.y and trailhead.y > lake.y, "May Lake: the road climbs north to the trailhead, and the lake is north of that")
	check(may.get_spawn("tenaya_road").position.y > trailhead.y, "May Lake: you come up the road from the south")
	check(may.get_node("Places/SnowFlat").position.y > trailhead.y - 64.0, "May Lake: Snow Flat is on the road at or below the trailhead")
	check(may.get_spawn("camp").position.x > lake.x, "May Lake: the High Sierra Camp is on the east shore")


func _check_landmarks() -> void:
	var tm: Region = _regions["tuolumne_meadows"]
	var vc: Vector2 = tm.get_node("Places/TuolumneMeadowsVisitorCenter").position
	var lembert: Vector2 = tm.get_node("Places/LembertDome").position
	check(tm.get_node("Places/PotholeDome").position.x < vc.x and lembert.x > vc.x and lembert.y < vc.y,
			"Tuolumne Meadows: Pothole Dome west, Lembert Dome north-east")
	check(tm.get_node("Places/CathedralPeak").position.y > vc.y, "Tuolumne Meadows: Cathedral Peak south of the road")
	check(tm.get_node("Places/TuolumneMeadowsLodge").position.x > tm.get_node("Places/TuolumneMeadowsStore").position.x,
			"Tuolumne Meadows: the Lodge is east of the store")
	var ww: Region = _regions["white_wolf"]
	var lodge := ww.get_spawn("lodge").position
	check(ww.get_spawn("west").position.y > lodge.y, "White Wolf: the lodge is north of the Tioga Road, up its spur")
	check(ww.get_spawn("harden_lake").position.y < lodge.y, "White Wolf: Harden Lake is north of the lodge")
	check(ww.get_spawn("lukens_lake").position.x > lodge.x, "White Wolf: Lukens Lake is east of the lodge")
	var cf: Region = _regions["crane_flat"]
	var store := cf.get_spawn("store").position
	check(cf.get_spawn("tuolumne_grove_trailhead").position.y < store.y, "Crane Flat: the Tuolumne Grove trailhead is north of the junction")
	check(cf.get_spawn("lookout").position.x < store.x and cf.get_spawn("lookout").position.y < store.y, "Crane Flat: the fire lookout is north-west")
	check(cf.get_spawn("campground").position.y > store.y, "Crane Flat: the campground is south of the road")
	var tp: Region = _regions["tioga_pass"]
	var station := tp.get_spawn("entrance_station").position
	check(tp.get_spawn("gaylor_trailhead").position.distance_to(station) < 600.0, "Tioga Pass: the Gaylor Lakes trail starts by the entrance station")
	check(tp.get_spawn("mono_pass_trailhead").position.y > station.y, "Tioga Pass: the Mono Pass trailhead is south of the pass, on Dana Meadows")
	var junction: Region = _regions["big_oak_flat_junction"]
	check(junction.get_node("Places/MercedRiverCanyon").position.y > junction.get_spawn("arrival").position.y,
			"Big Oak Flat junction: the Merced runs below (south of) the road")
	var ep: Region = _regions["el_portal"]
	check(ep.get_spawn("yosemite_view_lodge").position.x < ep.get_spawn("arrival").position.x and ep.get_spawn("arch_rock").position.x > ep.get_spawn("arrival").position.x,
			"El Portal: Yosemite View Lodge down-river to the west, Arch Rock up-river to the east")
