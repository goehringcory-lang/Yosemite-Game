extends Node
## The High Sierra Camps in the story: the five canvas camps a day's walk
## apart out of Tuolumne Meadows (Glen Aulin, May Lake, Sunrise, Merced Lake
## and Vogelsang), and the things the camp stories wait on.
##
## The camps themselves, their crews and the mule strings that supply them
## belong to HighSierraCamps (scripts/story/high_sierra_camps.gd): it sets
## "hsc_visit_<camp>" when you walk into a camp and "hsc_stay_<camp>" when
## you sleep in one of its beds. This node listens to it and sets what the
## quests (QuestLog.QUESTS, the High Sierra Camps block) ask for on top:
##   MAIL_DELIVERED  Kochakji's mail sack handed to the Glen Aulin crew
##   SUNRISE_DAWN    at Sunrise camp at dawn (a night there counts)
##   LOG_SIGNED      a night at Merced Lake with Ranger Hodges's patrol log
##   LOOP            a night at all five camps (Jennie Curry's map)
##   LOOP_UNBROKEN   all five on one trip, never more than a night between
##                   camps: a gold star on the map in the Logbook
## Until HighSierraCamps exists it stands in for it, from FALLBACK: walking
## into a camp's region is a visit, and a morning that starts there is a stay.

signal changed

const MAIL_SACK := "hsc_mail_sack"
const PATROL_LOG := "hsc_patrol_log"
const MAIL_QUEST := "kochakji_camp_mail"
const LOG_QUEST := "hodges_patrol_log"
const LOOP_QUEST := "curry_six_days"

const MAIL_DELIVERED := "hsc_mail_delivered"
const SUNRISE_DAWN := "hsc_dawn_sunrise"
const LOG_SIGNED := "hsc_merced_log_signed"
const LOOP := "hsc_loop"
const LOOP_UNBROKEN := "hsc_loop_unbroken"

## Which camp the mail goes to, which one has the patrol log's shelf, and
## which one Ansel Adams wants the dawn at.
const MAIL_CAMP := "glen_aulin"
const LOG_CAMP := "merced_lake"
const DAWN_CAMP := "sunrise"
## Dawn at Sunrise (hours, from inclusive, to exclusive).
const DAWN_FROM := 5
const DAWN_TO := 7
## The most days from the first night of a trip round the loop to the last
## that still counts as one go: five nights, and a spare for weather.
const UNBROKEN_DAYS := 6

## The camps in loop order from Tuolumne, with the facts the Logbook shows.
## HighSierraCamps.info() wins where it has the same keys.
const FALLBACK: Array[Dictionary] = [
	{"id": "glen_aulin", "name": "Glen Aulin", "region": "glen_aulin", "elevation_ft": 7800,
		"note": "beside White Cascade on the Tuolumne River"},
	{"id": "may_lake", "name": "May Lake", "region": "may_lake", "elevation_ft": 9270,
		"note": "under Mount Hoffmann; chosen by Mary and Don Tresidder, 1938"},
	{"id": "sunrise", "name": "Sunrise", "region": "sunrise_camp", "elevation_ft": 9400,
		"note": "above Long Meadow; the youngest camp, opened 1961"},
	{"id": "merced_lake", "name": "Merced Lake", "region": "merced_lake", "elevation_ft": 7150,
		"note": "the lowest and oldest; a camp on the lake since 1916"},
	{"id": "vogelsang", "name": "Vogelsang", "region": "vogelsang", "elevation_ft": 10300,
		"note": "the highest; moved up from Boothe Lake to Fletcher Creek in 1940"},
]

## Camp id -> the day (Friendship.today()) of your latest night there.
var stay_days: Dictionary = {}
## The camps slept at on the current trip round, oldest first: a night more
## than one day after the last starts a new trip.
var trip: Array[String] = []
var _trip_last_day := -100

## Stands in for the World in tests (anything with a region).
var world_override: Node

var _registry: Node
var _poll := 0.0


func _ready() -> void:
	add_to_group("persist")
	GameClock.day_started.connect(_on_day_started.unbind(3))
	_hook_registry()


func start_new_game() -> void:
	stay_days = {}
	trip = []
	_trip_last_day = -100
	changed.emit()


## HighSierraCamps, the camps' own autoload, or null while it isn't in the game.
func registry() -> Node:
	if not is_instance_valid(_registry):
		_registry = get_node_or_null("/root/HighSierraCamps")
	return _registry


func _hook_registry() -> void:
	var camps := registry()
	if camps == null:
		return
	if camps.has_signal("camp_stayed") and not camps.camp_stayed.is_connected(_on_stayed):
		camps.camp_stayed.connect(_on_stayed)
	if camps.has_signal("camp_visited") and not camps.camp_visited.is_connected(_on_visited):
		camps.camp_visited.connect(_on_visited)


# ------------------------------------------------------------------ the camps

## The five camps in loop order, each {id, name, region, elevation_ft, note}.
func camps() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for base: Dictionary in FALLBACK:
		var entry := base.duplicate()
		var camps_node := registry()
		if camps_node and camps_node.has_method("info"):
			var info = camps_node.info(base.id)
			if info is Dictionary:
				for key in ["name", "region", "elevation_ft"]:
					if info.has(key) and str(info[key]) != "":
						entry[key] = info[key]
		result.append(entry)
	return result


func camp(id: String) -> Dictionary:
	for entry in camps():
		if entry.id == id:
			return entry
	return {}


## The camp whose region this is, or "".
func camp_in(region_id: String) -> String:
	for entry in camps():
		if entry.region == region_id:
			return entry.id
	return ""


func has_visited(id: String) -> bool:
	return QuestLog.is_unlocked("hsc_visit_" + id) or has_stayed(id)


func has_stayed(id: String) -> bool:
	return QuestLog.is_unlocked("hsc_stay_" + id)


func stayed_count() -> int:
	return camps().filter(func(c: Dictionary) -> bool: return has_stayed(c.id)).size()


func visited_count() -> int:
	return camps().filter(func(c: Dictionary) -> bool: return has_visited(c.id)).size()


# ------------------------------------------------------------------ events

## Walked into camp [param id] (from HighSierraCamps, or the fallback).
func _on_visited(id: String) -> void:
	# Marking twice is harmless, and it keeps the story right when it is told
	# of a visit straight (tests, or a camp without a registry file yet).
	QuestLog.mark_event("hsc_visit_" + id)
	_deliver_mail(id)
	changed.emit()


## Slept a night at camp [param id] and woke there.
func _on_stayed(id: String) -> void:
	QuestLog.mark_event("hsc_stay_" + id)
	var today := Friendship.today()
	stay_days[id] = today
	if today - _trip_last_day > 1:
		trip = []
	_trip_last_day = today
	if id not in trip:
		trip.append(id)
	if id == DAWN_CAMP:
		QuestLog.mark_event(SUNRISE_DAWN)
	if id == LOG_CAMP:
		_sign_log()
	_check_loop()
	changed.emit()


## A new morning: if it starts in a camp (no camp bed calls HighSierraCamps
## yet), that was a night there.
func _on_day_started() -> void:
	_hook_registry()
	if registry() != null:
		return
	var world := _world()
	if world == null or world.region == null:
		return
	var id := camp_in(world.region.region_id)
	if id != "":
		_on_stayed(id)


func _process(delta: float) -> void:
	_poll -= delta
	if _poll > 0.0:
		return
	_poll = 0.5
	var world := _world()
	if world == null or world.region == null:
		return
	var id := camp_in(world.region.region_id)
	if id == "":
		return
	if registry() == null and not QuestLog.is_unlocked("hsc_visit_" + id):
		_on_visited(id)
	else:
		_deliver_mail(id)
	if id == DAWN_CAMP and GameClock.hour_in_range(DAWN_FROM, DAWN_TO) and QuestLog.mark_event(SUNRISE_DAWN):
		changed.emit()


func _world() -> Node:
	if is_instance_valid(world_override):
		return world_override
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group("world")


## At Glen Aulin with Kochakji's sack: the crew takes it.
func _deliver_mail(id: String) -> bool:
	if id != MAIL_CAMP or Inventory.count(MAIL_SACK) == 0 or not QuestLog.active.has(MAIL_QUEST):
		return false
	Inventory.remove(MAIL_SACK, Inventory.count(MAIL_SACK))
	QuestLog.mark_event(MAIL_DELIVERED, "You hand the mail sack to the Glen Aulin crew. One of them, on a first summer away from home, sits down on the dining tent step to read a letter, then reads it again.")
	return true


## A night at Merced Lake with the patrol log: the crew signs it at supper,
## you sign under them, and it goes back on its shelf.
func _sign_log() -> bool:
	if Inventory.count(PATROL_LOG) == 0 or not QuestLog.active.has(LOG_QUEST):
		return false
	Inventory.remove(PATROL_LOG, Inventory.count(PATROL_LOG))
	QuestLog.mark_event(LOG_SIGNED, "At supper the Merced Lake crew signs the patrol log, and you sign under them. It goes back on its shelf in the dining tent, beside the lantern.")
	return true


func _check_loop() -> void:
	if stayed_count() >= FALLBACK.size():
		QuestLog.mark_event(LOOP)
	if trip.size() >= FALLBACK.size():
		QuestLog.mark_event(LOOP_UNBROKEN, "Five camps in one go. Jennie Curry will want to put a gold star on Mary's map for that.")


## Whether you walked the loop in one go.
func walked_unbroken() -> bool:
	return QuestLog.is_unlocked(LOOP_UNBROKEN)


func save_data() -> Dictionary:
	return {"stay_days": stay_days.duplicate(), "trip": trip.duplicate(), "trip_last_day": _trip_last_day}


func load_data(data: Dictionary) -> void:
	stay_days = {}
	var saved = data.get("stay_days", {})
	if saved is Dictionary:
		for id in saved:
			stay_days[str(id)] = int(saved[id])
	trip = []
	for id in data.get("trip", []):
		trip.append(str(id))
	_trip_last_day = int(data.get("trip_last_day", -100))
	changed.emit()
