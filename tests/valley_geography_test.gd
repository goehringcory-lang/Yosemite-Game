extends Node
## Checks that the Valley floor's places sit the way they do in the real
## park (NPS, USGS and OpenStreetMap positions), with every area laid out in
## the ValleyAtlas frame (+x east, +y south): the areas run west to east in
## the right order, the places north of others are north of them, and the
## east end has Mirror Lake and Tenaya Creek north of Happy Isles and the
## Pines, with the Mist Trail leaving Happy Isles to the south.
## Run: godot --headless --path . res://tests/valley_geography_test.tscn
## Exit code is the number of failed checks.

## West to east, by real longitude: [region, place display name].
const WEST_TO_EAST := [
	["tunnel_view", "Tunnel View"],
	["bridalveil_fall", "Bridalveil Fall"],
	["el_capitan_meadow", "El Capitan Meadow"],
	["leidig_meadow", "Leidig Meadow"],
	["yosemite_village", "Yosemite Village"],
	["ahwahnee_meadow", "Ahwahnee Meadow"],
	["curry_village", "Curry Village"],
	["upper_pines", "Upper Pines"],
	["happy_isles", "Happy Isles"],
	["mirror_lake", "Mirror Lake"],
]

## [north place, south place], by real latitude, each [region, name].
const NORTH_OF := [
	[["el_capitan_meadow", "El Capitan Meadow"], ["bridalveil_fall", "Bridalveil Fall"]],
	[["leidig_meadow", "Leidig Meadow"], ["four_mile_trailhead", "Four Mile Trailhead"]],
	[["yosemite_village", "Yosemite Village"], ["southside_woods", "Southside Woods"]],
	[["ahwahnee_meadow", "Ahwahnee Meadow"], ["housekeeping_camp", "Housekeeping Camp"]],
	[["the_ahwahnee", "The Ahwahnee"], ["curry_village", "Curry Village"]],
	[["tenaya_creek", "North Pines"], ["upper_pines", "Upper Pines"]],
	[["tenaya_creek", "Tenaya Creek"], ["happy_isles", "Happy Isles"]],
	[["mirror_lake", "Mirror Lake"], ["happy_isles", "Happy Isles"]],
]

var failures := 0
var _regions := {}


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	_check_order()
	_check_east_end()
	_check_village()
	_check_sentinel()
	for r: Node in _regions.values():
		r.free()
	print("FAILED: %d failure(s)" % failures if failures else "ALL PASSED")
	get_tree().quit(failures)


func _region(id: String) -> Region:
	if not _regions.has(id):
		var r: Region = (load("res://scenes/regions/%s.tscn" % id) as PackedScene).instantiate()
		_regions[id] = r
	return _regions[id]


## Where a place (or any node) sits in the atlas frame, INF if missing.
func _at(id: String, place_name: String) -> Vector2:
	if not ValleyAtlas.has(id):
		return Vector2.INF
	for p: Place in _region(id).get_places():
		if p.display_name == place_name:
			return ValleyAtlas.pos(id) + p.position
	return Vector2.INF


func _node_at(id: String, path: String) -> Vector2:
	var n := _region(id).get_node_or_null(path) as Node2D
	if n == null:
		return Vector2.INF
	return ValleyAtlas.pos(id) + n.position


func _check_order() -> void:
	for i in range(WEST_TO_EAST.size() - 1):
		var a: Array = WEST_TO_EAST[i]
		var b: Array = WEST_TO_EAST[i + 1]
		var pa := _at(a[0], a[1])
		var pb := _at(b[0], b[1])
		check(pa != Vector2.INF and pb != Vector2.INF, "%s and %s are places in the atlas" % [a[1], b[1]])
		check(pa.x < pb.x, "%s (%.0f) is west of %s (%.0f)" % [a[1], pa.x, b[1], pb.x])
	for pair: Array in NORTH_OF:
		var n: Array = pair[0]
		var s: Array = pair[1]
		var pn := _at(n[0], n[1])
		var ps := _at(s[0], s[1])
		check(pn != Vector2.INF and ps != Vector2.INF, "%s and %s are places in the atlas" % [n[1], s[1]])
		check(pn.y < ps.y, "%s (%.0f) is north of %s (%.0f)" % [n[1], pn.y, s[1], ps.y])


## Happy Isles is where the Merced comes out of its canyon from the south;
## Tenaya Creek, North Pines and the stables are north of the river, and the
## way to Mirror Lake goes north past them, not east out of Happy Isles.
func _check_east_end() -> void:
	var hi := _region("happy_isles")
	var b := hi.get_bounds()
	var mist := hi.get_node_or_null("Entities/MistTrail") as Node2D
	check(mist != null, "Happy Isles has the Mist Trail")
	if mist:
		check(mist.position.y > b.position.y + b.size.y * 0.66,
			"the Mist Trail leaves Happy Isles to the south (%.0f of %.0f)" % [mist.position.y, b.size.y])
		check(mist.get("needs_hub") == "glacier_point", "the Mist Trail opens with the rim")
	var to_tenaya := hi.get_node_or_null("Exits/ToTenayaCreek") as Node2D
	if to_tenaya == null:
		to_tenaya = hi.find_child("ToTenayaCreek", true, false) as Node2D
	check(to_tenaya != null and to_tenaya.position.y < b.position.y + 64,
		"Happy Isles' road to Tenaya Creek leaves north")
	var to_pines := hi.find_child("ToUpperPines", true, false) as Node2D
	check(to_pines != null and to_pines.position.x < b.position.x + 64,
		"Happy Isles' road to the Pines leaves west")
	var tc := _region("tenaya_creek")
	var to_mirror := tc.find_child("ToMirrorLake", true, false) as Node2D
	check(to_mirror != null and to_mirror.position.x > tc.get_bounds().end.x - 64,
		"Tenaya Creek's trail to Mirror Lake leaves east")
	var up := _region("upper_pines")
	check(up.find_child("ToTenayaCreek", true, false) != null,
		"Upper Pines has a trail north over Tenaya Creek")
	var mirror := _at("mirror_lake", "Mirror Lake")
	var isles := _at("happy_isles", "Happy Isles")
	check(isles.y - mirror.y > 800, "Mirror Lake is well north of Happy Isles (%.0f px)" % (isles.y - mirror.y))


## Along the Village's main row, the Yosemite Museum is west of the Welcome
## Center, as on the NPS Village map.
func _check_village() -> void:
	var museum := _node_at("yosemite_village", "Entities/YosemiteMuseum")
	var welcome := _node_at("yosemite_village", "Entities/WelcomeCenter")
	check(museum != Vector2.INF and welcome != Vector2.INF, "the Village has its Museum and Welcome Center")
	check(museum.x < welcome.x, "the Yosemite Museum is west of the Welcome Center")


## Sentinel Rock stands above the Chapel, east of the Four Mile Trail, and
## Sentinel Beach is by the river north of the trailhead.
func _check_sentinel() -> void:
	var rock := _at("southside_woods", "Sentinel Rock")
	check(rock != Vector2.INF, "Sentinel Rock is a place in Southside Woods")
	check(_at("four_mile_trailhead", "Sentinel Rock") == Vector2.INF,
		"Sentinel Rock isn't put at the Four Mile Trailhead")
	var trailhead := _at("four_mile_trailhead", "Four Mile Trailhead")
	check(rock.x > trailhead.x, "Sentinel Rock is east of the Four Mile Trailhead")
	var beach := _at("four_mile_trailhead", "Sentinel Beach")
	check(beach != Vector2.INF and beach.y < trailhead.y, "Sentinel Beach is north of the trailhead")
