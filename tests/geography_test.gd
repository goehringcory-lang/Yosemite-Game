extends Node
## Checks that the park's areas join up the way the real park does: trips by
## road take about what the NPS driving table says (nps.gov/yose/planyourvisit/
## driving.htm, "More Driving Times", from Yosemite Valley), both ways; the
## road table (data/park/roads.json) names real areas and spawn points; drives
## from a stop along a road are priced from there (Badger Pass is 20 miles
## from the Valley, not Glacier Point's 30, and Hetch Hetchy's kiosk doesn't
## reach El Portal in half an hour); the Tioga Road can be driven east from
## White Wolf; each stretch keeps its own closure (winter shuts the Tioga Road
## east of Crane Flat and the Glacier Point Road beyond Badger Pass, but not
## Big Oak Flat Road or the road up to the ski area); and every walk, trail
## and road between two areas has a way back.
## Run: godot --headless --path . res://tests/geography_test.tscn
## Exit code is the number of failed checks.

## Region -> [minutes, miles] from Yosemite Valley in the NPS table.
const NPS_FROM_VALLEY := {
	"tunnel_view": [15, 8.0],
	"big_oak_flat_junction": [10, 6.0],
	"el_portal": [30, 14.0],
	"crane_flat": [30, 16.0],
	"hetch_hetchy": [75, 38.0],
	"white_wolf": [60, 31.0],
	"tenaya_lake": [75, 47.0],
	"tuolumne_meadows": [90, 55.0],
	"tioga_pass": [105, 62.0],
	"badger_pass": [45, 20.0],
	"glacier_point": [60, 30.0],
	"wawona": [45, 27.0],
	"mariposa_grove": [75, 37.0],
}

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	Park.open_world = true
	# drive times are the summer ones: the Tioga Road is shut by snow the
	# rest of the year, open world or not
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 10
	TravelNet.clear()
	_check_nps_table()
	_check_road_table()
	_check_from_road_stops()
	_check_closures()
	_check_ways_back()
	get_tree().quit(failures)


func _check_nps_table() -> void:
	for id: String in NPS_FROM_VALLEY:
		var nps: Array = NPS_FROM_VALLEY[id]
		for pair in [["yosemite_village", id], [id, "yosemite_village"]]:
			var trip := TravelNet.route(pair[0], pair[1])
			var minutes := int(trip.get("minutes", -1))
			var miles := float(trip.get("miles", -1.0))
			var close_in_time := absf(minutes - nps[0]) <= maxf(15.0, nps[0] * 0.3)
			var close_in_miles := miles <= 0.0 or absf(miles - nps[1]) <= maxf(3.0, nps[1] * 0.2)
			check(not trip.is_empty() and close_in_time and close_in_miles,
					"%s to %s: %d min, %s mi (NPS: %d min, %s mi, by %s)" % [pair[0], pair[1], minutes, str(miles), nps[0], str(nps[1]), trip.get("via", "")])


func _check_road_table() -> void:
	check(Park.roads.size() >= 12 and Park.road_nodes.size() >= 12, "the road table is read (%d stretches)" % Park.roads.size())
	var bad: PackedStringArray = []
	for road: Dictionary in Park.roads:
		for end in [["a", "spawn_a"], ["b", "spawn_b"]]:
			var id: String = road[end[0]]
			var spawn: String = road[end[1]]
			if not Park.road_nodes.has(id):
				bad.append("%s (no node)" % id)
				continue
			if id == "chinquapin":
				continue
			if not TravelNet.has_region(id):
				bad.append("%s (no area)" % id)
				continue
			var region: Region = load("res://scenes/regions/%s.tscn" % id).instantiate()
			if region.get_spawn(spawn) == null:
				bad.append("%s/%s" % [id, spawn])
			region.free()
	check(bad.is_empty(), "every stretch of road ends at a real area and spawn point%s" % (": not " + ", ".join(bad) if not bad.is_empty() else ""))


func _check_from_road_stops() -> void:
	var badger := _legs("badger_pass", "glacier_point")
	check(badger.has("yosemite_valley") and badger.yosemite_valley.open and absf(badger.yosemite_valley.miles - 20.0) <= 3.0,
			"Badger Pass drives to the Valley by the Wawona Road, 20 miles (%s)" % str(badger.get("yosemite_valley", {}).get("miles", "none")))
	check(badger.has("glacier_point") and badger.glacier_point.miles <= 12.0,
			"and on up the road to Glacier Point, its own hub (%s mi)" % str(badger.get("glacier_point", {}).get("miles", "none")))
	var hetch := _legs("hetch_hetchy", "yosemite_valley")
	check(hetch.has("yosemite_valley") and hetch.yosemite_valley.minutes >= 60,
			"Hetch Hetchy's kiosk drives to the Valley (%s min)" % str(hetch.get("yosemite_valley", {}).get("minutes", "none")))
	check(hetch.has("el_portal") and hetch.el_portal.minutes >= 60,
			"and El Portal is no half hour away from it (%s min)" % str(hetch.get("el_portal", {}).get("minutes", "none")))
	var village := _legs("yosemite_village", "yosemite_valley")
	check(not village.has("yosemite_valley") and village.tuolumne_meadows.minutes == 90,
			"the Village's kiosk keeps the hub's own drives")
	var east := TravelNet.route("white_wolf", "tenaya_lake")
	check(not east.is_empty() and east.minutes <= 40 and "Tioga Road" in str(east.via),
			"White Wolf drives east on the Tioga Road to Tenaya Lake (%d min by %s)" % [east.get("minutes", -1), east.get("via", "")])
	var back := TravelNet.route("el_portal", "big_oak_flat_junction")
	check(not back.is_empty() and back.steps.size() == 1 and back.steps[0].spawn == "west",
			"El Portal Road leads back up to the junction it came down to")


func _check_closures() -> void:
	Park.open_world = false
	var season := GameClock.season
	var unlocked := Park.unlocked_hubs.duplicate()
	Park.unlocked_hubs = {"glacier_point": true, "tuolumne_meadows": true}
	GameClock.season = GameClock.Season.WINTER
	var winter := TravelNet.route("white_wolf", "tenaya_lake")
	check(not winter.steps.any(func(step: Dictionary) -> bool: return step.mode == "drive") if not winter.is_empty() else true,
			"in winter the Tioga Road is shut east of White Wolf (only a long hike: %s)" % winter.get("via", "none"))
	check(not TravelNet.route("yosemite_village", "crane_flat").is_empty(), "but Big Oak Flat Road up to Crane Flat stays open")
	var badger := TravelNet.route("yosemite_village", "badger_pass")
	check(not badger.is_empty() and badger.minutes <= 60, "and the Glacier Point Road is plowed to Badger Pass (%d min)" % badger.get("minutes", -1))
	var legs := _legs("badger_pass", "glacier_point")
	check(not legs.has("glacier_point") and legs.yosemite_valley.open, "but not beyond it: Badger Pass can't drive on to Glacier Point")
	GameClock.season = season
	Park.unlocked_hubs = unlocked
	Park.open_world = true


func _check_ways_back() -> void:
	var g := TravelNet.graph()
	var one_way: PackedStringArray = []
	for id: String in g:
		if g[id].indoors:
			continue
		for way: Dictionary in TravelNet.ways_from(id):
			if way.mode not in ["walk", "trail", "road"] or g.get(way.to, {}).get("indoors", true):
				continue
			if not TravelNet.ways_from(way.to).any(func(w: Dictionary) -> bool: return w.to == id):
				one_way.append("%s -> %s" % [id, way.to])
	check(one_way.is_empty(), "every walk, trail and road between areas goes both ways%s" % (": not " + ", ".join(one_way) if not one_way.is_empty() else ""))


func _legs(region_id: String, hub_id: String) -> Dictionary:
	var out := {}
	for leg in Park.legs_from_region(region_id, hub_id):
		out[leg.to] = leg
	return out
