class_name StoryMoments
extends Node
## The story's big moments, shown rather than told. Each time one of the
## Guardian sightings comes true (GuardianSearch.SIGHTINGS: the main-line
## quest it follows is done), the next time you're free (not in a
## conversation, a menu, a climb or a trip) the screen letterboxes and shows
## the moment as its witness saw it (StoryVista): Lamon looking up from his
## orchard at a speck on the Apron at sunrise, a headlamp on the Nose at
## night, the figure in Ansel Adams's print. Each plays once; the Journal
## keeps the words, as before.
##
## The words are the sighting's own (GuardianSearch.SIGHTINGS), so nothing
## new is put in anyone's mouth, and like the sightings these never come from
## Native characters. World adds one; it saves which moments were seen.

## Seconds the player has to be free before a moment starts, so it doesn't
## cut in on the end of a conversation or the arrival at a new place.
const SETTLE := 1.2

## Quest id -> the scene, in StoryVista's keys: title (on the top band), from
## (where the witness was), hour (the light), painted (the real view, where the
## camera looks and where in it you are), figure_kind (climber, unless it says
## headlamp or stakes), foreground (what the witness stood among), photograph.
const MOMENTS := {
	"partner_apron": {
		"title": "Sunrise on the Glacier Point Apron", "from": "from his orchard", "hour": 6.3,
		"painted": {"view": "story_orchard", "center": "apron", "rise": [-1.5, 1.5], "figure": "apron"},
		# (the sun hasn't come over the wall to the apple trees yet)
		"foreground": "orchard", "foreground_sun": 0.0,
	},
	"eichorn_apron": {
		"title": "Up the Apron to the rim", "from": "at Camp Curry", "hour": 10.5,
		"painted": {"view": "story_curry", "center": "glacier_point", "rise": [-13.0, -5.5], "figure": "glacier_point", "figure_dy": 6.0},
		"foreground": "tents",
	},
	"robbins_clean": {
		"title": "Nutcracker, without a scratch", "from": "at the bakery", "hour": 15.5,
		"painted": {"view": "story_village", "center": "lower_brother", "rise": [-2.0, 5.0], "figure": "lower_brother"},
		"foreground": "pines",
	},
	"salathe_steel": {
		"title": "The wreck at El Portal", "from": "on her rounds", "hour": 17.0, "mood": "neutral",
		"painted": {"view": "story_el_portal", "rise": [3.0, 7.0]},
		"foreground": "field", "foreground_sun": 0.8, "mark": [582, 100],
	},
	"johnson_astroman": {
		"title": "A figure on Washington Column", "from": "in his darkroom", "hour": 18.7, "photograph": true,
		"painted": {"view": "story_ahwahnee", "center": "column_face", "rise": [-3.0, 4.0],
			"figure": "column_face", "figure_dx": -2.0, "figure_dy": 31.0},
	},
	"harding_summit": {
		"title": "A headlamp on the Nose", "from": "at the Mountain Shop", "hour": 22.5, "figure_kind": "headlamp",
		"painted": {"view": "story_el_cap_meadow", "center": "nose", "rise": [-12.0, -7.0],
			"figure": "nose", "figure_dx": 17.5, "figure_dy": 45.0},
		"foreground": "pines", "foreground_sun": 0.5,
	},
	"muir_glacier": {
		"title": "A climber on the Lyell ice", "from": "with the sheepherders", "hour": 9.0, "figure_kind": "stakes",
		"painted": {"view": "story_lyell", "center": "lyell_glacier", "rise": [-3.0, 3.0],
			"figure": "lyell_glacier", "figure_dx": 12.0, "figure_dy": 43.5},
	},
}

## Moments seen (quest ids), and those waiting their turn.
var seen: PackedStringArray = []
var waiting: PackedStringArray = []
var _free_for := 0.0
var _playing: StoryVista


func _ready() -> void:
	name = "StoryMoments"
	add_to_group("persist")
	add_to_group("story_moments")
	QuestLog.quest_completed.connect(_on_quest_completed)


func _on_quest_completed(quest: QuestData) -> void:
	if MOMENTS.has(quest.id) and quest.id not in seen and quest.id not in waiting:
		waiting.append(quest.id)


## The sighting's words for [param quest_id]: {"who", "text"}, or {}.
static func words_for(quest_id: String) -> Dictionary:
	for sighting: Dictionary in GuardianSearch.SIGHTINGS:
		if sighting.quest == quest_id:
			var who := QuestLog.get_character(sighting.who)
			return {"who": who.display_name if who else String(sighting.who), "text": sighting.text}
	return {}


func _process(delta: float) -> void:
	if waiting.is_empty() or _playing != null:
		return
	if not _player_is_free():
		_free_for = 0.0
		return
	_free_for += delta
	if _free_for >= SETTLE:
		_free_for = 0.0
		play(waiting[0])


## True when nothing else has the player: they can move, no conversation or
## menu is open, the game isn't paused, and World isn't mid-trip.
func _player_is_free() -> bool:
	var world := get_parent()
	if world == null or not "player" in world or world.player == null or not world.player.can_act:
		return false
	if get_tree().paused or world.get("_busy"):
		return false
	for box in get_tree().get_nodes_in_group("dialogue_box"):
		if not box.is_queued_for_deletion():
			return false
	return true


## Plays the moment for [param quest_id] now, and marks it seen.
func play(quest_id: String) -> void:
	if quest_id in waiting:
		waiting.remove_at(waiting.find(quest_id))
	if quest_id not in seen:
		seen.append(quest_id)
	var words := words_for(quest_id)
	if words.is_empty() or not MOMENTS.has(quest_id):
		return
	var world := get_parent()
	var player: Player = world.player if world and "player" in world else null
	if player:
		player.can_act = false
	var was_paused := GameClock.paused
	GameClock.paused = true
	_playing = StoryVista.new()
	_playing.setup(MOMENTS[quest_id], words)
	add_child(_playing)
	await _playing.finished
	_playing = null
	GameClock.paused = was_paused
	if player and is_instance_valid(player):
		player.can_act = true


func save_data() -> Dictionary:
	return {"seen": Array(seen), "waiting": Array(waiting)}


func load_data(data: Dictionary) -> void:
	seen = PackedStringArray(data.get("seen", []))
	waiting = PackedStringArray(data.get("waiting", []))
