class_name Chapters
extends Node
## The story's chapters, as the player sees them: STORY.md has always told the
## game in chapters (arrival, the rim, the walls, the high country, the Nose,
## the last page, the cave, the Guardian's Year), and this shows them. When
## the first quest of a chapter is taken on, a title card plays over a painted
## view of where the story is going (a StoryVista: "Chapter Four", "The High
## Country", and one line), and the Journal's Quests tab names the chapter
## above the story's next step.
##
## A chapter begins when its first quest is begun (active or done), or for the
## last one when the supper after the cave is over. The chapter never goes
## back: someone who climbs the Nose before going up to Tuolumne is in "The
## Nose" from then on. Only the newest chapter gets a card, so a player who
## skips ahead (or an old save) never sits through a row of them.
##
## World adds one (group "chapters", saved with the "persist" group).

## Seconds the player must be free before a card plays (after StoryMoments,
## whose sightings go first).
const SETTLE := 1.6
const NUMBERS := ["One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight"]
## In order. "begun": the quest that opens the chapter; "feast": after the
## supper at the Guardian's camp. "line" is the narrator's, under the title.
## The rest is the card's view (StoryVista spec keys).
const CHAPTERS: Array[Dictionary] = [
	{"id": "arrival", "title": "Arrival",
		"line": "A cabin under the apple trees, a borrowed book, and a Guardian nobody can find."},
	{"id": "rim", "title": "The Rim", "begun": "leonard_belay",
		"line": "Your first tick is in the book. Above the Apron the granite goes on, all the way up to Glacier Point.",
		"hour": 9.5, "ground": "curry",
		"painted": {"view": "story_curry", "center": "glacier_point", "rise": [-16.0, -5.0]}},
	{"id": "walls", "title": "Domes and Walls", "begun": "eichorn_spires",
		"line": "From the rim you can see how the whole Valley fits together. Now the cracks get longer, and the days on them too.",
		"hour": 16.0, "ground": "valley_forest",
		"painted": {"view": "glacier_point", "center": "half_dome", "rise": [-6.0, 1.0]}},
	{"id": "high_country", "title": "The High Country", "begun": "muir_cathedral",
		"line": "The Tioga Road is open. Above the trees the granite runs out to the crest, and the summer up here is short.",
		"hour": 8.0, "ground": "meadow", "alpine": true, "season": 1,
		"painted": {"view": "vista_lembert_dome", "center": "cathedral_peak", "rise": [-4.0, 2.0]}},
	{"id": "nose", "title": "The Nose", "begun": "harding_summit",
		"line": "Three thousand feet of granite, and a winter's acorns to carry up it. Everything you've learned goes up with you.",
		"hour": 17.4, "ground": "el_cap_meadow", "season": 2,
		"painted": {"view": "story_el_cap_meadow", "center": "nose", "rise": [-18.0, -7.0]}},
	{"id": "last_page", "title": "The Last Page", "begun": "clark_last_page",
		"line": "The guidebook is full. Galen Clark's book isn't, quite.",
		"hour": 17.8, "ground": "valley_forest", "sun_behind": true,
		"painted": {"view": "vista_tunnel_view", "center": "half_dome", "rise": [-3.0, 2.0], "pan": -4.0}},
	{"id": "lost_guardian", "title": "The Lost Guardian", "begun": "lost_guardian",
		"line": "A gap in the talus under the Royal Arches, stacked shut since before you came. Clark has set the stones aside.",
		"hour": 18.6, "ground": "valley_forest",
		"painted": {"view": "story_ahwahnee", "center": "column_face", "rise": [-3.0, 4.0]}},
	{"id": "guardian_year", "title": "The Guardian's Year", "feast": true,
		"line": "The search is over, and the looking after begins. One job a season, and the Valley to keep.",
		"hour": 6.4, "ground": "valley_forest",
		"painted": {"view": "vista_tunnel_view", "center": "half_dome", "rise": [-3.0, 3.0], "pan": 4.0}},
]

## Tests set this to see the cards without a window.
static var cards_when_headless := false

## The chapter the story is in (an index into CHAPTERS), and the one whose
## card is still to play (-1: none).
var reached := 0
var waiting := -1
var _settled := false
var _free_for := 0.0
var _playing: StoryVista


func _ready() -> void:
	name = "Chapters"
	add_to_group("persist")
	add_to_group("chapters")
	QuestLog.changed.connect(_on_story_changed)


## The chapter the quests say the story is in now.
static func index_now() -> int:
	for i in range(CHAPTERS.size() - 1, 0, -1):
		var chapter: Dictionary = CHAPTERS[i]
		if chapter.get("feast", false):
			if QuestLog.is_unlocked(GuardianFeast.FEAST_DONE) and not GuardianFeast.morning_after:
				return i
		elif QuestLog.active.has(chapter.begun) or QuestLog.is_completed(chapter.begun):
			return i
	return 0


## "Chapter 4 of 8: The High Country", for the Journal.
static func heading(index: int) -> String:
	index = clampi(index, 0, CHAPTERS.size() - 1)
	return "Chapter %d of %d: %s" % [index + 1, CHAPTERS.size(), CHAPTERS[index].title]


## The heading of the chapter the story is in: the one this game has reached
## (never earlier than the quests say).
static func heading_now(tree: SceneTree) -> String:
	var node: Chapters = tree.get_first_node_in_group("chapters") if tree else null
	return heading(maxi(node.reached if node else 0, index_now()))


## The card's StoryVista spec for chapter [param index].
static func card_spec(index: int) -> Dictionary:
	var chapter: Dictionary = CHAPTERS[index]
	var spec := chapter.duplicate(true)
	spec["title"] = "Chapter %s" % NUMBERS[index]
	spec["big_title"] = chapter.title
	spec["big_title_at"] = 1.2
	spec["lines"] = [chapter.line]
	spec["rise"] = 8.0
	if not spec.has("view"):
		spec["view"] = []
	return spec


func _on_story_changed() -> void:
	if not _settled:
		return
	var now := index_now()
	if now > reached:
		reached = now
		waiting = now


func _process(delta: float) -> void:
	if not _settled:
		# The save (if any) has loaded by the first frame. A save from before
		# the chapters were shown is caught up without a card.
		_settled = true
		reached = maxi(reached, index_now())
		return
	if waiting < 0 or _playing != null:
		return
	if not _player_is_free():
		_free_for = 0.0
		return
	_free_for += delta
	if _free_for >= SETTLE:
		_free_for = 0.0
		play(waiting)


## True when nothing else has the player (as StoryMoments), no sighting is
## waiting to be shown first, and the opening isn't playing.
func _player_is_free() -> bool:
	var world := get_parent()
	if world == null or not "player" in world or world.player == null or not world.player.can_act:
		return false
	if get_tree().paused or world.get("_busy"):
		return false
	if not get_tree().get_nodes_in_group("opening").is_empty():
		return false
	for box in get_tree().get_nodes_in_group("dialogue_box"):
		if not box.is_queued_for_deletion():
			return false
	var moments := world.get_node_or_null("StoryMoments")
	if moments and (not moments.waiting.is_empty() or moments.get("_playing") != null):
		return false
	return true


## Plays chapter [param index]'s card now. Without a window it is only a
## line on the HUD (tests set [member cards_when_headless] to see the card).
func play(index: int) -> void:
	if waiting == index:
		waiting = -1
	if index <= 0 or index >= CHAPTERS.size():
		return
	if DisplayServer.get_name() == "headless" and not cards_when_headless:
		get_tree().call_group("hud", "show_message", "%s." % heading(index))
		return
	var world := get_parent()
	var player: Player = world.player if world and "player" in world else null
	if player:
		player.can_act = false
	var was_paused := GameClock.paused
	GameClock.paused = true
	_playing = StoryVista.new()
	_playing.setup(card_spec(index), {})
	add_child(_playing)
	await _playing.finished
	_playing = null
	GameClock.paused = was_paused
	if player and is_instance_valid(player):
		player.can_act = true


## True while a card is on screen.
func is_playing() -> bool:
	return _playing != null


func save_data() -> Dictionary:
	return {"reached": reached, "waiting": waiting}


func load_data(data: Dictionary) -> void:
	reached = clampi(int(data.get("reached", 0)), 0, CHAPTERS.size() - 1)
	waiting = clampi(int(data.get("waiting", -1)), -1, CHAPTERS.size() - 1)
