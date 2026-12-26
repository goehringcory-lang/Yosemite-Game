extends Node
## Who has passed away (autoload "Memorials"), and the gravestones they leave.
##
## The Register's people come from Yosemite's past. When you've finished
## everything one of them had to ask of you, they pass away in the night: the
## morning says so, they're gone from their place, and a gravestone
## (Gravestone) stands there. At the stone you can look back on who they were
## and what you did together.
##
## Only the people in SITES pass: figures from history who have really died.
## Nobody living, and none of the invented staff and visitors. Cory chose on
## 2026-12-26 to include the five Native characters. Their stones keep to what
## the game already says of them, and always say that their people are still
## here (STILL_HERE): one person passing is never a people vanishing.
##
## Nothing is lost when they go. Nobody passes while a story still needs them
## (see is_due), a yearly job of theirs is taken up at the stone from then on
## (QuestLog.talk_to, quiet), and a heart scene you hadn't heard comes back to
## you there as a memory. There are no ghosts (STORY.md): the dead never
## speak. What's left is their stone, and what you remember.

signal changed
## Sent in the night, for each person who passes.
signal passed(character_id: String)

## Where each person's stone stands: "region", "spot" (a marker there) and
## "offset" from it, "near" (the place in words, after "stands"), and "art"
## (which stone; Clark's is the boulder he chose for himself in the
## Yosemite Cemetery, and "node" is the scenery it takes the place of).
const SITES := {
	"dick_leonard": {"region": "yosemite_village", "spot": "camp_4", "offset": Vector2(142, -68), "near": "in Camp 4, below Swan Slab", "art": "gravestone_0"},
	"galen_clark": {"region": "yosemite_village", "node": "ClarkGrave", "near": "in the Yosemite Cemetery, among the sequoias planted there years ago", "art": "headstone_clark"},
	"james_lamon": {"region": "lamon_homestead", "spot": "home", "offset": Vector2(-26, 68), "near": "at the Lamon Homestead, near your cabin", "art": "gravestone_1"},
	"bridget_degnan": {"region": "yosemite_village", "spot": "degnans_bakery", "offset": Vector2(200, -82), "near": "outside Degnan's Bakery in Yosemite Village", "art": "gravestone_2"},
	"jules_eichorn": {"region": "curry_village", "spot": "apron_trailhead", "offset": Vector2(-135, -32), "near": "in Curry Village, at the foot of the Apron trail", "art": "gravestone_0"},
	"bestor_robinson": {"region": "curry_village", "spot": "apron_trailhead", "offset": Vector2(-2, 37), "near": "in Curry Village, at the foot of the Apron trail", "art": "gravestone_1"},
	"jennie_curry": {"region": "curry_village", "spot": "registration_porch", "offset": Vector2(70, 245), "near": "at Camp Curry, by the registration porch", "art": "gravestone_2"},
	"james_mccauley": {"region": "glacier_point", "spot": "apron_top", "offset": Vector2(4, -32), "near": "at Glacier Point, near the rim", "art": "gravestone_1"},
	"enid_michael": {"region": "glacier_point", "spot": "sentinel_dome", "offset": Vector2(32, -16), "near": "at Sentinel Dome", "art": "gravestone_2"},
	"clare_hodges": {"region": "yosemite_village", "spot": "ranger_station", "offset": Vector2(90, -42), "near": "by the ranger station in Yosemite Village", "art": "gravestone_0"},
	"ansel_adams": {"region": "yosemite_village", "spot": "bests_studio", "offset": Vector2(126, -42), "near": "by Best's Studio in Yosemite Village", "art": "gravestone_1"},
	"george_anderson": {"region": "happy_isles", "spot": "arrival", "offset": Vector2(-32, -86), "near": "at Happy Isles, by the trail to Half Dome", "art": "gravestone_0"},
	"royal_robbins": {"region": "the_ahwahnee", "spot": "royal_arches_base", "offset": Vector2.ZERO, "near": "at the base of the Royal Arches, behind the Ahwahnee", "art": "gravestone_2"},
	"john_salathe": {"region": "yosemite_village", "spot": "camp_4", "offset": Vector2(-15, 62), "near": "at Camp 4", "art": "gravestone_1"},
	"warren_harding": {"region": "el_capitan_meadow", "spot": "meadow", "offset": Vector2(-48, -32), "near": "in El Capitan Meadow, facing the Nose", "art": "gravestone_0"},
	"beverly_johnson": {"region": "el_capitan_meadow", "spot": "meadow", "offset": Vector2(92, -108), "near": "in El Capitan Meadow", "art": "gravestone_2"},
	"john_muir": {"region": "tuolumne_meadows", "spot": "cathedral_lakes_trailhead", "offset": Vector2(20, 16), "near": "in Tuolumne Meadows, at the Cathedral Lakes trailhead", "art": "gravestone_1"},
	"thomas_hill": {"region": "wawona", "spot": "hill_studio_door", "offset": Vector2(72, 8), "near": "outside the Hill Studio in Wawona", "art": "gravestone_2"},
	"francois_matthes": {"region": "glacier_point", "spot": "geology_hut_door", "offset": Vector2(72, 8), "near": "by the Geology Hut at Glacier Point", "art": "gravestone_0"},
	"tie_sing": {"region": "ostrander_lake", "spot": "survey_kitchen", "offset": Vector2(0, 8), "near": "at Ostrander Lake, where the Survey camp's kitchen stood", "art": "gravestone_1"},
	"joseph_grinnell": {"region": "tuolumne_meadows", "spot": "soda_springs", "offset": Vector2(-150, -50), "near": "at Soda Springs in Tuolumne Meadows", "art": "gravestone_0"},
	"nic_fiore": {"region": "badger_pass", "spot": "slopes", "offset": Vector2(96, -24), "near": "at Badger Pass, by the Eagle chair", "art": "gravestone_2"},
	"tenaya": {"region": "mirror_lake", "spot": "lakeshore", "offset": Vector2(32, -32), "near": "by Mirror Lake, near Tenaya Creek", "art": "gravestone_0", "still_here": true},
	"maggie_howard": {"region": "yosemite_village", "spot": "indian_village", "offset": Vector2(123, 10), "near": "under the black oaks in Yosemite Village", "art": "gravestone_1", "still_here": true},
	"lucy_telles": {"region": "yosemite_village", "spot": "yosemite_museum", "offset": Vector2(-170, -90), "near": "by the Yosemite Museum", "art": "gravestone_2", "still_here": true},
	"maria_lebrado": {"region": "ahwahnee_meadow", "spot": "meadow", "offset": Vector2(0, -40), "near": "in the meadow by the Ahwahnee", "art": "gravestone_1", "still_here": true},
	"carrie_bethel": {"region": "tuolumne_meadows", "spot": "soda_springs", "offset": Vector2(2, 76), "near": "at Soda Springs in Tuolumne Meadows", "art": "gravestone_2", "still_here": true},
}
## The last word at a Native character's stone (the Yosemite Museum's own).
const STILL_HERE := "Yosemite's Native people are still here. Seven sovereign Tribes keep living ties to the park today, and tell their own stories."
## In a bio, a note to the game's writers rather than to players.
const WRITERS_NOTE := "must be"
## Most people who pass in one night, so a save from before this, with many
## stories already finished, says its goodbyes a morning at a time.
const PER_NIGHT := 1
## Nights someone with a heart scene still to share waits for you to hear it
## from them (after that it's a memory at the stone).
const SCENE_NIGHTS := 3

## character id -> the day they passed: {"year", "season", "day"}.
var gone: Dictionary = {}
## Who passed since you were last told (take_news), saved so a game closed
## at the wrong moment still tells you.
var news: Array[String] = []
## character id -> the day (Friendship.today()) their stories were all done.
var ready_since: Dictionary = {}


func _ready() -> void:
	add_to_group("persist")
	GameClock.day_started.connect(_on_night.unbind(3))


func start_new_game() -> void:
	gone = {}
	news = []
	ready_since = {}
	changed.emit()


## True for the people this can happen to.
static func can_pass(character_id: String) -> bool:
	return SITES.has(character_id)


func is_gone(character_id: String) -> bool:
	return gone.has(character_id)


## True once nothing in the game needs [param character_id] any more: every
## quest they give is finished, no quest you're on or have still to do sends
## you to talk to them, and they aren't out with you or waiting on a board
## note of theirs.
func is_done(character_id: String) -> bool:
	var gives := false
	for quest: QuestData in QuestLog.QUESTS:
		var done := QuestLog.is_completed(quest.id)
		var on := QuestLog.active.has(quest.id)
		if quest.giver == character_id:
			gives = true
			if on or not (done or _closed(quest)):
				return false
		elif on or not (done or _closed(quest)):
			for step: Dictionary in quest.steps:
				if step.get("type") == "talk" and step.get("target") == character_id:
					return false
	if not gives or Rafting.has_along(character_id):
		return false
	for id: String in BoardRequests.taken:
		if BoardRequests.get_note(id).get("giver", "") == character_id:
			return false
	return true


## A quest that's no longer offered to anyone (QuestLog._available).
static func _closed(quest: QuestData) -> bool:
	return quest.id in StoryTree.BEFORE_LAST_PAGE and QuestLog.is_completed(QuestLog.LAST_PAGE_QUEST)


## True if [param character_id] would pass tonight.
func is_due(character_id: String) -> bool:
	if not can_pass(character_id) or is_gone(character_id) or not is_done(character_id):
		return false
	return HeartScenes.ready_for(character_id) == 0 \
			or Friendship.today() - int(ready_since.get(character_id, Friendship.today())) >= SCENE_NIGHTS


## True while the story has everyone together: the last page still to be
## written, the way into the cave, and the supper after it.
static func _story_holds() -> bool:
	return QuestLog.final_entry_pending() or QuestLog.active.has(QuestLog.FINALE_QUEST) or GuardianFeast.is_pending()


func _on_night() -> void:
	if _story_holds():
		return
	var tonight := 0
	for id: String in SITES:
		if is_gone(id):
			continue
		if not is_done(id):
			ready_since.erase(id)
			continue
		if not ready_since.has(id):
			ready_since[id] = Friendship.today()
		if tonight < PER_NIGHT and is_due(id):
			pass_away(id)
			tonight += 1


## [param character_id] passes away, today.
func pass_away(character_id: String) -> void:
	if not can_pass(character_id) or is_gone(character_id):
		return
	gone[character_id] = {"year": GameClock.year, "season": GameClock.season, "day": GameClock.day}
	ready_since.erase(character_id)
	news.append(character_id)
	passed.emit(character_id)
	changed.emit()


## What the morning tells you, once, as narrator lines; [] on most mornings.
func take_news() -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	for id in news:
		var who := _name(id)
		lines.append({"speaker": "", "text": "Word reaches you with the morning: %s passed away in the night." % who})
		lines.append({"speaker": "", "text": "You had seen through everything %s asked of you. A gravestone stands %s. Visit when you like, and look back." % [who, near(id)]})
	news = []
	return lines


# ------------------------------------------------------------------ the stone

static func region_of(character_id: String) -> String:
	return str(SITES.get(character_id, {}).get("region", ""))


## Where the stone stands, in words: "at Camp Curry, by the registration porch".
static func near(character_id: String) -> String:
	return str(SITES.get(character_id, {}).get("near", ""))


## Where to find [param character], in words: their home, or their stone.
func home_of(character: CharacterData) -> String:
	if character == null:
		return ""
	return "the gravestone %s" % near(character.id) if is_gone(character.id) else character.home_now(QuestLog.is_completed)


## "Fall 12, year 2": the day [param character_id] passed, or "".
func day_text(character_id: String) -> String:
	var day: Dictionary = gone.get(character_id, {})
	return "%s %d, year %d" % [GameClock.SEASON_NAMES[int(day.season)], int(day.day), int(day.year)] if not day.is_empty() else ""


## What's cut in the stone: the name, the years if they're known, and what
## they were to Yosemite.
static func inscription(character_id: String) -> String:
	var who := QuestLog.get_character(character_id)
	var years := ", " + who.years if who.years != "" else ""
	return "%s%s. %s." % [who.display_name, years, who.affiliation]


## Looking back on them, as pages: who they were, their pages in the
## Register, the quests and climbs you shared, what you told them when they
## asked, and the day they passed.
func history(character_id: String) -> PackedStringArray:
	var who := QuestLog.get_character(character_id)
	var out := PackedStringArray([who.legacy] if WRITERS_NOTE in who.bio else [who.bio, who.legacy])
	for page: Dictionary in RegisterPages.PAGES:
		var quest := QuestLog.get_quest(page.quest)
		if quest and quest.giver == character_id and QuestLog.is_completed(page.quest) and page.by == who.display_name:
			out.append("In the Register: \"%s\"" % page.text)
	var stories := stories_with(character_id)
	if not stories.is_empty():
		out.append("What you saw through together: %s." % ", ".join(stories))
	var climbs := PackedStringArray()
	for route: RouteData in Guidebook.routes():
		if QuestLog.has_climbed(route.id) and ClimbProfiles.partner_id(route) == character_id:
			climbs.append(Friendship.route_words(route.id))
	if not climbs.is_empty():
		out.append("%s held your rope on %s." % [who.display_name, _list(climbs)])
	for level: int in HeartScenes.LEVELS:
		var scene: Dictionary = HeartScenes.SCENES.get(character_id, {}).get(level, {})
		var pick := HeartScenes.answer(character_id, level)
		var options: Array = scene.get("options", [])
		if pick >= 0 and pick < options.size():
			out.append("You were asked once, \"%s\" You said, \"%s\"" % [HeartScenes.scene_now(scene).get("ask", ""), options[pick]])
	if is_gone(character_id):
		out.append("%s passed away on %s." % [who.display_name, day_text(character_id)])
	if SITES[character_id].get("still_here", false):
		out.append(STILL_HERE)
	return out


## The titles of [param character_id]'s quests that you've finished.
static func stories_with(character_id: String) -> PackedStringArray:
	var out := PackedStringArray()
	for quest: QuestData in QuestLog.QUESTS:
		if quest.giver == character_id and QuestLog.is_completed(quest.id):
			out.append(quest.title)
	return out


## [param lines] of a talk without the words of anyone who has passed: the
## dead don't speak, at their stone or in anyone else's story. Where they'd
## have spoken, a line of yours stands in ([param at] is whose stone you're
## at, "" anywhere else). If their words were all there was, it comes back
## empty.
func quiet(lines: Array[Dictionary], at := "") -> Array[Dictionary]:
	if gone.is_empty():
		return lines
	var names := {}
	for id: String in gone:
		names[_name(id)] = true
	var out: Array[Dictionary] = []
	var first := -1
	var silent := ""
	for line in lines:
		if names.has(line.speaker):
			if first < 0:
				first = out.size()
				silent = line.speaker
		else:
			out.append(line)
	if first < 0 or out.is_empty():
		return out
	var words := "You think of %s, who would have liked to hear how it went." % silent
	if at != "":
		words = "You tell it all at the stone, the way you would have told %s." % silent
		for line in out:
			if String(line.text).begins_with("New quest:"):
				words = "%s used to see to this every year. Now it falls to you." % silent
	out.insert(first, {"speaker": "", "text": words})
	return out


static func _name(character_id: String) -> String:
	var who := QuestLog.get_character(character_id)
	return who.display_name if who else character_id


## "a, b and c".
static func _list(words: PackedStringArray) -> String:
	if words.size() < 2:
		return "".join(words)
	return "%s and %s" % [", ".join(words.slice(0, -1)), words[-1]]


func save_data() -> Dictionary:
	return {"gone": gone, "news": news, "ready_since": ready_since}


func load_data(data: Dictionary) -> void:
	gone = {}
	var saved: Dictionary = data.get("gone", {})
	for id in saved:
		if can_pass(str(id)) and saved[id] is Dictionary:
			gone[str(id)] = {"year": int(saved[id].get("year", 1)), "season": clampi(int(saved[id].get("season", 0)), 0, 3), "day": int(saved[id].get("day", 1))}
	news = []
	for id in data.get("news", []):
		if is_gone(str(id)):
			news.append(str(id))
	ready_since = {}
	var since: Dictionary = data.get("ready_since", {})
	for id in since:
		ready_since[str(id)] = int(since[id])
	changed.emit()
