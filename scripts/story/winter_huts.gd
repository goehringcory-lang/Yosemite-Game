class_name WinterHuts
extends RefCounted
## The four places in the high country with a bunk and a fire in winter: the
## Tuolumne winter rangers' cabin (scripts/story/winter_rangers.gd), and the
## ski huts at Snow Creek, Ostrander Lake and Glacier Point.
##
## Each is a room (tools/hubs/build_interiors.gd, _ski_hut_rooms) behind a
## door that opens in winter only (BuildingDoor.opens). The rooms' story
## overlays put a HutBunk at the foot of every bunk; a night in one is a night
## indoors, so nothing gets at your food, and it marks "hut_stay_<id>" for
## the quest that counts them (pilewski_hut_to_hut).

## Hut id -> the room it is inside, what it's called, what the bunk asks and
## what the morning is like. "of" is the region its door stands in.
const HUTS := {
	"tuolumne": {"room": "tuolumne_ranger_cabin", "of": "tuolumne_meadows", "name": "the winter rangers' cabin", "short": "Tuolumne Meadows",
		"ask": "The rangers keep the top bunk made up for whoever skis in. There's wood in the box and soup on the stove. Stay the night in Tuolumne?",
		"morning": "You woke in the rangers' cabin to somebody shaking down the stove. New tracks crossed the meadow: a coyote, out early."},
	"snow_creek": {"room": "snow_creek_cabin", "of": "snow_creek", "name": "Snow Creek Cabin", "short": "Snow Creek",
		"ask": "Six bunks, a wood stove and four thousand feet of quiet under you. Stay the night at Snow Creek Cabin?",
		"morning": "You woke at Snow Creek Cabin with frost on the inside of the window and Half Dome pink on the other side of it."},
	"ostrander": {"room": "ostrander_hut", "of": "ostrander_lake", "name": "Ostrander Ski Hut", "short": "Ostrander Lake",
		"ask": "A mattress, a wood stove, and stone walls two feet from the wind. Stay the night at Ostrander Ski Hut?",
		"morning": "You woke at Ostrander Ski Hut. Somebody had already been out to the hole in the lake ice, and the kettle was on."},
	"glacier_point": {"room": "glacier_point_ski_hut", "of": "glacier_point", "name": "Glacier Point Ski Hut", "short": "Glacier Point",
		"ask": "In winter the tables are pushed back and the bunks come out. Stay the night at Glacier Point?",
		"morning": "You woke at Glacier Point before anyone else and had the sunrise on Half Dome to yourself."},
}
## What a night in a hut leaves in QuestLog.unlocked, with the hut's id after.
const STAY := "hut_stay_"
## A night in all four (the Pilewskis' "Hut to Hut").
const ALL := "hut_to_hut"


## The huts take guests in winter, and only then.
static func is_open() -> bool:
	return GameClock.season == GameClock.Season.WINTER


## The hut whose room is [param region_id], or "".
static func in_room(region_id: String) -> String:
	for id: String in HUTS:
		if HUTS[id].room == region_id:
			return id
	return ""


static func ability(hut_id: String) -> String:
	return STAY + hut_id


## Where to go next for [param ability_id], for the map's flag: the region of
## the first hut you've still to sleep in, or "" if it isn't the round of huts.
static func ability_region(ability_id: String) -> String:
	if ability_id == ALL:
		for id: String in HUTS:
			if not has_stayed(id):
				return str(HUTS[id].of)
	return ""


static func has_stayed(hut_id: String) -> bool:
	return QuestLog.is_unlocked(ability(hut_id))


## " (1 of 4; next Snow Creek)" for the quest list.
static func progress_text() -> String:
	var left := HUTS.keys().filter(func(id: String) -> bool: return not has_stayed(id))
	if left.is_empty():
		return ""
	return " (%d of %d; still to go: %s)" % [HUTS.size() - left.size(), HUTS.size(), ", ".join(left.map(func(id: String) -> String: return str(HUTS[id].short)))]


## Turn in for the night in the hut you're standing in.
static func stay(hut_id: String, wake_spot := "bunk") -> void:
	QuestLog.mark_event(ability(hut_id))
	if HUTS.keys().all(has_stayed):
		QuestLog.mark_event(ALL)
	Engine.get_main_loop().call_group("world", "sleep", false, wake_spot)


## The line for the morning after, for World.sleep.
static func morning(region_id: String) -> String:
	return str(HUTS.get(in_room(region_id), {}).get("morning", ""))
