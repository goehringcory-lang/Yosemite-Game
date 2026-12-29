class_name ParkGuide
extends RefCounted
## The Yosemite Guide: the park's free seasonal newspaper, a new issue each
## season, picked up from a rack (GuideRack) beside the bulletin boards at
## Camp 4, Tuolumne Meadows and Wawona, and read in GuideView.
##
## It gives the season a direction: what's changing (the season's lead
## story), what's shut and when it opens, with what lies beyond (the
## Tioga Road and the high country, the High Sierra Camps), what's on this
## season and next, what's in bloom and about, and a ranger's tip. Reading
## it puts its dates on your calendar ("from the Yosemite Guide").
##
## Everything is worked out from the game's own tables (Park.SEASONAL,
## Calendar.entries, Herbarium, FieldLog), so it always matches the game.
## Which issues you've read is kept by Calendar (Calendar.guide_read).

const TITLE := "Yosemite Guide"
const HOW := "from the Yosemite Guide"
## The issue's dates run this many days on into the next season.
const AHEAD := GameClock.DAYS_PER_SEASON
## How many plants and animals the Out and About page names.
const BLOOMS := 4
const ANIMALS := 3

## The season's lead story: [headline, paragraph]. Dates in {braces} are
## filled from the game's tables (lead_story).
const LEADS := [
	["The falls are at their fullest",
		"Snowmelt has Yosemite, Bridalveil and Vernal Falls running at their peak, and the Mist Trail lives up to its name. On full-moon nights, look for a moonbow in the spray at Lower Yosemite Fall. Up high it's still winter. {tioga}"],
	["The high country opens",
		"{tioga} The meadows at Tuolumne are drying out and the wildflowers follow the snow uphill. The High Sierra Camps open one by one from {camps}, once the setup crew has walked the loop."],
	["Acorns are down",
		"The black oaks on the Valley floor are dropping their acorns: gather them, dry them and store them for the winter. Up high, the nights freeze and the first storms are coming. {tioga}"],
	["Snow on the Valley floor",
		"Badger Pass is skiing whenever there's snow enough. {tioga} On clear evenings late in the season, the low sun can light Horsetail Fall like fire for a few minutes: watch from below El Capitan."],
]

## A ranger's tip for each season.
const TIPS := [
	"Rivers run cold, fast and high with snowmelt. Stay well back from the banks, above all near the tops of the falls.",
	"Thunderstorms build over the high country most afternoons. Be off the domes and peaks by early afternoon.",
	"Bears are feeding hard before winter. Keep every bit of food in a locker, day and night.",
	"The days are short. Carry a headlamp, and start back while there's still light.",
]

## What lies beyond a seasonal closure, for the Roads and Trails column.
const BEYOND := {
	"tioga_road": "Tenaya Lake, Olmsted Point, Tuolumne Meadows, Tioga Pass and the High Sierra Camps",
	"glacier_point_road": "Glacier Point, Sentinel Dome and Taft Point",
	"four_mile_trail": "the climb from the Valley to Glacier Point",
	"mist_trail": "Nevada Fall, the Panorama Trail and Little Yosemite Valley",
	"half_dome_cables": "the summit of Half Dome",
}


## The issue for [param season] (default: this one), as pages for GuideView:
## [{"name", "blocks": [{"head", "lines": PackedStringArray, "lead": bool}]}].
static func issue(season := -1) -> Dictionary:
	if season < 0:
		season = GameClock.season
	return {
		"title": TITLE,
		"edition": "%s, Year %d" % [GameClock.SEASON_NAMES[season], GameClock.year],
		"season": season,
		"pages": [front_page(season), happenings_page(season), outdoors_page(season)],
	}


# ---------------------------------------------------------------- front page

static func front_page(season: int) -> Dictionary:
	var lead := lead_story(season)
	var blocks: Array[Dictionary] = [{"head": lead[0], "lines": PackedStringArray([lead[1]]), "lead": true}]
	blocks.append({"head": "Roads and trails", "lines": roads_lines()})
	var camps := camps_line()
	if camps != "":
		blocks.append({"head": "High Sierra Camps", "lines": PackedStringArray([camps])})
	return {"name": "Front page", "blocks": blocks}


## [headline, paragraph] for [param season], with its dates filled in.
static func lead_story(season: int) -> Array:
	var lead: Array = LEADS[season]
	var text: String = lead[1]
	text = text.replace("{tioga}", tioga_sentence())
	var camps := Calendar.get_entry("hsc_season")
	text = text.replace("{camps}", Calendar.when_short({"day": camps.from[1], "season": camps.from[0]}) if not camps.is_empty() else "early summer")
	return [lead[0], text.strip_edges()]


## One sentence on the Tioga Road for the lead story.
static func tioga_sentence() -> String:
	var rule: Dictionary = Park.SEASONAL.tioga_road
	if Park.is_open("tioga_road"):
		return "The Tioga Road is open over the crest to Tuolumne through %s." % _date(rule.close)
	var days := Calendar.days_until(rule.open[0], rule.open[1])
	return "The Tioga Road is shut for snow, and the plows are expected through on %s (%s)." % [_date(rule.open), _days_text(days)]


## A line for each seasonal closure the park keeps: open through when, or
## shut till when and what lies beyond it.
static func roads_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	for key: String in Park.SEASONAL:
		if not closes_in_game(key):
			continue
		var rule: Dictionary = Park.SEASONAL[key]
		if Park.is_open(key):
			lines.append("%s: open through %s." % [rule.name, _date(Park.closes(key))])
		else:
			var days := Calendar.days_until(Park.opens(key)[0], Park.opens(key)[1])
			lines.append("%s: closed for snow until %s (%s). Beyond it: %s." % [rule.name, _date(Park.opens(key)), _days_text(days), BEYOND.get(key, "the high country")])
	if lines.is_empty():
		lines.append("Every road and trail in the park is open.")
	return lines


## Whether [param key] (a Park.SEASONAL closure) actually shuts in this game.
static func closes_in_game(key: String) -> bool:
	var rule: Dictionary = Park.SEASONAL.get(key, {})
	return not rule.is_empty() and (not Park.open_world or rule.get("open_world", false))


## The camps' season: open now, being set up, or when they open.
static func camps_line() -> String:
	var season := Calendar.get_entry("hsc_season")
	if season.is_empty():
		return ""
	if Calendar.covers(season, GameClock.season, GameClock.day):
		return "Open through %s. Five tent camps a day's walk apart on the loop out of Tuolumne Meadows: Glen Aulin, May Lake, Sunrise, Merced Lake and Vogelsang." % _date(season.to)
	var setup := Calendar.get_entry("hsc_setup")
	if not setup.is_empty() and Calendar.covers(setup, GameClock.season, GameClock.day):
		return "The setup crew is out on the loop now, putting the camps up. The first opens on %s." % _date(season.from)
	return "Shut for the season. They open one by one from %s (%s), once the Tioga Road is through." % [_date(season.from), _days_text(Calendar.days_until(season.from[0], season.from[1]))]


# ---------------------------------------------------------------- happenings

static func happenings_page(season: int) -> Dictionary:
	var now := PackedStringArray()
	var soon := PackedStringArray()
	for item: Dictionary in dated(season):
		if item.on_now:
			now.append(item.text)
		else:
			soon.append(item.text)
	var blocks: Array[Dictionary] = []
	if not now.is_empty():
		blocks.append({"head": "On now", "lines": now})
	blocks.append({"head": "Coming up", "lines": soon if not soon.is_empty() else PackedStringArray(["Nothing posted yet. Check the boards."])})
	return {"name": "Happenings", "blocks": blocks}


## What the issue lists from the calendar, soonest first: {"id", "text",
## "on_now", "days"}. Festivals, the sky's shows, the camps, skiing and the
## ice, from today to the end of next season (roads are on the front page).
static func dated(season: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var horizon := GameClock.DAYS_PER_SEASON - GameClock.day + AHEAD if season == GameClock.season else AHEAD
	for entry: Dictionary in Calendar.entries():
		var id := str(entry.id)
		if entry.kind == Calendar.QUEST or id.begins_with("road:") or id.begins_with("hsc_open:"):
			continue
		var on_now: bool = Calendar.covers(entry, GameClock.season, GameClock.day) and (entry.has("from") or entry.get("nightly", false))
		var start: Array = []
		if entry.has("day"):
			start = [entry.season, entry.day]
		elif entry.has("from"):
			start = entry.from
		else:
			start = [entry.season, 1]
		var days := Calendar.days_until(start[0], start[1])
		if not on_now and days > horizon:
			continue
		if entry.has("day") and days == 0 and GameClock.minutes >= Calendar._end_hour(entry) * 60:
			continue
		out.append({"id": id, "on_now": on_now, "days": 0 if on_now else days, "text": _dated_text(entry, on_now)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.days < b.days)
	return out


static func _dated_text(entry: Dictionary, on_now: bool) -> String:
	var when := Calendar.when_short(entry)
	if on_now and entry.has("to"):
		when = "Through %s" % _date(entry.to)
	var text := "%s · %s" % [when, entry.name]
	if str(entry.get("hours", "")) != "":
		text += ", %s" % entry.hours
	if str(entry.get("where", "")) != "":
		text += ", at %s" % entry.where
	return text + "."


# ---------------------------------------------------------------- out and about

static func outdoors_page(season: int) -> Dictionary:
	var blooms := PackedStringArray()
	for plant: Dictionary in in_bloom(season):
		var where := PackedStringArray()
		for hub: String in Herbarium.hubs_of(plant):
			where.append(str(Herbarium.HUB_NAMES.get(hub, hub.capitalize())))
		blooms.append("%s (%s%s): %s." % [plant.name, Herbarium.rarity_name(plant).to_lower(), ", pressed" if Herbarium.has(plant.id) else "", ", ".join(where)])
	var animals := PackedStringArray()
	for animal: Dictionary in about(season):
		animals.append("%s%s: %s" % [animal.name, " (logged)" if FieldLog.has(animal.id) else "", animal.hint])
	var blocks: Array[Dictionary] = [
		{"head": "Plants to look for", "lines": blooms},
		{"head": "Wildlife watch", "lines": animals},
		{"head": "Ranger's tip", "lines": PackedStringArray([TIPS[season]])},
	]
	return {"name": "Out and about", "blocks": blocks}


## A few plants in season for [param season], ones you haven't pressed first,
## picked the same way all season.
static func in_bloom(season: int) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for plant: Dictionary in Herbarium.PLANTS:
		if Herbarium.in_season(plant, season) and not plant.get("grows", {}).is_empty():
			pool.append(plant)
	return _pick(pool, BLOOMS, season, func(p: Dictionary) -> bool: return Herbarium.has(p.id))


## A few animals about in [param season], ones not in your field log first.
static func about(season: int) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for animal: Dictionary in FieldLog.ANIMALS:
		if season in animal.get("seasons", []) and str(animal.get("hint", "")) != "" and not _hint_says_other_season(str(animal.hint), season):
			pool.append(animal)
	return _pick(pool, ANIMALS, season, func(a: Dictionary) -> bool: return FieldLog.has(a.id))


## Whether [param hint] names a season other than [param season] (and not
## it): "in summer" reads wrong in the fall issue.
static func _hint_says_other_season(hint: String, season: int) -> bool:
	var lower := hint.to_lower()
	if lower.contains(GameClock.SEASON_NAMES[season].to_lower()) or lower.contains("all year"):
		return false
	for other in 4:
		if other != season and lower.contains(GameClock.SEASON_NAMES[other].to_lower()):
			return true
	return false


## [param count] from [param pool], shuffled the same way for the whole
## season, the ones [param found] says you have last.
static func _pick(pool: Array[Dictionary], count: int, season: int, found: Callable) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d" % [GameClock.year, season])
	var order := pool.duplicate()
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap: Dictionary = order[i]
		order[i] = order[j]
		order[j] = swap
	var fresh: Array[Dictionary] = []
	var had: Array[Dictionary] = []
	for item: Dictionary in order:
		(had if found.call(item) else fresh).append(item)
	fresh.append_array(had)
	return fresh.slice(0, count)


# ---------------------------------------------------------------- reading

## Reads this season's issue: its dates go on your calendar, and it counts
## as read. Returns the issue.
static func read() -> Dictionary:
	var paper := issue()
	var ids: Array = ["road:tioga_road", "hsc_season"]
	for key: String in Park.SEASONAL:
		if closes_in_game(key) and not ids.has("road:" + key):
			ids.append("road:" + key)
	for item: Dictionary in dated(paper.season):
		ids.append(item.id)
	Calendar.learn_all(ids, HOW)
	Calendar.read_guide()
	return paper


## Whether this season's issue is still to be read.
static func new_issue_waiting() -> bool:
	return not Calendar.has_read_guide()


static func _date(at: Array) -> String:
	return "%s %d" % [GameClock.SEASON_NAMES[at[0]], at[1]]


static func _days_text(days: int) -> String:
	if days == 0:
		return "today"
	if days == 1:
		return "tomorrow"
	return "in %d days" % days
