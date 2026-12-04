class_name Porcupines
extends Wanderers
## Once in a long while, at dusk or after dark in the fir and lodgepole
## forest, a porcupine (see Wanderers): it comes waddling along, stops to
## nibble something green, and waddles on. It's in no hurry and doesn't
## run: come near and it turns its back, raises its quills and lashes its
## tail, and then shuffles off. (It's nearsighted, so you can get closer
## than to anything else, which is no reason to.)

const SEASON_CHANCE := [1.0, 1.0, 1.0, 0.5]
const RANGE := ["crane_flat", "white_wolf", "tuolumne_meadows", "glacier_point", "badger_pass", "yosemite_creek", "bridalveil_creek",
	"tenaya_lake", "may_lake", "mcgee_lake", "taft_point", "ostrander_lake", "tuolumne_grove", "merced_grove", "mariposa_grove",
	"glen_aulin", "lyell_canyon", "sunrise_camp", "ten_lakes"]
const NOTICE_MESSAGE := "A porcupine. It turns its back on you, quills up and tail lashing. Give it room."


func _init() -> void:
	animal_id = "porcupine"
	check_every = 16.0
	base_chance = 0.05
	season_chance = SEASON_CHANCE
	first_hour = 17
	last_hour = 6
	dawn = [5, 6]
	dusk = [17, 21]
	cooldown_time = 300.0
	walk_speed = 12.0
	leave_speed = 18.0
	bolt_speed = 24.0
	notice_distance = 70.0
	bolt_distance = 60.0
	watch_time = 3.0
	spot_distance = 180.0
	notice_message = NOTICE_MESSAGE
	max_wander = 70.0


## Out at dusk and after dark: the hours wrap past midnight.
func active() -> bool:
	var region := _region()
	if region == null or region.indoors:
		return false
	return GameClock.hour_in_range(first_hour, last_hour)


func _new_animal() -> Wanderer:
	return Porcupine.new()


func _place_odds(odds: float, _at_dusk: bool) -> float:
	var region := _region()
	if region == null or not region.region_id in RANGE:
		return 0.0
	return odds
