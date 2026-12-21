class_name LookWeather
extends RefCounted
## What the sky is doing over a wall at an hour, for everything on the v2
## climbing screen that shows it (the light, the sky, the rock, LookAir's rain
## and snow). It reads the same day's conditions the climbing rules do
## (WallWeather), so what you see is what your hands feel. Pure and stateless.
##
##   cover     cloud over the sky, 0 clear .. 1 a lid of it
##   rain/snow how hard it's falling, 0..1
##   storm     a high-country thunderstorm: building (0..1), 1 when it breaks
##   electric  lightning about
##   mist      cloud and damp lying in the valley, 0..1

const CLEAR := {"cover": 0.15, "rain": 0.0, "snow": 0.0, "storm": 0.0, "electric": false, "mist": 0.0}
## Hours the thunderheads take to build before a storm breaks.
const BUILDS := 2.5
## When a storm has rained itself out, and how long it takes to clear.
const CLEARS := 20.0


## The sky at [param hour] with the day's [param conditions] (WallWeather).
## [param fair] (0..1) is how many fair-weather clouds a dry day has.
static func at(hour: float, conditions: Dictionary, fair := 0.3) -> Dictionary:
	var h := fposmod(hour, 24.0)
	var out := CLEAR.duplicate()
	var rain := float(conditions.get("rain", 0.0))
	var snow := float(conditions.get("snow", 0.0))
	# Fair-weather clouds grow through the day and melt away by night.
	out.cover = 0.08 + fair * 0.42 * smoothstep(8.0, 14.0, h) * (1.0 - smoothstep(17.0, 20.0, h))
	# Damp lies in the valley until the sun has been up a while.
	var dawn := smoothstep(4.5, 6.0, h) * (1.0 - smoothstep(7.5, 9.5, h))
	out.mist = dawn * (0.75 if str(conditions.get("wet_why", "")) == "yesterday" else 0.35)
	if rain > 0.0 or snow > 0.0:
		out.cover = 1.0
		out.rain = clampf(maxf(rain, 0.35), 0.0, 1.0) if rain > 0.0 else 0.0
		out.snow = clampf(maxf(snow, 0.35), 0.0, 1.0) if snow > 0.0 else 0.0
		out.electric = rain >= 0.85
		out.mist = 0.8
		return out
	var breaks := float(conditions.get("storm_hour", -1.0))
	if breaks >= 0.0:
		var over := smoothstep(CLEARS - 0.5, CLEARS + 1.0, h)
		out.storm = smoothstep(breaks - BUILDS, breaks, h) * (1.0 - over)
		out.cover = maxf(out.cover, out.storm)
		out.rain = smoothstep(breaks - 0.05, breaks + 0.4, h) * (1.0 - smoothstep(CLEARS - 1.0, CLEARS, h)) * 0.85
		out.electric = bool(conditions.get("lightning", false)) and h >= breaks - 0.2 and h < CLEARS - 0.5
		out.mist = maxf(out.mist, out.rain * 0.7)
	return out
