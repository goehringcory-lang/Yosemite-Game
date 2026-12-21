class_name Seasons
extends RefCounted
## What the year has done to the land on a given day: how much snow lies on
## the Valley floor and how hard each waterfall is running. Both come from the
## calendar and each day's weather (Weather.on), so they're the same after a
## reload and need nothing saved.
##
## Snow builds up through the winter, a few inches with every snowy day, and
## settles back between storms; once it has snowed, patches stay in the shade
## until spring, and the last of it melts in the first days of spring (a new
## game starts in a spring with no winter behind it, so with none).
##
## The falls follow the snowmelt: rising through spring to a roar at the end of
## May, falling away all summer, and dry through most of fall until the first
## November storms. Each fall has its own [constant FALLS] kind, since the
## small ones off the rim dry up weeks before Yosemite Falls, and Bridalveil
## never quite stops.

## How deep a snowy day lays the snow (0 to 1 covers the floor), at its
## lightest and its heaviest, and how much settles away on a dry winter day.
const SNOWFALL := Vector2(0.06, 0.2)
const WINTER_SETTLE := 0.12
## Patches left in the shade all winter, once it has snowed.
const WINTER_PATCHES := 0.2
## The spring thaw: this much melts a day, so it's gone in about five days.
const SPRING_MELT := 0.2

## Waterfall kinds. "dries": the snowmelt flow below which it stops for the
## year. "least": the least it ever runs (Bridalveil's spring-fed trickle).
const FALLS := {
	# Yosemite Falls: a roar in May, a trickle in August, dry by September.
	"yosemite": {"dries": 0.1, "least": 0.0},
	# Sentinel Fall, Staircase Falls, Royal Arch Cascade: small catchments off
	# the rim that run dry by late July.
	"ephemeral": {"dries": 0.4, "least": 0.0},
	# Bridalveil Fall runs all year, thin as a horse's tail by fall.
	"steady": {"dries": 0.0, "least": 0.18},
	# Wapama Falls (Hetch Hetchy), fed by Falls Creek's big catchment: it
	# thins to a ribbon by late summer, but never quite quits.
	"wapama": {"dries": 0.0, "least": 0.12},
	# Tueeulala Fall (Hetch Hetchy) comes off a small hanging valley and is
	# dry rock from late summer until the fall storms.
	"tueeulala": {"dries": 0.3, "least": 0.0},
}

## Horsetail Fall, on El Capitan's east shoulder, runs only on winter snowmelt
## and the first weeks of spring.
const HORSETAIL_SPRING_DAYS := 14
## Up in the mountains you see your breath below this (degrees F).
const COLD_F := 45.0

static var _snow_date := -1
static var _snow_key := "":
	set(v):
		_snow_key = v
		if v == "":
			_snow_date = -1
static var _snow := 0.0
## Mountain snow by Vector4i(year, season, day, feet).
static var _mountain := {}
static var _yday_rain_key := -1
static var _yday_rain := 0.0


## How much snow lies on the ground, 0 (bare) to 1 (the floor is white).
## Leave the date out for today.
## Leave the place out for where you are; give [param region_id] (and its
## hub) for an area of its own (one laid beside you at a seam). Up in the
## mountains the snow is the mountain's own (Climate.mountain_snow: deeper,
## earlier, lasting into summer up high); down the canyon a winter storm is
## only rain.
static func snow_cover(year := -1, season := -1, day := -1, region_id := "_here", hub_id := "") -> float:
	if year < 0:
		year = GameClock.year
		season = GameClock.season
		day = GameClock.day
	var ft := Climate.elevation(region_id, hub_id)
	if ft < Climate.RAIN_BELOW_FT:
		return 0.0
	if ft >= Climate.MOUNTAIN_FT:
		var key := Vector4i(year, season, day, ft)
		if not _mountain.has(key):
			if _mountain.size() > 64:
				_mountain.clear()
			_mountain[key] = Climate.mountain_snow(year, season, day, ft)
		return _mountain[key]
	var date := (year * 4 + season) * 64 + day
	if date == _snow_date:
		return _snow
	var cover := 0.0
	match season:
		GameClock.Season.WINTER:
			cover = _winter_snow(year, day)
		GameClock.Season.SPRING when year > 1:
			# Last winter's snow, melting.
			cover = maxf(_winter_snow(year - 1, GameClock.DAYS_PER_SEASON) - SPRING_MELT * day, 0.0)
	_snow_date = date
	_snow = cover
	return cover


## The snow lying right now, for what you see: [method snow_cover] eased
## through the waking day from yesterday's. On a day the snow deepens it
## builds through the morning while it falls; on a day it shrinks it
## settles and melts through the warm middle of the day. By evening it is
## today's [method snow_cover], and the next morning starts from there.
## Leave the hour (6 to 26, as GameClock counts it) out for now and the
## place out for where you are (see [method snow_cover]).
static func snow_now(hour := -1.0, region_id := "_here", hub_id := "") -> float:
	var today := snow_cover(-1, -1, -1, region_id, hub_id)
	var y := yesterday()
	if y.x < 1:
		return today
	var before := snow_cover(y.x, y.y, y.z, region_id, hub_id)
	if is_equal_approx(before, today):
		return today
	if hour < 0.0:
		hour = Weather.clock_hour()
	var t := smoothstep(6.5, 13.0, hour) if today > before else smoothstep(9.0, 16.0, hour)
	return lerpf(before, today, t)


## Yesterday's date as Vector3i(year, season, day) (year 0 before the first
## day of the game).
static func yesterday(year := -1, season := -1, day := -1) -> Vector3i:
	if year < 0:
		year = GameClock.year
		season = GameClock.season
		day = GameClock.day
	if day > 1:
		return Vector3i(year, season, day - 1)
	if season > 0:
		return Vector3i(year, season - 1, GameClock.DAYS_PER_SEASON)
	return Vector3i(year - 1, GameClock.Season.WINTER, GameClock.DAYS_PER_SEASON)


## How much of a still lake is frozen over, 0 (open water) to 1 (locked
## ice from shore to shore). Only the mountains freeze (MOUNTAIN_FT up; the
## Valley's pools don't, and the Merced runs all winter): ice forms from
## the shores in late fall, earlier and thicker the higher the lake sits,
## and goes out in spring or early summer, the highest lakes last. Worked
## out from the date alone, so nothing is saved. Leave the date out for
## today, and the place out for where you are.
static func ice_cover(season := -1, day := -1, region_id := "_here", hub_id := "") -> float:
	if season < 0:
		season = GameClock.season
		day = GameClock.day
	var ft := Climate.elevation(region_id, hub_id)
	if ft < Climate.MOUNTAIN_FT:
		return 0.0
	# 0 at the montane edge, 1 at the highest lakes
	var high := clampf((ft - Climate.MOUNTAIN_FT) / 5500.0, 0.0, 1.0)
	# the year from spring day 1 (0) round to winter's last day (4)
	var p := season + (day - 1) / float(GameClock.DAYS_PER_SEASON)
	var freeze_from := lerpf(2.85, 2.5, high)
	var freeze_full := freeze_from + lerpf(0.55, 0.3, high)
	var thaw_from := lerpf(0.05, 0.55, high)
	var thaw_full := thaw_from + lerpf(0.4, 0.45, high)
	var covered := 0.0
	if p >= freeze_from:
		covered = smoothstep(freeze_from, freeze_full, p)
	elif p < thaw_full:
		covered = 1.0 - smoothstep(thaw_from, thaw_full, p)
	# a low mountain lake only skins over in the hardest weeks
	return covered * lerpf(0.6, 1.0, high)


## How much ice hangs on the cliffs beside the waterfalls, 0 to 1: the spray
## freezes to the granite through the first hard weeks of winter, and the
## curtains drop off it in the first warm days of spring.
static func fall_ice(season := -1, day := -1) -> float:
	if season < 0:
		season = GameClock.season
		day = GameClock.day
	if season == GameClock.Season.WINTER:
		return smoothstep(1.0, 12.0, day)
	if season == GameClock.Season.SPRING:
		return 1.0 - smoothstep(2.0, 9.0, day)
	return 0.0


## How far ice reaches out from the banks of water that never freezes over
## (rivers, creeks, the Valley's ponds), 0 to 1: a rim in the first weeks of
## winter, a broad shelf by the middle of it, gone in early spring. Below the
## snow line none forms.
static func shore_ice(region_id := "_here", hub_id := "") -> float:
	if Climate.elevation(region_id, hub_id) < Climate.RAIN_BELOW_FT:
		return 0.0
	return fall_ice() * 0.9


## The snow after [param day] days of winter.
static func _winter_snow(year: int, day: int) -> float:
	var depth := 0.0
	var snowed := false
	for d in range(1, day + 1):
		var weather := Weather.on_day(year, GameClock.Season.WINTER, d)
		if weather.snow > 0.0:
			snowed = true
			depth = minf(depth + lerpf(SNOWFALL.x, SNOWFALL.y, weather.snow), 1.0)
		else:
			depth = maxf(depth - WINTER_SETTLE, WINTER_PATCHES if snowed else 0.0)
	return depth


## How hard the snowmelt is running, 0 to 1, before each fall's own limits.
static func snowmelt(season := -1, day := -1) -> float:
	if season < 0:
		season = GameClock.season
		day = GameClock.day
	var t := clampf((day - 1) / float(GameClock.DAYS_PER_SEASON - 1), 0.0, 1.0)
	match season:
		GameClock.Season.SPRING:
			return lerpf(0.7, 1.0, t)
		GameClock.Season.SUMMER:
			return lerpf(1.0, 0.05, t)
		GameClock.Season.FALL:
			# Dry until the first storms of November.
			return 0.0 if t < 0.7 else lerpf(0.0, 0.3, (t - 0.7) / 0.3)
	return lerpf(0.45, 0.55, t)


## How hard a waterfall of [param kind] (see [constant FALLS]) runs today:
## 1 is the May roar, 0 is dry rock.
static func waterfall_flow(kind: String, season := -1, day := -1) -> float:
	var melt := snowmelt(season, day)
	var spec: Dictionary = FALLS.get(kind, FALLS["yosemite"])
	if melt < spec["dries"]:
		return spec["least"]
	return maxf(melt, spec["least"])


## True on the days Horsetail Fall has water in it: all winter, and the first
## two weeks of spring.
static func horsetail_running(season := -1, day := -1) -> bool:
	if season < 0:
		season = GameClock.season
		day = GameClock.day
	return season == GameClock.Season.WINTER or (season == GameClock.Season.SPRING and day <= HORSETAIL_SPRING_DAYS)


## How wet the ground is, 0 (dry) to 1 (soaked, puddles everywhere): soaked
## all day while it rains, and the morning after a rainy day it is still wet
## at dawn and dries out by late morning. Leave the hour out for now.
static func wetness(hour := -1.0) -> float:
	var weather := Weather.today()
	if weather.snow > 0.0:
		return 0.0
	if weather.rain > 0.0:
		var soaked := clampf(0.55 + weather.rain * 0.6, 0.0, 1.0)
		# soaked from when the rain comes in until the day's end (the
		# ground stays wet after the storm clears)
		var arrives := Weather.storm_arrives()
		var now := Weather.clock_hour() if hour < 0.0 else hour
		if arrives >= 0.0 and now < arrives + 1.5:
			return soaked * smoothstep(arrives, arrives + 1.5, now)
		return soaked
	var storm := _storm_wet(hour)
	if storm > 0.0:
		return storm
	var key := (GameClock.year * 4 + GameClock.season) * 64 + GameClock.day
	var yday_rain := _yday_rain
	if key != _yday_rain_key:
		_yday_rain_key = key
		if GameClock.day <= 1:
			# the last day of the season before
			var before := posmod(GameClock.season - 1, 4)
			var year := GameClock.year - (1 if GameClock.season == 0 else 0)
			yday_rain = Weather.on_day(year, before, GameClock.DAYS_PER_SEASON).rain if year >= 1 else 0.0
		else:
			yday_rain = Weather.on_day(GameClock.year, GameClock.season, GameClock.day - 1).rain
		_yday_rain = yday_rain
	if yday_rain <= 0.0:
		return 0.0
	if hour < 0.0:
		hour = Sun.hour_now()
	# wet at dawn, puddles shrinking through the morning, dry by 11
	var dry := clampf((fposmod(hour, 24.0) - 6.0) / 5.0, 0.0, 1.0)
	return 0.8 * (1.0 - dry)


## The high country's afternoon storm: soaked while it rains, drying
## over the next couple of hours (0 when it passed over dry, or none today).
static func _storm_wet(hour: float) -> float:
	if Climate.elevation() < Climate.SHOWER_FT:
		return 0.0
	var since := Climate.since_storm(hour)
	if since < 0.0:
		return 0.0
	var strength := Climate.shower_strength()
	if strength <= 0.0:
		return 0.0
	var soaked := clampf(0.45 + strength * 0.6, 0.0, 1.0)
	if since < Climate.SHOWER_HOURS:
		return soaked * smoothstep(0.0, 0.25, since)
	return soaked * (1.0 - smoothstep(Climate.SHOWER_HOURS, Climate.SHOWER_WET, since))


## True when the air is cold enough to see your breath: all winter, on any
## day with snow lying, and on spring and fall mornings and nights while the
## sun is down or still low.
static func cold(hour := -1.0) -> bool:
	if GameClock.season == GameClock.Season.WINTER or snow_cover() > 0.05:
		return true
	# Up high the nights and mornings are cold even in summer.
	if Climate.is_mountain() and Climate.temperature_f(-1, hour) < COLD_F:
		return true
	if GameClock.season == GameClock.Season.SUMMER:
		return false
	if hour < 0.0:
		hour = Sun.hour_now()
	var h := fposmod(hour, 24.0)
	return h < 12.0 and Sun.height(hour) < 12.0 or Sun.height(hour) < -6.0
