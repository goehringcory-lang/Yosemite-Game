class_name Routines
extends RefCounted
## The days the park's people keep (data/park/routines.json): up and at work
## in the morning, a meal, an evening by the fire or on the porch, and bed at
## night, with other spots on a wet or snowy day and on a festival day.
##
##   Routines.stops_for("ansel_adams", "yosemite_village")   # today's stops
##   Routines.where_now("ansel_adams")   # {region, spot, label, activity, ...}
##
## Each person is keyed by character id, then by the region their node stands
## in (Enid Michael and Joseph Grinnell have a node in each of two places).
## A region's entry holds "day" (the usual day), and may hold "wet" (rain or
## snow there today), "snow" (snow there today, before "wet") and a festival's
## id (Festivals) for that festival's day. Each is a list of stops like the
## NPC's timetable, "9:00 plaza", with an optional third word saying what
## they do there (ACTIVITIES). "labels" names their spots for the Journal and
## the map ("cooks_meadow": "Cook's Meadow").
##
## A routine never takes anyone out of their region, so the person a quest
## needs is always in the place the Journal names; and on every day but a
## festival they're back at their own spot (NPC.spot) through the middle of
## the day (routines_test checks both). The last stop is where they spend the
## night ("bed"): out of doors and still talkable, dozing by their door.
## The Native characters keep to what was reviewed, so they have no routine.

const PATH := "res://data/park/routines.json"

## What someone does at a stop: the poses it shows (CharacterSheet columns
## and seconds, as IdleHabits' beats), whether they stroll about it, and the
## words the Journal uses.
const ACTIVITIES := {
	"work": {"words": "at work", "stroll": true},
	"meal": {"words": "at a meal", "stroll": false},
	"fire": {"words": "by the fire", "stroll": false},
	"porch": {"words": "sitting out", "stroll": false},
	"walk": {"words": "out walking", "stroll": true},
	"festival": {"words": "at the festival", "stroll": true},
	"bed": {"words": "turned in", "stroll": false},
}
## Bits of business at a stop (as IdleHabits' beats: [column, seconds]):
## warming hands at the fire, a plate held at a meal, sitting out on a porch.
## Only poses every sheet has.
const BEATS := {
	"fire": [[[CharacterSheet.Col.CROUCH, 2.4]], [[CharacterSheet.Col.CROUCH, 1.2], [CharacterSheet.Col.STAND, 0.3], [CharacterSheet.Col.REACH, 0.6]]],
	"meal": [[[CharacterSheet.Col.CARRY, 1.6]], [[CharacterSheet.Col.CARRY, 0.9], [CharacterSheet.Col.REACH, 0.4], [CharacterSheet.Col.CARRY, 0.9]]],
	"porch": [[[CharacterSheet.Col.CROUCH, 2.0]]],
}
## Hours of the day the middle of the day covers: on any day but a festival
## everyone's at their own spot at these hours.
const MIDDAY_HOURS := [10, 11, 14, 15]
## Rain or snow (0..1, Weather) that keeps people under cover.
const WET := 0.3

static var _data: Dictionary = {}
static var _loaded := false


static func data() -> Dictionary:
	if not _loaded:
		_loaded = true
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_data = parsed if parsed is Dictionary else {}
		if _data.is_empty():
			push_warning("Routines: can't read " + PATH)
	return _data


## True if [param character_id] keeps a routine in [param region_id].
static func has(character_id: String, region_id: String) -> bool:
	return data().get(character_id, {}).has(region_id)


## The regions [param character_id] keeps a routine in.
static func regions_of(character_id: String) -> Array:
	return data().get(character_id, {}).keys()


## Which of a routine's days holds today in [param region_id]: a festival's
## id, "snow", "wet" or "day". Only from the date and the weather there, so
## it's the same however the day was reached.
static func day_kind(character_id: String, region_id: String) -> String:
	var entry: Dictionary = data().get(character_id, {}).get(region_id, {})
	var festival: Dictionary = Festivals.today() if Engine.get_main_loop() else {}
	if not festival.is_empty() and entry.has(festival.id):
		return festival.id
	var weather := Weather.at(region_id)
	if entry.has("snow") and float(weather.get("snow", 0.0)) > WET:
		return "snow"
	if entry.has("wet") and maxf(float(weather.get("rain", 0.0)), float(weather.get("snow", 0.0))) > WET:
		return "wet"
	return "day"


## The stops of the day [param kind] (see [method day_kind]) as the NPC
## keeps them: [minutes, spot, activity] in time order. Empty if none.
static func stops_of(character_id: String, region_id: String, kind: String) -> Array:
	var entry: Dictionary = data().get(character_id, {}).get(region_id, {})
	var lines: Array = entry.get(kind, entry.get("day", []))
	return NPC.parse_timetable(PackedStringArray(lines))


## Today's stops for [param character_id] in [param region_id].
static func stops_for(character_id: String, region_id: String) -> Array:
	return stops_of(character_id, region_id, day_kind(character_id, region_id))


## Which stop holds at [param minutes] past midnight: the last one begun,
## or before the day's first stop, last night's (the last).
static func stop_at(stops: Array, minutes: int) -> int:
	if stops.is_empty():
		return -1
	var index := stops.size() - 1
	for i in stops.size():
		if stops[i][0] <= minutes:
			index = i
	if minutes < stops[0][0]:
		index = stops.size() - 1
	return index


## The day kinds a routine in [param region_id] spells out ("day" first).
static func kinds(character_id: String, region_id: String) -> Array:
	var entry: Dictionary = data().get(character_id, {}).get(region_id, {})
	var out := ["day"]
	for key: String in entry:
		if key != "day" and key != "labels":
			out.append(key)
	return out


## Words for [param spot] in [param region_id] ("Cook's Meadow").
static func label(character_id: String, region_id: String, spot: String) -> String:
	var labels: Dictionary = data().get(character_id, {}).get(region_id, {}).get("labels", {})
	if labels.has(spot):
		return labels[spot]
	return spot.replace("_", " ").capitalize()


## Where [param character_id] is now, worked out from the data alone (their
## region needn't be loaded): {"region", "spot", "label", "activity",
## "words"}, or {} if they keep no routine. With a node in two places (see
## [member NPC.stays]), [param region_id] says which; empty takes the first.
## For the map and the Journal: the person a quest needs is in "region".
static func where_now(character_id: String, region_id := "") -> Dictionary:
	var regions := regions_of(character_id)
	if regions.is_empty():
		return {}
	if region_id == "" or not regions.has(region_id):
		region_id = regions[0]
	var stops := stops_for(character_id, region_id)
	var index := stop_at(stops, GameClock.minutes)
	if index < 0:
		return {}
	var stop: Array = stops[index]
	var activity: String = stop[2] if stop.size() > 2 else ""
	return {
		"region": region_id,
		"spot": stop[1],
		"label": label(character_id, region_id, stop[1]),
		"activity": activity,
		"words": ACTIVITIES.get(activity, {}).get("words", ""),
	}


## A few words for the quest card when [param character_id]'s day has taken
## them off their own spot ("at the campfire just now", "turned in at the
## campfire for the night"), or "" while they're at it, keep no routine,
## keep one in more than one place, or the stop has no label to name. The
## card's place (CharacterData.home) is where they are through the middle
## of the day; this says where they are this hour.
static func away_text(character_id: String) -> String:
	var regions := regions_of(character_id)
	if regions.size() != 1:
		return ""
	var region_id: String = regions[0]
	var stops := stops_for(character_id, region_id)
	var index := stop_at(stops, GameClock.minutes)
	if index < 0:
		return ""
	var spot: String = stops[index][1]
	# their own spot is the day's first stop (NPC.spot)
	var own: Array = stops_of(character_id, region_id, "day")
	if not own.is_empty() and spot == own[0][1]:
		return ""
	var labels: Dictionary = data().get(character_id, {}).get(region_id, {}).get("labels", {})
	if not labels.has(spot):
		return ""
	var activity: String = stops[index][2] if stops[index].size() > 2 else ""
	if activity == "bed":
		return "turned in at %s for the night" % labels[spot]
	return "at %s just now" % labels[spot]


## A bit of business for [param activity] (see BEATS), or [] for none.
static func beats_for(activity: String, rng: RandomNumberGenerator) -> Array:
	var options: Array = BEATS.get(activity, [])
	if options.is_empty():
		return []
	return (options[rng.randi() % options.size()] as Array).duplicate(true)
