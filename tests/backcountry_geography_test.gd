extends Node
## Checks the High Sierra backcountry areas are laid out like the real
## country (USGS topo, NPS wilderness maps, trail logs), so a map edit can't
## quietly turn a camp round or send a trail out the wrong side:
##  - each area's geo_anchor is near the real place it shows;
##  - each way out of an area (a seam on an edge, or a trail post) leaves
##    toward the real neighbour, within a believable angle;
##  - named features inside each map sit the right way from each other
##    (a peak west of a lake, a dome north of the river, falls in order
##    downstream).
## Maps are north-up: x grows east, y grows south. docs/TRAIL_NETWORK.md
## lists the sources.
## Run: godot --headless --path . res://tests/backcountry_geography_test.tscn
## Exit code is the number of failed checks.

## Real coordinates [lat, lon] of the place each area is built around.
## Wilderness sections (long maps between camps) have no single place and
## aren't checked here.
const REAL := {
	"glen_aulin": [37.9105, -119.4166], # Glen Aulin High Sierra Camp
	"may_lake": [37.8447, -119.4917], # May Lake High Sierra Camp
	"sunrise_camp": [37.7942, -119.4335], # Sunrise High Sierra Camp
	"merced_lake": [37.7385, -119.4054], # Merced Lake High Sierra Camp
	"vogelsang": [37.7963, -119.3464], # Vogelsang High Sierra Camp
	"cathedral_lakes": [37.8400, -119.4195], # between the two lakes
	"clouds_rest": [37.7676, -119.4897], # the summit
	"donohue_pass": [37.7605, -119.2486], # the pass
	"pate_valley": [37.9320, -119.5870], # the valley floor by the bridges
	"grand_canyon_tuolumne": [37.9300, -119.4700], # Waterwheel Falls reach
}
## How far a geo_anchor may sit from its real place, in miles.
const ANCHOR_MILES := 1.6

## The areas whose ways out are checked.
const AREAS := [
	"glen_aulin", "mcgee_lake", "may_lake", "sunrise_camp", "sunrise_lakes", "upper_long_meadow",
	"cathedral_lakes", "clouds_rest", "echo_creek", "merced_lake", "merced_river",
	"fletcher_creek", "vogelsang", "lyell_canyon", "donohue_pass",
	"grand_canyon_tuolumne", "pate_valley",
]
## Where the real trail leaves for a neighbour, as a compass bearing from
## the area, where the straight line between the two areas' anchors would
## mislead (a long section, or a trail that leaves one way and bends).
## Otherwise the bearing between the two geo_anchors is used. A trail post
## is keyed "area>neighbour:NodeName".
const TRAIL_BEARING := {
	# The Merced Lake trail leaves the JMT in Long Meadow and heads east over
	# the ridge into the Cathedral Fork before it turns south.
	"sunrise_camp>echo_creek": 80.0,
	# ...and comes into Echo Creek's head from the west.
	"echo_creek>sunrise_camp": 290.0,
	# Tuolumne's Cathedral Lakes trailhead is at the meadows' west end; the
	# JMT comes up to the lakes from the north-north-east.
	"cathedral_lakes>tuolumne_meadows": 20.0,
	# The last stretch to May Lake runs south-west from Raisin Lake.
	"mcgee_lake>may_lake": 215.0,
	# The Lewis Creek trail leaves Fletcher Creek eastward up Lewis Creek,
	# for Vogelsang Pass.
	"fletcher_creek>vogelsang:LewisCreekTrail": 70.0,
}
## How far a way out may point from the real bearing, in degrees.
const EXIT_SLACK := 60.0

## Ways out still to be put right in another change; reported, not failed.
const PENDING := {
}

## Features inside a map: [area, from node, to node, real bearing, slack].
const FEATURES := [
	# Glen Aulin: the river comes down Tuolumne Falls to White Cascade, and
	# the camp is on its north bank.
	["glen_aulin", "Places/TuolumneFalls", "Places/WhiteCascade", 305.0, 45.0],
	["glen_aulin", "Places/WhiteCascade", "Places/GlenAulinHighSierraCamp", 0.0, 45.0],
	# Cathedral Lakes: the upper lake sits south-east of the lower one, up
	# the JMT toward Cathedral Pass.
	["cathedral_lakes", "Places/LowerCathedralLake", "Places/UpperCathedralLake", 145.0, 40.0],
	# McGee Lake: the trail runs south-west to Raisin Lake; Polly Dome Lakes
	# are east of the Murphy Creek junction, Tuolumne Peak west of the trail.
	["mcgee_lake", "Places/McGeeLake", "Places/RaisinLake", 215.0, 45.0],
	["mcgee_lake", "Markers/murphy_junction", "Places/PollyDomeLakes", 140.0, 50.0],
	["mcgee_lake", "Markers/ten_lakes_junction", "Entities/TuolumnePeak", 250.0, 50.0],
	# May Lake: Mount Hoffmann rises due west across the lake; the camp is
	# on the east shore.
	["may_lake", "Places/MayLake", "Places/MountHoffmann", 270.0, 40.0],
	["may_lake", "Places/MayLake", "Places/MayLakeHighSierraCamp", 90.0, 45.0],
	# Upper Long Meadow: Cathedral Pass at the head, Tresidder Peak and
	# Columbia Finger west of the JMT, Echo Peaks and Echo Lake east.
	["upper_long_meadow", "Places/LongMeadow", "Places/CathedralPass", 0.0, 30.0],
	["upper_long_meadow", "Places/CathedralPass", "Places/TresidderPeak", 245.0, 45.0],
	["upper_long_meadow", "Places/CathedralPass", "Places/EchoPeaks", 70.0, 45.0],
	["upper_long_meadow", "Places/UpperLongMeadow", "Places/ColumbiaFinger", 270.0, 45.0],
	# Sunrise: Long Meadow runs north from the camp.
	["sunrise_camp", "Places/SunriseHighSierraCamp", "Places/LongMeadow", 15.0, 45.0],
	# Clouds Rest: the summit south-west of the Sunrise Lakes junction, Tenaya
	# Canyon under its north face.
	["clouds_rest", "Places/SunriseLakesJunction", "Places/CloudsRest", 210.0, 40.0],
	# Sunrise Lakes: the lakes climb east, the first lowest and furthest west,
	# and Sunrise Mountain stands over their north slopes.
	["sunrise_lakes", "Places/FirstSunriseLake", "Places/ThirdSunriseLake", 90.0, 45.0],
	["sunrise_lakes", "Places/TheSaddle", "Places/FirstSunriseLake", 60.0, 50.0],
	["sunrise_lakes", "Places/SecondSunriseLake", "Places/SunriseMountain", 20.0, 50.0],
	["clouds_rest", "Places/CloudsRest", "Places/TenayaCanyon", 340.0, 45.0],
	# Echo Creek runs south to Echo Valley; Bunnell Point stands across the
	# Merced to the west-south-west.
	["echo_creek", "Places/CathedralFork", "Places/EchoValley", 180.0, 30.0],
	["echo_creek", "Places/EchoValley", "Entities/BunnellPoint", 250.0, 50.0],
	# Merced River: Moraine Dome on the north wall at Little Yosemite Valley's
	# head, west of Lost Valley and the cascade (37.743 N, 119.490 W).
	["merced_river", "Places/LostValley", "Entities/MoraineDome", 285.0, 50.0],
	["merced_river", "Places/LostValley", "Places/BunnellCascade", 80.0, 40.0],
	# Merced Lake: the camp east of the lake, up the river from it.
	["merced_lake", "Places/MercedLake", "Places/MercedLakeHighSierraCamp", 85.0, 40.0],
	# Fletcher Creek: Emeric Lake west of the creek, Babcock Lake south of it.
	["fletcher_creek", "Places/FletcherCreek", "Places/EmericLake", 285.0, 45.0],
	["fletcher_creek", "Places/EmericLake", "Places/BabcockLake", 195.0, 40.0],
	# Vogelsang: Tuolumne Pass north of the camp, Fletcher Lake east,
	# Vogelsang Lake and Pass south.
	["vogelsang", "Places/VogelsangHighSierraCamp", "Places/TuolumnePass", 10.0, 45.0],
	["vogelsang", "Places/VogelsangHighSierraCamp", "Places/FletcherLake", 80.0, 45.0],
	["vogelsang", "Places/VogelsangHighSierraCamp", "Places/VogelsangPass", 190.0, 40.0],
	# Lyell Canyon: Mammoth Peak and the Kuna Crest on the east wall, Ireland
	# Creek in from the west.
	["lyell_canyon", "Places/LyellCanyon", "Places/MammothPeak", 45.0, 50.0],
	["lyell_canyon", "Places/LyellFork", "Places/KunaCrest", 100.0, 50.0],
	["lyell_canyon", "Places/LyellCanyon", "Places/IrelandCreek", 270.0, 45.0],
	# Donohue Pass: the pass east of the upper fork, Mount Lyell south-west,
	# Maclure west of Lyell, Donohue Peak north of the pass.
	["donohue_pass", "Places/UpperLyellFork", "Places/DonohuePass", 110.0, 45.0],
	["donohue_pass", "Places/UpperLyellFork", "Places/MountLyell", 200.0, 45.0],
	["donohue_pass", "Places/MountLyell", "Places/MountMaclure", 285.0, 40.0],
	["donohue_pass", "Places/DonohuePass", "Places/DonohuePeak", 0.0, 40.0],
	# Grand Canyon of the Tuolumne: the falls in order downstream (west),
	# Return Creek in from the north.
	["grand_canyon_tuolumne", "Places/CaliforniaFalls", "Places/LeConteFalls", 290.0, 45.0],
	["grand_canyon_tuolumne", "Places/LeConteFalls", "Places/WaterwheelFalls", 290.0, 45.0],
	["grand_canyon_tuolumne", "Places/WaterwheelFalls", "Places/ReturnCreek", 320.0, 50.0],
	# Pate Valley: Piute Creek comes in from the north-west of the bridges.
	["pate_valley", "Places/PateValley", "Places/PateValleybridges", 270.0, 40.0],
]

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	var regions := {}
	for id: String in AREAS:
		regions[id] = _load(id)
	for id: String in REAL:
		var r: Region = regions[id] if regions.has(id) else _load(id)
		var miles := _miles(r.geo_anchor, Vector2(REAL[id][1], REAL[id][0]))
		check(miles <= ANCHOR_MILES, "%s's geo_anchor is %.1f mi from the real place" % [id, miles])
		if not regions.has(id):
			r.free()

	for id: String in AREAS:
		var r: Region = regions[id]
		var size := _size(r)
		var centre := size / 2.0
		for exit: Node in r.get_node("Exits").get_children():
			var to := str(exit.get("target_region"))
			if to == "" or not ResourceLoader.exists("res://scenes/regions/%s.tscn" % to):
				continue
			var neighbour := _load(to)
			if neighbour.indoors:
				continue
			_check_way(id, to, centre, (exit as Node2D).position, r.geo_anchor, neighbour.geo_anchor)
			neighbour.free()
		# Trail posts (doors) inside the map.
		for e: Node in r.get_node("Entities").get_children():
			var to := str(e.get("target_region")) if "target_region" in e else ""
			if to == "" or not to in REAL and not to in AREAS:
				continue
			var neighbour := _load(to)
			_check_way(id, to, centre, (e as Node2D).position, r.geo_anchor, neighbour.geo_anchor, e.name)
			neighbour.free()

	for f: Array in FEATURES:
		var r: Region = regions[f[0]]
		var a := r.get_node_or_null(f[1]) as Node2D
		var b := r.get_node_or_null(f[2]) as Node2D
		check(a != null and b != null, "%s has %s and %s" % [f[0], f[1], f[2]])
		if a == null or b == null:
			continue
		var bearing := _bearing(b.position - a.position)
		var off := _off(bearing, f[3])
		check(off <= f[4], "%s: %s is %s of %s (%.0f deg, real %.0f)" % [
				f[0], f[2].get_file(), _compass(f[3]), f[1].get_file(), bearing, f[3]])

	for r: Region in regions.values():
		r.free()
	get_tree().quit(failures)


func _check_way(id: String, to: String, centre: Vector2, at: Vector2, from_geo: Vector2, to_geo: Vector2, post := "") -> void:
	var key := "%s>%s" % [id, to]
	var real: float = TRAIL_BEARING.get(key + ":" + post, TRAIL_BEARING.get(key, _geo_bearing(from_geo, to_geo)))
	var game := _bearing(at - centre)
	var off := _off(game, real)
	var what := "%s's way to %s heads %s, like the real trail (%.0f deg, real %.0f)" % [id, to, _compass(real), game, real]
	if PENDING.has(key) and off > EXIT_SLACK:
		print("KNOWN " + what + ": " + PENDING[key])
		return
	check(off <= EXIT_SLACK, what)


func _load(id: String) -> Region:
	return load("res://scenes/regions/%s.tscn" % id).instantiate() as Region


## The map's size in pixels, from its painted ground.
func _size(r: Region) -> Vector2:
	var art := r.get_node_or_null("GroundArt") as Sprite2D
	if art and art.texture:
		return art.texture.get_size()
	var ground := r.get_node("Ground") as TileMapLayer
	return Vector2(ground.get_used_rect().end) * Vector2(ground.tile_set.tile_size)


## Compass bearing of a map offset (north up, y down), 0-360.
static func _bearing(v: Vector2) -> float:
	return fposmod(rad_to_deg(atan2(v.x, -v.y)), 360.0)


## Compass bearing between two (lon, lat) points.
static func _geo_bearing(a: Vector2, b: Vector2) -> float:
	var dx := (b.x - a.x) * cos(deg_to_rad(a.y))
	return fposmod(rad_to_deg(atan2(dx, b.y - a.y)), 360.0)


static func _miles(a: Vector2, b: Vector2) -> float:
	var dx := (b.x - a.x) * cos(deg_to_rad(a.y))
	return Vector2(dx, b.y - a.y).length() * 69.0


static func _off(a: float, b: float) -> float:
	return absf(fposmod(a - b + 180.0, 360.0) - 180.0)


static func _compass(deg: float) -> String:
	var names := ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"]
	return names[int(fposmod(deg + 22.5, 360.0) / 45.0) % 8]
