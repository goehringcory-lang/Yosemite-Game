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
## Since the 2026-12-05 park-map pass also: drives between the west end of
## the Valley and the Wawona Road go over Pohono Bridge, not round by the
## Village; hub drives keep the NPS Wawona time; areas pinned to real spots
## (data/park/geo_pins.json) put those spots where GNIS has them, and the
## park map's area pins and fast-travel points agree with the pins.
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

## Drives that don't touch the Village: [from, to, most miles, most minutes].
## Measured on the real roads (Pohono Bridge, Wawona Road, Big Oak Flat Road).
const WEST_END_DRIVES := [
	["tunnel_view", "el_portal", 13.0, 30],
	["badger_pass", "el_portal", 26.0, 55],
	["hetch_hetchy", "wawona", 60.0, 115],
	["hetch_hetchy", "glacier_point", 61.0, 125],
	["big_oak_flat_junction", "wawona", 25.0, 45],
]

## Real spots (GNIS via TopoQuest, Wikipedia) the park map must put within
## [param SPOT_REACH] meters: [region, pin name, lon, lat].
const REAL_SPOTS := [
	["tioga_pass", "Tioga Pass", -119.2579, 37.9110],
	["mcgee_lake", "McGee Lake", -119.4303, 37.9023],
	["grand_canyon_tuolumne", "Waterwheel Falls", -119.4588, 37.9269],
	["white_wolf", "White Wolf", -119.6502, 37.8694],
	["mariposa_grove", "Grizzly Giant", -119.6018, 37.5035],
	["mono_pass", "Mono Pass", -119.2135, 37.8552],
	["eagle_peak", "Eagle Peak", -119.6148, 37.7461],
]
const SPOT_REACH := 150.0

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
	_check_west_end()
	await _check_pins()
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
	# (the snow lets you drive down and out west, never on east: no drive
	# ends in the high country)
	check(not winter.steps.any(func(step: Dictionary) -> bool: return step.mode == "drive" and HighCountry.is_high(step.to)) if not winter.is_empty() else true,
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


func _check_west_end() -> void:
	var hub := Park.get_hub("wawona")
	check(hub != null and Park.best_leg("yosemite_valley", "wawona").get("minutes", -1) == 45,
			"the Valley to Wawona drive takes the NPS 45 minutes")
	for drive: Array in WEST_END_DRIVES:
		var trip := TravelNet.route(drive[0], drive[1])
		var miles := float(trip.get("miles", 999.0))
		var minutes := int(trip.get("minutes", 999))
		check(not trip.is_empty() and miles <= drive[2] and minutes <= drive[3],
				"%s to %s skips the Village: %.1f mi, %d min (at most %.0f mi, %d min) by %s" % [drive[0], drive[1], miles, minutes, drive[2], drive[3], trip.get("via", "")])


## Pinned areas: the named real spots sit where they really are, every pin
## reads back to its own pixel, the park map labels an area at the spot it's
## named for, and the fast-travel points in a pinned area carry the lonlat
## the pins give them (rerun tools/travel/place_trailheads.tscn after moving
## pins).
func _check_pins() -> void:
	for spot: Array in REAL_SPOTS:
		var pins: Array = _pins_of(spot[0])
		var found := pins.filter(func(p: Dictionary) -> bool: return p.name == spot[1])
		var real := Vector2(spot[2], spot[3])
		var off := INF if found.is_empty() else Wayfinding.meters_between(real, GeoPins.lonlat_of(spot[0], Vector2(found[0].at[0], found[0].at[1]))).length()
		check(off <= SPOT_REACH, "%s is drawn where it really is in %s (%.0f m off)" % [spot[1], spot[0], off])
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/park/geo_pins.json"))
	var listed := {}
	for r: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/park/regions.json")).regions:
		listed[r.id] = r
	var drift: PackedStringArray = []
	var label_off: PackedStringArray = []
	for id: String in data.regions:
		for pin: Dictionary in data.regions[id]:
			var at := Vector2(pin.at[0], pin.at[1])
			var back := GeoPins.local_of(id, GeoPins.lonlat_of(id, at))
			if back.distance_to(at) > 2.0:
				drift.append("%s/%s" % [id, pin.name])
		var region: Region = load("res://scenes/regions/%s.tscn" % id).instantiate()
		var named := GeoPins.named_spot(id, region.display_name)
		var want := named if named != Vector2.INF else Vector2.INF
		region.free()
		if want != Vector2.INF and listed.has(id):
			var at_map := Vector2(listed[id].lonlat[0], listed[id].lonlat[1])
			if Wayfinding.meters_between(want, at_map).length() > 50.0:
				label_off.append(id)
	check(drift.is_empty(), "every pinned spot reads back to its own pixel%s" % (": not " + ", ".join(drift) if not drift.is_empty() else ""))
	check(label_off.is_empty(), "the park map labels each area at the spot it's named for%s" % (": not " + ", ".join(label_off) if not label_off.is_empty() else ""))
	var stale: PackedStringArray = []
	for point: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/park/trailheads.json")).points:
		if not data.regions.has(point.region):
			continue
		var at := GeoPins.lonlat_of(point.region, Vector2(point.pos[0], point.pos[1]))
		if Wayfinding.meters_between(at, Vector2(point.lonlat[0], point.lonlat[1])).length() > 25.0:
			stale.append(point.id)
	check(stale.is_empty(), "fast-travel points in pinned areas sit where the pins put them%s" % (": rerun place_trailheads for " + ", ".join(stale) if not stale.is_empty() else ""))
	await get_tree().process_frame


func _pins_of(region_id: String) -> Array:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/park/geo_pins.json"))
	return data.regions.get(region_id, [])
