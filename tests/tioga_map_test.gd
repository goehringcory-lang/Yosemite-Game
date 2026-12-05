extends Node
## Checks the park map along the Tioga Road at Olmsted Point and Tenaya Lake
## against the real road (GeoPins, data/park/geo_pins.json). Heading east
## from the Valley: the May Lake Road turns off north of the highway, west of
## Olmsted Point; the Sunrise Lakes Trailhead is at the lake's west end,
## south of the road; then the lake and East Beach. Tenaya Lake is drawn
## north-up (since 2026-12-05; it was drawn looking south before): the road
## along the north shore near the top, the lake below it, and May Lake Road
## leaving the top edge for May Lake, which it enters from the south. The
## "you are here" pin follows you, the trailhead markers sit where the real
## ones are, and the edge signs point the way things lie in the picture.
## Run: godot --headless --path . res://tests/tioga_map_test.tscn
## Exit code is the number of failed checks.

## Real trailheads (longitude, latitude), to about a city block.
const REAL := {
	"olmsted_point": Vector2(-119.4853, 37.8107),
	"sunrise_lakes_trailhead": Vector2(-119.4686, 37.8262),
	"may_lake_trailhead": Vector2(-119.4912, 37.8326),
}
const NEAR_M := 400.0

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	var tenaya: Region = (load("res://scenes/regions/tenaya_lake.tscn") as PackedScene).instantiate()
	var may: Region = (load("res://scenes/regions/may_lake.tscn") as PackedScene).instantiate()
	add_child(tenaya)
	add_child(may)
	await get_tree().process_frame
	_check_trailheads()
	_check_order(tenaya, may)
	_check_both_ways(tenaya)
	_check_signs(tenaya, may)
	get_tree().quit(failures)


func _check_trailheads() -> void:
	for id: String in REAL:
		var point := Trailheads.get_point(id)
		check(not point.is_empty(), "%s is a trailhead on the map" % id)
		if point.is_empty():
			continue
		var at := Vector2(point.lonlat[0], point.lonlat[1])
		var off := Wayfinding.meters_between(at, REAL[id]).length()
		check(off < NEAR_M, "%s's map marker is %d m from the real one" % [id, off])


func _check_order(tenaya: Region, may: Region) -> void:
	var junction := _at(tenaya, tenaya.get_node("Exits/MayLakeRoad").position)
	var olmsted := _at(tenaya, tenaya.get_spawn("olmsted_point").position)
	var sunrise := _at(tenaya, tenaya.get_spawn("sunrise_trailhead").position)
	var lake := _at(tenaya, tenaya.get_node("Places/TenayaLake").position)
	var beach := _at(tenaya, tenaya.get_spawn("east_beach").position)
	var road_west := _at(tenaya, tenaya.get_spawn("west").position)
	check(road_west.x < junction.x and junction.x < olmsted.x and olmsted.x < sunrise.x and sunrise.x < lake.x and lake.x < beach.x,
			"heading east: May Lake Road, Olmsted Point, Sunrise Lakes Trailhead, Tenaya Lake, East Beach")
	var road_at_sunrise := _at(tenaya, Vector2(tenaya.get_spawn("sunrise_trailhead").position.x, 288))
	check(sunrise.y < road_at_sunrise.y + 0.0005, "the Sunrise Lakes Trailhead is on the south side of the road")
	var road_at_lake := _at(tenaya, Vector2(tenaya.get_node("Places/TenayaLake").position.x, 272))
	check(lake.y < road_at_lake.y, "the lake lies south of the road")
	var may_trailhead := _at(may, may.get_spawn("trailhead").position)
	var may_lake := _at(may, may.get_node("Places/MayLake").position)
	check(may_trailhead.y > road_west.y + 0.015, "the May Lake trailhead is well north of the Tioga Road")
	check(may_lake.y > may_trailhead.y + 0.008, "May Lake is north of its trailhead")
	check(may_trailhead.x < olmsted.x, "the May Lake turnoff and trailhead are west of Olmsted Point, before Tenaya Lake")
	check(not GeoPins.north_is_down("tenaya_lake"), "Tenaya Lake is drawn north-up")
	# the drawn map: the road above the lake, May Lake Road off the top edge,
	# and into May Lake's bottom edge below its trailhead
	check(tenaya.get_spawn("west").position.y < tenaya.get_node("Places/TenayaLake").position.y,
			"in the picture the Tioga Road runs above (north of) Tenaya Lake")
	check(tenaya.get_node("Exits/MayLakeRoad").position.y <= 0.0, "May Lake Road leaves the top (north) edge of Tenaya Lake")
	var may_exit: Vector2 = may.get_node("Exits/MayLakeRoad").position
	check(may_exit.y >= may.get_bounds().end.y - 1.0, "May Lake Road comes into May Lake at its bottom (south) edge")
	check(may_exit.y > may.get_spawn("trailhead").position.y and may.get_spawn("trailhead").position.y > may.get_node("Places/MayLake").position.y,
			"the road reaches the trailhead from the south, and the lake is north of it")


func _check_both_ways(tenaya: Region) -> void:
	var worst := 0.0
	for spot: Vector2 in [Vector2(300, 300), Vector2(1600, 800), Vector2(2900, 1300), Vector2(700, 1100)]:
		worst = maxf(worst, Tracker.local_of(tenaya, Wayfinding.lonlat_of(tenaya, spot)).distance_to(spot))
	check(worst < 4.0, "a Tenaya Lake spot and its longitude/latitude go both ways (%.1f px off)" % worst)


func _check_signs(tenaya: Region, may: Region) -> void:
	var at := tenaya.get_spawn("olmsted_point").position
	var sign := _sign(Wayfinding.new()._landmarks(tenaya, at), "Clouds Rest")
	check(not sign.is_empty() and (sign.dir as Vector2).y > 0.5, "at Olmsted Point the Clouds Rest sign points down, south past the canyon rim")
	sign = _sign(Wayfinding.new()._landmarks(may, may.get_spawn("trailhead").position), "Clouds Rest")
	check(not sign.is_empty() and (sign.dir as Vector2).y > 0.5, "at the May Lake trailhead the Clouds Rest sign points down, south")


func _sign(signs: Array[Dictionary], name: String) -> Dictionary:
	for sign: Dictionary in signs:
		if sign.text == name:
			return sign
	return {}


func _at(region: Region, pos: Vector2) -> Vector2:
	return Wayfinding.lonlat_of(region, pos)
