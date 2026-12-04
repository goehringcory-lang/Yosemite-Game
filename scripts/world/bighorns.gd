class_name Bighorns
extends Wanderers
## Seldom, and only high: on the open ground above the trees at the Gaylor
## Lakes and Mono Pass, over 10,000 feet,
## Sierra Nevada bighorn (see Wanderers): a ram, or a little band of rams,
## comes picking its way along the slope, stops to graze the sedges and
## cushion plants, and goes on. They're calm but wary: come near and the
## lead ram stares at you a long moment, then they all move off up the
## rocks; run at them and they're gone.
##
## They're federally endangered, a few hundred along the whole crest. In
## the park, the herd near Mount Gibbs and Mount Dana is seen on the crest
## above Tioga and Mono Pass in summer and fall; in winter they go down the
## east side, off the map. The Tioga Pass area itself starts down in the
## lodgepoles by the Lodge, so they never come down to it.

const SEASON_CHANCE := [0.0, 1.0, 1.0, 0.0]
const RANGE := ["mono_pass", "gaylor_lakes"]
## Never below this, whatever the area.
const MIN_FT := 10000
const NOTICE_MESSAGE := "Bighorn! The ram stares down at you, his horns curling past his ears. Then they file off up the rocks."


func _init() -> void:
	animal_id = "bighorn_sheep"
	check_every = 15.0
	base_chance = 0.06
	season_chance = SEASON_CHANCE
	first_hour = 6
	last_hour = 20
	dawn = [6, 9]
	dusk = [17, 20]
	cooldown_time = 300.0
	walk_speed = 22.0
	leave_speed = 60.0
	bolt_speed = 130.0
	notice_distance = 150.0
	bolt_distance = 140.0
	watch_time = 3.0
	spot_distance = 240.0
	notice_message = NOTICE_MESSAGE
	max_wander = 50.0


func _new_animal() -> Wanderer:
	return Bighorn.new()


func _place_odds(odds: float, _at_dusk: bool) -> float:
	var region := _region()
	if region == null or not region.region_id in RANGE:
		return 0.0
	if Climate.elevation(region.region_id) < MIN_FT:
		return 0.0
	return odds


## A ram alone, or two or three together.
func _spawn_group(at: Vector2, to: Vector2) -> void:
	add_group(at, to, 0, _pick([0.45, 0.35, 0.2]), false)
