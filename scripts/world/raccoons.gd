class_name Raccoons
extends Wanderers
## After dark around the Valley's and Wawona's camps and lodges, now and
## then a raccoon (see Wanderers), sometimes with a second behind it. They
## live low, along the river, and know exactly where people keep their food.

const SEASON_CHANCE := [1.0, 1.0, 1.1, 0.6]
const RANGE := ["upper_pines", "curry_village", "housekeeping_camp", "yosemite_village", "leidig_meadow", "the_ahwahnee",
	"ahwahnee_meadow", "wawona", "el_portal", "happy_isles", "southside_woods", "hetch_hetchy"]
const NOTICE_MESSAGE := "A raccoon sits up and looks you over. Keep your food locked away: one that learns to beg doesn't unlearn it."


func _init() -> void:
	animal_id = "raccoon"
	check_every = 13.0
	base_chance = 0.1
	season_chance = SEASON_CHANCE
	first_hour = 19
	last_hour = 6
	dawn = [5, 6]
	dusk = [19, 22]
	cooldown_time = 200.0
	walk_speed = 24.0
	leave_speed = 44.0
	bolt_speed = 90.0
	notice_distance = 90.0
	bolt_distance = 80.0
	watch_time = 2.4
	spot_distance = 180.0
	notice_message = NOTICE_MESSAGE
	max_wander = 50.0


## Out after dark: the hours wrap past midnight.
func active() -> bool:
	var region := _region()
	if region == null or region.indoors:
		return false
	return GameClock.hour_in_range(first_hour, last_hour)


func _new_animal() -> Wanderer:
	return Raccoon.new()


func _spawn_group(at: Vector2, to: Vector2) -> void:
	add_group(at, to, 0, 1 if _rng.randf() < 0.3 else 0, false)


func _place_odds(odds: float, _at_dusk: bool) -> float:
	var region := _region()
	if region == null or not region.region_id in RANGE:
		return 0.0
	return odds
