extends Node
## Trail tales and trail meetings (autoload "TrailTales"): the people you
## run into out in the wilderness.
##
## A trail tale is a short story told in three meetings with one invented
## backcountry person, whose own trip carries them across the high country:
## a widow carrying her husband's ashes to the pass he loved, a photographer
## re-taking hundred-year-old photographs, a trail crew kid's first season,
## a letter lost for sixty years behind a camp stove, a John Muir Trail
## hiker with a bad knee. You meet them by chance (or hear of them from
## someone on the trail), they want a hand with something, and when it's
## done they tell you, in their own words, where they're going next. A day
## or few later they're there, camped (their tent pitched beside them)
## until you come: a tale never fails or runs out. Come late and they say
## so; nothing else changes. The Logbook's "Trail stories" keeps each tale
## you've started, with the last thing its person said about where they
## were going. Never a map pin.
##
## Trail meetings are the passersby: each day about one wild area in three
## has someone on the trail (a ranger checking permits, a packer with the
## mule string, a Pacific Crest Trail hiker, a botanist counting whitebark
## pines), who stands near one of the area's landmarks for the day. Most
## have a word to pass on, and it's about something real: a trail tale
## person they've heard of or seen waiting for you, or a hidden find not
## found yet (Finds), or a rock worth a look (RockNotes, if it's there).
## A few would trade for some food.
##
## The tales and the people are in res://data/park/trail_tales.json. Tale
## chapter kinds (as Happenings): "talk", "give", "find", "ask", "witness".
## A chapter may hand you something ("gives"), need you to carry something
## ("needs"), or take it ("take") when it's done. TrailTaleField (World
## adds one) stands everyone in the area you're in.

signal changed

const DATA := "res://data/park/trail_tales.json"
## Days a tale's person waits at a chapter before they say you're late (and
## before passersby start mentioning them).
const LATE_DAYS := 3
## Days before the next chapter, if a chapter doesn't say.
const AFTER_DAYS := 2
## About one wild area in this many has someone on the trail each day.
const MEET_ONE_IN := 3
## Hours a passerby is out, if they don't say.
const MEET_HOURS := [8.0, 18.0]
## The wild areas: the backcountry and the rims, away from the roads'
## campgrounds and villages. Meetings without their own "regions" are met
## in any of these.
const WILD := ["vogelsang", "merced_lake", "sunrise_camp", "glen_aulin", "may_lake", "lyell_canyon", "donohue_pass",
	"cathedral_lakes", "clouds_rest", "little_yosemite_valley", "half_dome", "ten_lakes", "pate_valley",
	"grand_canyon_tuolumne", "mono_pass", "gaylor_lakes", "yosemite_creek", "north_dome", "eagle_peak",
	"yosemite_falls_trail", "yosemite_point", "snow_creek", "tenaya_canyon", "illilouette", "union_point",
	"dewey_point", "ostrander_lake", "bridalveil_creek", "taft_point", "merced_grove", "tuolumne_grove"]
## Areas reached by the winter ski trails, the only wild ones a winter
## meeting stands in.
const WINTER_WILD := ["ostrander_lake", "dewey_point", "bridalveil_creek", "badger_pass", "crane_flat", "merced_grove", "tuolumne_grove"]

## Each tale you've started: {"ch": chapters done, "since": the day the last
## was done, "lead": where they said they were going, "asked": the "find"
## chapter's thing told about, "found": and picked up}.
var tales: Dictionary = {}
## Tales you've heard about from someone on the trail, before meeting them.
var heard: Dictionary = {}
## Every passerby met (talked to), by id: how many times.
var met: Dictionary = {}
## Today's passersby ({region: meeting id}), the day rolled for, and those
## talked to (or helped) today.
var day_of := -1
var out_today: Dictionary = {}
var done_today: PackedStringArray = []

var _tales: Array[Dictionary] = []
var _meetings: Array[Dictionary] = []
var _tale_by_id: Dictionary = {}
var _meeting_by_id: Dictionary = {}
## Passersby's words about finds that have no rumor of their own, and about
## rock notes, by id (the JSON's "find_tips" and "rock_tips").
var _find_tips: Dictionary = {}
var _rock_tips: Dictionary = {}


func _ready() -> void:
	add_to_group("persist")
	_load()
	GameClock.day_started.connect(func(_a, _b, _c) -> void: refresh())


func start_new_game() -> void:
	tales = {}
	heard = {}
	met = {}
	day_of = -1
	out_today = {}
	done_today = []
	changed.emit()


func _load() -> void:
	var file := FileAccess.open(DATA, FileAccess.READ)
	if file == null:
		push_error("TrailTales: no %s" % DATA)
		return
	var data: Dictionary = JSON.parse_string(file.get_as_text())
	for tale: Dictionary in data.get("tales", []):
		if tale.has("seasons"):
			tale.seasons = _ints(tale.seasons)
		for chapter: Dictionary in tale.chapters:
			if chapter.has("seasons"):
				chapter.seasons = _ints(chapter.seasons)
			chapter.offset = _vec(chapter.get("offset", [0, 0]))
			if chapter.has("thing"):
				chapter.thing.offset = _vec(chapter.thing.get("offset", [0, 0]))
		_tales.append(tale)
		_tale_by_id[tale.id] = tale
	for meeting: Dictionary in data.get("meetings", []):
		if meeting.has("seasons"):
			meeting.seasons = _ints(meeting.seasons)
		_meetings.append(meeting)
		_meeting_by_id[meeting.id] = meeting
	for key: String in data.get("find_tips", {}):
		if not key.begins_with("_"):
			_find_tips[key] = data.find_tips[key]
	for key: String in data.get("rock_tips", {}):
		if not key.begins_with("_"):
			_rock_tips[key] = data.rock_tips[key]


## JSON numbers are floats, and [0.0] doesn't "have" the int season 0.
static func _ints(list: Array) -> Array:
	return list.map(func(n) -> int: return int(n))


static func _vec(pair) -> Vector2:
	return Vector2(float(pair[0]), float(pair[1])) if pair is Array and pair.size() == 2 else Vector2.ZERO


func all_tales() -> Array[Dictionary]:
	return _tales


func all_meetings() -> Array[Dictionary]:
	return _meetings


func get_tale(id: String) -> Dictionary:
	return _tale_by_id.get(id, {})


func get_meeting(id: String) -> Dictionary:
	return _meeting_by_id.get(id, {})


# --- tales -------------------------------------------------------------

## How many chapters of [param id] you've seen through.
func chapters_done(id: String) -> int:
	return int(tales.get(id, {}).get("ch", 0))


func is_started(id: String) -> bool:
	return chapters_done(id) > 0


func is_finished(id: String) -> bool:
	var tale := get_tale(id)
	return not tale.is_empty() and chapters_done(id) >= tale.chapters.size()


func finished_count() -> int:
	return _tales.filter(func(t: Dictionary) -> bool: return is_finished(t.id)).size()


## The chapter of [param id] that's next, or {} once it's told.
func next_chapter(id: String) -> Dictionary:
	var tale := get_tale(id)
	var n := chapters_done(id)
	if tale.is_empty() or n >= tale.chapters.size():
		return {}
	return tale.chapters[n]


## The day the next chapter of [param id] can first be met (0 for a first
## chapter: whenever you come across it).
func opens_on(id: String) -> int:
	if not is_started(id):
		return 0
	var chapter := next_chapter(id)
	return int(tales[id].get("since", 0)) + int(chapter.get("after_days", AFTER_DAYS))


## True if the next chapter of [param id] is waiting today: its season
## (the tale's) and enough days since the last. Areas you can't reach yet
## are fine: hearing of someone up there is a reason to go.
func is_open(id: String) -> bool:
	var tale := get_tale(id)
	var chapter := next_chapter(id)
	if chapter.is_empty():
		return false
	if not GameClock.season in chapter.get("seasons", tale.get("seasons", [0, 1, 2, 3])):
		return false
	return Friendship.today() >= opens_on(id)


## True if you've kept [param id]'s person waiting a while.
func is_late(id: String) -> bool:
	return is_started(id) and is_open(id) and Friendship.today() - opens_on(id) >= LATE_DAYS


## The person in the next chapter of [param id] (a chapter may have its own).
func who_of(id: String) -> String:
	var chapter := next_chapter(id)
	return str(chapter.get("who", get_tale(id).get("who", "")))


func look_of(id: String) -> String:
	var chapter := next_chapter(id)
	return str(chapter.get("look", get_tale(id).get("look", "")))


func has_asked(id: String) -> bool:
	return bool(tales.get(id, {}).get("asked", false))


func has_found(id: String) -> bool:
	return bool(tales.get(id, {}).get("found", false))


## The "find" chapter's lost thing has been picked up.
func pick_up(id: String) -> void:
	var state: Dictionary = tales.get_or_add(id, {"ch": 0, "since": 0, "lead": ""})
	state.found = true
	changed.emit()


func lead_of(id: String) -> String:
	return str(tales.get(id, {}).get("lead", ""))


# --- meetings ------------------------------------------------------------

## Makes sure today's passersby are rolled.
func refresh() -> void:
	var today := Friendship.today()
	if day_of == today:
		return
	day_of = today
	out_today = roll(GameClock.year, GameClock.season, GameClock.day)
	done_today = []
	changed.emit()


## Who's on the trail on that day: {region: meeting id}. Seeded by the date,
## so a day is the same however often it's asked; one person an area, and
## nobody twice in a day. Not on the very first morning.
func roll(year: int, season: int, day: int) -> Dictionary:
	var picked := {}
	if year == 1 and season == 0 and day == 1:
		return picked
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("trail_meetings:%d:%d:%d" % [year, season, day])
	var used := {}
	var areas: Array = (WINTER_WILD if season == GameClock.Season.WINTER else WILD).duplicate()
	for region_id: String in areas:
		if rng.randi_range(1, MEET_ONE_IN) != 1:
			continue
		var pool: Array[Dictionary] = []
		for meeting: Dictionary in _meetings:
			if used.has(meeting.id) or not _meets_in(meeting, region_id, season):
				continue
			pool.append(meeting)
		if pool.is_empty():
			continue
		var meeting: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
		used[meeting.id] = true
		picked[region_id] = meeting.id
	return picked


static func _meets_in(meeting: Dictionary, region_id: String, season: int) -> bool:
	var seasons: Array = meeting.get("seasons", [0, 1, 2])
	if not season in seasons:
		return false
	var regions: Array = meeting.get("regions", [])
	if regions.is_empty():
		return region_id in (WINTER_WILD if season == GameClock.Season.WINTER else WILD)
	return region_id in regions


func meeting_hours(meeting: Dictionary) -> Array:
	return meeting.get("hours", MEET_HOURS)


static func in_hours(hours: Array, minutes: int) -> bool:
	return minutes >= int(float(hours[0]) * 60.0) and minutes < int(float(hours[1]) * 60.0)


func has_met(id: String) -> bool:
	return met.has(id)


func met_count() -> int:
	return met.size()


func is_done_today(id: String) -> bool:
	refresh()
	return id in done_today


# --- who's here ----------------------------------------------------------

## Everyone to stand in [param region_id] now. Each: {"key" ("tale:<id>" or
## "meet:<id>"), "who", "look", "near" (a marker, or "" for the field to
## choose one), "offset", "camped" (a tale's person waiting, tent pitched)}.
func here_now(region_id: String) -> Array[Dictionary]:
	refresh()
	var out: Array[Dictionary] = []
	if Rescues.active_call().get("region", "") == region_id:
		return out
	for tale: Dictionary in _tales:
		if not is_open(tale.id):
			continue
		var chapter := next_chapter(tale.id)
		if chapter.region != region_id or not in_hours(chapter.hours, GameClock.minutes):
			continue
		out.append({"key": "tale:" + str(tale.id), "who": who_of(tale.id), "look": look_of(tale.id),
			"near": chapter.near, "offset": chapter.offset, "camped": is_started(tale.id), "kind": chapter.kind})
	var meeting_id: String = out_today.get(region_id, "")
	if meeting_id != "":
		var meeting := get_meeting(meeting_id)
		if in_hours(meeting_hours(meeting), GameClock.minutes):
			out.append({"key": "meet:" + meeting_id, "who": meeting.who, "look": meeting.look,
				"near": "", "offset": Vector2(40, 28), "camped": false, "kind": meeting.kind})
	return out


## True once whoever [param key] is has nothing more for you today.
func is_spent(key: String) -> bool:
	if key.begins_with("meet:"):
		return is_done_today(key.substr(5))
	return false


## A tale's lost thing to lay out in [param region_id]: {"tale", "thing"},
## or {} if none is.
func things_here(region_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for tale: Dictionary in _tales:
		var chapter := next_chapter(tale.id)
		if chapter.is_empty() or chapter.kind != "find" or chapter.region != region_id:
			continue
		if is_open(tale.id) and has_asked(tale.id) and not has_found(tale.id):
			out.append({"tale": tale.id, "thing": chapter.thing, "who": who_of(tale.id), "found_lines": chapter.get("found_lines", [])})
	return out


# --- talking -------------------------------------------------------------

## Talking to whoever [param key] is (see here_now). Plays it in [param box].
func talk(box: DialogueBox, key: String) -> void:
	if key.begins_with("tale:"):
		await _talk_tale(box, key.substr(5))
	elif key.begins_with("meet:"):
		await _talk_meeting(box, key.substr(5))


func _talk_tale(box: DialogueBox, id: String) -> void:
	var chapter := next_chapter(id)
	if chapter.is_empty() or not is_open(id):
		return
	var who := who_of(id)
	var opening: Array = chapter.get("late", chapter.lines) if is_late(id) else chapter.lines
	var needs: String = str(chapter.get("needs", ""))
	if needs != "" and Inventory.count(needs) <= 0:
		await box.say(_said(who, [opening[0]]))
		await box.say([{"speaker": "", "text": "You'd need %s to show them." % _item_name(needs)}])
		return
	match str(chapter.kind):
		"talk":
			await box.say(_said(who, opening))
		"witness":
			await box.say(_said(who, opening))
			var choice := await box.choose("Stay with %s?" % who, ["Stay", "Not now"])
			if choice != 0:
				return
			GameClock.advance_minutes(int(chapter.get("minutes", 20)))
			await box.say([{"speaker": "", "text": chapter.watch}])
		"give":
			await box.say(_said(who, opening))
			var have := _have_wanted(chapter)
			if have == "":
				await box.say([{"speaker": "", "text": "You have nothing to give: they'd like %s." % chapter.wants_text}])
				return
			var choice := await box.choose("Give them 1 %s?" % _item_name(have), ["Give it", "Not now"])
			if choice != 0:
				return
			Inventory.remove(have, 1)
		"find":
			if not has_found(id):
				await box.say(_said(who, opening))
				var state: Dictionary = tales.get_or_add(id, {"ch": 0, "since": 0, "lead": ""})
				if not bool(state.get("asked", false)):
					state.asked = true
					changed.emit()
				await box.say([{"speaker": "", "text": "Look nearby for %s." % chapter.thing.name}])
				return
		"ask":
			await box.say(_said(who, opening))
			var options: Array = chapter.options.duplicate()
			var right: String = options[0]
			var rng := RandomNumberGenerator.new()
			rng.seed = hash(id + str(Friendship.today()))
			for i in range(options.size() - 1, 0, -1):
				var j := rng.randi_range(0, i)
				var keep = options[i]
				options[i] = options[j]
				options[j] = keep
			var choice := await box.choose(chapter.question, options)
			if choice < 0:
				return
			if options[choice] != right:
				await box.say([{"speaker": "", "text": chapter.wrong}])
				return
	var take: Dictionary = chapter.get("take", {})
	for item_id: String in take:
		Inventory.remove(item_id, int(take[item_id]))
	var lines := [{"speaker": who, "text": chapter.thanks, "mood": "happy"},
		{"speaker": who, "text": chapter.lead}]
	await box.say(lines)
	await box.say([{"speaker": "", "text": _finish_chapter(id, chapter)}])


## Marks the next chapter of [param id] told, hands over what it gives,
## and returns the line saying so.
func _finish_chapter(id: String, chapter: Dictionary) -> String:
	var tale := get_tale(id)
	var state: Dictionary = tales.get_or_add(id, {"ch": 0, "since": 0, "lead": ""})
	state.ch = int(state.get("ch", 0)) + 1
	state.since = Friendship.today()
	state.lead = str(chapter.get("lead", ""))
	state.erase("asked")
	state.erase("found")
	heard.erase(id)
	var got := _hand_over(chapter.get("gives", {}))
	got.append_array(_hand_over(chapter.get("reward", {})))
	changed.emit()
	var head := "Trail story: %s" % tale.title
	if int(state.ch) >= tale.chapters.size():
		head += ", told"
	elif int(state.ch) == 1:
		head = "New trail story: %s" % tale.title
	return head + (". Received %s." % ", ".join(got) if not got.is_empty() else ".")


func _talk_meeting(box: DialogueBox, id: String) -> void:
	var meeting := get_meeting(id)
	if meeting.is_empty():
		return
	var who: String = meeting.who
	if is_done_today(id):
		await box.say([{"speaker": who, "text": str(meeting.get("thanks", "Happy trails."))}])
		return
	await box.say(_said(who, meeting.lines))
	if meeting.kind == "give":
		var have := _have_wanted(meeting)
		if have == "":
			await box.say([{"speaker": "", "text": "You have nothing to give: they'd like %s." % meeting.wants_text}])
			_met(id, false)
			return
		var choice := await box.choose("Give them 1 %s?" % _item_name(have), ["Give it", "Not now"])
		if choice != 0:
			_met(id, false)
			return
		Inventory.remove(have, 1)
		var got := _hand_over(meeting.get("reward", {}))
		await box.say([{"speaker": who, "text": meeting.thanks, "mood": "happy"},
			{"speaker": "", "text": "Received %s." % ", ".join(got) if not got.is_empty() else ""}])
		_met(id, true)
		return
	var tip := tip_for(id, str(_region_of(id)))
	if tip != "":
		await box.say([{"speaker": who, "text": tip}])
	_met(id, true)


func _met(id: String, done: bool) -> void:
	met[id] = int(met.get(id, 0)) + (1 if done or not met.has(id) else 0)
	if done and not id in done_today:
		done_today.append(id)
	changed.emit()


func _region_of(meeting_id: String) -> String:
	for region_id: String in out_today:
		if out_today[region_id] == meeting_id:
			return region_id
	return ""


## What passerby [param meeting_id] in [param region_id] passes on: word of
## a tale's person waiting on you, then of one you haven't met, then a
## hidden find not found yet; now and then, talk of the Guardian's cave
## (CaveRumors). The same all day.
func tip_for(meeting_id: String, region_id: String) -> String:
	var meeting := get_meeting(meeting_id)
	if not bool(meeting.get("tips", false)):
		return ""
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("trail_tip:%s:%d" % [meeting_id, Friendship.today()])
	var waiting: Array[Dictionary] = []
	var unmet: Array[Dictionary] = []
	for tale: Dictionary in _tales:
		if is_late(tale.id):
			waiting.append(tale)
		elif not is_started(tale.id) and is_open(tale.id):
			unmet.append(tale)
	if not waiting.is_empty():
		var tale: Dictionary = waiting[rng.randi_range(0, waiting.size() - 1)]
		var lead := lead_of(tale.id)
		return str(tale.waiting) + (" Last thing they said was: \"%s\"" % lead if lead != "" else "")
	# someone who's heard of you, by what you've done (Echoes)
	var known := Echoes.stranger_line("trail:" + meeting_id, Echoes.TRAIL_CHANCE)
	if known != "":
		return known
	# talk of the Guardian's cave, behind the Ahwahnee (CaveRumors)
	if rng.randf() < CaveRumors.TRAIL_CHANCE:
		var rumor := CaveRumors.trail_line(rng)
		if rumor != "":
			return rumor
	if not unmet.is_empty() and rng.randf() < 0.6:
		var tale: Dictionary = unmet[rng.randi_range(0, unmet.size() - 1)]
		if not heard.has(tale.id):
			heard[tale.id] = Friendship.today()
			changed.emit()
		return str(tale.hearsay)
	# word of something real out there not found yet: a rock worth a look
	# (from someone who knows rocks), or a hidden find, this area's first
	var words: Array[Array] = []
	var rocks := get_node_or_null("/root/RockNotes")
	if rocks and bool(meeting.get("rocks", false)):
		for note_id: String in _rock_tips:
			var note: Dictionary = rocks.get_note(note_id)
			if not note.is_empty() and not rocks.is_noted(note_id):
				words.append([str(note.region), str(_rock_tips[note_id])])
	for find: Dictionary in Finds.all():
		if Finds.is_found(find.id) or Finds.is_cache(find):
			continue
		var text := str(_find_tips.get(find.id, ""))
		if text == "" and str(find.get("rumor", "")) != "":
			text = "Here's something I heard on the trail. %s" % find.rumor
		if text != "" and (find.region == region_id or find.region in WILD):
			words.append([str(find.region), text])
	var here := words.filter(func(w: Array) -> bool: return w[0] == region_id)
	var pick_from: Array = here if not here.is_empty() and rng.randf() < 0.6 else words
	if not pick_from.is_empty():
		return str(pick_from[rng.randi_range(0, pick_from.size() - 1)][1])
	if not unmet.is_empty():
		var tale: Dictionary = unmet[rng.randi_range(0, unmet.size() - 1)]
		heard[tale.id] = Friendship.today()
		return str(tale.hearsay)
	return ""


# --- helpers -------------------------------------------------------------

static func _said(who: String, texts: Array) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	for text in texts:
		lines.append({"speaker": who, "text": str(text)})
	return lines


static func _item_name(id: String) -> String:
	var item := ItemDB.get_item(id)
	return item.display_name if item else id


static func _have_wanted(entry: Dictionary) -> String:
	for id: String in Happenings.wanted(entry):
		if Inventory.count(id) > 0:
			return id
	return ""


## Adds [param items] ({item or gear id: count}) and names them.
static func _hand_over(items: Dictionary) -> PackedStringArray:
	var got := PackedStringArray()
	for item_id: String in items:
		var amount := int(items[item_id])
		var gear: GearData = Gear.get_gear(item_id)
		if gear:
			Gear.add(item_id, amount)
			got.append(ItemDB.count_name(amount, gear.display_name))
		else:
			Inventory.add(item_id, amount)
			got.append(ItemDB.count_name(amount, _item_name(item_id)))
	return got


func save_data() -> Dictionary:
	return {"tales": tales, "heard": heard, "met": met, "day": day_of, "out": out_today, "done": done_today}


func load_data(data: Dictionary) -> void:
	tales = {}
	var saved: Dictionary = data.get("tales", {})
	for key in saved:
		if _tale_by_id.has(str(key)) and saved[key] is Dictionary:
			var state: Dictionary = saved[key].duplicate()
			state.ch = int(state.get("ch", 0))
			state.since = int(state.get("since", 0))
			tales[str(key)] = state
	heard = {}
	for key in data.get("heard", {}):
		if _tale_by_id.has(str(key)):
			heard[str(key)] = int(data.heard[key])
	met = {}
	for key in data.get("met", {}):
		if _meeting_by_id.has(str(key)):
			met[str(key)] = int(data.met[key])
	day_of = int(data.get("day", -1))
	out_today = {}
	var out: Dictionary = data.get("out", {})
	for key in out:
		if _meeting_by_id.has(str(out[key])):
			out_today[str(key)] = str(out[key])
	done_today = PackedStringArray(data.get("done", []))
	changed.emit()
