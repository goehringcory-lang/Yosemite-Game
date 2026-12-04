class_name GrayFoxes
extends Wanderers
## Now and then, after dark or at dusk, a gray fox (see Wanderers): one
## comes trotting through the oaks and the brush on its own, stops to nose
## in the leaf litter, and goes on. Come near and it stops and looks at you,
## then slips off; run at it and it's gone. With your headlamp on you'll see
## its eyes first (Wanderer's eyeshine).
##
## Gray foxes live down low, in the foothill oaks and chaparral and the
## Valley's edges, all year. They're out at night and in the half light,
## seldom by day.

const SEASON_CHANCE := [1.0, 0.9, 1.1, 1.0]
## Where they live: the oak and brush country below the fir belt.
const RANGE := ["el_portal", "hetch_hetchy", "pate_valley", "tunnel_view", "four_mile_trailhead", "bridalveil_fall", "el_capitan_meadow",
	"leidig_meadow", "yosemite_village", "housekeeping_camp", "upper_pines", "curry_village", "the_ahwahnee", "ahwahnee_meadow",
	"mirror_lake", "tenaya_creek", "happy_isles", "southside_woods", "wawona", "yosemite_falls_trail", "big_oak_flat_junction"]
## Where it's twice as likely: the true foothills.
const FOOTHILLS := ["el_portal", "hetch_hetchy", "pate_valley", "tunnel_view"]
const NOTICE_MESSAGE := "A gray fox! It stops with one forefoot up and looks right at you, then melts into the brush."


func _init() -> void:
	animal_id = "gray_fox"
	check_every = 14.0
	base_chance = 0.08
	season_chance = SEASON_CHANCE
	# from dusk, through the night, to just after first light
	first_hour = 18
	last_hour = 7
	dawn = [5, 7]
	dusk = [18, 21]
	cooldown_time = 180.0
	walk_speed = 34.0
	leave_speed = 80.0
	bolt_speed = 150.0
	notice_distance = 120.0
	bolt_distance = 120.0
	watch_time = 1.8
	spot_distance = 200.0
	notice_message = NOTICE_MESSAGE
	max_wander = 40.0


## Out after dark: the hours wrap past midnight.
func active() -> bool:
	var region := _region()
	if region == null or region.indoors:
		return false
	return GameClock.hour_in_range(first_hour, last_hour)


func _new_animal() -> Wanderer:
	return GrayFox.new()


func _place_odds(odds: float, _at_dusk: bool) -> float:
	var region := _region()
	if region == null or not region.region_id in RANGE:
		return 0.0
	if region.region_id in FOOTHILLS:
		odds *= 2.0
	return odds
