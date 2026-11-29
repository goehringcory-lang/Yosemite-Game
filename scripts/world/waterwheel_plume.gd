class_name WaterwheelPlume
extends AnimatedSprite2D
## One of the waterwheels of the Grand Canyon of the Tuolumne: where the
## river slides down Waterwheel (and LeConte) Falls and hits a groove in the
## granite, high water throws a curl of white water up and back upstream,
## turning like a wheel. They need the snowmelt's big water: full in late
## spring and early summer, fading through July, gone by late summer, and
## not there at all in fall or winter. Painted by
## tools/hubs/tuolumne_canyon_water.py; laid by
## tools/hubs/build_grand_canyon_tuolumne.gd.

## Snowmelt (Seasons.snowmelt) at which the wheels start to show, and at
## which they are at full height.
const SHOW_FROM := 0.45
const FULL_AT := 0.8

var _key := ""


func _ready() -> void:
	apply()


func _process(_delta: float) -> void:
	if "%d:%d" % [GameClock.season, GameClock.day] != _key:
		apply()


## How strong the wheels run on [param season]/[param day] (0 gone, 1 full).
static func strength(season := -1, day := -1) -> float:
	if season < 0:
		season = GameClock.season
		day = GameClock.day
	if season in [GameClock.Season.FALL, GameClock.Season.WINTER]:
		return 0.0
	return clampf((Seasons.snowmelt(season, day) - SHOW_FROM) / (FULL_AT - SHOW_FROM), 0.0, 1.0)


## Shows today's wheel: fainter as the water drops.
func apply() -> void:
	_key = "%d:%d" % [GameClock.season, GameClock.day]
	var s := strength()
	visible = s > 0.0
	modulate.a = lerpf(0.45, 1.0, s)
	if visible and not is_playing():
		play()
	elif not visible:
		pause()
