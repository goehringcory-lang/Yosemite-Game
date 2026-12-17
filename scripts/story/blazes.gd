extends Node
## The Army's tree blazes and the sheepherders' carvings (autoload "Blazes"):
## old marks on trailside trees in the high country, from the years when
## cavalry and infantry patrolled the park, before there were rangers
## (1891 to 1914). Ranger Hodges's summer line (the hodges_blaze_* quests)
## sends you out to find them.
##
## Two kinds of mark (KINDS): the government blaze, a T cut through the bark
## at a rider's eye height to mark a patrol route, and a herder's carving, a
## name and a date cut into a lodgepole by a sheepherder the troopers were
## sent to drive out. Each lies where the data says (res://data/park/blazes.json,
## placed by tools/discovery/find_spots.tscn like finds and rock notes), drawn
## by a BlazeSpot: the tree itself with the mark on it. Walk up, look closely,
## and the mark is logged: in the Logbook, and as a pin on the park map
## (MapMarkers "blaze"). Nothing is taken, and the tree stays.
##
## Knowing changes what you see, as with rock notes: until Hodges has told
## you what a government blaze is, the first one is just "an old scar in the
## bark".
##
## Each blaze belongs to a set ("set"), one per quest, and the quests read
## from here, each kept as a QuestLog unlock so a quest step can ask for it
## ("unlocked"): every blaze of a set found (SETS), and a night out on the
## old patrol while Where the Map Stops is open (NIGHT). When the line is
## done the patrol route is drawn on the park map through the government
## blazes, in their "order", and the fog along it lifts.

signal found_one(blaze: Dictionary)
signal changed

const DATA := "res://data/park/blazes.json"
## Tree art, by the "tree" key of a blaze (these are the trees the high
## country's regions are dressed with).
const TREES := "res://assets/sprites/ahwahnee/tree_%s.png"
## Each kind: what it looks like before you know it ("seen"), its name, and
## the quest after which you know it (Hodges tells you).
const KINDS := {
	"t": {"seen": "An old scar in the bark", "name": "Government blaze", "known_after": "hodges_blaze_government"},
	"herder": {"seen": "Letters cut in the bark", "name": "Herder's carving", "known_after": "hodges_blaze_sheep"},
}
## Unlocks the quests ask for.
## Set -> the unlock for finding all of it: the blazes on the Army's own
## patrol map (Lyell to Long Meadow), the herders' carvings, and the gap the
## map leaves (Clouds Rest and Snow Creek, down to the Valley).
const SETS := {"army_map": "blazes_army_map", "herder": "blazes_herder", "gap": "blazes_gap"}
const NIGHT := "blazes_patrol_night"
## The quests.
const FIRST := "hodges_blaze_government"
const SHEEP := "hodges_blaze_sheep"
const PATROL := "hodges_blaze_gap"
## Areas the old patrol runs through: a morning out in one of them, with
## Where the Map Stops open, is a night out on the patrol.
const ROUTE := ["lyell_canyon", "vogelsang", "fletcher_creek", "merced_lake", "echo_creek",
		"upper_long_meadow", "sunrise_camp", "sunrise_lakes", "clouds_rest", "snow_creek",
		"tenaya_lake", "cathedral_lakes"]

## The signs that go up once the line is done and stay (PatrolBoard): the
## board Hodges has lettered for the ranger station, and one at Wawona for
## the arboretum the 9th Cavalry built in 1904. region -> entry.
const BOARDS := {
	"yosemite_village": {"name": "PatrolBoard_Station", "pos": Vector2(2616, 776),
		"title": "Before the Rangers",
		"text": "From 1891 to 1914, before there were park rangers, the U.S. Army patrolled Yosemite every summer, marching up from their posts on the coast. Among them were Buffalo Soldiers: Company H of the 24th Infantry in 1899, Troops K and L of the 9th Cavalry in 1903, and Troops C and D of the 9th Cavalry in 1904. They rode the backcountry, turned out the sheep, and marked their patrol routes with a T cut into the trees at a rider's eye height. The reports name the troops, not the men."},
	"wawona": {"name": "PatrolBoard_Arboretum", "pos": Vector2(2296, 560),
		"title": "The Arboretum, 1904",
		"text": "In 1904, three soldiers of the 9th Cavalry, Buffalo Soldiers, built a trail through the woods up the South Fork, beside the Army's camp, and put a sign on each kind of tree and plant along it. It was the first marked nature trail in the national park system. Their commander, Major John Bigelow Jr., the park's acting superintendent that summer, had asked for an arboretum."},
}
## Hodges's paper and charcoal (Two Kinds of Tree's reward): from then on,
## looking at a mark takes a rubbing of it.
const RUBBINGS := "blaze_rubbings"
const RUBBING := "You hold Hodges's paper flat on the bark and rub the charcoal over it. The mark comes up pale out of the black, and the tree is just as it was."
## How wide (m) the country along the old patrol is sketched onto the map.
const ROUTE_SKETCH := 700.0

## Blaze id -> {"day": "Y/S/D", "lonlat": [lon, lat]} for the ones found.
var found: Dictionary = {}
## Nights out on the patrol (mornings in ROUTE with PATROL open).
var nights := 0

var _blazes: Array[Dictionary] = []
var _by_id: Dictionary = {}


func _ready() -> void:
	add_to_group("persist")
	_load()
	GameClock.day_started.connect(_on_day_started.unbind(3))
	QuestLog.quest_completed.connect(_on_quest_completed)


func start_new_game() -> void:
	found.clear()
	nights = 0
	changed.emit()


func all() -> Array[Dictionary]:
	return _blazes


func get_blaze(id: String) -> Dictionary:
	return _by_id.get(id, {})


## Blazes of [param kind] ("" for all).
func of_kind(kind: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for blaze in _blazes:
		if kind == "" or blaze.kind == kind:
			out.append(blaze)
	return out


## Blazes in [param set_id], in route order.
func of_set(set_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for blaze in _blazes:
		if str(blaze.get("set", "")) == set_id:
			out.append(blaze)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("order", 0)) < int(b.get("order", 0)))
	return out


func count_set(set_id: String) -> int:
	var n := 0
	for blaze in of_set(set_id):
		n += int(found.has(blaze.id))
	return n


func total(kind := "") -> int:
	return of_kind(kind).size()


func count(kind := "") -> int:
	var n := 0
	for blaze in of_kind(kind):
		n += int(found.has(blaze.id))
	return n


func is_found(id: String) -> bool:
	return found.has(id)


## Has Hodges told you what a mark of [param kind] is?
static func knows_kind(kind: String) -> bool:
	var after := str(KINDS.get(kind, {}).get("known_after", ""))
	return after == "" or QuestLog.is_completed(after) or QuestLog.active.has(after)


## What you'd call [param blaze] looking at it now.
func seen_as(blaze: Dictionary) -> String:
	var kind := str(blaze.get("kind", ""))
	if is_found(str(blaze.get("id", ""))) or knows_kind(kind):
		return str(KINDS.get(kind, {}).get("name", "Blaze"))
	return str(KINDS.get(kind, {}).get("seen", "An old mark"))


## The text when you look: the blaze's own, or, before you know its kind,
## what you can make out.
func text_of(blaze: Dictionary) -> String:
	if knows_kind(str(blaze.get("kind", ""))):
		return str(blaze.get("text", ""))
	return str(blaze.get("plain", blaze.get("text", "")))


## Do you take a rubbing at [param blaze]? Once Hodges has handed you paper
## and charcoal.
static func takes_rubbing(_blaze: Dictionary) -> bool:
	return QuestLog.is_unlocked(RUBBINGS)


## Logs [param id] as found, [param lonlat] where it stands (for its map
## pin). False if found already or no such blaze.
func find(id: String, lonlat := Vector2.INF) -> bool:
	if found.has(id) or not _by_id.has(id):
		return false
	var entry := {"day": "%d/%d/%d" % [GameClock.year, GameClock.season, GameClock.day]}
	if lonlat != Vector2.INF:
		entry.lonlat = [snappedf(lonlat.x, 0.00001), snappedf(lonlat.y, 0.00001)]
	found[id] = entry
	found_one.emit(_by_id[id])
	_settle()
	changed.emit()
	return true


## Sets the unlocks a set of finds has earned (also after loading a save).
func _settle() -> void:
	for set_id: String in SETS:
		var size := of_set(set_id).size()
		if size > 0 and count_set(set_id) >= size:
			QuestLog.mark_event(SETS[set_id])


## The set an unlock in SETS is for, or "".
static func set_of(ability: String) -> String:
	for set_id: String in SETS:
		if SETS[set_id] == ability:
			return set_id
	return ""


## "(3 of 8 found)" for a quest objective, by the unlock it asks for.
func progress_text(ability: String) -> String:
	var set_id := set_of(ability)
	if set_id != "":
		return " (%d of %d found)" % [count_set(set_id), of_set(set_id).size()]
	return ""


static func is_blaze_ability(ability: String) -> bool:
	return ability == NIGHT or set_of(ability) != ""


## The area of the next blaze still to find for [param ability], in route
## order, for the map's flag ("" when there's none).
func next_region(ability: String) -> String:
	for blaze in of_set(set_of(ability)):
		if not is_found(blaze.id):
			return str(blaze.region)
	return ""


## A new morning: out on the old patrol with The Long Patrol open, that was
## a night out on it.
func morning_in(region_id: String) -> void:
	if not QuestLog.active.has(PATROL) or not region_id in ROUTE:
		return
	nights += 1
	if QuestLog.mark_event(NIGHT, "A night out on the old patrol, where the troopers slept. Their horses grazed meadows like this one, and the T on the trees showed them the way on in the morning."):
		changed.emit()


func _on_day_started() -> void:
	if not is_inside_tree():
		return
	var world := get_tree().get_first_node_in_group("world")
	if world == null or world.get("region") == null:
		return
	morning_in(str(world.region.region_id))


## The line done: the old patrol goes on the park map, and the country
## along it is sketched in (MapFog), Lyell to the Valley's rim.
func _on_quest_completed(quest: QuestData) -> void:
	if quest.id == PATROL:
		MapFog.reveal_path(route_lonlats(), ROUTE_SKETCH, MapFog.SKETCHED)


## Is the old patrol drawn on the park map (the line is done)?
static func route_known() -> bool:
	return QuestLog.is_completed(PATROL)


## The found government blazes in route order, as map points.
func route_lonlats() -> PackedVector2Array:
	var list := of_kind("t")
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("order", 0)) < int(b.get("order", 0)))
	var out := PackedVector2Array()
	for blaze in list:
		var at := lonlat_of(str(blaze.id))
		if at != Vector2.INF:
			out.append(at)
	return out


## Where a found blaze stands on the map, or INF.
func lonlat_of(id: String) -> Vector2:
	var pair: Array = (found.get(id, {}) as Dictionary).get("lonlat", [])
	if pair.size() == 2:
		return Vector2(float(pair[0]), float(pair[1]))
	return Vector2.INF


## The blazes in [param region_id].
func in_region(region_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for blaze in _blazes:
		if blaze.region == region_id:
			out.append(blaze)
	return out


## Puts a BlazeSpot by each blaze in [param region] (StoryContent). Found
## ones stay: the tree is still there.
func dress(region: Region) -> void:
	if region.indoors:
		return
	if BOARDS.has(region.region_id) and not region.entities.has_node(str(BOARDS[region.region_id].name)):
		region.entities.add_child(PatrolBoard.make(BOARDS[region.region_id]))
	for blaze in in_region(region.region_id):
		if not blaze.has("pos") or region.entities.has_node("Blaze_" + str(blaze.id)):
			continue
		var spot := BlazeSpot.new()
		spot.blaze_id = str(blaze.id)
		spot.name = "Blaze_" + str(blaze.id)
		spot.position = Vector2(blaze.pos[0], blaze.pos[1])
		region.entities.add_child(spot)


func save_data() -> Dictionary:
	return {"found": found.duplicate(true), "nights": nights}


func load_data(data: Dictionary) -> void:
	found.clear()
	var saved = data.get("found", {})
	if saved is Dictionary:
		for id in saved:
			var entry = saved[id]
			found[str(id)] = entry if entry is Dictionary else {"day": str(entry)}
	nights = int(data.get("nights", 0))
	changed.emit()


func _load() -> void:
	if not FileAccess.file_exists(DATA):
		push_error("No blazes at %s" % DATA)
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if typeof(data) != TYPE_DICTIONARY:
		push_error("Could not read %s" % DATA)
		return
	for entry: Dictionary in data.get("blazes", []):
		_blazes.append(entry)
		_by_id[str(entry.id)] = entry
