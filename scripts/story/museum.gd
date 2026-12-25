extends Node
## The Yosemite Museum's exhibits (data/park/museum.json, autoload Museum):
## which ones there are, which you've read, and the Museum card that fills up
## as you go.
##
## The room and its furniture come from tools/hubs/build_interiors.gd. Each
## exhibit there is a display with a short text of its own (an [InfoSign]);
## [method dress] finds it by its title, sets it moving ([MuseumDisplay]) and
## has the view move in on it ([MuseumView]) when it's used. Exhibits of kind "sign" stay plain signs and only count as read.
##
## An exhibit marked "held" is covered up: its text stays in the data, and
## visitors see a cloth and the words of [method cover]. The three whose
## "review" is "tribal" are shown by the project owner's choice, before any
## Tribe has reviewed them ("shown_by"). To cover one again, set its "held"
## to true and rebuild the room; once it's reviewed, set "reviewed" to true.

signal changed

const DATA := "res://data/park/museum.json"
const REGION := "yosemite_museum"
## The sign on the stamp desk by the door, which shows the Museum card.
const DESK := "Museum card"

## Exhibits read, by id.
var seen := {}
## Myth or fact?: this visit's answers, by page (MuseumView).
var answers := {}
## The pin for a full card has been handed over.
var rewarded := false

var _data := {}
var _by_sign := {}


func _ready() -> void:
	add_to_group("persist")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if parsed is Dictionary:
		_data = parsed
	for exhibit: Dictionary in exhibits():
		_by_sign[str(exhibit.sign)] = exhibit


func start_new_game() -> void:
	seen.clear()
	rewarded = false
	changed.emit()


func exhibits() -> Array:
	return _data.get("exhibits", [])


func galleries() -> Array:
	return _data.get("galleries", [])


func get_exhibit(id: String) -> Dictionary:
	for exhibit: Dictionary in exhibits():
		if exhibit.id == id:
			return exhibit
	return {}


## Is [param exhibit] still waiting on review?
func is_held(exhibit: Dictionary) -> bool:
	return bool(exhibit.get("held", false))


## What hangs in place of a held panel: {title, text}.
func cover() -> Dictionary:
	return _data.get("cover", {})


## The exhibits that count toward the card, in [param gallery] or everywhere.
func countable(gallery := "") -> Array:
	return exhibits().filter(func(e: Dictionary) -> bool:
		return not is_held(e) and (gallery == "" or e.gallery == gallery))


func seen_count(gallery := "") -> int:
	return countable(gallery).filter(func(e: Dictionary) -> bool: return seen.has(e.id)).size()


func is_complete() -> bool:
	return seen_count() >= countable().size()


## Counts [param id] as read. True the first time.
func mark_seen(id: String) -> bool:
	var exhibit := get_exhibit(id)
	if exhibit.is_empty() or is_held(exhibit) or seen.has(id):
		return false
	seen[id] = true
	changed.emit()
	return true


## What a full card earns.
func reward_item() -> String:
	return str(_data.get("reward", {}).get("item", ""))


## Hands over the pin once the card is full. Returns the words that go with
## it, or "" when there's nothing (more) to give.
func claim_reward() -> String:
	if rewarded or not is_complete():
		return ""
	rewarded = true
	var reward: Dictionary = _data.get("reward", {})
	Inventory.add(str(reward.item))
	changed.emit()
	return str(reward.text)


## Has the museum's signs open their exhibits (StoryContent.attach).
func dress(region: Region) -> void:
	if region.region_id != REGION:
		return
	answers.clear()
	for node in region.entities.get_children():
		var plate := node as InfoSign
		if plate == null:
			continue
		if plate.title == DESK:
			plate.prompt_instead = func() -> String: return "Stamp: Museum card"
			plate.read_instead = _open_card
		elif _by_sign.has(plate.title):
			var exhibit: Dictionary = _by_sign[plate.title]
			plate.prompt_instead = _prompt.bind(exhibit)
			plate.read_instead = _open.bind(exhibit)
			if not is_held(exhibit) and exhibit.get("kind", "panel") != "sign":
				MuseumDisplay.add_to(plate, exhibit.id)


func _prompt(exhibit: Dictionary) -> String:
	if is_held(exhibit):
		return "Look: Covered panel"
	match str(exhibit.get("kind", "panel")):
		"sign":
			return "Read: %s" % exhibit.sign
		"panel":
			return "Look: %s" % exhibit.sign
		"quiz":
			return "Play: %s" % exhibit.sign
		"stereo":
			return "Look in: %s" % exhibit.sign
		_:
			return "Try: %s" % exhibit.sign


## Opens [param exhibit]. False leaves the press to the sign itself.
func _open(plate: InfoSign, exhibit: Dictionary) -> bool:
	if is_held(exhibit):
		var over := cover()
		get_tree().call_group("hud", "show_info", over.title, over.text)
		return true
	mark_seen(exhibit.id)
	if exhibit.get("kind", "panel") == "sign":
		return false
	MuseumView.open(_player(), exhibit, plate.get_node_or_null("Display") as MuseumDisplay)
	return true


func _open_card(_sign: InfoSign) -> bool:
	MuseumView.open(_player(), {"id": "card", "kind": "card", "sign": DESK, "date": "",
		"pages": [{"text": claim_reward()}]})
	return true


func _player() -> Player:
	var world := get_tree().get_first_node_in_group("world")
	return world.player as Player if world else null


func save_data() -> Dictionary:
	return {"seen": seen.keys(), "rewarded": rewarded}


func load_data(data: Dictionary) -> void:
	seen.clear()
	var saved: Variant = data.get("seen", [])
	if saved is Array:
		for id in saved:
			seen[str(id)] = true
	rewarded = bool(data.get("rewarded", false))
	changed.emit()
