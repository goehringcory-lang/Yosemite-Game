class_name Coyotes
extends Wanderers
## Coyotes hunting the meadows (see Wanderers): one comes through at a trot,
## stops to listen for a vole under the grass or the snow, springs high and
## pins it with both forefeet, and trots on. It's wary but not timid: come
## near and it stops and looks you over before it moves off, and it only
## runs if you run at it.
##
## Coyotes live in the whole park, from the foothills to the crest, and
## they're out all year. People see them most in the open meadows early and
## late in the day, and most of all in winter, when they mouse by day in the
## snow of the Valley's meadows. (After dark you hear them: see FieldLog.)
## Never feed one: a coyote that begs at the roadside gets hit by a car.

const SEASON_CHANCE := [0.9, 0.8, 1.0, 1.5]
## Open country they hunt, where one is three times as likely.
const MEADOWS := ["el_capitan_meadow", "leidig_meadow", "ahwahnee_meadow", "the_ahwahnee", "curry_village", "wawona", "crane_flat",
	"big_oak_flat_junction", "tuolumne_meadows", "lyell_canyon", "upper_long_meadow", "sunrise_lakes", "sunrise_camp", "gaylor_lakes", "mono_pass",
	"tioga_pass", "bridalveil_creek", "badger_pass", "white_wolf", "el_portal", "hetch_hetchy", "mirror_lake", "little_yosemite_valley"]
## In the middle of the day (but not in winter) the odds are this much of
## the rest.
const MIDDAY := 0.45
## Above this they're few, and fewer still once the snow is deep up there.
const HIGH_FT := 9800
const NOTICE_MESSAGE := "A coyote. It stops and looks you over, ears up, then trots on about its business. Never feed one."


func _init() -> void:
	animal_id = "coyote"
	check_every = 12.0
	base_chance = 0.1
	season_chance = SEASON_CHANCE
	first_hour = 5
	last_hour = 22
	dawn = [5, 9]
	dusk = [16, 22]
	cooldown_time = 120.0
	walk_speed = 46.0
	leave_speed = 70.0
	bolt_speed = 150.0
	notice_distance = 120.0
	bolt_distance = 110.0
	watch_time = 2.0
	spot_distance = 220.0
	notice_message = NOTICE_MESSAGE
	max_wander = 45.0


func _new_animal() -> Wanderer:
	return Coyote.new()


func _place_odds(odds: float, at_dusk: bool) -> float:
	var hour := GameClock.hour
	var winter := GameClock.season == GameClock.Season.WINTER
	if not winter and not at_dusk and not (hour >= dawn[0] and hour < dawn[1]):
		odds *= MIDDAY
	var region := _region()
	if region and region.region_id in MEADOWS:
		odds *= 3.0
	if Climate.elevation() > HIGH_FT:
		odds *= 0.1 if winter else 0.5
	return odds
