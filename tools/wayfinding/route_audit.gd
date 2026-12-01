extends Node
## Audit: for every pair of outdoor areas, does following the Tracker's old
## greedy rule (the exit whose far side is nearest the goal in a straight
## line) get there, and how much longer than the travel graph's quickest way?
## Run: godot --headless --path . res://tools/wayfinding/route_audit.tscn


func _ready() -> void:
	var g := TravelNet.graph()
	var ids: Array = []
	for id: String in g:
		if not g[id].indoors and MapFog.region_lonlat(id) != Vector2.INF:
			ids.append(id)
	ids.sort()
	var pairs := 0
	var stuck := 0
	var long := 0
	var examples: Array = []
	for a: String in ids:
		for b: String in ids:
			if a == b:
				continue
			var best := TravelNet.route(a, b)
			if best.is_empty():
				continue
			pairs += 1
			var goal := MapFog.region_lonlat(b)
			var at := a
			var minutes := 0
			var seen := {}
			var ok := false
			for i in 40:
				if at == b:
					ok = true
					break
				if seen.has(at):
					break
				seen[at] = true
				var pick: Dictionary = {}
				var far := INF
				for way: Dictionary in TravelNet.ways_from(at):
					if way.mode == "shuttle" or way.mode == "drive" and false:
						continue
					if g.get(way.to, {}).get("indoors", false) and way.to != b:
						continue
					var lands := MapFog.region_lonlat(way.to)
					if lands == Vector2.INF:
						continue
					var d := 0.0 if way.to == b else Wayfinding.meters_between(lands, goal).length()
					if d < far:
						far = d
						pick = way
				if pick.is_empty():
					break
				minutes += int(pick.minutes)
				at = pick.to
			if not ok:
				stuck += 1
				if examples.size() < 25:
					examples.append("%s -> %s loops (best %d min via %s)" % [a, b, best.minutes, best.via])
			elif minutes > best.minutes * 1.5 + 10:
				long += 1
	print("areas %d, reachable pairs %d, greedy never arrives %d (%.0f%%), arrives >1.5x slower %d" % [ids.size(), pairs, stuck, 100.0 * stuck / maxi(pairs, 1), long])
	for line in examples:
		print("  ", line)
	get_tree().quit()
