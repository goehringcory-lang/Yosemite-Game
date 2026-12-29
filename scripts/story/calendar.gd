extends Node
## Your calendar (autoload "Calendar"): the dated things in the park you've
## heard about, so nothing slips by. It fills in as you go, and only with
## what you've learned: a festival once its host mentions it, a flyer goes up
## on a board, or the lead-up quest starts; the park's posted seasons (roads,
## trails, the Half Dome cables, the High Sierra Camps, Badger Pass) once you
## read a bulletin board that posts them or run into a closure; the sky's
## shows once someone tells you or you see one; and a seasonal quest once
## its giver tells you to come back in another season. The moon's phases are
## on it from the start. Shown in the Journal's Calendar chapter (Journal),
## with a word on waking about what's on today and tomorrow.
##
## It's a datebook, not a checklist: nothing unheard-of shows, nothing counts
## what you've been to or missed, and the daily goings-on (Happenings, rescue
## calls, the pack strings, trail tales) stay out of it.
##
## The entries are worked out from the game's own tables (Festivals,
## Park.SEASONAL, HighSierraCamps, SkiArea, Seasons.ice_cover, River,
## GameClock's sky shows, QuestLog), so their dates always match; only which
## ones you know (and how you heard) is saved.

signal changed

## Kinds of entry.
const DAY := "day"
const SPAN := "span"
const SKY := "sky"
const QUEST := "quest"

## Colours for the calendar's marks and the swatches by its lines.
const FESTIVAL_COLOR := Color("f2c14e")
const CAMP_FESTIVAL_COLOR := Color("e8835f")
const SKY_COLOR := Color("ff9a52")
const QUEST_COLOR := Color("c9a7e8")
## In the order their bars stack on the grid (only MAX_BARS fit a day).
const SPAN_COLORS := {
	"hsc_season": Color("e0a050"),
	"hsc_setup": Color("a0703c"),
	"ski_season": Color("eef6f7"),
	"ice_season": Color("9ad8ea"),
	"road:tioga_road": Color("7fb2d6"),
	"road:half_dome_cables": Color("d9d2c3"),
	"road:glacier_point_road": Color("82c08a"),
	"road:mist_trail": Color("6fc7b8"),
	"road:four_mile_trail": Color("b99a6b"),
	"raft_season": Color("3f7fc4"),
}
## A span longer than this many days is drawn on the grid only in the
## seasons it opens or closes (the roads are open most of the year: a bar
## on every day of summer says nothing).
const LONG_SPAN := 56

## Bulletin boards (by node name) and what they post: park seasons, and
## "flyers" for the Valley's festivals coming up within FLYER_DAYS
## ("christmas": for High Camp Christmas, which every hiker's asked to).
const BOARDS := {
	"RouteBoard": {"where": "the Camp 4 board", "posts": ["road:tioga_road", "road:glacier_point_road",
		"road:mist_trail", "road:four_mile_trail", "road:half_dome_cables"], "flyers": true},
	"TuolumneBoard": {"where": "the Tuolumne trailhead board", "posts": ["hsc_season", "road:tioga_road", "ice_season"], "christmas": true},
	"WawonaBoard": {"where": "the Wawona board", "posts": ["ski_season", "road:glacier_point_road"], "flyers": true},
}
const FLYER_DAYS := 14
## A festival's host brings it up if it's this many days off or fewer.
const HOST_TELLS_DAYS := 28

## Quests that tell you of a calendar entry once you're on them (or their
## giver says to come back in season).
const QUEST_TELLS := {
	"enid_spring_moonbow": ["sky:moonbow"],
	"ansel_winter_horsetail": ["sky:horsetail", "festival:bracebridge"],
	"curry_summer_firefall": ["sky:firefall"],
	"solberg_kick_and_glide": ["ski_season"],
	"cobble_megatron_match": ["festival:megatron"],
}
## Sights that put themselves on the calendar once you've seen them
## (QuestLog.mark_event abilities).
const SEEN := {
	"saw_firefall": "sky:firefall",
	"saw_moonbow": "sky:moonbow",
	"saw_horsetail": "sky:horsetail",
}

## The sky's shows (GameClock): name, when, and a line for the list.
const SKY_SHOWS := {
	"sky:firefall": {"name": "The Firefall from Glacier Point", "season": 1, "nightly": true,
		"hours": "9 PM", "note": "Every summer night: \"Let the fire fall!\" from Camp Curry."},
	"sky:moonbow": {"name": "Moonbow at Lower Yosemite Fall", "season": 0, "from": 13, "to": 15,
		"hours": "9 PM to 2 AM", "note": "Spring's full-moon nights, in the spray, while the falls run high."},
	"sky:horsetail": {"name": "Horsetail Fall glows", "season": 3, "from": 17, "to": 28,
		"hours": "5:20 PM", "note": "On clear evenings the low sun lights the fall like fire for a few minutes. Watch from below El Capitan."},
}

## id -> how you heard ("from Enid Michael", "posted on the Camp 4 board").
var known: Dictionary = {}
## The Yosemite Guides you've read (ParkGuide): "year:season" -> true.
var guide_read: Dictionary = {}

var _quiet := false
var _entries: Array[Dictionary] = []
var _entries_frame := -1
var _ice: Array = []


func _ready() -> void:
	add_to_group("persist")
	GameClock.day_started.connect(_on_day_started.unbind(3))
	QuestLog.changed.connect(_sync)


func start_new_game() -> void:
	known = {}
	guide_read = {}
	changed.emit()


func is_known(id: String) -> bool:
	return known.has(id)


func heard(id: String) -> String:
	return str(known.get(id, ""))


## Puts [param id] on the calendar, heard [param how]. Returns true the
## first time; then, unless [param quiet], a word on the HUD says so.
func learn(id: String, how := "", quiet := false) -> bool:
	if known.has(id) or get_entry(id).is_empty():
		return false
	known[id] = how
	# the camps' season comes with its setup and each camp's opening day
	if id == "hsc_season":
		for other: String in camp_ids():
			if not known.has(other) and not get_entry(other).is_empty():
				known[other] = how
	if not quiet and not _quiet:
		var entry := get_entry(id)
		_hud("Added to your calendar: %s (%s)." % [entry.name, when_short(entry)])
	changed.emit()
	return true


## Several at once (a board's postings): one word on the HUD for them all.
## Returns how many were new.
func learn_all(ids: Array, how: String) -> int:
	var fresh := 0
	var first_new := ""
	for id: String in ids:
		if learn(id, how, true):
			if first_new == "":
				first_new = id
			fresh += 1
	if fresh == 1:
		var entry := get_entry(first_new)
		if not entry.is_empty():
			_hud("Added to your calendar: %s (%s)." % [entry.name, when_short(entry)])
	elif fresh > 1:
		_hud("%d dates added to your calendar (Journal)." % fresh)
	return fresh


# ---------------------------------------------------------------- the entries

## Every entry the calendar can hold, known or not: {id, kind, name, season,
## day (one day) or from/to [season, day] (a span, which may run over the
## new year), hours, where, note, color}.
func entries() -> Array[Dictionary]:
	# worked out once a frame at most (the journal asks a lot while it draws)
	var frame := Engine.get_process_frames()
	if frame == _entries_frame and not _entries.is_empty():
		return _entries
	var out: Array[Dictionary] = []
	for festival: Dictionary in Festivals.all():
		var host := Festivals.host_of(festival)
		var where := ""
		if festival.has("camp"):
			where = str(HighSierraCamps.info(festival.camp).get("name", festival.camp.capitalize()))
		elif festival.has("camps"):
			where = "every High Sierra Camp"
		elif host:
			where = Memorials.home_of(host)
		out.append({"id": "festival:" + festival.id, "kind": DAY, "name": festival.name,
			"season": festival.season, "day": festival.day,
			"hours": "%s to %s" % [Festivals._hour_text(festival.hours[0]), Festivals._hour_text(festival.hours[1])],
			"where": where, "host": host.display_name if host and not Memorials.is_gone(host.id) else "", "date": festival.get("date", ""),
			"color": CAMP_FESTIVAL_COLOR if Festivals.is_camp_festival(festival) else FESTIVAL_COLOR})
	for key: String in Park.SEASONAL:
		var road: Dictionary = Park.SEASONAL[key]
		out.append({"id": "road:" + key, "kind": SPAN, "name": road.name,
			"from": Park.opens(key), "to": Park.closes(key), "verb": "up" if key == "half_dome_cables" else "open",
			"note": _road_note(key), "color": SPAN_COLORS.get("road:" + key, Color.WHITE)})
	if not HighSierraCamps.all().is_empty():
		out.append({"id": "hsc_season", "kind": SPAN, "name": "The High Sierra Camps",
			"from": HighSierraCamps.first_opening(), "to": HighSierraCamps.closes(),
			"verb": "open", "note": "Five tent camps a day's walk apart, out of Tuolumne, opening one by one as the setup crew gets round. Snow permitting: some summers they barely open.",
			"color": SPAN_COLORS.hsc_season})
		var setup := setup_span()
		if not setup.is_empty():
			out.append({"id": "hsc_setup", "kind": SPAN, "name": "High Sierra Camp setup",
				"from": setup[0], "to": setup[1], "verb": "on",
				"note": "Once the Tioga Road's through, the brown-shirted Teamsters walk the loop from Tuolumne and put the camps up, %d days at each. Hike out and you'll find them at it (and, after work, at a cookout)." % HighSierraCamps.SETUP_DAYS,
				"color": SPAN_COLORS.hsc_setup})
		for camp: String in HighSierraCamps.all():
			var info := HighSierraCamps.info(camp)
			var at := HighSierraCamps.opens(camp)
			out.append({"id": "hsc_open:" + camp, "kind": DAY, "name": "%s camp opens" % str(info.get("short", camp.capitalize())),
				"season": at[0], "day": at[1], "hours": "", "where": str(info.get("name", "")), "host": "",
				"color": SPAN_COLORS.hsc_season})
	out.append({"id": "ski_season", "kind": SPAN, "name": "Skiing at Badger Pass",
		"from": [GameClock.Season.WINTER, 1], "to": [GameClock.Season.WINTER, GameClock.DAYS_PER_SEASON],
		"verb": "on", "hours": "%s to %s" % [Festivals._hour_text(SkiArea.OPENS), Festivals._hour_text(SkiArea.CLOSES)],
		"note": "When there's snow enough on the ground. \"Opening day depends on Mother Nature.\"",
		"color": SPAN_COLORS.ski_season})
	var ice := ice_span()
	if not ice.is_empty():
		out.append({"id": "ice_season", "kind": SPAN, "name": "Ice fishing up high",
			"from": ice[0], "to": ice[1], "verb": "on",
			"note": "Tuolumne's lakes freeze hard enough to walk on. Chop a hole and fish for brook trout.",
			"color": SPAN_COLORS.ice_season})
	var rafts := River.open_days()
	out.append({"id": "raft_season", "kind": SPAN, "name": "Rafting the Merced",
		"from": rafts[0], "to": rafts[1], "verb": "on",
		"hours": "%s to %s" % [Festivals._hour_text(int(River.FIRST_RAFT)), Festivals._hour_text(int(River.LAST_RAFT))],
		"note": "Rafts go out from the beach at Curry Village once the river's under %d feet. Float to Sentinel Beach and ride the shuttle back." % int(River.TOO_HIGH),
		"color": SPAN_COLORS.raft_season})
	for id: String in SKY_SHOWS:
		var show: Dictionary = SKY_SHOWS[id]
		var entry := {"id": id, "kind": SKY, "name": show.name, "season": show.season,
			"hours": show.hours, "note": show.note, "color": SKY_COLOR}
		if show.get("nightly", false):
			entry.nightly = true
		else:
			entry.from = [show.season, show.from]
			entry.to = [show.season, show.to]
		out.append(entry)
	for quest: QuestData in QuestLog.QUESTS:
		if quest.offered_in != 0 or quest.camps_open:
			var giver := QuestLog.get_character(quest.giver)
			out.append({"id": "quest:" + quest.id, "kind": QUEST, "name": giver.display_name if giver else quest.giver,
				"quest": quest.id, "quest_giver": quest.giver, "seasons": _quest_seasons(quest), "color": QUEST_COLOR,
				"note": "has something for you in %s" % QuestLog._seasons_text(quest)})
	_entries = out
	_entries_frame = frame
	return out


func get_entry(id: String) -> Dictionary:
	for entry: Dictionary in entries():
		if entry.id == id:
			return entry
	return {}


## The entries you know, in the order of entries().
func known_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry: Dictionary in entries():
		if known.has(entry.id) and _still_matters(entry):
			out.append(entry)
	return out


## A seasonal quest stops being a date once you've started it (it can be
## finished any time) or finished it.
func _still_matters(entry: Dictionary) -> bool:
	if entry.kind != QUEST:
		return true
	return not QuestLog.active.has(entry.quest) and (not QuestLog.is_completed(entry.quest) \
			or QuestLog.comes_round(QuestLog.get_quest(entry.quest)))


func _quest_seasons(quest: QuestData) -> Array[int]:
	var out: Array[int] = []
	for season in 4:
		if quest.is_offered_in(season):
			out.append(season)
	return out


func _road_note(key: String) -> String:
	match key:
		"tioga_road":
			return "Over the crest to Tuolumne and the high country, once the plows are through. Shut till the snow's gone once it falls."
		"glacier_point_road":
			return "Past Badger Pass to Glacier Point. In winter it ends at Badger Pass."
		"half_dome_cables":
			return "The rangers raise the cables in late spring and lay them flat on the rock for winter."
		"mist_trail":
			return "Above Vernal Fall, and the Panorama Trail, closed for ice in winter."
		"four_mile_trail":
			return "Up to Glacier Point from the Valley, closed for snow and ice in winter."
	return ""


## The days the setup crew is out putting the camps up ([first, last] as
## [season, day]): from the first camp's setup to the day before the last
## one opens. [] with no camps.
func setup_span() -> Array:
	var first := []
	var last := []
	for camp: String in HighSierraCamps.all():
		var starts := HighSierraCamps.setup_starts(camp)
		var opens := HighSierraCamps.opens(camp)
		var done := _day_before(opens[0], opens[1])
		if first.is_empty() or ordinal(starts[0], starts[1]) < ordinal(first[0], first[1]):
			first = starts
		if last.is_empty() or ordinal(done[0], done[1]) > ordinal(last[0], last[1]):
			last = done
	return [] if first.is_empty() else [first, last]


## The calendar ids for the camps' season, setup and each camp's opening day
## (heard of together).
static func camp_ids() -> Array:
	var ids := ["hsc_season", "hsc_setup"]
	for camp: String in HighSierraCamps.all():
		ids.append("hsc_open:" + camp)
	return ids


## The days the high lakes hold you up ([first, last] as [season, day],
## running over the new year): Tuolumne's ice (Seasons.ice_cover) solid
## enough to walk on (LakeIce.SOLID).
func ice_span() -> Array:
	if not _ice.is_empty():
		return _ice
	var first := []
	var last := []
	# from spring day 1 round the year: the last solid day before the thaw,
	# and the first one of the next freeze
	var was := Seasons.ice_cover(GameClock.Season.WINTER, GameClock.DAYS_PER_SEASON, "tuolumne_meadows", "tuolumne_meadows") >= LakeIce.SOLID
	for season in 4:
		for day in range(1, GameClock.DAYS_PER_SEASON + 1):
			var solid := Seasons.ice_cover(season, day, "tuolumne_meadows", "tuolumne_meadows") >= LakeIce.SOLID
			if solid and not was and first.is_empty():
				first = [season, day]
			if was and not solid and last.is_empty():
				last = _day_before(season, day)
			was = solid
	if first.is_empty() or last.is_empty():
		return []
	_ice = [first, last]
	return _ice


static func _day_before(season: int, day: int) -> Array:
	if day > 1:
		return [season, day - 1]
	return [posmod(season - 1, 4), GameClock.DAYS_PER_SEASON]


# ---------------------------------------------------------------- dates

## How many days [param entry] (a span) runs.
static func length(entry: Dictionary) -> int:
	if not entry.has("from"):
		return 1
	return posmod(ordinal(entry.to[0], entry.to[1]) - ordinal(entry.from[0], entry.from[1]), 4 * GameClock.DAYS_PER_SEASON) + 1


## Whether [param entry] (a span) is worth drawing in [param season]: in
## the seasons it opens or closes, or every season it runs if it's short.
static func shows_in(entry: Dictionary, season: int) -> bool:
	return entry.from[0] == season or entry.to[0] == season or length(entry) <= LONG_SPAN


## The day of the year (0 for Spring 1).
static func ordinal(season: int, day: int) -> int:
	return season * GameClock.DAYS_PER_SEASON + day - 1


## Whether [param entry] is on [param season], [param day] (a span over the
## new year runs from its start round to its end).
static func covers(entry: Dictionary, season: int, day: int) -> bool:
	if entry.has("day"):
		return entry.season == season and entry.day == day
	if entry.get("nightly", false):
		return entry.season == season
	if entry.kind == QUEST:
		return season in entry.seasons
	if not entry.has("from"):
		return false
	var at := ordinal(season, day)
	var a := ordinal(entry.from[0], entry.from[1])
	var b := ordinal(entry.to[0], entry.to[1])
	return (at >= a and at <= b) if a <= b else (at >= a or at <= b)


## Days from today until [param season], [param day] comes round (0 today).
static func days_until(season: int, day: int) -> int:
	return posmod(ordinal(season, day) - ordinal(GameClock.season, GameClock.day), 4 * GameClock.DAYS_PER_SEASON)


## "Summer 14", "Summer 1 to Fall 10", "Summer nights", "Spring".
static func when_short(entry: Dictionary) -> String:
	if entry.has("day"):
		return "%s %d" % [GameClock.SEASON_NAMES[entry.season], entry.day]
	if entry.get("nightly", false):
		return "%s nights" % GameClock.SEASON_NAMES[entry.season]
	if entry.kind == QUEST:
		var names := PackedStringArray()
		for season: int in entry.seasons:
			names.append(GameClock.SEASON_NAMES[season])
		return " or ".join(names)
	if entry.from[0] == entry.to[0] and entry.from[1] == 1 and entry.to[1] == GameClock.DAYS_PER_SEASON:
		return "all %s" % GameClock.SEASON_NAMES[entry.from[0]].to_lower()
	if entry.from[0] == entry.to[0]:
		return "%s %d to %d" % [GameClock.SEASON_NAMES[entry.from[0]], entry.from[1], entry.to[1]]
	return "%s %d to %s %d" % [GameClock.SEASON_NAMES[entry.from[0]], entry.from[1], GameClock.SEASON_NAMES[entry.to[0]], entry.to[1]]


## The next known entry still to come (a one-day thing, or a span or show
## that starts), and how many days off: {entry, days}, or {}.
func next_up() -> Dictionary:
	var best := {}
	for entry: Dictionary in known_entries():
		var start: Array = [entry.season, entry.day] if entry.has("day") else entry.get("from", [])
		if start.is_empty():
			continue
		var days := days_until(start[0], start[1])
		# (by the minutes, which run on past midnight: by the hour, which
		# starts again at 0, a festival over at ten was "next, today" at half
		# past twelve)
		if days == 0 and entry.has("day") and GameClock.minutes >= _end_hour(entry) * 60:
			continue
		if best.is_empty() or days < best.days:
			best = {"entry": entry, "days": days}
	return best


## [param entry] as a headline: "Sunrise Prom", "Four Mile Trail opens".
static func headline(entry: Dictionary) -> String:
	if entry.kind == SPAN:
		return "%s %s" % [entry.name, _opens_word(entry.get("verb", "on"), _is_plural(entry))]
	return entry.name


static func _is_plural(entry: Dictionary) -> bool:
	var n := str(entry.name)
	return n.ends_with("s") and not n.ends_with("ss")


static func _end_hour(entry: Dictionary) -> int:
	var festival := Festivals.get_festival(str(entry.id).trim_prefix("festival:")) if str(entry.id).begins_with("festival:") else {}
	return int(festival.hours[1]) if not festival.is_empty() else 24


# ---------------------------------------------------------------- hearing of things

## What a bulletin board posts (BulletinBoard calls this when it's read): the
## park's seasons it carries and flyers for festivals coming up, put on your
## calendar, as a paragraph for the board's text ("" if it posts nothing).
func read_board(board_name: String) -> String:
	var board: Dictionary = BOARDS.get(board_name, {})
	if board.is_empty():
		return ""
	var ids: Array = board.posts.duplicate()
	var lines := PackedStringArray()
	var names := PackedStringArray()
	for id: String in board.posts:
		var entry := get_entry(id)
		if not entry.is_empty():
			names.append(_lower_first(entry.name))
	if not names.is_empty():
		var listed := ", ".join(names.slice(0, -1)) + " and " + names[-1] if names.size() > 1 else names[0]
		lines.append("Posted by the rangers: this year's dates for %s." % listed)
	if board.get("flyers", false) or board.get("christmas", false):
		for festival: Dictionary in (Festivals.FESTIVALS if board.get("flyers", false) else [Festivals.CHRISTMAS]):
			var days := days_until(festival.season, festival.day)
			if days <= FLYER_DAYS:
				ids.append("festival:" + festival.id)
				lines.append("A flyer: %s, %s." % [festival.name, Festivals.when_text(festival)])
	learn_all(ids, "posted on %s" % board.where)
	return "\n".join(lines)


## A line for [param character_id] to say about a festival they host that's
## coming up and isn't on your calendar yet, as dialogue lines (and it goes
## on); empty otherwise.
func talk_to(character_id: String, speaker: String) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	for festival: Dictionary in Festivals.FESTIVALS:
		var id: String = "festival:" + festival.id
		if festival.host != character_id or known.has(id):
			continue
		var days := days_until(festival.season, festival.day)
		if days == 0 or days > HOST_TELLS_DAYS:
			continue
		var when := "tomorrow" if days == 1 else "on %s" % Festivals.when_text(festival)
		lines.append({"speaker": speaker, "text": "%s is %s. %s" % [festival.name,
			when, "Come by!" if days < 7 else "Mark your calendar."]})
		learn(id, "from %s" % speaker)
	return lines


## A quest that's waiting for its season ([param quest], whose giver just
## said so): its giver goes on the calendar for those seasons.
func waiting_quest(quest: QuestData) -> void:
	var giver := QuestLog.get_character(quest.giver)
	learn("quest:" + quest.id, "from %s" % (giver.display_name if giver else quest.giver))
	for id: String in QUEST_TELLS.get(quest.id, []):
		learn(id, "from %s" % (giver.display_name if giver else quest.giver))


## What to say at a closure you ran into ([param closure], a Park.SEASONAL
## key): its reason, and a word that its dates are on your calendar now.
func closure_text(closure: String) -> String:
	var why: String = Park.SEASONAL[closure].why
	if learn("road:" + closure, "from a closure sign", true):
		why += " (Its dates are in your calendar now.)"
	return why


## What the shore says about the ice ([param text]), and the ice season goes
## on your calendar.
func ice_text(text: String) -> String:
	if learn("ice_season", "you tested the ice", true):
		text += " (Ice season is in your calendar now.)"
	return text


## Puts on the calendar whatever the story so far has told you of: quests
## you're on, sights you've seen, camps you've been to.
func _sync() -> void:
	for ability: String in SEEN:
		if QuestLog.is_unlocked(ability):
			learn(SEEN[ability], "you saw it")
	for quest_id: String in QUEST_TELLS:
		if QuestLog.active.has(quest_id) or QuestLog.is_completed(quest_id):
			var quest := QuestLog.get_quest(quest_id)
			var giver := QuestLog.get_character(quest.giver) if quest else null
			for id: String in QUEST_TELLS[quest_id]:
				learn(id, "from %s" % (giver.display_name if giver else "a quest"))
	for festival: Dictionary in Festivals.CAMP_FESTIVALS:
		var id: String = "festival:" + festival.id
		if known.has(id):
			continue
		var quest_id: String = festival.get("quest", "")
		if quest_id != "" and (QuestLog.active.has(quest_id) or QuestLog.is_completed(quest_id)):
			var quest := QuestLog.get_quest(quest_id)
			var giver := QuestLog.get_character(quest.giver) if quest else null
			learn(id, "from %s" % (giver.display_name if giver else "a quest"))
		elif QuestLog.is_unlocked("hsc_visit_" + festival.camp):
			learn(id, "on the camp's chalkboard")
	if not known.has("festival:" + Festivals.CHRISTMAS_ID):
		for camp: String in Festivals.CHRISTMAS.camps:
			if QuestLog.is_unlocked("hsc_visit_" + camp):
				learn("festival:" + Festivals.CHRISTMAS_ID, "on the camp's chalkboard")
				break
	if not known.has("hsc_season"):
		for camp: String in HighSierraCamps.all():
			if QuestLog.is_unlocked("hsc_visit_" + camp):
				learn("hsc_season", "at the camps")
				break
	if not known.has("hsc_season"):
		for quest: QuestData in QuestLog.QUESTS:
			if quest.camps_open and (QuestLog.active.has(quest.id) or QuestLog.is_completed(quest.id)):
				learn("hsc_season", "on a camp errand")
				break
	if known.has("hsc_season"):
		var how: String = known["hsc_season"]
		for other: String in camp_ids():
			if not known.has(other) and not get_entry(other).is_empty():
				known[other] = how


## Badger Pass tells you its season when you get there.
func entered_region(region_id: String) -> void:
	if region_id == SkiArea.REGION:
		learn("ski_season", "at Badger Pass")


# ---------------------------------------------------------------- reminders

## What the morning's word says: today's and tomorrow's known dates, last
## days, and openings (at most two lines).
func reminders() -> PackedStringArray:
	var today_s := GameClock.season
	var today_d := GameClock.day
	var tomorrow: Array = [today_s, today_d + 1] if today_d < GameClock.DAYS_PER_SEASON else [(today_s + 1) % 4, 1]
	var out := PackedStringArray()
	var later := PackedStringArray()
	for entry: Dictionary in known_entries():
		match entry.kind:
			DAY:
				# Festivals says today's festival itself (a camp opening, this does)
				if str(entry.id).begins_with("hsc_open:") and entry.season == today_s and entry.day == today_d:
					later.append("%s today." % entry.name)
				elif entry.season == tomorrow[0] and entry.day == tomorrow[1]:
					out.append("Tomorrow: %s%s%s." % [entry.name, ", " + entry.hours if entry.hours != "" else "", ", at %s" % entry.where if entry.where != "" else ""])
			SPAN, SKY:
				if not entry.has("from"):
					continue
				var verb: String = entry.get("verb", "on")
				var starts: bool = entry.from[0] == today_s and entry.from[1] == today_d
				if entry.kind == SKY:
					if starts:
						later.append("Tonight: %s, %s." % [_lower_first(entry.name), entry.hours])
				elif entry.to[0] == today_s and entry.to[1] == today_d:
					out.append("Last day: %s %s %s through tonight." % [entry.name, "are" if _is_plural(entry) else "is", verb])
				elif entry.to[0] == tomorrow[0] and entry.to[1] == tomorrow[1]:
					later.append("Tomorrow is the last day for %s." % _lower_first(entry.name))
				elif starts:
					later.append("%s %s today." % [entry.name, _opens_word(verb, _is_plural(entry))])
	out.append_array(later)
	if today_d == 1 and not has_read_guide():
		out.insert(0, "The %s Yosemite Guide is out: racks by the boards at Camp 4, Tuolumne and Wawona." % GameClock.SEASON_NAMES[today_s])
	return out.slice(0, 2)


static func _opens_word(verb: String, plural: bool) -> String:
	match verb:
		"open":
			return "open" if plural else "opens"
		"up":
			return "go up" if plural else "goes up"
	return "begin" if plural else "begins"


static func _lower_first(text: String) -> String:
	return text.substr(0, 1).to_lower() + text.substr(1) if text.begins_with("The ") else text


func _on_day_started() -> void:
	if GameClock.skipping:
		return
	var words := reminders()
	if words.is_empty():
		return
	var start_day := Friendship.today()
	# after the night's page and any festival's note
	await get_tree().create_timer(8.0 if not Festivals.today().is_empty() else 4.5).timeout
	if Friendship.today() != start_day:
		return
	_hud(" ".join(words))


func _hud(text: String) -> void:
	var tree := get_tree()
	if tree:
		tree.call_group("hud", "show_message", text)


## Marks this season's Yosemite Guide read (ParkGuide.read).
func read_guide() -> void:
	guide_read[_guide_key()] = true
	changed.emit()


func has_read_guide() -> bool:
	return guide_read.has(_guide_key())


func _guide_key() -> String:
	return "%d:%d" % [GameClock.year, GameClock.season]


func save_data() -> Dictionary:
	return {"known": known, "guide_read": guide_read.keys()}


func load_data(data: Dictionary) -> void:
	known = {}
	guide_read = {}
	for key in data.get("guide_read", []):
		guide_read[str(key)] = true
	var saved: Dictionary = data.get("known", {})
	for key in saved:
		known[str(key)] = str(saved[key])
	# a save from before the calendar: what the story already told you
	_quiet = true
	_sync()
	_quiet = false
	changed.emit()
