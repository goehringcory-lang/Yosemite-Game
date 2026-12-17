class_name QuestSights
extends Node
## Things a quest sends you to go and see: stand by a sign or a railing
## while the quest is open and the sight is marked (a QuestLog unlock an
## "unlocked" step waits on), with a line on the HUD saying what you saw.
##
## StoryContent adds one of these to every region that has a sight in it
## (attach). John Salathé's "The Lost Arrow" asks for the spire from
## Yosemite Point; François Matthes's "An Inch a Day" for John Muir's stake
## line on the Maclure Glacier, which wants an ice axe and crampons in your
## gear bag; and his "The Little Ice Age" for a round of three (ROUNDS): the
## kettle ponds in Dana Meadows, Upper Gaylor Lake and Mono Pass, in any
## order. A round's own ability is marked when the last of its sights is.
##
## The map's pin follows the next sight of a round still to see
## (QuestTarget.ability_region, Tracker._step_spot), and the quest list
## counts them (QuestLog.objective_text).

## Every sight: the unlock it marks, the quest that asks for it, the region
## and the node there to stand by, what the HUD says, and optionally the
## gear you must be carrying ("needs", with "lacking" said once a visit
## when you aren't) and the round it's part of.
const SIGHTS: Array[Dictionary] = [
	{"event": "saw_lost_arrow", "quest": "salathe_lost_arrow", "region": "yosemite_point", "node": "YosemitePointSign",
		"note": "Below the railing the Lost Arrow stands clear of the wall, a blade of granite with the whole Valley under it. Far down, a notch joins it to the cliff. Tell John Salathé what you saw."},
	{"event": "maclure_line_sighted", "quest": "matthes_inch_a_day", "region": "donohue_pass", "node": "MaclureSign",
		"needs": ["ice_axe", "crampons"],
		"lacking": "The Maclure ice is hard and steep. Sighting John Muir's line wants an ice axe and crampons in your gear bag.",
		"note": "You kick steps out onto the Maclure ice and sight across it. Where John Muir's stakes stood, the cracks in the ice bend downhill in the middle like a drawn bow. Tell François Matthes."},
	{"event": "saw_dana_kettles", "quest": "matthes_little_ice_age", "region": "tioga_pass", "node": "DanaMeadowsSign", "round": "old_ice_round",
		"name": "Dana Meadows",
		"note": "Kettle ponds in the meadow, each one a hollow where a block of the old ice melted. Sedge crowds every shore, and the boulders around them are gray with lichen."},
	{"event": "saw_gaylor_basin", "quest": "matthes_little_ice_age", "region": "gaylor_lakes", "node": "UpperGaylorSign", "round": "old_ice_round",
		"name": "Upper Gaylor Lake",
		"note": "Upper Gaylor Lake fills a bowl the old ice scooped out of the rock. Whitebark pines have had time to root all along its shore."},
	{"event": "saw_mono_pass_ice", "quest": "matthes_little_ice_age", "region": "mono_pass", "node": "MonoPassSign", "round": "old_ice_round",
		"name": "Mono Pass",
		"note": "From Mono Pass the old ice went east, down Bloody Canyon toward Mono Lake. The stones it left up here are rounded and gray with lichen, and old pines are rooted among them."},
]
## A round of sights seen in any order: its ability, and what the HUD adds
## when the last one is seen.
const ROUNDS := {
	"old_ice_round": "That's all three. Tell François Matthes what has grown on the old ice's work.",
}
## How near the node you stand for the sight to count, in pixels.
const REACH := 112.0

var region: Region
var _wait := 0.0
## Sights whose "lacking" line has been said this visit.
var _told: Dictionary = {}


## The sights in [param region_id].
static func in_region(region_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for sight: Dictionary in SIGHTS:
		if sight.region == region_id:
			out.append(sight)
	return out


## Adds a watcher to [param region] if anything in it is a sight.
static func attach(region: Region) -> void:
	if in_region(region.region_id).is_empty() or region.has_node("QuestSights"):
		return
	var sights := QuestSights.new()
	sights.name = "QuestSights"
	sights.region = region
	region.add_child(sights)


## The sights of the round [param ability] names (none if it isn't one).
static func round_sights(ability: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for sight: Dictionary in SIGHTS:
		if str(sight.get("round", "")) == ability:
			out.append(sight)
	return out


## How many of a round's sights you've seen.
static func round_seen(ability: String) -> int:
	var seen := 0
	for sight: Dictionary in round_sights(ability):
		if QuestLog.is_unlocked(sight.event):
			seen += 1
	return seen


## The next sight of a round not yet seen, {} when they all are (or
## [param ability] isn't a round).
static func next_in_round(ability: String) -> Dictionary:
	for sight: Dictionary in round_sights(ability):
		if not QuestLog.is_unlocked(sight.event):
			return sight
	return {}


## " (1 of 3)" for a round's step in the quest list, "" for anything else.
static func progress_text(ability: String) -> String:
	var sights := round_sights(ability)
	if sights.is_empty():
		return ""
	return " (%d of %d)" % [round_seen(ability), sights.size()]


## Marks [param sight] seen, as standing by it does: true the first time.
## The last sight of a round marks the round too.
static func see(sight: Dictionary) -> bool:
	var note: String = sight.note
	var round_id := str(sight.get("round", ""))
	var last := round_id != "" and round_seen(round_id) == round_sights(round_id).size() - 1 and not QuestLog.is_unlocked(sight.event)
	if last:
		note += " " + str(ROUNDS[round_id])
	if not QuestLog.mark_event(sight.event, note):
		return false
	if last:
		QuestLog.mark_event(round_id)
	return true


## Whether you carry everything [param sight] asks for.
static func equipped(sight: Dictionary) -> bool:
	for id: String in sight.get("needs", []):
		if Gear.carried(id) <= 0:
			return false
	return true


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.4
	if region == null:
		return
	var world := get_tree().get_first_node_in_group("world")
	if world == null or world.get("player") == null:
		return
	for sight: Dictionary in in_region(region.region_id):
		if not QuestLog.active.has(sight.quest) or QuestLog.is_unlocked(sight.event):
			continue
		var node := region.find_child(str(sight.node), true, false) as Node2D
		if node == null or (world.player.global_position - node.global_position).length() > REACH:
			_told.erase(sight.event)
			continue
		if not equipped(sight):
			if not _told.has(sight.event):
				_told[sight.event] = true
				get_tree().call_group("hud", "show_message", str(sight.lacking))
			continue
		see(sight)
