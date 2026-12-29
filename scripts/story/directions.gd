class_name Directions
extends RefCounted
## People tell you the way, in words, the way someone in an open-world town
## points you down the road: after a conversation that gives you a quest, moves
## one on, or reminds you of one, the person adds where its next step is and
## how to get there from where you're both standing ("Vogelsang? From here
## it's the Mist Trail, then the John Muir Trail, then the Fletcher
## Creek Trail. Allow about 11 hours."). With no errand of their own, someone you chat
## with tells you the way to whatever quest you're following on the map,
## once a day.
##
## The way is the Tracker's (Tracker.route over TravelNet), so the words,
## the pointer on screen and the map's gold dashes all agree.

## Ways named at most in one breath.
const MOST_WAYS := 3
## A trip this long (minutes) gets told to pack for a night out.
const LONG_WALK := 8 * 60

## character id -> "day:region" they last gave directions to, so a chat
## doesn't repeat itself.
static var _told: Dictionary = {}


## What the quests look like before a talk, to tell after it what moved
## (see after_talk).
static func snapshot() -> Dictionary:
	return QuestLog.active.duplicate()


## The directions [param character_id] adds after a talk that began with
## the quests as in [param before] (snapshot()), standing in [param
## region_id]: a line for the first quest the talk touched (new, moved on,
## or theirs and reminded of) whose next step is somewhere else, or, with
## none, the way to the quest you're following. [] when there's nothing to
## add.
static func after_talk(character_id: String, speaker: String, before: Dictionary, region_id: String) -> Array[Dictionary]:
	if region_id == "":
		return []
	var touched: Array[QuestData] = []
	for quest: QuestData in QuestLog.QUESTS:
		if not QuestLog.active.has(quest.id):
			continue
		var moved: bool = not before.has(quest.id) or int(before[quest.id]) != int(QuestLog.active[quest.id])
		if moved or quest.giver == character_id:
			touched.append(quest)
	# the main story first, then the press book, then the rest
	touched.sort_custom(func(a: QuestData, b: QuestData) -> bool: return _rank(a) < _rank(b))
	for quest: QuestData in touched:
		var target := QuestTarget.for_quest(quest)
		if target.is_empty() or str(target.get("where", "")) != "step" or str(target.region) == region_id:
			continue
		var text := way_text(region_id, str(target.region))
		if text != "":
			_told[character_id] = "%d:%s" % [_day(), target.region]
			return [{"speaker": speaker, "text": text}]
	if not touched.is_empty():
		return []
	return following(character_id, speaker, region_id)


## The way to the quest you're following, from someone with nothing of
## their own to say about it: once a day each, and never to where you are.
static func following(character_id: String, speaker: String, region_id: String) -> Array[Dictionary]:
	if str(MapFog.tracked.get("kind", "")) != "quest":
		return []
	var quest := QuestLog.get_quest(str(MapFog.tracked.get("id", "")))
	if quest == null or not QuestLog.active.has(quest.id):
		return []
	var target := QuestTarget.for_quest(quest)
	if target.is_empty() or str(target.region) == region_id:
		return []
	var key := "%d:%s" % [_day(), target.region]
	if _told.get(character_id, "") == key:
		return []
	var text := way_text(region_id, str(target.region))
	if text == "":
		return []
	_told[character_id] = key
	return [{"speaker": speaker, "text": "Looking for %s? %s" % [MapFog.region_name(str(target.region)), _after_name(text)]}]


## "Half Dome? From here it's the Mist Trail, then the John Muir Trail,
## then the Half Dome Trail. Allow about 4 and a half hours." The way from [param from]
## to [param to] in words, or which way it lies when no way is open.
static func way_text(from: String, to: String) -> String:
	var name := MapFog.region_name(to)
	if name == "" or name == to:
		return ""
	var trip := Tracker.route(from, to)
	if trip.is_empty():
		var bearing := compass(MapFog.region_lonlat(from), MapFog.region_lonlat(to))
		if bearing != "" and SkiTouring.snowed_in(to):
			return "%s? That's %s of here, and the snow has it shut until the Tioga Road opens.%s" % [name, bearing, SkiTouring.hint()]
		return "%s? That's %s of here, and there's no way open to it just now." % [name, bearing] if bearing != "" else ""
	var ways := way_names(trip.steps)
	var time := spoken_time(int(trip.minutes))
	var text := "%s? It's just over that way, about %s from here." % [name, time] if ways.is_empty() \
			else "%s? From here it's %s. Allow about %s." % [name, _list(ways), time]
	if int(trip.minutes) < LONG_WALK:
		return text
	# the high country with the Tioga Road shut: it's the long way, walking
	if QuestTarget.hub_of(to) == "tuolumne_meadows" and QuestTarget.hub_of(from) != "tuolumne_meadows" and not Park.is_open("tioga_road"):
		return text + " The Tioga Road's shut, so it's all on %s. Pack food for a night out." % ("skis" if SkiTouring.can_ski() else "foot")
	return text + " Pack food for a night out."


## The named ways along a trip, in order, each once: "the Mist Trail",
## "Wawona Road", "the Valley shuttle".
static func way_names(steps: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for step: Dictionary in steps:
		# in and out of doors isn't a way anyone would name
		if str(step.get("mode", "")) == "door" or _indoors(str(step.get("from", ""))) or _indoors(str(step.get("to", ""))):
			continue
		var label := str(step.get("label", "")).get_slice(",", 0).strip_edges()
		# a walk named for the area it reaches isn't a way's name
		if label == "" or label == MapFog.region_name(str(step.get("to", ""))):
			continue
		var said := _with_article(label)
		# "Wawona Road south" after "Wawona Road" is the same road
		var again := false
		var bare := said.trim_prefix("the ")
		for named: String in out:
			if bare.begins_with(named.trim_prefix("the ")) or named.trim_prefix("the ").begins_with(bare):
				again = true
		if not again:
			out.append(said)
		if out.size() >= MOST_WAYS:
			break
	return out


## A trip's time as someone would say it: "20 minutes", "an hour and a
## half", "11 hours" (to the half hour past an hour, the hour past five).
static func spoken_time(minutes: int) -> String:
	if minutes < 55:
		return "%d minutes" % maxi(5, roundi(minutes / 5.0) * 5)
	var halves := roundi(minutes / 30.0) if minutes < 300 else roundi(minutes / 60.0) * 2
	var hours := halves / 2
	var half := halves % 2 == 1
	if hours <= 1:
		return "an hour and a half" if half else "an hour"
	return "%d and a half hours" % hours if half else "%d hours" % hours


## "north", "southeast"... from one lon/lat to another, or "".
static func compass(from: Vector2, to: Vector2) -> String:
	if from == Vector2.INF or to == Vector2.INF or from.is_equal_approx(to):
		return ""
	var meters := Wayfinding.meters_between(from, to)
	# meters_between is x east, y south (screen-like): north is -y
	var angle := fposmod(rad_to_deg(atan2(meters.x, -meters.y)), 360.0)
	const NAMES := ["north", "northeast", "east", "southeast", "south", "southwest", "west", "northwest"]
	return NAMES[int(round(angle / 45.0)) % 8]


static func _indoors(region_id: String) -> bool:
	return bool(MapFog.region_data(region_id).get("indoors", false))


static func _with_article(label: String) -> String:
	var lower := label.to_lower()
	if lower.begins_with("the ") or " and " in lower or lower.ends_with(" road") or lower.ends_with(" drive"):
		return label
	return "the " + label


static func _list(ways: PackedStringArray) -> String:
	if ways.size() == 1:
		return ways[0]
	if ways.size() == 2:
		return "%s, then %s" % [ways[0], ways[1]]
	return "%s, then %s, then %s" % [ways[0], ways[1], ways[2]]


## way_text without its leading "Name? ".
static func _after_name(text: String) -> String:
	var cut := text.find("? ")
	return text.substr(cut + 2) if cut >= 0 else text


static func _rank(quest: QuestData) -> int:
	return 0 if quest.main_line else 1 if quest.press_line else 2


static func _day() -> int:
	return GameClock.year * 1000 + GameClock.season * 100 + GameClock.day
