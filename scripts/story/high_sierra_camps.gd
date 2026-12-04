extends Node
## The five High Sierra Camps out of Tuolumne Meadows: Glen Aulin, May Lake,
## Sunrise, Merced Lake and Vogelsang. Canvas tent cabins, a dining tent and
## a cook stove a day's walk apart in the high country, reached only on foot,
## and kept in food, propane and clean linen all summer by mule strings from
## the Tuolumne Meadows Stables (PackTrains) and run by small seasonal crews
## (CampCrews).
##
## Each camp is one file, res://data/park/high_sierra_camps/<id>.json, kept
## by whoever builds that camp's area:
##   id            "vogelsang" (the file's name)
##   name          "Vogelsang High Sierra Camp"
##   short         "Vogelsang"
##   region        the area the camp stands in ("vogelsang", "sunrise_camp")
##   elevation_ft  10130
##   lonlat        [lon, lat] of the dining tent
##   opened        the year the camp first opened
##   guests        how many guests a night it sleeps
##   miles         trail miles from Tuolumne Meadows (the loop's way in)
##   trail         a line on the way in: "Up Rafferty Creek and over Tuolumne Pass"
##   order         its place around the loop from Tuolumne, 1 to 5
##   markers       the camp's markers in its region (Region.get_spawn), by
##                 role; "camp" (the middle of it), "dining_tent", "kitchen"
##                 (the cook tent's door) and "corral" (where the mule string
##                 unloads) are needed; "arrival" (where the trail comes in)
##                 and "store" are optional
##   blurb         a sentence or two about the place, for signs and the journal
##
##   opens         [season, day] it opens for guests: [1, 6] is Summer 6
##                 (Summer 1, with the road, if it has none)
##
## A camp is open (staffed, the mules running, beds made) from its opening
## day to the first days of fall; out of season the cabins are struck and
## the crew gone, as in the real park, where the camps run about July to
## mid September. They don't all open with the Tioga Road: once the road's
## through, the setup crew (CampSetupCrew), Teamsters in brown shirts, walks
## out from Tuolumne and puts the camps up one after another round the loop,
## SETUP_DAYS at each, so the last opens near midsummer. Hike out early in
## summer and you find them at it (setting_up), and partying a little after
## the day's work.
##
## Being at a camp and sleeping there set quest abilities (QuestLog.unlocks,
## so they're saved with the quests): "hsc_visit_<id>" the first time you
## come into its area, "hsc_stay_<id>" the first night you sleep there. A
## camp's bed calls stay().

## Each time you come into camp [param id]'s area (not only the first).
signal camp_visited(id: String)
## Each night you sleep at camp [param id] (not only the first).
signal camp_stayed(id: String)

const DIR := "res://data/park/high_sierra_camps"
## Where the camp files are read from (tests point it at their own).
var dir_path := DIR
## Around the loop from Tuolumne, the way the camps' own guides walk it.
const LOOP := ["glen_aulin", "may_lake", "sunrise", "merced_lake", "vogelsang"]
const NEEDED_MARKERS := ["camp", "dining_tent", "kitchen", "corral"]
## Open through summer and this many days into fall.
const FALL_DAYS_OPEN := 10
## A camp with no "opens" opens with the road.
const DEFAULT_OPENS := [1, 1]
## The setup crew is at a camp this many days before it opens.
const SETUP_DAYS := 2
## What a camp is doing on a day (phase_on).
const CLOSED := "closed"
const SETTING_UP := "setting_up"
const OPEN := "open"

var _camps: Dictionary = {}
var _by_region: Dictionary = {}
var _world: Node = null
## The camp whose area you were last in, so a visit counts once per arrival.
var _in_camp := ""


func _ready() -> void:
	reload()


func start_new_game() -> void:
	_in_camp = ""
	_world = null


## Reads the camp files again (tests and tools that write one).
func reload() -> void:
	_camps.clear()
	_by_region.clear()
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	var files := dir.get_files()
	files.sort()
	for file in files:
		if not file.ends_with(".json"):
			continue
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(dir_path + "/" + file))
		if not parsed is Dictionary:
			push_error("High Sierra Camp file %s isn't a JSON object" % file)
			continue
		var camp: Dictionary = parsed
		camp.id = file.get_basename()
		_camps[camp.id] = camp
		if camp.has("region"):
			_by_region[camp.region] = camp.id


## Ids of the camps there are files for, in loop order (then any others).
func all() -> Array[String]:
	var out: Array[String] = []
	for id in LOOP:
		if _camps.has(id):
			out.append(id)
	var rest := _camps.keys()
	rest.sort()
	for id: String in rest:
		if not id in out:
			out.append(id)
	return out


## The camp's file as a Dictionary (see the top), or {} for no such camp.
func info(id: String) -> Dictionary:
	return _camps.get(id, {})


func has_camp(id: String) -> bool:
	return _camps.has(id)


func region_of(id: String) -> String:
	return str(info(id).get("region", ""))


## The camp in [param region_id], or "".
func camp_in(region_id: String) -> String:
	return _by_region.get(region_id, "")


## The marker the camp uses for [param role] ("camp", "corral", ...), or ""
## if it has none.
func marker(id: String, role: String) -> String:
	return str(info(id).get("markers", {}).get(role, ""))


## True if the camp's area is in the game (its region scene exists).
func is_built(id: String) -> bool:
	var region := region_of(id)
	return region != "" and ResourceLoader.exists("res://scenes/regions/%s.tscn" % region)


## The [season, day] camp [param id] opens for guests (its file's "opens").
func opens(id: String) -> Array:
	var at = info(id).get("opens", DEFAULT_OPENS)
	return [int(at[0]), int(at[1])] if at is Array and at.size() == 2 else DEFAULT_OPENS.duplicate()


## The [season, day] the setup crew gets to camp [param id] (SETUP_DAYS
## before it opens).
func setup_starts(id: String) -> Array:
	var at := opens(id)
	return _day_of_year(_ordinal(at[0], at[1]) - SETUP_DAYS)


## The last day of the camps' season, [season, day].
static func closes() -> Array:
	return [GameClock.Season.FALL, FALL_DAYS_OPEN]


## What camp [param id] is doing on [param season], [param day]: OPEN
## (from its opening day to closes()), SETTING_UP (the SETUP_DAYS before,
## with the crew there), else CLOSED.
func phase_on(id: String, season: int, day: int) -> String:
	var at := _ordinal(season, day)
	var shut: Array = closes()
	var open_at: Array = opens(id)
	if at >= _ordinal(open_at[0], open_at[1]) and at <= _ordinal(shut[0], shut[1]):
		return OPEN
	if at >= _ordinal(open_at[0], open_at[1]) - SETUP_DAYS and at < _ordinal(open_at[0], open_at[1]):
		return SETTING_UP
	return CLOSED


func phase(id: String) -> String:
	return phase_on(id, GameClock.season, GameClock.day)


## The camp the setup crew is putting up on [param season], [param day], or "".
func setting_up_on(season: int, day: int) -> String:
	for id in all():
		if phase_on(id, season, day) == SETTING_UP:
			return id
	return ""


## True if camp [param id] is open on [param season], [param day]. With no
## id, if any camp is ("all": if every one is).
func is_open_on(season: int, day: int, id := "") -> bool:
	if id == "all":
		return not _camps.is_empty() and all().all(func(c: String) -> bool: return phase_on(c, season, day) == OPEN)
	if id != "" and _camps.has(id):
		return phase_on(id, season, day) == OPEN
	if _camps.is_empty():
		return _open_in_window(season, day, DEFAULT_OPENS)
	for c in all():
		if phase_on(c, season, day) == OPEN:
			return true
	return false


## True if camp [param id] is open today (no id: any camp; "all": every one).
func is_open(id := "") -> bool:
	return is_open_on(GameClock.season, GameClock.day, id)


## The first camp to open each year, [season, day] (the camps' season starts).
func first_opening() -> Array:
	var best: Array = []
	for id in all():
		var at := opens(id)
		if best.is_empty() or _ordinal(at[0], at[1]) < _ordinal(best[0], best[1]):
			best = at
	return best if not best.is_empty() else DEFAULT_OPENS.duplicate()


## "Summer 6".
static func opening_text(at: Array) -> String:
	return "%s %d" % [GameClock.SEASON_NAMES[at[0]], at[1]]


static func _open_in_window(season: int, day: int, from: Array) -> bool:
	var at := _ordinal(season, day)
	var shut: Array = closes()
	return at >= _ordinal(from[0], from[1]) and at <= _ordinal(shut[0], shut[1])


static func _ordinal(season: int, day: int) -> int:
	return season * GameClock.DAYS_PER_SEASON + day - 1


static func _day_of_year(ordinal: int) -> Array:
	var o := posmod(ordinal, 4 * GameClock.DAYS_PER_SEASON)
	return [o / GameClock.DAYS_PER_SEASON, o % GameClock.DAYS_PER_SEASON + 1]


func has_visited(id: String) -> bool:
	return QuestLog.is_unlocked("hsc_visit_" + id)


func has_stayed(id: String) -> bool:
	return QuestLog.is_unlocked("hsc_stay_" + id)


func visited_count() -> int:
	return all().filter(has_visited).size()


func stayed_count() -> int:
	return all().filter(has_stayed).size()


## Records arriving at camp [param id]. Returns true the first time.
func visit(id: String) -> bool:
	if not has_camp(id):
		return false
	var first := QuestLog.mark_event("hsc_visit_" + id)
	camp_visited.emit(id)
	return first


## Sleeps the night at camp [param id], waking at its "camp" marker (or
## [param wake_spawn]). Its bed calls this. Returns false if the camp is
## closed or the World is busy.
func stay(id: String, wake_spawn := "") -> bool:
	var world := _find_world()
	if world == null or not has_camp(id) or not is_open(id) or world.get("_busy"):
		return false
	QuestLog.mark_event("hsc_stay_" + id)
	GuardianRounds.stayed_at(id)
	camp_stayed.emit(id)
	var spawn := wake_spawn if wake_spawn != "" else marker(id, "camp")
	world.sleep(false, spawn)
	return true


## Problems with the camp files: missing fields or markers named that the
## camp's region scene doesn't have (for tests/high_sierra_camps_test).
func check() -> PackedStringArray:
	var problems := PackedStringArray()
	for id in all():
		var camp := info(id)
		for field in ["name", "region", "elevation_ft", "lonlat", "markers"]:
			if not camp.has(field):
				problems.append("%s: no %s" % [id, field])
		for role in NEEDED_MARKERS:
			if marker(id, role) == "":
				problems.append("%s: no %s marker" % [id, role])
		if not is_built(id):
			continue
		var text := FileAccess.get_file_as_string("res://scenes/regions/%s.tscn" % region_of(id))
		for role: String in camp.get("markers", {}):
			var name := marker(id, role)
			if text.find('[node name="%s"' % name) < 0 and not _in_overlays(region_of(id), name):
				problems.append("%s: marker %s (%s) isn't in %s" % [id, name, role, region_of(id)])
	return problems


func _in_overlays(region: String, name: String) -> bool:
	for dir in ["res://scenes/story/content", "res://scenes/story/dressing", "res://scenes/story/doors"]:
		var path := "%s/%s.tscn" % [dir, region]
		if FileAccess.file_exists(path) and FileAccess.get_file_as_string(path).find('[node name="%s"' % name) >= 0:
			return true
	return false


func _process(_delta: float) -> void:
	var world := _find_world()
	if world == null or world.region == null:
		return
	var id := camp_in(world.region.region_id)
	if id != _in_camp:
		_in_camp = id
		if id != "":
			visit(id)


func _find_world() -> Node:
	if not is_instance_valid(_world) or not _world.is_inside_tree():
		_world = get_tree().get_first_node_in_group("world") if is_inside_tree() else null
	return _world
