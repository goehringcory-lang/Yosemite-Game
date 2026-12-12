extends Node
## Audits the whole travel network (TravelNet) through the year: areas you
## can't reach or can't leave for home, ways onto a spot that isn't there,
## one-way links, odd trip times, shuttle stops and trailheads.
## Prints one line per finding.
## Run: godot --headless --path . res://tools/travel/travel_audit.tscn

const DATES := [
	["spring 1", 0, 1], ["spring 22", 0, 22], ["summer 1", 1, 1], ["summer 14", 1, 14],
	["fall 23", 2, 23], ["fall 24", 2, 24], ["winter 10", 3, 10],
]


func _ready() -> void:
	TravelNet.clear()
	var g := TravelNet.graph()
	var spots := _spots(g)
	for open_world in [true, false]:
		Park.open_world = open_world
		for date: Array in DATES:
			GameClock.season = date[1]
			GameClock.day = date[2]
			var cut: PackedStringArray = []
			var stuck: PackedStringArray = []
			var reach := _reach("lamon_homestead", false)
			var back := _reach("lamon_homestead", true)
			for id: String in g:
				if g[id].indoors:
					continue
				if not reach.has(id):
					cut.append(id)
				if not back.has(id):
					stuck.append(id)
			print("[%s ow=%s] unreachable %d: %s" % [date[0], open_world, cut.size(), ", ".join(cut)])
			print("[%s ow=%s] STRANDED (no way home) %d: %s" % [date[0], open_world, stuck.size(), ", ".join(stuck)])
	Park.open_world = true
	GameClock.season = 1
	GameClock.day = 14
	# every way lands on a spot that exists
	for id: String in g:
		for way in TravelNet.ways_from(id):
			var spawn: String = way.spawn if way.spawn != "" else "arrival"
			if not spots.get(way.to, {}).has(spawn):
				print("NO SPOT %s -> %s/%s (%s %s)" % [id, way.to, spawn, way.mode, way.label])
	# one-way links
	for id: String in g:
		for way in TravelNet.ways_from(id):
			if way.mode in ["walk", "door", "trail", "road"]:
				var back_way := false
				for w in TravelNet.ways_from(way.to):
					if w.to == id:
						back_way = true
				if not back_way:
					print("ONE-WAY %s -> %s (%s %s)" % [id, way.to, way.mode, way.label])
	# trip speeds
	for id: String in g:
		for way in TravelNet.ways_from(id):
			var miles := float(way.miles)
			if way.mode == "drive":
				if way.minutes <= 0 or miles <= 0.0:
					print("DRIVE NO NUMBERS %s -> %s %d min %.1f mi (%s)" % [id, way.to, way.minutes, miles, way.label])
				else:
					var mph: float = miles / (way.minutes / 60.0)
					if mph < 8.0 or mph > 45.0:
						print("DRIVE SPEED %s -> %s %d min %.1f mi = %.0f mph (%s)" % [id, way.to, way.minutes, miles, mph, way.label])
			if way.mode == "trail" and miles > 0.0:
				var mph: float = miles / (way.minutes / 60.0)
				if mph < 0.8 or mph > 3.5:
					print("TRAIL SPEED %s -> %s %d min %.1f mi = %.1f mph (%s)" % [id, way.to, way.minutes, miles, mph, way.label])
	# asymmetric timed pairs
	for id: String in g:
		for way in TravelNet.ways_from(id):
			if way.mode in ["trail", "road", "drive"]:
				for w in TravelNet.ways_from(way.to):
					if w.to == id and w.mode == way.mode and absi(int(w.minutes) - int(way.minutes)) > maxi(10, int(way.minutes) / 3):
						print("ASYM %s <-> %s %s %d vs %d min (%s / %s)" % [id, way.to, way.mode, way.minutes, w.minutes, way.label, w.label])
	# shuttle stops
	for stop: Dictionary in ShuttleStop.STOPS:
		if not spots.get(stop.region, {}).has(stop.spawn):
			print("SHUTTLE NO SPOT %s %s/%s" % [stop.name, stop.region, stop.spawn])
		var has_stop := false
		for way: Dictionary in g.get(stop.region, {}).get("ways", []):
			if way.kind == "shuttle":
				has_stop = true
		if not has_stop:
			print("SHUTTLE NO STOP NODE in %s for %s" % [stop.region, stop.name])
	# trailheads through the year
	for point in Trailheads.all():
		if not spots.get(point.region, {}).has(point.spawn):
			print("TRAILHEAD NO SPOT %s %s/%s" % [point.id, point.region, point.spawn])
		for date: Array in DATES:
			GameClock.season = date[1]
			GameClock.day = date[2]
			var trip := Trailheads.trip_to(point.id, "lamon_homestead")
			if trip.is_empty() or not trip.get("ok", true):
				print("TRAILHEAD %s [%s]: %s" % [point.id, date[0], str(trip).substr(0, 160)])
	get_tree().quit()


## Every area reachable from (or, with [param inbound], reaching) [param start].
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


## region id -> {spot name: true}: the spots Region.get_spawn can find.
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
