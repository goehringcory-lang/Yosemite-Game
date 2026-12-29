extends Node
## Checks the park's travel network (TravelNet) as a whole, through the year:
##  - on every sampled date, open world or gated, every outdoor area has a way
##    home, so no closure strands the player (the snow that shuts the Tioga
##    Road keeps people out of the high country, never in:
##    HighCountry.snow_lets_out);
##  - in summer every outdoor area can be reached from your cabin, and what
##    winter shuts is high country only;
##  - every way lands on a spot its area has;
##  - every walk, door, trail and road has a way back, story locks aside;
##  - drives go at road speeds and trails at walking ones;
##  - every Valley shuttle stop has its stop and spot;
##  - a trailhead the season shuts says why in the trip planner.
## Run: godot --headless --path . res://tests/travel_network_test.tscn
## Exit code is the number of failed checks.

const HOME := "lamon_homestead"
## [name, season, day]: the year's turns (the Tioga Road opens Summer 1 and
## shuts after Fall 23; the gated trails open in Spring).
const DATES := [["Spring 1", 0, 1], ["Summer 1", 1, 1], ["Summer 14", 1, 14], ["Fall 23", 2, 23], ["Fall 24", 2, 24], ["Winter 10", 3, 10]]
## One-way links that are meant: the gap behind the Ahwahnee stays stacked
## shut until Clark sends you in (RegionDoor.needs_quest), but the cave
## lets you walk back out.
const ONE_WAY_OK := ["guardian_cave>the_ahwahnee"]

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://travel_network_test_save.json"
	SaveManager.delete_save()
	TravelNet.clear()
	var g := TravelNet.graph()
	var outdoors: PackedStringArray = []
	for id: String in g:
		if not g[id].indoors:
			outdoors.append(id)
	check(outdoors.size() >= 60, "the graph reads every outdoor area (%d)" % outdoors.size())

	_check_seasons(outdoors)
	_set_date(1, 14)
	Park.open_world = true
	_check_spots(g)
	_check_two_way(g)
	_check_speeds(g)
	_check_shuttle(g)
	_check_closed_trailheads()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _set_date(season: int, day: int) -> void:
	GameClock.season = season as GameClock.Season
	GameClock.day = day


func _check_seasons(outdoors: PackedStringArray) -> void:
	for open_world in [true, false]:
		Park.open_world = open_world
		for date: Array in DATES:
			_set_date(date[1], date[2])
			var reach := _reach(HOME, false)
			var back := _reach(HOME, true)
			var stuck: PackedStringArray = []
			var cut: PackedStringArray = []
			for id in outdoors:
				if not back.has(id):
					stuck.append(id)
				if not reach.has(id) and id != HOME:
					cut.append(id)
			var mode := "open world" if open_world else "gated"
			check(stuck.is_empty(), "%s, %s: every outdoor area has a way home%s" % [date[0], mode, (": not " + ", ".join(stuck)) if not stuck.is_empty() else ""])
			if open_world and Park.is_open("tioga_road"):
				check(cut.is_empty(), "%s, %s: every outdoor area can be reached%s" % [date[0], mode, (": not " + ", ".join(cut)) if not cut.is_empty() else ""])
			elif open_world:
				var low: PackedStringArray = []
				for id in cut:
					# (Pate Valley is low, but the only ways there come down from the high country)
					if not HighCountry.is_high(id) and id != "pate_valley":
						low.append(id)
				check(low.is_empty(), "%s, %s: the snow shuts only high country (%d areas shut%s)" % [date[0], mode, cut.size(), (": not " + ", ".join(low)) if not low.is_empty() else ""])
	Park.open_world = true

	# the ways the snow leaves open are the ways down
	_set_date(3, 10)
	check(HighCountry.snow_lets_out("ten_lakes", "white_wolf") and HighCountry.snow_lets_out("gaylor_lakes", "tioga_pass"),
			"in winter the trails down from the backcountry to the Tioga Road still go")
	check(HighCountry.snow_lets_out("clouds_rest", "little_yosemite_valley") and HighCountry.snow_lets_out("white_wolf", "crane_flat"),
			"...and so do the ways down out of the high country")
	check(not HighCountry.snow_lets_out("white_wolf", "yosemite_creek") and not HighCountry.snow_lets_out("tioga_pass", "gaylor_lakes")
			and not HighCountry.snow_lets_out("yosemite_creek", "ten_lakes") and not HighCountry.snow_lets_out("crane_flat", "white_wolf"),
			"...but not along the shut road, or up from it into the backcountry")
	var down := TravelNet.route("ten_lakes", HOME)
	check(not down.is_empty() and down.minutes < 6 * 60, "caught at Ten Lakes by the first snow, you can get home the same day (%s min, by %s)" % [str(down.get("minutes", "no way")), down.get("via", "")])
	var drive := TravelNet.route("tuolumne_meadows", HOME)
	check(not drive.is_empty() and drive.minutes < 3 * 60, "...and from Tuolumne Meadows you can drive down (%s min)" % str(drive.get("minutes", "no way")))
	var up := TravelNet.route(HOME, "ten_lakes")
	check(up.is_empty(), "but there's no way up to Ten Lakes in winter")
	_check_skis()
	_set_date(1, 14)


## Nic Fiore's cross-country skis open all of it, by the trails and the shut
## road (SkiTouring); Marit's telemark skis don't.
func _check_skis() -> void:
	var high: Array = HighCountry.REGIONS
	var on_foot := _reach(HOME, false)
	check(high.all(func(id: String) -> bool: return not on_foot.has(id)), "in winter nobody walks into the high country")
	Gear.add("skis")
	check(not SkiTouring.can_ski(), "the lift skis don't change that")
	Gear.add(SkiTouring.SKIS)
	check(SkiTouring.can_ski() and not Park.is_open("tioga_road"), "with cross-country skis, and the road still shut...")
	for date: Array in [[3, 4], [3, 20], [0, 3], [0, 26]]:
		_set_date(date[0], date[1])
		var reach := _reach(HOME, false)
		var back := _reach(HOME, true)
		var missed := high.filter(func(id: String) -> bool: return not reach.has(id) or not back.has(id))
		check(missed.is_empty(), "...every high country area can be skied to and home from (season %d, day %d)%s" % [date[0], date[1], (": not " + ", ".join(missed)) if missed else ""])
	_set_date(3, 10)
	var road: Array = TravelNet.ways_from("crane_flat").filter(func(way: Dictionary) -> bool: return way.to == "white_wolf")
	check(road.size() == 1 and road[0].mode == "trail" and road[0].minutes > 240, "the road from Crane Flat is a day's ski, not a drive (%s min)" % (str(road[0].minutes) if road else "none"))
	var trip := TravelNet.route(HOME, "tuolumne_meadows")
	check(not trip.is_empty() and trip.minutes < 14 * 60, "Tuolumne Meadows is a long day on skis (%s min, by %s)" % [str(trip.get("minutes", "no way")), trip.get("via", "")])
	Gear.unpack(SkiTouring.SKIS)
	check(not SkiTouring.can_ski() and SkiTouring.hint().contains("rack"), "left on the rack at camp they're no use, and the closed trail says so")
	Gear.start_new_game()
	check(SkiTouring.hint().contains("Nic Fiore"), "without any, a closed trail says who to ask")


## Every area reachable from (or, with [param inbound], that reaches)
## [param start] by the ways open now.
func _reach(start: String, inbound: bool) -> Dictionary:
	var g := TravelNet.graph()
	var edges := {}
	for id: String in g:
		for way in TravelNet.ways_from(id):
			var a: String = way.to if inbound else id
			var b: String = id if inbound else way.to
			if not edges.has(a):
				edges[a] = []
			edges[a].append(b)
	var seen := {start: true}
	var queue := [start]
	while not queue.is_empty():
		var at: String = queue.pop_back()
		for next: String in edges.get(at, []):
			if not seen.has(next):
				seen[next] = true
				queue.append(next)
	return seen


func _check_spots(g: Dictionary) -> void:
	var spots := _spots(g)
	var missing: PackedStringArray = []
	var count := 0
	for id: String in g:
		for way in TravelNet.ways_from(id):
			var spawn: String = way.spawn if way.spawn != "" else "arrival"
			count += 1
			if not spots.get(way.to, {}).has(spawn):
				missing.append("%s>%s/%s" % [id, way.to, spawn])
	for road: Dictionary in Park.roads:
		for end in [["a", "spawn_a"], ["b", "spawn_b"]]:
			var region: String = road[end[0]]
			if g.has(region) and not spots.get(region, {}).has(str(road[end[1]])):
				missing.append("road %s/%s" % [region, road[end[1]]])
	for point in Trailheads.all():
		if not spots.get(point.region, {}).has(point.spawn):
			missing.append("trailhead %s/%s" % [point.region, point.spawn])
	check(count > 300, "checked %d ways" % count)
	check(missing.is_empty(), "every way, road stretch and trailhead lands on a spot its area has%s" % ((": not " + ", ".join(missing)) if not missing.is_empty() else ""))


func _check_two_way(g: Dictionary) -> void:
	var one_way: PackedStringArray = []
	for id: String in g:
		for way in TravelNet.ways_from(id):
			if not way.mode in ["walk", "door", "trail", "road"]:
				continue
			var back := false
			for w in TravelNet.ways_from(way.to):
				back = back or w.to == id
			if not back and not ("%s>%s" % [id, way.to]) in ONE_WAY_OK:
				one_way.append("%s>%s (%s)" % [id, way.to, way.label])
	check(one_way.is_empty(), "every walk, door, trail and road has a way back%s" % ((": not " + ", ".join(one_way)) if not one_way.is_empty() else ""))


func _check_speeds(g: Dictionary) -> void:
	var odd: PackedStringArray = []
	for id: String in g:
		for way in TravelNet.ways_from(id):
			var miles := float(way.miles)
			var minutes := int(way.minutes)
			if minutes <= 0:
				odd.append("%s>%s no minutes" % [id, way.to])
				continue
			var mph := miles / (minutes / 60.0)
			if way.mode == "drive" and (miles <= 0.0 or mph < 8.0 or mph > 45.0):
				odd.append("%s>%s drive %.1f mi in %d min" % [id, way.to, miles, minutes])
			elif way.mode == "trail" and miles > 0.0 and (mph < 0.8 or mph > 3.5):
				odd.append("%s>%s trail %.1f mi in %d min" % [id, way.to, miles, minutes])
	check(odd.is_empty(), "drives go at road speeds (8-45 mph) and trails at walking ones%s" % ((": not " + ", ".join(odd)) if not odd.is_empty() else ""))


func _check_shuttle(g: Dictionary) -> void:
	var spots := _spots(g)
	var bad: PackedStringArray = []
	for stop: Dictionary in ShuttleStop.STOPS:
		var has_stop := false
		for way: Dictionary in g.get(stop.region, {}).get("ways", []):
			has_stop = has_stop or way.kind == "shuttle"
		if not has_stop or not spots.get(stop.region, {}).has(stop.spawn):
			bad.append(stop.name)
	check(bad.is_empty(), "every Valley shuttle stop has its stop and its spot%s" % ((": not " + ", ".join(bad)) if not bad.is_empty() else ""))
	var ride := TravelNet.route("happy_isles", "el_capitan_meadow")
	check(not ride.is_empty() and ride.steps.size() == 1 and ride.steps[0].mode == "shuttle" and ride.minutes == ShuttleStop.RIDE_MINUTES,
			"the shuttle runs from Happy Isles to El Capitan Meadow in one ride (%s)" % ride.get("via", ""))


func _check_closed_trailheads() -> void:
	_set_date(3, 10)
	var reason := Trailheads.closed_reason("ten_lakes")
	check(Trailheads.trip_to("ten_lakes", HOME).is_empty() and "Tioga Road" in reason,
			"in winter the Ten Lakes basin is shut, and says it's the Tioga Road (%s)" % reason)
	_set_date(1, 14)
	check(not Trailheads.trip_to("ten_lakes", HOME).is_empty(), "...and open again in summer")


## region id -> {spot name: true}: the spots Region.get_spawn can find, read
## from the area's scene and its story overlays as text.
func _spots(g: Dictionary) -> Dictionary:
	var out := {}
	for id: String in g:
		var names := {}
		var paths := ["res://scenes/regions/%s.tscn" % id]
		for dir: String in TravelNet.OVERLAY_DIRS:
			paths.append(dir + id + ".tscn")
		for path: String in paths:
			if not FileAccess.file_exists(path):
				continue
			var overlay := path.begins_with("res://scenes/story")
			for line in FileAccess.get_file_as_string(path).split("\n"):
				if not line.begins_with("[node "):
					continue
				var parent := _attr(line, "parent")
				var marker := "Marker2D" in line or "instance=" in line
				if parent in ["Markers", "Map/Spawns", "Spawns"] or (overlay and parent == "." and marker) or (parent == "Entities" and "Marker2D" in line):
					names[_attr(line, "name")] = true
		out[id] = names
	return out


func _attr(line: String, attr: String) -> String:
	var start := line.find(" %s=\"" % attr)
	if start < 0:
		return ""
	start += attr.length() + 3
	return line.substr(start, line.find("\"", start) - start)
