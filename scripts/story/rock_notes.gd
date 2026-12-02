extends Node
## Rock notes: the park's geology, out where it lies. Glacial polish shining
## on a slab, a boulder the ice left sitting alone, sheets of granite peeling
## off a dome like an onion, the red rock of Mount Dana against the gray.
## Walk up to one, kneel and look, and a page goes in the Logbook's Rock notes:
## what it is and how it got that way. Nothing is taken (you can't collect
## rocks in a national park): the note is the reward.
##
## Knowing a thing changes what you see. Until you've noted a kind of feature
## once, the next one is just "a shine on the granite"; after that, you know
## glacial polish when you see it, and the prompt says so.
##
## Each one is a feature you can see (RockSpot draws it), not a twinkle, and
## nothing points at them: no rumors, no map marks.
##
## The list is res://data/park/rock_notes.json: id (saved, never change it),
## region, kind (a KINDS key), title, text, pos (region pixels; filled in by
## tools/discovery/find_spots.tscn with FIND_PLACE=1), spot (what that tool
## looks for), and optional seasons. tests/rock_notes_test.tscn checks each.

signal noted_one(note: Dictionary)
signal changed

const DATA := "res://data/park/rock_notes.json"
## Each kind of feature: what you'd call it before you know it ("seen"), and
## after ("name").
const KINDS := {
	"polish": {"seen": "A shine on the granite", "name": "Glacial polish"},
	"erratic": {"seen": "A boulder sitting alone", "name": "Glacial erratic"},
	"exfoliation": {"seen": "Rock peeling in sheets", "name": "Exfoliation sheets"},
	"dike": {"seen": "A pale stripe in the rock", "name": "Aplite dike"},
	"crystals": {"seen": "Big crystals in the granite", "name": "Feldspar crystals"},
	"metamorphic": {"seen": "Rock of another color", "name": "Metamorphic rock"},
	"moraine": {"seen": "A ridge of jumbled rubble", "name": "Moraine"},
	"cirque": {"seen": "A bowl in the mountain", "name": "Glacial cirque"},
	"potholes": {"seen": "Round holes in the riverbed", "name": "Potholes"},
	"joints": {"seen": "Straight cracks through the cliff", "name": "Joints"},
	"rockfall": {"seen": "Fresh, pale rock and rubble", "name": "Rockfall"},
	"kettle": {"seen": "A round pond in the meadow", "name": "Kettle pond"},
	"glacier": {"seen": "Ice under the peak", "name": "A living glacier"},
	"hanging_valley": {"seen": "A creek leaping off the rim", "name": "Hanging valley"},
	"lake_floor": {"seen": "Sand where there's no beach", "name": "Old lake floor"},
	"arch": {"seen": "A hole through the rock", "name": "Granite arch"},
}

## Note id -> the day noted ("Y/S/D").
var noted: Dictionary = {}

var _notes: Array[Dictionary] = []
var _by_id: Dictionary = {}


func _ready() -> void:
	add_to_group("persist")
	_load()


func start_new_game() -> void:
	noted.clear()
	changed.emit()


func all() -> Array[Dictionary]:
	return _notes


func get_note(id: String) -> Dictionary:
	return _by_id.get(id, {})


func total() -> int:
	return _notes.size()


func count() -> int:
	return noted.size()


func is_noted(id: String) -> bool:
	return noted.has(id)


## Have you noted a feature of [param kind] anywhere yet?
func knows_kind(kind: String) -> bool:
	for id: String in noted:
		if str(_by_id.get(id, {}).get("kind", "")) == kind:
			return true
	return false


## How many different kinds you've noted.
func kinds_known() -> int:
	var kinds := {}
	for id: String in noted:
		kinds[str(_by_id.get(id, {}).get("kind", ""))] = true
	return kinds.size()


## What you'd call [param note] looking at it now: its kind's name once
## you know that kind, otherwise what it looks like.
func seen_as(note: Dictionary) -> String:
	var kind: Dictionary = KINDS.get(str(note.get("kind", "")), {})
	if is_noted(str(note.get("id", ""))):
		return str(note.get("title", kind.get("name", "Rock")))
	if knows_kind(str(note.get("kind", ""))):
		return str(kind.get("name", "Rock"))
	return str(kind.get("seen", "Something in the rock"))


## Is [param note] there to see now (its seasons)?
static func is_out(note: Dictionary) -> bool:
	var seasons: Array = note.get("seasons", [])
	if seasons.is_empty():
		return true
	for name: String in seasons:
		if Finds.SEASONS.get(name, -1) == GameClock.season:
			return true
	return false


## Notes [param id] in the Logbook. False if noted already or no such note.
func note(id: String) -> bool:
	if noted.has(id) or not _by_id.has(id):
		return false
	noted[id] = "%d/%d/%d" % [GameClock.year, GameClock.season, GameClock.day]
	noted_one.emit(_by_id[id])
	changed.emit()
	return true


## The notes in [param region_id], in the list's order.
func in_region(region_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry in _notes:
		if entry.region == region_id:
			result.append(entry)
	return result


## Adds a RockSpot for every note in [param region] (StoryContent). Noted
## ones stay: the rock is still there, and you can look again.
func dress(region: Region) -> void:
	if region.indoors:
		return
	for entry in in_region(region.region_id):
		if not entry.has("pos"):
			continue
		# a few rock notes have a line of cairns off the trail, like finds
		for at: Array in entry.get("cairns", []):
			FindCairn.lay(region, Vector2(at[0], at[1]))
		var spot := RockSpot.new()
		spot.note_id = entry.id
		spot.name = "Rock_" + entry.id
		spot.position = Vector2(entry.pos[0], entry.pos[1])
		region.entities.add_child(spot)


func save_data() -> Dictionary:
	return {"noted": noted.duplicate()}


func load_data(data: Dictionary) -> void:
	noted.clear()
	var saved = data.get("noted", {})
	if saved is Dictionary:
		for id in saved:
			noted[str(id)] = str(saved[id])
	changed.emit()


func _load() -> void:
	if not FileAccess.file_exists(DATA):
		push_error("No rock notes at %s" % DATA)
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if typeof(data) != TYPE_DICTIONARY:
		push_error("Could not read %s" % DATA)
		return
	for entry: Dictionary in data.get("notes", []):
		_notes.append(entry)
		_by_id[str(entry.id)] = entry
