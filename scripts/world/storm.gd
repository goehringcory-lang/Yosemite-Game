class_name Storm
extends RefCounted
## How stormy it is where you are right now, for everything that shows it:
## the grey light (Atmosphere), the rain in the air (Weather, ValleyAir), the
## rings on the water (WaterSurface) and the lightning. Worked out from the
## day's weather (Weather.today), the high country's afternoon shower
## (Climate.shower) and its build-up (HighCountry.storm_gloom), so nothing is
## saved and every system agrees.


## How hard rain is falling now (0..1): the day's rain or a passing shower.
static func rain() -> float:
	return clampf(Weather.rain_now(), 0.0, 1.0)


## How hard snow is falling now (0..1), as far as the day's storm has come
## in or cleared (Weather.storm_shape).
static func snow() -> float:
	return clampf(Weather.snow_now(), 0.0, 1.0)


## How much the storm takes the sun out of the light (0 a fair day, 1 the
## dark middle of a downpour). Rain darkens more than snow, which falls
## from a bright sky onto white ground.
static func dark() -> float:
	return clampf(maxf(_curve(rain()), _curve(snow()) * 0.75), 0.0, 1.0)


## How far the picture should be a snowstorm's (pale, flat) rather than a
## rainstorm's (dark, slate): 0 rain, 1 snow.
static func snowy() -> float:
	var s := snow()
	var r := rain()
	return s / (s + r) if s + r > 0.0 else 0.0


## How much low cloud and falling water hangs in the air (0..1): what the
## mist and the rain veils show.
static func murk() -> float:
	return clampf(maxf(rain(), snow() * 0.8), 0.0, 1.0)


## True when this storm throws lightning: the high country's summer
## thunderstorms while they rain, and the hardest of the Valley's rain.
static func electric() -> bool:
	if Climate.shower() >= 0.3:
		return true
	return GameClock.season != GameClock.Season.WINTER and Weather.rain_now() >= 0.85


## Any rain at all reads as a rainy day; it deepens with how hard it falls.
static func _curve(amount: float) -> float:
	return 0.0 if amount <= 0.0 else 0.45 + 0.55 * amount
