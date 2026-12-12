extends Node
## The park map's route line (MapRoute): every outdoor area's ways out are
## baked into data/park/map_paths.json (tools/map/bake_map_paths.tscn), and a
## route follows them, with a sensible length and time.

var failures := 0


func check(ok: bool, what: String) -> void:
	if ok:
		print("PASS  ", what)
	else:
		failures += 1
		print("FAIL  ", what)


func _ready() -> void:
	TravelNet.warm()
	TravelNet.settle(true)
	# every outdoor area in the travel graph is baked, with each of its ways
	# out to another outdoor area
	var missing: Array[String] = []
	var stale: Array[String] = []
	for id: String in TravelNet.graph():
		var area: Dictionary = TravelNet.graph()[id]
		if bool(area.indoors):
			continue
		if not MapRoute.has_area(id):
			missing.append(id)
			continue
		for way: Dictionary in TravelNet.ways_from(id):
			if way.mode in ["walk", "trail", "door"] and MapRoute.end_of(id, str(way.to)) == Vector2.INF:
				stale.append("%s>%s" % [id, way.to])
	check(missing.is_empty(), "every outdoor area's paths are baked (missing: %s; rerun tools/map/bake_map_paths.tscn)" % ", ".join(missing))
	check(stale.is_empty(), "every way out on foot has its end baked (missing: %s; rerun the bake)" % ", ".join(stale.slice(0, 8)))

	# a path inside an area runs between its two ends and reads both ways
	var forward := MapRoute.path("tuolumne_meadows", "cathedral_lakes", "glen_aulin")
	var backward := MapRoute.path("tuolumne_meadows", "glen_aulin", "cathedral_lakes")
	check(forward.size() >= 2 and forward[0].is_equal_approx(MapRoute.end_of("tuolumne_meadows", "cathedral_lakes")) \
			and forward[-1].is_equal_approx(MapRoute.end_of("tuolumne_meadows", "glen_aulin")), "a baked path runs from one way out to the other")
	check(backward.size() == forward.size() and backward[0].is_equal_approx(forward[-1]), "and reads backward the other way")

	# across areas: the line follows the trail, longer than straight but not absurd
	var here := MapRoute.end_of("tuolumne_meadows", "middle")
	var goal := MapFog.region_lonlat("glen_aulin")
	var trip := MapRoute.plan("tuolumne_meadows", here, goal, "glen_aulin")
	var straight := Wayfinding.meters_between(here, goal).length()
	check(not trip.is_empty() and trip.points.size() > 3, "Tuolumne to Glen Aulin is drawn with bends (%d points)" % (trip.points.size() if not trip.is_empty() else 0))
	if not trip.is_empty():
		check(trip.points[0] == here and trip.points[-1].is_equal_approx(goal), "it starts where you stand and ends at the place")
		check(float(trip.meters) >= straight * 0.99 and float(trip.meters) < straight * 3.0, "its length is a walker's (%d m, %d m straight)" % [int(trip.meters), int(straight)])
		check(int(trip.minutes) > 20 and int(trip.minutes) < 600, "with a hiker's time (%s)" % MapRoute.summary(trip))
		var pass_by_exit := false
		var exit := MapRoute.end_of("tuolumne_meadows", "glen_aulin")
		for p: Vector2 in trip.points:
			if Wayfinding.meters_between(p, exit).length() < 30.0:
				pass_by_exit = true
		check(pass_by_exit, "it leaves by the Glen Aulin Trail's own way out")

	# within one area, far apart: along its paths
	var a := MapRoute.end_of("tuolumne_meadows", "tenaya_lake")
	var b := MapRoute.end_of("tuolumne_meadows", "lyell_canyon")
	var inside := MapRoute.plan("tuolumne_meadows", a, b, "tuolumne_meadows")
	check(not inside.is_empty() and inside.points.size() > 2, "across Tuolumne Meadows the line follows its road and trails (%d points)" % (inside.points.size() if not inside.is_empty() else 0))
	check(MapRoute.summary(inside).contains("km"), "the summary reads distance and time (%s)" % MapRoute.summary(inside))
	check(MapRoute.plan("tuolumne_meadows", a, a + Vector2(0.0001, 0), "tuolumne_meadows").points.size() == 2, "a short way is drawn straight")

	TravelNet.settle(true)
	print("%d failure(s)" % failures)
	get_tree().quit(failures)
