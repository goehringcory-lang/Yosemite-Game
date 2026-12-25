class_name WelcomeDesk
extends RefCounted
## What the Valley Welcome Center knows: the hikes it can plan
## (data/park/hikes.json, the park service's own distances and climbs), the
## questions its ranger can answer (data/park/ranger_answers.json, from
## Cory's Yosemite Handbook), and today's word on the weather, the roads, the
## falls and what's on, worked out from the game's own tables so it always
## matches the game.
##
## WelcomeRanger speaks it, HikePlanner shows it on the map, and
## ConditionsBoard posts it on the wall.

const HIKES := "res://data/park/hikes.json"
const ANSWERS := "res://data/park/ranger_answers.json"

## How a hike's trails are today (status().level).
enum Level { GOOD, CAREFUL, SHUT }

## Snow on the ground (Seasons.snow_cover) from which a trail counts as snowy.
const SNOWY := 0.3
## The most hikes the ranger picks out for you.
const PICKS := 4

## Getting about and getting ready: the ranger's own answers, about this
## Valley. The handbook leaves these to the park.
const PRACTICAL := [
	{"q": "Where do I get a wilderness permit?",
		"a": "At the Wilderness Center, just east of here along the mall. You need one for any night out in the wilderness, and they'll fit you with a bear canister too.",
		"back": "Where are you hoping to wake up?"},
	{"q": "How do I get around the Valley?",
		"a": "The shuttle stop is right out front, and it's free. The Valley floor is flat, so a bike is the best way of all: ask Tina at Curry Village.",
		"back": "Leave the car parked and you'll see twice as much."},
	{"q": "Where can I get something to eat?",
		"a": "Degnan's is at the east end of the mall, and the Village Store is across the plaza from it. Curry Village has more, over by the campgrounds.",
		"back": "Take a little extra for the trail. Everyone gets hungrier than they planned."},
	{"q": "What should I pack for a day hike?",
		"a": "More water than you think, salty food, a layer for wind, rain gear, a map, and a headlamp even if you plan to be back by lunch.",
		"back": "Most of our rescues start with somebody who only meant to be gone an hour."},
	{"q": "What do I do with my food?",
		"a": "Put it in a bear locker, all of it, and anything else that smells: toothpaste, sunscreen, the wrapper in your pocket. Never leave it in a tent or a car overnight.",
		"back": "A bear that learns people carry lunch doesn't stay a wild bear for long."},
	{"q": "What if there's a thunderstorm?",
		"a": "Get off summits, domes and ridges, and away from lone trees. If you hear thunder on Half Dome, turn around before the cables, not on them.",
		"back": "In the high country, summer storms build after noon. Start early and be down by lunch."},
	{"q": "Will the altitude bother me?",
		"a": "Down here, hardly anyone. Tuolumne Meadows is at 8,600 feet, and some people get a headache or feel short of breath up there. Go slowly and drink water.",
		"back": "If it gets worse, go down. Going down is the cure."},
	{"q": "Where can I learn more of the history?",
		"a": "Next door. The Yosemite Museum is the building just east of us, and Wahhoga, west of Camp 4, is the Tribes' own place in the Valley.",
		"back": "Ask me anything in the meantime. I like the history questions."},
]

static var _hikes: Array = []
static var _areas: Array = []
static var _answers: Dictionary = {}


static func _load() -> void:
	if not _hikes.is_empty():
		return
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(HIKES))
	_hikes = data.hikes
	_areas = data.areas
	_answers = JSON.parse_string(FileAccess.get_file_as_string(ANSWERS))


# ---------------------------------------------------------------- hikes

static func hikes() -> Array:
	_load()
	return _hikes


## [[id, short name], ...], in the order the planner shows them.
static func areas() -> Array:
	_load()
	return _areas


static func hike(id: String) -> Dictionary:
	for h: Dictionary in hikes():
		if h.id == id:
			return h
	return {}


## The hikes in [param area], shortest first.
static func hikes_in(area: String) -> Array:
	var out := hikes().filter(func(h: Dictionary) -> bool: return h.area == area)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.miles < b.miles)
	return out


## Up to PICKS hikes for someone with [param length] ("hour", "half" or
## "day") who'd like to see [param see] ("falls", "views", "lakes", "trees",
## or "" for anything): the ones in good shape today first, then the nearest.
## If nothing that long fits, it offers shorter ones, then longer.
static func suggest(length: String, see: String) -> Array:
	var lengths := ["hour", "half", "day"]
	var want := lengths.find(length)
	var pool: Array = []
	for h: Dictionary in hikes():
		if see != "" and see not in h.see:
			continue
		var how := status(h)
		if how.level == Level.SHUT:
			continue
		var off := lengths.find(str(h.length)) - want
		# a shorter hike suits better than one there isn't time for
		var cost: float = (absi(off) * 10.0 if off <= 0 else 100.0 * off) + how.level * 4.0
		cost += _areas.find_custom(func(a: Array) -> bool: return a[0] == h.area) * 1.0
		pool.append({"hike": h, "cost": cost})
	pool.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.cost < b.cost if a.cost != b.cost else a.hike.miles < b.hike.miles)
	return pool.slice(0, PICKS).map(func(p: Dictionary) -> Dictionary: return p.hike)


## How [param h] is today: {level (Level), text}. Shut only if the game
## itself keeps you out; a trail the real park closes for ice, but the game
## leaves open, says to take care.
static func status(h: Dictionary) -> Dictionary:
	var key := str(h.get("closure", ""))
	if key != "" and not _in_season(key):
		var rule: Dictionary = Park.SEASONAL[key]
		if not Park.is_open(key):
			return {"level": Level.SHUT, "text": "%s is closed for snow until %s." % [_the(rule.name), ParkGuide._date(rule.open)]}
		return {"level": Level.CAREFUL, "text": str(rule.why)}
	var goal: Dictionary = h.goal
	var region := str(goal.region) if str(goal.region) != "" else str(h.start.region)
	if Seasons.snow_cover(-1, -1, -1, region) >= SNOWY:
		return {"level": Level.CAREFUL, "text": "Snow on the trail. Wear traction and turn back early."}
	var weather := Weather.at(region)
	if weather.snow > 0.0:
		return {"level": Level.CAREFUL, "text": "Snow is falling there today."}
	if weather.rain > 0.0:
		return {"level": Level.CAREFUL, "text": "Rain today. Wet granite is slick."}
	if h.has("falls") and "falls" in h.see:
		var flow := Seasons.waterfall_flow(h.falls)
		if flow <= 0.0:
			return {"level": Level.CAREFUL, "text": "The trail is clear, but the fall is dry this time of year."}
		if flow > 0.6:
			return {"level": Level.GOOD, "text": "The trail is clear and the fall is running full."}
	return {"level": Level.GOOD, "text": "The trail is clear today."}


## The calendar's word on a seasonal closure, whether or not this game
## enforces it.
static func _in_season(key: String) -> bool:
	var rule: Dictionary = Park.SEASONAL[key]
	var on := GameClock.season * GameClock.DAYS_PER_SEASON + GameClock.day
	return on >= int(rule.open[0]) * GameClock.DAYS_PER_SEASON + int(rule.open[1]) \
			and on <= int(rule.close[0]) * GameClock.DAYS_PER_SEASON + int(rule.close[1])


static func _the(road: String) -> String:
	return "The " + road


## The way along the game's own trails, from the trailhead by any stops to
## the goal, as longitude/latitude points.
static func route(h: Dictionary) -> PackedVector2Array:
	var stops: Array = [h.start]
	stops.append_array(h.get("via", []))
	stops.append(h.goal)
	var out := PackedVector2Array()
	for i in stops.size() - 1:
		var from := _at(stops[i])
		var to := _at(stops[i + 1])
		var trip := MapRoute.plan(str(stops[i].region), from, to, str(stops[i + 1].region)) if str(stops[i].region) != "" and str(stops[i + 1].region) != "" else {}
		var leg: PackedVector2Array = trip.get("points", PackedVector2Array())
		# a leg the game would rather drive, or doesn't have, goes straight
		var drives: bool = trip.get("steps", []).any(func(step: Dictionary) -> bool: return str(step.mode) in ["drive", "road", "shuttle"])
		if leg.size() < 2 or drives or _long(leg) > _long(PackedVector2Array([from, to])) * 4.0:
			leg = PackedVector2Array([from, to])
		out.append_array(leg if out.is_empty() else leg.slice(1))
	return out


static func _at(stop: Dictionary) -> Vector2:
	return Vector2(stop.lonlat[0], stop.lonlat[1])


static func _long(points: PackedVector2Array) -> float:
	var sum := 0.0
	for i in points.size() - 1:
		sum += points[i].distance_to(points[i + 1])
	return sum


## Sets [param h]'s trailhead as your destination on the park map.
static func mark(h: Dictionary) -> void:
	# one waypoint at a time, and following the same one twice drops it
	if str(MapFog.tracked.get("kind", "")) == "waypoint":
		MapFog.untrack()
	MapFog.track({"kind": "waypoint", "id": "waypoint", "label": h.name, "lonlat": _at(h.start), "region": ""})


static func is_marked(h: Dictionary) -> bool:
	return str(MapFog.tracked.get("kind", "")) == "waypoint" and MapFog._v2(MapFog.tracked.lonlat).is_equal_approx(_at(h.start)) \
			and MapFog.tracked.get("label", "") == h.name


# ---------------------------------------------------------------- questions

## What you can ask about: [{id, name, questions: [{q, a, back, more}]}].
static func subjects() -> Array:
	_load()
	var out: Array = [{"id": "ready", "name": "Getting around and getting ready", "questions": PRACTICAL}]
	out.append_array(_answers.subjects)
	return out


## Things people often get wrong: [{claim, verdict, why, say}].
static func myths() -> Array:
	_load()
	return _answers.myths


# ---------------------------------------------------------------- today

## The day's weather, here and in the high country, and tomorrow's.
static func weather_lines() -> PackedStringArray:
	var high_ft: int = Climate.ELEVATION["tuolumne_meadows"]
	var out := PackedStringArray()
	out.append("In the Valley: %s, up to about %d degrees." % [_sky(Weather.park_today()), _high_f(Weather.park_today(), Climate.VALLEY_FT)])
	var up := Climate.weather_at(GameClock.year, GameClock.season, GameClock.day, high_ft)
	out.append("Up at Tuolumne Meadows: %s, up to about %d." % [_sky(up), _high_f(up, high_ft)])
	var t := Weather._tomorrow()
	out.append("Tomorrow in the Valley: %s." % _sky(Weather.on_day(t.x, t.y, t.z)))
	return out


static func _high_f(w: Dictionary, ft: int) -> int:
	var stormy: bool = w.snow > 0.0 or w.rain > 0.0
	return roundi(Climate.valley_high_f(GameClock.season, GameClock.day) - Climate.chill(ft) - (Climate.STORM_CHILL_F if stormy else 0.0))


static func _sky(w: Dictionary) -> String:
	if w.snow > 0.0:
		return "heavy snow" if w.snow > 0.75 else "snow"
	if w.rain > 0.0:
		return "heavy rain" if w.rain > 0.75 else "rain"
	return "some cloud" if w.clouds > 0.4 else "clear"


## How the big falls are running.
static func falls_line() -> String:
	var out := "Yosemite Falls is %s, and Bridalveil Fall is %s." % [_running(Seasons.waterfall_flow("yosemite")), _running(Seasons.waterfall_flow("steady"))]
	if Seasons.horsetail_running():
		out += " Horsetail Fall has water in it too."
	return out


static func _running(flow: float) -> String:
	if flow <= 0.0:
		return "dry"
	if flow > 0.6:
		return "roaring"
	return "running well" if flow > 0.3 else "down to a trickle"


## What's on today and soonest: tonight's sky program, then the calendar.
static func events(most := 4) -> PackedStringArray:
	var out := PackedStringArray()
	if Stargazing.runs_tonight():
		out.append("Tonight · Night sky program with Dara Whitlow, 9 PM, out front.")
	elif Stargazing.in_season(GameClock.season, GameClock.day):
		out.append("Tonight · The night sky program is cancelled for the weather.")
	for item: Dictionary in ParkGuide.dated(GameClock.season):
		if out.size() >= most:
			break
		if not str(item.id).begins_with("stargazing") and not "ight sky program" in item.text:
			out.append(item.text)
	return out


## The whole day on one sheet, for the board on the wall: short enough to
## fit the sign panel.
static func board_text() -> String:
	var parts := PackedStringArray()
	parts.append_array(weather_lines())
	parts.append_array(ParkGuide.roads_lines())
	parts.append(falls_line())
	parts.append_array(events(2))
	return "\n".join(parts)
