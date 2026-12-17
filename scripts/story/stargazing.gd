extends Node
## The night sky (autoload "Stargazing"): the Yosemite Conservancy's nightly
## astronomy program and the dark-sky readings.
##
## The program: at 9 PM, from the middle of spring (day 15) through summer
## and the first half of fall (days 1 to 14), a group gathers at the Valley
## Welcome Center round Dara Whitlow, a Conservancy naturalist, walks out
## along the road to the Valley School's ballfield in Ahwahnee Meadow, and
## looks up until 11 PM, then walks back. Rain, snow or a cloudy sky cancels
## it (a board at the Welcome Center says so). The walking is done by
## Travelers (AstronomyProgram.plans()); the field, its telescopes and the
## red flashlights by SchoolField; the board by ProgramBoard.
##
## Attending: look through a telescope on the field during the program, and
## you can stay for the rest of it. Each night you go you hear one line of
## sky lore for the season and the moon (lore_tonight), kept in the Journal.
##
## The readings: Dara's quest "dark_sky_readings" sends you to five places
## with a sky quality meter (Stewardship "sky_readings" work spots). A
## reading needs night, a clear sky, and the moon down or thin; what it reads
## (magnitudes per square arcsecond, higher is darker) comes from the place,
## the moon and a little noise (reading_value). The values are believable,
## not measured: see docs/QUESTS.md.

signal changed

## The program's hours: from (included) to (excluded).
const FROM_HOUR := 21
const TO_HOUR := 23
## Days of each season the program runs (inclusive), by GameClock.Season;
## a season not listed has none.
const SEASON_DAYS := {
	GameClock.Season.SPRING: Vector2i(15, 28),
	GameClock.Season.SUMMER: Vector2i(1, 28),
	GameClock.Season.FALL: Vector2i(1, 14),
}
## A day's cloud cover (Weather.on_day) above this cancels the program and
## stops a reading.
const CLOUD_LIMIT := 0.5
## Readings need the sky this dark (PlayerHeadlamp.darkness) and these hours.
const READ_DARK := 0.75
const READ_FROM_HOUR := 21
const READ_TO_HOUR := 3
## A moon lit more than this (0 new to 1 full), and up, washes a reading out.
const MOON_LIMIT := 0.5

## The five reading sites, by Stewardship spot id: its name in the journal,
## the moonless clear-sky value (mag/arcsec²) and why it reads that way.
## Values are plausible for each place, not published measurements: the NPS
## treats 22.0 as pristine and anything brighter than 21.3 as degraded, and
## Yosemite's light domes are the San Joaquin Valley's cities to the west.
const SITES := {
	"sky_village": {"name": "Yosemite Village", "base": 20.4,
		"note": "Streetlights, windows and the lots. The brightest sky in the park."},
	"sky_glacier_point": {"name": "Glacier Point", "base": 21.3,
		"note": "Dark overhead, with the glow of the Central Valley's towns low in the west."},
	"sky_ostrander": {"name": "Ostrander Lake", "base": 21.6,
		"note": "Backcountry, but the Fresno glow shows over the ridges to the southwest."},
	"sky_tuolumne": {"name": "Tuolumne Meadows", "base": 21.7,
		"note": "High and open, with only the lodge's lamps nearby."},
	"sky_vogelsang": {"name": "Vogelsang", "base": 21.9,
		"note": "Ten thousand feet up, miles from a road. Close to as dark as a sky gets."},
}

## Program nights attended, and the date of the last ([year, season, day]).
var attended := 0
var last_attended: Array = []
## Lore lines heard on the field, in the order heard (texts), and the
## season ([GameClock.Season]) of each program you've been to.
var lore_heard: Array = []
var seasons_attended: Array = []
## The readings taken, by site id: {"mag", "moon", "season", "day", "year"}.
var readings: Dictionary = {}
## You've said you're coming along tonight ([year, season, day]), or [].
var joined: Array = []


func _ready() -> void:
	add_to_group("persist")


func start_new_game() -> void:
	attended = 0
	last_attended = []
	lore_heard = []
	seasons_attended = []
	readings = {}
	joined = []
	changed.emit()


# ------------------------------------------------------------------ the program

## True if [param season] [param day] is in the program's season.
static func in_season(season: int, day: int) -> bool:
	if not SEASON_DAYS.has(season):
		return false
	var days: Vector2i = SEASON_DAYS[season]
	return day >= days.x and day <= days.y


## Why the program is off on a date, or "" if it runs: "season" out of
## season, else "rain", "snow" or "clouds" (the Valley floor's weather).
static func cancelled_for(year: int, season: int, day: int) -> String:
	if not in_season(season, day):
		return "season"
	var w := Weather.on_day(year, season, day)
	if float(w.snow) > 0.0:
		return "snow"
	if float(w.rain) > 0.0:
		return "rain"
	if float(w.clouds) > CLOUD_LIMIT:
		return "clouds"
	return ""


## True if the program runs on that date.
static func runs_on(season: int, day: int, year := -1) -> bool:
	return cancelled_for(GameClock.year if year < 0 else year, season, day) == ""


## True if it runs tonight.
static func runs_tonight() -> bool:
	return runs_on(GameClock.season, GameClock.day)


## True while the program is on the field now (9 to 11 PM, on a night it runs).
static func on_now() -> bool:
	return runs_tonight() and GameClock.hour_in_range(FROM_HOUR, TO_HOUR)


## Tonight's word at the Welcome Center: what the board says.
static func board_text() -> String:
	var why := cancelled_for(GameClock.year, GameClock.season, GameClock.day)
	match why:
		"":
			return "Yosemite Conservancy Night Sky Program, tonight at 9 PM. Meet here at the Welcome Center; we walk to the Valley School field. Bring a jacket. Red lights only, please. Back by about 11."
		"rain":
			return "TONIGHT'S SKY PROGRAM IS CANCELLED: rain. The stars will keep. Come back tomorrow night at 9."
		"snow":
			return "TONIGHT'S SKY PROGRAM IS CANCELLED: snow. The stars will keep. Come back tomorrow night at 9."
		"clouds":
			return "TONIGHT'S SKY PROGRAM IS CANCELLED: clouds. We can't show you what we can't see. Try again tomorrow night at 9."
	return "Yosemite Conservancy Night Sky Programs run nightly at 9 PM from mid-spring through early fall. Meet here at the Welcome Center."


## The day's lore: lines for the season's sky, the moon, and special nights,
## in the order Dara would say them. Facts checked against NASA, NPS and
## EarthSky pages (see docs/QUESTS.md).
static func lore_tonight(season := -1, day := -1, hour := 22.0) -> Array:
	var s := GameClock.season if season < 0 else season
	var d := GameClock.day if day < 0 else day
	var out: Array = []
	var phase := GameClock.moon_phase(d)
	var lit := moon_lit(phase)
	if moon_up(phase, hour) and lit > 0.85:
		out.append(LORE.full_moon)
	elif moon_up(phase, hour) and lit > 0.08:
		out.append(LORE.terminator)
	else:
		out.append(LORE.moonless)
	if s == GameClock.Season.SUMMER and d >= 22 and d <= 24:
		out.append(LORE.perseids)
	match s:
		GameClock.Season.SPRING:
			out.append_array(LORE.spring)
		GameClock.Season.SUMMER:
			out.append_array(LORE.summer)
		GameClock.Season.FALL:
			out.append_array(LORE.fall)
	return out


## Lore Dara gives on the field. Keys: season lists and moon lines.
const LORE := {
	"spring": [
		"Follow the curve of the Big Dipper's handle to the bright orange star. Arc to Arcturus. Keep going and speed on to Spica.",
		"Arcturus is about thirty-seven light-years away. The light in your eye left it before most of you were born.",
		"Leo's going down in the west. The backward question mark is his mane, and Regulus is the dot at the bottom.",
	],
	"summer": [
		"Three bright stars almost overhead: Vega, Deneb and Altair. That's the Summer Triangle.",
		"Vega is twenty-five light-years off. Deneb is well over a thousand. It only looks as bright because it's huge.",
		"Just over the south rim, the red one is Antares, the scorpion's heart. About five hundred and fifty light-years away.",
		"Low over the south rim, the teapot in Sagittarius. The Milky Way rises off its spout like steam, and our galaxy's center is right behind it.",
		"In the scope, that fuzzy ball in Hercules is a cluster of a few hundred thousand stars, twenty-five thousand light-years out.",
	],
	"fall": [
		"The Great Square of Pegasus is coming up in the east. Hop off its corner and you'll find the Andromeda Galaxy.",
		"Andromeda is two and a half million light-years away. It's the farthest thing most people ever see with their own eyes.",
		"Cassiopeia, the big W, is climbing in the northeast. The North Star sits between her and the Big Dipper.",
		"The Summer Triangle's sliding west now. Fall's your last good look at the Milky Way's core till next summer.",
	],
	"full_moon": "Full moon tonight, so the faint stars wash out. Put the scope on Tycho, the crater with the bright rays splashed out from it.",
	"terminator": "Look along the line between light and dark on the Moon. The sun's low there, so the craters throw long shadows.",
	"moonless": "No moon tonight. This is as dark as the Valley gets. Give your eyes twenty minutes and you'll see twice as many stars.",
	"perseids": "The Perseids peak about now. Lie back and watch the northeast. Every streak is a grain of comet dust burning up.",
}


## Lines Dara says at the gathering and on the walk, and on the field.
const GATHER_LINES := [
	"Night sky program? You're in the right place. We walk over to the school field at nine.",
	"Red lights only once we're out there, please. White light, and your eyes start over.",
	"Bring a layer. The Valley floor cools off fast once the sun's off the walls.",
]
const WALK_LINES := [
	"Stay on the road shoulder, everybody. Lights off past the last lamp, please.",
	"Let your eyes adjust as we walk. By the field you'll see more than you think.",
]
const FIELD_LINES := [
	"Take your time at the scopes. The stars aren't going anywhere. Well. Slowly.",
	"Never point a laser like this at a plane or a face. That's a federal crime, and it can blind a pilot.",
]
const HOME_LINES := [
	"Thanks for coming, everybody. Same time tomorrow if the sky holds.",
	"Walk back with your red lights. The deer are out.",
]
const OFF_LINES := {
	"rain": "No program tonight. Rain. The stars will keep. Come back tomorrow at nine.",
	"snow": "No program tonight. Snow. The stars will keep. Come back tomorrow at nine.",
	"clouds": "No program tonight. Clouds. We can't show you what we can't see.",
	"season": "The night programs start up again in the middle of spring. Nine o'clock, right here.",
}


## How much of the Moon is lit at [param phase] (0 new, 0.5 full): 0 to 1.
static func moon_lit(phase: float) -> float:
	return (1.0 - cos(TAU * phase)) / 2.0


## True if the Moon is above the horizon at [param hour] (0 to 24, past
## midnight as 24+). A new moon rises with the sun, a full moon at sunset,
## and every phase is up about twelve hours (rough, but right in shape).
static func moon_up(phase: float, hour: float) -> bool:
	var rise := 6.0 + phase * 24.0
	return fposmod(hour - rise, 24.0) < 12.0


## The Moon washing out tonight's sky now: up, and lit more than MOON_LIMIT.
static func moon_washing(phase := -1.0, hour := -1.0) -> bool:
	var p := GameClock.moon_phase() if phase < 0.0 else phase
	var h := GameClock.smooth_minutes() / 60.0 if hour < 0.0 else hour
	return moon_up(p, h) and moon_lit(p) > MOON_LIMIT


## Marks a program night attended (once a night): the lore line heard, the
## journal note. Returns the lore line given, or "" if already counted.
func attend() -> String:
	var today := [GameClock.year, GameClock.season, GameClock.day]
	if last_attended == today:
		return ""
	last_attended = today
	attended += 1
	if not GameClock.season in seasons_attended:
		seasons_attended.append(GameClock.season)
	var lines := lore_tonight(-1, -1, GameClock.smooth_minutes() / 60.0)
	var line: String = lines[0]
	for candidate: String in lines:
		if not candidate in lore_heard:
			line = candidate
			break
	if not line in lore_heard:
		lore_heard.append(line)
	QuestLog.mark_event("star_program")
	changed.emit()
	return line


## Another of tonight's lines you haven't heard (staying for the rest of
## the program), kept for the Journal; "" if you've heard them all.
func more_lore() -> String:
	for line: String in lore_tonight(-1, -1, GameClock.smooth_minutes() / 60.0):
		if not line in lore_heard:
			lore_heard.append(line)
			changed.emit()
			return line
	return ""


func attended_tonight() -> bool:
	return last_attended == [GameClock.year, GameClock.season, GameClock.day]


# ------------------------------------------------------------------ readings

## What a sky quality meter reads at [param site] with the Moon at
## [param phase] and [param hour]: the place's dark sky, plus the moonlight
## (added as light, not as magnitudes), plus a few hundredths of noise. A
## full moon up brings a dark site down to about 18.
static func reading_value(site: String, phase: float, hour: float, noise_seed := 0) -> float:
	var base: float = SITES.get(site, {}).get("base", 20.0)
	var flux := pow(10.0, -0.4 * base)
	if moon_up(phase, hour):
		var lit := moon_lit(phase)
		if lit > 0.01:
			# moonlit sky alone: about 18.0 full, 19.9 quarter, fainter thin
			var moon_mag := 18.0 - 2.5 * log(pow(lit, 2.4)) / log(10.0)
			flux += pow(10.0, -0.4 * moon_mag)
	var rng := RandomNumberGenerator.new()
	rng.seed = noise_seed
	var mag := -2.5 * log(flux) / log(10.0) + rng.randf_range(-0.04, 0.04)
	return snappedf(mag, 0.01)


## Why a reading can't be taken here now, or "" if it can: "indoors", "day"
## (not dark yet, or the hours), "clouds", "moon".
func reading_blocked(tree: SceneTree) -> String:
	var dark := PlayerHeadlamp.darkness(tree)
	if dark < 0.0:
		return "indoors"
	if dark < READ_DARK or not GameClock.hour_in_range(READ_FROM_HOUR, READ_TO_HOUR):
		return "day"
	if Weather.rain_now() > 0.0 or Weather.snow_now() > 0.0 or Weather.clouds_now() > CLOUD_LIMIT:
		return "clouds"
	if moon_washing():
		return "moon"
	return ""


## Takes the reading at [param site] now and keeps it. Returns the value.
func take_reading(site: String) -> float:
	var hour := GameClock.smooth_minutes() / 60.0
	var value := reading_value(site, GameClock.moon_phase(), hour, hash("%s:%d:%d:%d" % [site, GameClock.year, GameClock.season, GameClock.day]))
	readings[site] = {"mag": value, "moon": GameClock.moon_phase(), "season": GameClock.season,
		"day": GameClock.day, "year": GameClock.year}
	changed.emit()
	return value


## A reading's line for the journal and the HUD: "Glacier Point: 21.31".
static func reading_line(site: String, mag: float) -> String:
	return "%s: %.2f mag/arcsec²" % [SITES.get(site, {}).get("name", site), mag]


## The journal's lines: one a site, darkest last.
func journal_lines() -> Array:
	var out: Array = []
	for site: String in SITES:
		if readings.has(site):
			out.append(reading_line(site, float(readings[site].mag)))
		elif Stewardship.is_done(site):
			# a reading done before readings were kept (or by a test)
			out.append(reading_line(site, float(SITES[site].base)))
	return out


func save_data() -> Dictionary:
	return {"attended": attended, "last_attended": last_attended, "lore_heard": lore_heard,
		"seasons_attended": seasons_attended, "readings": readings, "joined": joined}


func load_data(data: Dictionary) -> void:
	attended = int(data.get("attended", 0))
	last_attended = []
	for n in data.get("last_attended", []):
		last_attended.append(int(n))
	lore_heard = Array(data.get("lore_heard", []))
	seasons_attended = []
	for s in data.get("seasons_attended", []):
		seasons_attended.append(int(s))
	readings = {}
	var saved: Dictionary = data.get("readings", {})
	for site in saved:
		var r: Dictionary = saved[site]
		readings[str(site)] = {"mag": float(r.get("mag", 0.0)), "moon": float(r.get("moon", 0.0)),
			"season": int(r.get("season", 0)), "day": int(r.get("day", 1)), "year": int(r.get("year", 1))}
	joined = []
	for n in data.get("joined", []):
		joined.append(int(n))
	changed.emit()


## What your headlamp should do here and now, out of courtesy to the dark:
## "" as usual; on the field during the program, or while taking a reading,
## "red" with Dara's filter (red_lens) or else "off".
func headlamp_courtesy(player: Node2D) -> String:
	if player == null or not player.is_inside_tree():
		return ""
	var near := WorkSpot.reading_light
	if not near and on_now():
		var world := player.get_tree().get_first_node_in_group("world")
		var region: Region = world.region if world and "region" in world else null
		if region and region.region_id == AstronomyProgram.FIELD_REGION:
			near = SchoolField.RECT.grow(48).has_point(region.to_local(player.global_position))
	if not near:
		return ""
	return "red" if Gear.count("red_lens") > 0 else "off"
