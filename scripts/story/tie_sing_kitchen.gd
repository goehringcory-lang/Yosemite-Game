extends Node
## Tie Sing's kitchen (autoload "TieSingKitchen"): the U.S. Geological
## Survey's camp cook at Ostrander Lake, his stove, and the three summer
## stories about cooking well a long way from any road.
##
##   1. "The Survey's Cook" (François Matthes, Geology Hut): carry the
##      Chief's letter and a tin of baking powder up the Ostrander Lake Trail.
##   2. "Bread at Eight Thousand Feet" (Tie Sing): carry dried fruit and
##      pilot bread up from the Valley, and steam a plum pudding on his stove.
##      He gives you a sourdough crock for your cabin kitchen.
##   3. "White Linen on the Rim" (Tie Sing): a night at the Survey camp, then
##      lunch carried out along the rim to Matthes at his plane table on Taft
##      Point, the table laid with a linen cloth. A linen cloth for your cabin
##      table, the camp apple pie, and the kitchen stays yours.
##
## The plum pudding is made only on a stove (SurveyStove), and the only one
## in the park is the Survey's. Until the third story is done it is Tie
## Sing's, and you cook on it only while one of his stories is under way.
## After it the kitchen stays set up for you every summer and fall, with or
## without the Survey in camp (it's struck for the winter): food that keeps
## for weeks, cooked a long walk from any road. See STORY.md and docs/CAST.md.
##
## The one thing tracked here is the night at the Survey camp: a morning
## that starts at Ostrander Lake while "White Linen on the Rim" waits on it
## (NIGHT, kept in QuestLog.unlocks, so nothing is saved here).

const REGION := "ostrander_lake"
const MATTHES_QUEST := "tie_sing_survey_cook"
const BREAD_QUEST := "tie_sing_bread"
const LINEN_QUEST := "tie_sing_white_linen"
const QUESTS := [MATTHES_QUEST, BREAD_QUEST, LINEN_QUEST]
## Kept in QuestLog.unlocks: a night at the Survey camp for the linen story.
const NIGHT := "tie_sing_night_ostrander"
## The step of LINEN_QUEST that waits on the night.
const NIGHT_STEP := 0
const NIGHT_NOTE := "Before light: the stove ticking, coffee, and Tie Sing already at work under the fly. The pudding steamed all night."

## Stands in for the World in tests (anything with a region).
var world_override: Node


func _ready() -> void:
	GameClock.day_started.connect(_on_day_started.unbind(3))


## True if you may cook on the Survey's stove now, and if not, why not
## ("" when you may).
static func stove_refusal() -> String:
	if GameClock.season == GameClock.Season.WINTER:
		return "The Survey's kitchen is struck for the winter. The stove sits under a tarp, under the snow."
	if QuestLog.is_completed(LINEN_QUEST):
		return ""
	if QuestLog.active.has(BREAD_QUEST) or QuestLog.active.has(LINEN_QUEST):
		return ""
	if QuestLog.is_completed(BREAD_QUEST):
		return "Tie Sing's stove. He's got the Survey's supper on it. Ask him if there's something he wants carried."
	return "Tie Sing's stove: sheet iron, a stovepipe, and a pot that's always on. It cooks for the Survey."


static func stove_open() -> bool:
	return stove_refusal() == ""


## A new morning: at the Survey camp, with the linen story waiting on the
## night, that was the night.
func morning_in(region_id: String) -> bool:
	if region_id != REGION or QuestLog.active.get(LINEN_QUEST, -1) != NIGHT_STEP:
		return false
	return QuestLog.mark_event(NIGHT, NIGHT_NOTE)


func _on_day_started() -> void:
	var world := _world()
	if world == null or world.get("region") == null:
		return
	morning_in(world.region.region_id)


func _world() -> Node:
	if is_instance_valid(world_override):
		return world_override
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group("world")
