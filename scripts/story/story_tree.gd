class_name StoryTree
extends RefCounted
## The shape of the story (STORY.md, "The story tree"). The trunk is the
## search for the lost Guardian: Galen Clark hands over his Register on the
## first morning, and the story ends in the cave under the Royal Arches. Four
## branches grow off it, and each one feeds the trunk with sightings of the
## missing Guardian (GuardianSearch.SIGHTINGS):
##
##   climbing     the guidebook's tick list: the history of Yosemite climbing,
##                route by route, from Firefall Slab to the Nose and the ice
##   naturalist   the press book and the field log: the park's plants and
##                animals, life zone by life zone
##   camera       Ansel Adams's camera: being in the right place in the right
##                light
##   backcountry  nights out, the wilderness and the High Sierra Camps
##
## A quest's branch comes from its flags and ids (branch_of), so new quests
## join their branch without being listed here, unless they're backcountry
## quests that aren't named after a High Sierra Camp. The finale needs what
## lost_guardian.tres requires; the camera stays optional (Cory, 2026-11-30)
## but still shows up in the cave.

## The trunk's own quests, in story order: the Register, the stacked-shut
## cave behind the Ahwahnee that won't let you in, asking after the first
## sightings, the gap under the Royal Arches, the Guardian's Rounds
## (Clark's errand to the High Sierra Camps, where it exists), the last page
## and the cave.
const TRUNK := ["clark_register", "clark_cave", "clark_asking_after", "clark_under_arches", "clark_guardian_rounds",
	"clark_last_page", "lost_guardian"]

const BRANCHES: Array[Dictionary] = [
	{"id": "climbing", "name": "The tick list",
		"blurb": "The history of climbing in Yosemite, route by route, from Firefall Slab to the Nose and the Lyell ice.",
		"mirror": "On the walls"},
	{"id": "naturalist", "name": "The press book and field log",
		"blurb": "The park's plants and animals, from the foothills at El Portal to the alpine.",
		"mirror": "In the press book"},
	{"id": "camera", "name": "Ansel's camera",
		"blurb": "Photographs from Ansel Adams's shot list: the right place, at the right hour.",
		"mirror": "Through the lens"},
	{"id": "backcountry", "name": "The backcountry",
		"blurb": "Nights out in the wilderness, the trails over the crest, and the High Sierra Camps.",
		"mirror": "In the backcountry"},
]

## Trunk beats Clark offers only on the way to the last page: once it's
## written, they'd be news about a book that's already finished.
const BEFORE_LAST_PAGE := ["clark_asking_after", "clark_under_arches"]

## Backcountry quests whose ids don't say so: nights out, permits, the camps
## and the trails between them.
const BACKCOUNTRY := [
	"hodges_first_night", "hodges_pack_setup", "hodges_through_hike", "anderson_cables",
	"muir_south_dome", "kochakji_general_delivery", "kochakji_camp_mail", "kochakji_sign_raid",
	"curry_marys_lake", "curry_six_days", "hodges_patrol_log", "matthes_highest_camp",
	"hodges_blaze_government", "hodges_blaze_sheep", "hodges_blaze_gap",
]


## The branch [param quest_id] belongs to: "trunk", one of BRANCHES' ids, or
## "" for a side story.
static func branch_of(quest_id: String) -> String:
	if quest_id in TRUNK:
		return "trunk"
	var quest := QuestLog.get_quest(quest_id)
	if quest == null:
		return ""
	if quest.main_line:
		return "climbing"
	if quest.press_line:
		return "naturalist"
	if quest_id.begins_with("ansel_"):
		return "camera"
	if quest_id in BACKCOUNTRY:
		return "backcountry"
	return ""


static func is_trunk(quest_id: String) -> bool:
	return quest_id in TRUNK


## BRANCHES' entry for [param id], or {}.
static func branch(id: String) -> Dictionary:
	for entry: Dictionary in BRANCHES:
		if entry.id == id:
			return entry
	return {}


## The quests on branch [param id] that exist in this build, in QuestLog order.
static func quests_in(id: String) -> Array[QuestData]:
	var out: Array[QuestData] = []
	for quest: QuestData in QuestLog.QUESTS:
		if branch_of(quest.id) == id:
			out.append(quest)
	return out


## Branch [param id]'s quests done, and of how many.
static func progress(id: String) -> Vector2i:
	var quests := quests_in(id)
	var done := quests.filter(func(q: QuestData) -> bool: return QuestLog.is_completed(q.id)).size()
	return Vector2i(done, quests.size())


## Branch [param id]'s next step as {"quest", "objective"}: a quest under way,
## else one someone would start with you now, else who has more once
## something else is done. {} when the branch is finished.
static func next_step(id: String) -> Dictionary:
	if id == "climbing":
		var main := QuestLog.main_objective()
		if not main.is_empty() and branch_of(main.quest.id) == "climbing":
			return main
	if id == "naturalist":
		var press := QuestLog.press_objective()
		if not press.is_empty():
			return press
	var quests := quests_in(id)
	for quest in quests:
		if QuestLog.active.has(quest.id):
			return {"quest": quest, "objective": QuestLog.objective_text(quest)}
	for quest in quests:
		if not QuestLog.is_completed(quest.id) and QuestLog.available_from(quest.giver) == quest:
			return {"quest": quest, "objective": "Talk to %s" % QuestLog._who_and_where(quest.giver)}
	for quest in quests:
		if QuestLog.is_completed(quest.id) or QuestLog.active.has(quest.id):
			continue
		if Array(quest.requires).all(QuestLog.is_completed):
			# Ready but for the season.
			var giver := QuestLog.get_character(quest.giver)
			return {"quest": quest, "objective": "%s has this in another season" % (giver.display_name if giver else quest.giver)}
		var gate := QuestLog._first_open(quest)
		if gate == quest:
			continue
		return {"quest": quest, "objective": "%s has more once you've finished \"%s\"" % [
			QuestLog._who_and_where(quest.giver), gate.title]}
	return {}


## What the cave still waits on: one row per quest the finale requires, as
## {"quest", "done", "branch" (a BRANCHES name, or "The Register")}.
static func finale_needs() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var finale := QuestLog.get_quest(QuestLog.FINALE_QUEST)
	if finale == null:
		return out
	for id: String in finale.requires:
		var quest := QuestLog.get_quest(id)
		if quest == null:
			continue
		var where := branch(branch_of(id))
		var label: String = where.name if not where.is_empty() else "The Register"
		if id == QuestLog.LAST_PAGE_QUEST:
			label = "The Register"
		out.append({"quest": quest, "done": QuestLog.is_completed(id), "branch": label})
	return out


## What the cave behind the Ahwahnee waits on, told as the story, one line a
## quest the finale needs: what Clark hoped you'd learn about the Guardian,
## and whether you have. quest id -> [still to come, done].
const CAVE_STORY := {
	"clark_last_page": [
		"Clark's Register is still filling up with what people tell you about the Guardian.",
		"The Register is written, down to its last page."],
	"enid_full_press": [
		"Mrs. Michael's old sheets, labeled \"Collected for the Guardian of Yosemite\", are still waiting for their plants.",
		"The Guardian's press sheets are full, every one."],
	"clark_guardian_rounds": [
		"There's a walk in the high country Clark keeps asking the packers about.",
		"You've walked the Guardian's rounds of the High Sierra Camps."],
}


## The Quests tab's story of the cave, once Clark has sent you to learn about
## the Guardian (Something Behind the Ahwahnee) and until he sends you in:
## [{"text", "done"}], the first line saying where things stand. [] before
## then, while the cave is still a mystery, and after.
static func cave_story() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not QuestLog.is_completed(QuestLog.CAVE_QUEST) or QuestLog.active.has(QuestLog.FINALE_QUEST) \
			or QuestLog.is_completed(QuestLog.FINALE_QUEST):
		return out
	var needs := finale_needs().filter(func(n: Dictionary) -> bool: return n.quest.id != QuestLog.CAVE_QUEST)
	if needs.all(func(n: Dictionary) -> bool: return n.done):
		out.append({"text": "There's nothing left to ask anyone about the Guardian. Go and see Clark.", "done": true})
		return out
	out.append({"text": "The cave behind the Ahwahnee still won't let you in. Clark thinks it will, once you know enough about the Guardian.", "done": false})
	for need: Dictionary in needs:
		var told: Array = CAVE_STORY.get(need.quest.id, [])
		var text: String = told[1 if need.done else 0] if told.size() == 2 else \
			("" if need.done else "There's more to learn yet from %s." % QuestLog._who_and_where(QuestLog._first_open(need.quest).giver))
		if text != "":
			out.append({"text": text, "done": need.done})
	return out


## The sightings found so far, grouped by the branch of the quest each one
## follows: [{"branch" (BRANCHES entry, or {} for the trunk), "sightings"}],
## in BRANCHES order with the trunk last.
static func sightings_by_branch() -> Array[Dictionary]:
	var groups := {}
	for sighting: Dictionary in GuardianSearch.SIGHTINGS:
		if not QuestLog.is_completed(sighting.quest):
			continue
		var id := branch_of(sighting.quest)
		if id == "":
			id = "trunk"
		if not groups.has(id):
			groups[id] = []
		groups[id].append(sighting)
	var out: Array[Dictionary] = []
	for entry: Dictionary in BRANCHES:
		if groups.has(entry.id):
			out.append({"branch": entry, "sightings": groups[entry.id]})
	if groups.has("trunk"):
		out.append({"branch": {}, "sightings": groups["trunk"]})
	return out
