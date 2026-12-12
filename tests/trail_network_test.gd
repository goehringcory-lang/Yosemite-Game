extends Node
## Checks the backcountry trail network against the park's real trails (NPS
## wilderness trailhead map, trail pages and the High Sierra Camp loop): every
## real link between two backcountry areas is in the game and walks both
## ways, no backcountry area links to one the real trails don't reach, trails
## are hiked (not priced as drives), and each trail with a known length takes
## a believable time. docs/TRAIL_NETWORK.md is the map these come from.
## Run: godot --headless --path . res://tests/trail_network_test.tscn
## Exit code is the number of failed checks.

## The backcountry areas: the High Sierra Camps, the trails between them and
## the Tioga Road, and the trails down into the Valley.
const AREAS := [
	"tuolumne_meadows", "glen_aulin", "grand_canyon_tuolumne", "pate_valley",
	"white_wolf", "yosemite_creek", "ten_lakes", "may_lake", "tenaya_lake",
	"clouds_rest", "sunrise_lakes", "sunrise_camp", "cathedral_lakes", "upper_long_meadow", "merced_lake", "fletcher_creek", "echo_creek", "mcgee_lake", "merced_river",
	"vogelsang", "lyell_canyon", "donohue_pass", "little_yosemite_valley",
	"half_dome", "illilouette", "happy_isles", "tenaya_creek", "mirror_lake", "tenaya_canyon",
	"crows_camp", "snow_creek", "north_dome", "yosemite_point", "eagle_peak",
	"yosemite_falls_trail",
]

## Real links: [area, area, one-way miles on the trail (0 = a seam, walked
## in the open world, or no trail time to check)].
const LINKS := [
	# The High Sierra Camp loop and its spurs.
	["tuolumne_meadows", "glen_aulin", 0], # Glen Aulin Trail from Soda Springs
	["tuolumne_meadows", "cathedral_lakes", 0], # John Muir Trail
	["tuolumne_meadows", "vogelsang", 0], # Rafferty Creek Trail
	["tuolumne_meadows", "lyell_canyon", 0], # John Muir Trail up the Lyell Fork
	["tuolumne_meadows", "tenaya_lake", 0], # Tioga Road
	["glen_aulin", "mcgee_lake", 0], # up out of the canyon to McGee Lake
	["mcgee_lake", "may_lake", 0], # past Raisin Lake and over the rise
	["glen_aulin", "grand_canyon_tuolumne", 0], # down to Waterwheel Falls
	["grand_canyon_tuolumne", "pate_valley", 10.5],
	["pate_valley", "white_wolf", 9.5], # up past Harden Lake
	["white_wolf", "ten_lakes", 9.5], # by Lukens Lake to the Ten Lakes Trail
	["white_wolf", "yosemite_creek", 0], # Tioga Road
	["yosemite_creek", "ten_lakes", 6.4],
	["yosemite_creek", "yosemite_point", 7.0], # Yosemite Creek Trail
	["yosemite_creek", "tenaya_lake", 0], # Tioga Road
	["may_lake", "tenaya_lake", 0], # May Lake Road (the old Tioga Road)
	["ten_lakes", "mcgee_lake", 9.0], # east round under Tuolumne Peak to the Glen Aulin trail
	["tenaya_lake", "mcgee_lake", 3.0], # Murphy Creek Trail by the Polly Dome Lakes
	["tenaya_lake", "clouds_rest", 2.5], # Sunrise trailhead to the junction
	["tenaya_lake", "snow_creek", 5.0], # Snow Creek Trail
	["clouds_rest", "sunrise_lakes", 0], # Sunrise Lakes Trail up to the saddle
	["sunrise_lakes", "sunrise_camp", 0], # ...past the three lakes and over to the camp
	["clouds_rest", "sunrise_camp", 0], # Forsyth Trail and the JMT up Sunrise Creek
	["clouds_rest", "little_yosemite_valley", 5.5], # down the south face
	["cathedral_lakes", "upper_long_meadow", 0], # JMT over Cathedral Pass
	["upper_long_meadow", "sunrise_camp", 0], # JMT down Long Meadow
	["sunrise_camp", "little_yosemite_valley", 9.0], # JMT down Sunrise Creek
	["sunrise_camp", "echo_creek", 0], # Merced Lake Trail over the ridge to Echo Creek
	["echo_creek", "merced_lake", 0], # up the Merced from Echo Valley
	["echo_creek", "merced_river", 0], # down the Merced from Echo Valley
	["merced_river", "little_yosemite_valley", 0.6], # the last stretch down to the camp
	["echo_creek", "little_yosemite_valley", 5.0], # the high trail over to Sunrise Creek and down the JMT
	["vogelsang", "fletcher_creek", 0], # Fletcher Creek Trail down the meadows (and a trail post over Vogelsang Pass and down Lewis Creek)
	["fletcher_creek", "merced_lake", 0], # ...down to Merced Lake
	["vogelsang", "lyell_canyon", 6.5], # by Evelyn Lake and Ireland Creek
	["lyell_canyon", "donohue_pass", 0],
	# Little Yosemite Valley, Half Dome and the Mist and Panorama trails.
	["little_yosemite_valley", "half_dome", 3.6],
	["little_yosemite_valley", "happy_isles", 4.0], # Mist Trail
	["little_yosemite_valley", "illilouette", 1.0], # JMT to the top of Nevada Fall
	["illilouette", "happy_isles", 3.0], # Mist Trail, from the top of Nevada Fall
	# Up Tenaya Creek and Snow Creek.
	["happy_isles", "tenaya_creek", 0],
	["tenaya_creek", "mirror_lake", 0],
	["mirror_lake", "tenaya_canyon", 0],
	["tenaya_canyon", "crows_camp", 0], # off trail, up the canyon
	["tenaya_canyon", "snow_creek", 2.6], # the switchbacks
	["snow_creek", "north_dome", 4.0], # by Indian Rock
	# The north rim.
	["north_dome", "yosemite_point", 0],
	["yosemite_point", "eagle_peak", 0],
	["yosemite_point", "yosemite_falls_trail", 0],
	["north_dome", "yosemite_creek", 5.2], # Porcupine Creek Trail from the Tioga Road (NPS: 10.4 mi round trip)
]

## Wilderness sections (tools/hubs/build_wilderness.gd): areas walked end to
## end in place of a trail door, [area, miles of trail across it]. Their
## Region.walk_minutes must be a believable time for those miles.
const SECTIONS := [
	["upper_long_meadow", 3.4], # Cathedral Pass down Long Meadow to Sunrise
	["fletcher_creek", 5.5], # Fletcher Creek from Vogelsang down to Merced Lake
	["echo_creek", 8.5], # Sunrise over the ridge, down Echo Creek and up the Merced
	["mcgee_lake", 8.6], # Glen Aulin past McGee Lake and Raisin Lake up to May Lake
	["merced_river", 5.9],
	["sunrise_lakes", 2.7], # Clouds Rest junction past the Sunrise Lakes to Sunrise HSC # Little Yosemite Valley past Lost Valley and Bunnell Cascade to Echo Valley
]

## Slowest and quickest believable minutes per mile on a mountain trail in
## game time (the clock runs quicker than a hiker; climbs count).
const MIN_PER_MILE := 14.0
const MAX_PER_MILE := 50.0

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	Park.open_world = true
	# Midsummer, with the Tioga Road open.
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 14
	TravelNet.clear()
	var g := TravelNet.graph()
	for id: String in AREAS:
		check(g.has(id), "%s is in the game" % id)

	var ways := {} # "a>b" -> way
	for id: String in AREAS:
		for way: Dictionary in TravelNet.ways_from(id):
			ways["%s>%s" % [id, way.to]] = way

	var real := {}
	for link: Array in LINKS:
		var a: String = link[0]
		var b: String = link[1]
		real["%s>%s" % [a, b]] = true
		real["%s>%s" % [b, a]] = true
		for pair: Array in [[a, b], [b, a]]:
			var way: Dictionary = ways.get("%s>%s" % pair, {})
			check(not way.is_empty(), "%s leads to %s" % pair)
			if way.is_empty():
				continue
			check(way.mode in ["walk", "trail", "door"] or (way.mode in ["road", "drive"] and _is_road(a, b)),
					"%s to %s is walked, not driven (%s, %s)" % [pair[0], pair[1], way.mode, way.label])
			var miles: float = link[2]
			if miles > 0.0 and way.mode == "trail":
				var pace: float = float(way.minutes) / miles
				check(pace >= MIN_PER_MILE and pace <= MAX_PER_MILE,
						"%s to %s takes a believable time (%d min for %.1f mi)" % [pair[0], pair[1], way.minutes, miles])

	for section: Array in SECTIONS:
		var minutes := int(g.get(section[0], {}).get("walk_minutes", 0))
		var pace: float = minutes / float(section[1])
		check(pace >= MIN_PER_MILE and pace <= MAX_PER_MILE,
				"walking across %s takes a believable time (%d min for %.1f mi)" % [section[0], minutes, section[1]])

	# No backcountry area leads to another one the real trails don't join (a drive
	# along the road table, like White Wolf to Tuolumne by the Tioga Road, is a road).
	var stray: PackedStringArray = []
	for key: String in ways:
		var to: String = key.get_slice(">", 1)
		if to in AREAS and not real.has(key) and ways[key].mode not in ["shuttle", "drive"]:
			stray.append(key.replace(">", " to "))
	check(stray.is_empty(), "no backcountry link the real trails lack%s" % (": " + ", ".join(stray) if not stray.is_empty() else ""))

	get_tree().quit(failures)


## The Tioga Road links, which are driven (or walked along the road).
func _is_road(a: String, b: String) -> bool:
	var road := ["tuolumne_meadows", "tenaya_lake", "yosemite_creek", "white_wolf"]
	return a in road and b in road
