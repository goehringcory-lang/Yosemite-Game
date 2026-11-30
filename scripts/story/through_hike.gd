extends Node
## Ranger Hodges's permit for the John Muir Trail in the park (autoload
## "ThroughHike", quest "hodges_through_hike"): Happy Isles to Donohue Pass,
## on your own feet, with at least two nights out on the way.
##
## The walk is a line of stretches (STAGES). You start it by walking past the
## Happy Isles sign with the quest open, and it moves on one stretch at a time
## as you walk into an area of the next one (Happy Isles itself starts it): Little Yosemite Valley, then
## Sunrise or Merced Lake, then Cathedral Lakes, Tuolumne Meadows or Vogelsang,
## then Lyell Canyon and the pass. Skipping ahead (a drive up the Tioga Road)
## doesn't move it on: you have to walk back to where you left the trail. So
## the High Sierra Camps are on the way, the marked trail by Sunrise or the
## long way round by Merced Lake and Vogelsang.
##
## Nothing fails. A walk in pieces counts; nights at home just mean it isn't
## "unbroken". Every morning that starts out on the trail (a backcountry area,
## Tuolumne Meadows' backpackers' camp included) is a night out. On the pass,
## with two nights out behind you, it's done (DONE), and if no morning since
## Happy Isles started anywhere else, it was unbroken (UNBROKEN): Hodges
## stamps the permit on your cabin wall in gold, the way Mary's loop map
## gets gold stars.

signal changed

const QUEST := "hodges_through_hike"
const DONE := "jmt_through_hike"
const UNBROKEN := "jmt_unbroken"
## The nights out the permit asks for.
const NIGHTS := 2
## The trail's stretches in order, each the areas that count for it.
const STAGES: Array = [
	["happy_isles"],
	["little_yosemite_valley"],
	["sunrise_camp", "merced_lake"],
	["cathedral_lakes", "tuolumne_meadows", "vogelsang"],
	["lyell_canyon"],
	["donohue_pass"],
]
## Where the walk ends: you have to come within REACH of it.
const END_PLACE := "Donohue Pass"
const REACH := 260.0
## Areas a morning can start in and still be a night out on the trail, on
## top of the backcountry (Backcountry.REGIONS).
const TRAIL_TOWNS := ["tuolumne_meadows"]

## The last stretch reached (index in STAGES), or -1 before you've started.
var stage := -1
var nights := 0
var unbroken := true
## Stands in for the World in tests (anything with region and player).
var world_override: Node

var _poll := 0.0
var _told_nights := false


func _ready() -> void:
	add_to_group("persist")
	GameClock.day_started.connect(_on_day_started.unbind(3))


func start_new_game() -> void:
	stage = -1
	nights = 0
	unbroken = true
	_told_nights = false
	changed.emit()


func started() -> bool:
	return stage >= 0


func is_done() -> bool:
	return QuestLog.is_unlocked(DONE)


## Where you've got to, for the Journal: "" before the start.
func progress_text() -> String:
	if is_done():
		return "Happy Isles to Donohue Pass: walked%s." % (", in one go" if QuestLog.is_unlocked(UNBROKEN) else "")
	if not started():
		return ""
	return "So far: %d of %d stretches, %d night%s out%s" % [
		stage, STAGES.size() - 1, nights, "" if nights == 1 else "s", "" if unbroken else ", in pieces"]


func _active() -> bool:
	return QuestLog.active.has(QUEST) and not is_done()


## Which stretch an area belongs to, or -1.
static func stage_of(region_id: String) -> int:
	for i in STAGES.size():
		if region_id in STAGES[i]:
			return i
	return -1


## You're in [param region_id]: moves the walk on. Returns true if it moved.
func walk_into(region_id: String) -> bool:
	if not _active():
		return false
	var at := stage_of(region_id)
	if not started():
		if at != 0:
			return false
		stage = 0
		nights = 0
		unbroken = true
		if is_inside_tree():
			get_tree().call_group("hud", "show_message", "The Happy Isles trail sign: Nevada Fall, Little Yosemite Valley, Tuolumne Meadows. Hodges's permit is in your pocket. The John Muir Trail starts here.")
		changed.emit()
		return true
	if at == stage + 1:
		stage = at
		changed.emit()
		return true
	return false


## Standing on the pass: done, if the nights are there.
func reach_pass() -> bool:
	if not _active() or stage != STAGES.size() - 1:
		return false
	if nights < NIGHTS:
		if not _told_nights and is_inside_tree():
			_told_nights = true
			get_tree().call_group("hud", "show_message", "You've come fast: %d night%s out, and Hodges's permit asks for %d. Camp up here, or on the way back, and stand on the pass again in the morning." % [nights, "" if nights == 1 else "s", NIGHTS])
		return false
	QuestLog.mark_event(DONE, "Donohue Pass, 11,056 feet. Behind you, thirty-seven miles of the John Muir Trail and all of Lyell Canyon. Ahead, past the boundary sign, the Ansel Adams Wilderness.")
	if unbroken:
		QuestLog.mark_event(UNBROKEN, "And never a night under a roof of your own since Happy Isles. Ranger Hodges will want her gold stamp for that.")
	changed.emit()
	return true


## A new morning: out on the trail, that was a night out; anywhere else, the
## walk goes on in pieces.
func morning_in(region_id: String) -> void:
	if not _active() or not started():
		return
	if Backcountry.is_backcountry(region_id) or region_id in TRAIL_TOWNS:
		nights += 1
		_told_nights = false
	else:
		unbroken = false
	changed.emit()


func _on_day_started() -> void:
	var world := _world()
	if world == null or world.region == null:
		return
	morning_in(world.region.region_id)


func _process(delta: float) -> void:
	_poll -= delta
	if _poll > 0.0:
		return
	_poll = 0.5
	if not _active():
		return
	var world := _world()
	if world == null or world.region == null:
		return
	var region_id: String = world.region.region_id
	walk_into(region_id)
	if stage == STAGES.size() - 1 and _near(world, END_PLACE):
		reach_pass()


## Whether the player stands within REACH of the region's place [param name].
func _near(world: Node, name: String) -> bool:
	var player = world.get("player")
	if player == null:
		return false
	for place in world.region.get_places():
		if place.display_name == name and place.global_position.distance_to(player.global_position) <= REACH:
			return true
	return false


func _world() -> Node:
	if is_instance_valid(world_override):
		return world_override
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group("world")


func save_data() -> Dictionary:
	return {"stage": stage, "nights": nights, "unbroken": unbroken}


func load_data(data: Dictionary) -> void:
	stage = int(data.get("stage", -1))
	nights = int(data.get("nights", 0))
	unbroken = bool(data.get("unbroken", true))
	_told_nights = false
	changed.emit()
