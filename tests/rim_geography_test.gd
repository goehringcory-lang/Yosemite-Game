extends Node
## The Valley's rims and the country south of it (the north rim from the
## Yosemite Falls Trail to North Dome and Snow Creek, the Four Mile Trail,
## Glacier Point and its rim, Glacier Point Road, Ostrander Lake, the
## Panorama Trail, Little Yosemite Valley and Half Dome, Wawona and the
## Mariposa Grove) are laid out the way the real ones are, checked against
## NPS maps, trail and driving descriptions:
## - every way out of each area leaves on the side it really goes (the
##   bearing the map draws it at, read through GeoPins where an area is drawn
##   out of true, against the real bearing to where it leads), within
##   LIMIT degrees, but for the few listed in BENT with the reason;
## - Glacier Point Road through Bridalveil Creek meets things in the real
##   order going east from Badger Pass: the McGurk Meadow trail north toward
##   Dewey Point, the campground south of the road, the Ostrander Lake trail
##   heading south, the Mono Meadow trail on east to Illilouette Creek;
## - in Little Yosemite Valley the John Muir Trail climbs north from the
##   campground in the valley's western half, and the Half Dome, Clouds Rest and
##   Sunrise Creek trails all leave from it (only the Merced River trail goes
##   on east), with the Half Dome junction the westmost;
## - the Ledge Trail, closed since the 1960s, has a sign at each end and no
##   way through.
## tools/geo/compass_audit.tscn prints the bearing table this checks.
## Run: godot --headless --path . res://tests/rim_geography_test.tscn
## Exit code is the number of failed checks.

const AREAS := ["yosemite_falls_trail", "yosemite_point", "eagle_peak", "north_dome", "snow_creek",
	"four_mile_trailhead", "union_point", "glacier_point", "taft_point", "dewey_point", "illilouette",
	"bridalveil_creek", "badger_pass", "ostrander_lake", "little_yosemite_valley", "half_dome",
	"wawona", "mariposa_grove"]
const LIMIT := 75.0
## "area/Exit": why the way out is drawn more than LIMIT off its target.
const BENT := {
	"yosemite_falls_trail/CampFourTrail": "the trail's foot is Camp 4, straight down the map; the Village scene's trailhead spot reads north-east of the trail's middle",
	"four_mile_trailhead/FourMileTrail": "the Four Mile Trail climbs straight up the south wall in switchbacks before it traverses east to Union Point",
	"illilouette/MistTrailDown": "the way to Happy Isles goes east first, to the top of Nevada Fall, then down the Mist Trail",
	"half_dome/CablesUp": "the cables climb the dome within its own area",
	"half_dome/CablesDown": "the cables climb the dome within its own area",
	"wawona/WawonaRoadSouth": "Highway 41 leaves Wawona south for the South Entrance; the grove road turns east from there",
	"wawona/MariposaGroveTrail": "the trail leaves from the hotel at the south end of Wawona and climbs east to the grove",
}

var failures := 0
var _cache := {}


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	_check_bearings()
	_check_glacier_point_road()
	_check_little_yosemite()
	_check_ledge_trail()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _region(id: String) -> Region:
	if not _cache.has(id):
		var path := "res://scenes/regions/%s.tscn" % id
		var region: Region = null
		if ResourceLoader.exists(path):
			region = (load(path) as PackedScene).instantiate()
			add_child(region)
			StoryContent.attach(region)
		_cache[id] = region
	return _cache[id]


func _where(region: Region, at: Vector2) -> Vector2:
	return Wayfinding.lonlat_of(region, at)


func _bearing(from: Vector2, to: Vector2) -> float:
	var v := Wayfinding.meters_between(from, to)
	return fposmod(rad_to_deg(atan2(v.x, -v.y)), 360.0)


func _ways_out(region: Region) -> Array:
	var nodes: Array = region.find_children("*", "RegionExit", true, false)
	nodes.append_array(region.find_children("*", "RegionDoor", true, false))
	return nodes


func _check_bearings() -> void:
	var bad: PackedStringArray = []
	var count := 0
	for id: String in AREAS:
		var region := _region(id)
		if region == null:
			bad.append("%s (no area)" % id)
			continue
		var here := _where(region, region.get_bounds().get_center())
		for node: Node2D in _ways_out(region):
			var to: String = node.target_region
			var spawn: String = node.target_spawn
			if node is RegionExit and to == "" and node.stop_region != "":
				to = node.stop_region
				spawn = node.stop_spawn
			var target := _region(to) if to != "" else null
			if target == null or target.indoors:
				continue
			var spot: Marker2D = target.get_spawn(spawn)
			var there := _where(target, spot.position if spot else target.get_bounds().get_center())
			var drawn := _bearing(here, _where(region, node.global_position))
			var real := _bearing(here, there)
			var gap := absf(wrapf(drawn - real, -180.0, 180.0))
			count += 1
			if gap > LIMIT and not BENT.has("%s/%s" % [id, node.name]):
				bad.append("%s/%s -> %s drawn %d, really %d" % [id, node.name, to, int(drawn), int(real)])
	check(count >= 50 and bad.is_empty(), "%d ways out of the rim areas leave on the side they really go%s"
			% [count, (": not " + "; ".join(bad)) if not bad.is_empty() else ""])


func _check_glacier_point_road() -> void:
	var r := _region("bridalveil_creek")
	var mcgurk := _where(r, r.get_spawn("mcgurk_meadow").position)
	var camp := _where(r, r.get_spawn("campground").position)
	var ostrander_door: Node2D = r.find_child("OstranderLakeTrail", true, false)
	var mono_door: Node2D = r.find_child("MonoMeadowTrail", true, false)
	var dewey: Node2D = r.find_child("McGurkMeadowTrail", true, false)
	var ostrander := _where(r, r.get_spawn("ostrander_trailhead").position)
	var mono := _where(r, mono_door.position)
	check(mcgurk.x < ostrander.x and camp.x < ostrander.x and ostrander.x < mono.x,
			"going east on Glacier Point Road: McGurk Meadow and the campground, then the Ostrander Lake trail, then Mono Meadow")
	check(absf(mcgurk.x - camp.x) < 0.012, "the McGurk Meadow trailhead is nearly opposite the campground turn")
	check(camp.y < mcgurk.y, "the campground lies south of the road, the McGurk Meadow trail north")
	var lake := _where(_region("ostrander_lake"), _region("ostrander_lake").get_spawn("lake").position)
	var heading := _bearing(_where(r, ostrander_door.position), lake)
	check(_where(r, ostrander_door.position).y < _where(r, r.get_spawn("arrival").position).y and heading > 100.0 and heading < 200.0,
			"the Ostrander Lake trail heads south from the road (lake bears %d)" % int(heading))
	check(_bearing(_where(r, r.get_bounds().get_center()), _where(r, dewey.position)) > 250.0, "the McGurk Meadow trail leaves west for Dewey Point")
	check(r.get_bounds().end.x - mono_door.position.x < 96.0, "and the Mono Meadow trail leaves the east side for Illilouette Creek")


func _check_little_yosemite() -> void:
	var r := _region("little_yosemite_valley")
	var camp := r.get_spawn("camp").position
	var north := ["HalfDomeTrail", "SunriseTrailUp", "JMTSunriseCreek", "SunriseCreekTrail"]
	var far: PackedStringArray = []
	var xs := {}
	for name: String in north:
		var door: Node2D = r.find_child(name, true, false)
		if door == null:
			far.append(name + " (missing)")
			continue
		xs[name] = door.position.x
		if absf(door.position.x - camp.x) > 256.0 or door.position.y > camp.y - 192.0:
			far.append(name)
	check(far.is_empty(), "the Half Dome, Clouds Rest and Sunrise Creek trails leave north from the campground (%s)" % ", ".join(far))
	check(xs.get("HalfDomeTrail", INF) < xs.get("SunriseTrailUp", -INF) and xs.get("SunriseTrailUp", INF) < xs.get("JMTSunriseCreek", -INF),
			"west to east: the Half Dome junction, then Clouds Rest, then on up Sunrise Creek")
	check(camp.x <= r.get_bounds().get_center().x + 64.0, "the campground is in the valley's western half, not up the canyon")
	var merced: Node2D = r.find_child("MercedLakeTrail", true, false)
	check(merced != null and r.get_bounds().end.x - merced.position.x < 128.0, "only the Merced River trail goes on east")
	var half_dome := r.find_child("HalfDome", true, false) as Node2D
	var liberty := r.find_child("LibertyCap", true, false) as Node2D
	check(half_dome.position.x < liberty.position.x and liberty.position.x < camp.x,
			"Half Dome rises north-west, behind Liberty Cap, west of the campground")


func _check_ledge_trail() -> void:
	for pair in [["glacier_point", "curry_village"], ["curry_village", "glacier_point"]]:
		var r := _region(pair[0])
		var through := _ways_out(r).filter(func(n: Node) -> bool: return n.get("target_region") == pair[1])
		var sign := r.find_child("LedgeTrailSign", true, false)
		check(through.is_empty() and sign != null and str(sign.get("text")).contains("closed"),
				"%s: the Ledge Trail is closed, with a sign that says so" % pair[0])
