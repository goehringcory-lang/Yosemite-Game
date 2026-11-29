class_name PackTrains
extends RefCounted
## The pack strings that keep the High Sierra Camps (HighSierraCamps) in
## food, propane and clean linen all summer: two packers from the Tuolumne
## Meadows Stables, each riding a saddle horse and leading five mules tied
## head to tail (MuleString), out to a camp's corral in the morning, unloading
## there, and back to the stables in the afternoon. A camp more than a long
## day out (Merced Lake) gets an overnight trip: the string stays at the camp
## and comes back the next day. They walk as Travelers (plans()), so where
## they are comes from the clock alone, and you meet them on the trail.
##
## They take the camps in turn around the loop with a day at the stables each
## time round, the two strings a few days apart, only on days the camps are open (summer and the first days of
## fall). Out of the camps' season they're at the stables in summer and fall
## and gone in winter and spring. A camp only joins the turn once its area is
## in the game and the walks to it are measured
## (tools/travelers/measure_walks).
##
## The stables themselves (a hay barn, a pole corral with the mules standing
## in it, a hitch rail) are laid in Tuolumne Meadows by dress(), north of the
## Tioga Road east of the Lembert Dome lot, where the real pack station and
## corral are, on the north edge of the meadow.

const STABLES_REGION := "tuolumne_meadows"
const STABLES_SPOT := "tuolumne_stables"
## Where the stables stand in Tuolumne Meadows (the barn's foot).
const STABLES_AT := Vector2(3990, 590)
## The pack station's yard (relative to STABLES_AT), cleared of the trees and
## plants the meadow's dressing puts there.
const YARD := Rect2(-96, -56, 400, 300)

## The two packers: who they are, where they stand at the stables, and how
## far apart their turns around the camps run.
## True while tools/travelers/measure_walks is measuring: every camp that
## can be walked to counts, measured or not.
static var measuring := false

const PACKERS := {
	"tuolumne_packer_lead": {"offset": [0, 0], "turn": 0, "string": 5, "home_at": "19:30"},
	"tuolumne_packer": {"offset": [-8, -40], "turn": 3, "string": 5, "home_at": "19:40"},
}

## What they say: at the stables before they go, on the trail, at the
## camp's corral, and on the way home.
const LOADING := [
	"Morning. Five mules, five loads, and every one has to ride even or it rolls by noon.",
	"Pack bags on the sawbuck, one each side, and the top pack under the tarp. Then a diamond hitch over all of it.",
	"Propane, flour, eggs packed in oats, clean sheets. The camps eat what we carry.",
	"Each load's weighed. A mule'll carry about a hundred and fifty pounds all day, and not an ounce of it lopsided.",
]
const ON_TRAIL := [
	"Stay on the uphill side and stand still, if you would. Mules mind you better from up there.",
	"Step off the trail on the uphill side and let us by. Thank you kindly.",
	"Supplies for %s. We'll be there before lunch if nobody sits down in the creek.",
	"That's Tule up front, then Rosie, Biscuit, Juniper and Dot. Dot has opinions.",
	"Heading for %s. The mules know this trail better than I do.",
]
const AT_CAMP := [
	"Unloading at %s. The cook gets the eggs first or there's trouble.",
	"Every box comes off, every empty goes back on. Trash rides out too: nothing stays behind.",
	"The mules get a breather and a drink, then we head back down.",
]
const OVERNIGHT := [
	"Too far to go home today. We'll tie up here tonight and start back at first light.",
	"The crew at %s feeds the packers. Best dinner on the loop.",
]
const HEADING_HOME := [
	"Headed back to the stables. The mules walk faster going home; they know where the hay is.",
	"Empty boxes and laundry going out. Clean sheets come in tomorrow.",
]
const STABLES_DAY := [
	"No string out today. Shoeing mules and mending a pack saddle that met a tree.",
	"Day at the barn. Tomorrow it's back up the trail.",
]
const RESTING := [
	"No camps open, so no strings. We're shoeing mules and mending pack saddles.",
	"The camps are put away for the year. The mules get the season off, mostly.",
]


## The packers' plans for Travelers (see Travelers.plans): one rotation
## entry a day around the camps that are in the game and reachable.
static func plans() -> Dictionary:
	var out := {}
	var camps := _camps()
	for id: String in PACKERS:
		var packer: Dictionary = PACKERS[id]
		var rotation := []
		for camp: String in camps:
			rotation.append_array(_trip(id, camp))
		# and a day at the stables each time round, shoeing and mending (or
		# every day, with no camp to pack for yet)
		rotation.append([{"region": STABLES_REGION, "spot": STABLES_SPOT, "offset": packer.offset,
			"face": "left", "at": "5:30", "lines": RESTING if camps.is_empty() else STABLES_DAY}])
		# start each packer's turn a few days apart
		var turn: int = packer.turn % maxi(rotation.size(), 1)
		rotation = rotation.slice(turn) + rotation.slice(0, turn)
		out[id] = {
			"character": "res://data/characters/staff/%s.tres" % id,
			"camps_open": true,
			"rest": 0,
			"rest_seasons": [GameClock.Season.SUMMER, GameClock.Season.FALL],
			"rest_lines": RESTING,
			"home_at": packer.home_at,
			"string": packer.string,
			"rotation": rotation,
		}
	return out


## The camps a string can reach now, in loop order.
static func _camps() -> Array[String]:
	var out: Array[String] = []
	var camps := _registry()
	if camps == null:
		return out
	for id: String in camps.all():
		if not camps.is_built(id) or camps.marker(id, "corral") == "":
			continue
		if Travelers.region_path(STABLES_REGION, camps.region_of(id)).is_empty():
			continue
		# not until the walks there are measured (tools/travelers/measure_walks)
		var corral: String = camps.marker(id, "corral") + "@" + PACKERS.keys()[0]
		if not measuring and Travelers.spot_point(camps.region_of(id), corral) == Vector2.INF:
			continue
		out.append(id)
	return out


static func _registry() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("HighSierraCamps") if tree else null


## The days of one trip from the stables to [param camp] and back: one day,
## or two for a camp too far out to come home from the same day.
static func _trip(id: String, camp: String) -> Array:
	var camps := _registry()
	var info: Dictionary = camps.info(camp)
	var name := str(info.get("short", info.get("name", camp)))
	var region: String = camps.region_of(camp)
	var corral: String = camps.marker(camp, "corral")
	var off: Array = PACKERS[id].offset
	# facing west along the yard, the string tied in a line behind them
	var stables := {"region": STABLES_REGION, "spot": STABLES_SPOT, "offset": off, "face": "left"}
	var at_corral := {"region": region, "spot": corral, "offset": [0, 0]}
	var going := []
	for line: String in ON_TRAIL:
		going.append(line % name if "%s" in line else line)
	var there := []
	for line: String in AT_CAMP:
		there.append(line % name if "%s" in line else line)
	var morning: Dictionary = stables.merged({"at": "5:30", "lines": LOADING})
	if not info.get("mule_overnight", false):
		return [[
			morning,
			at_corral.merged({"at": "7:00", "going": going, "lines": there}),
			stables.merged({"at": "13:30", "going": HEADING_HOME, "lines": LOADING.slice(3)}),
		]]
	var overnight := []
	for line: String in OVERNIGHT:
		overnight.append(line % name if "%s" in line else line)
	return [
		[morning, at_corral.merged({"at": "7:00", "going": going, "lines": there + overnight})],
		[
			at_corral.merged({"at": "5:30", "lines": overnight}),
			stables.merged({"at": "7:00", "going": HEADING_HOME, "lines": LOADING.slice(3)}),
		],
	]


## Lays the stables in Tuolumne Meadows: the spot the packers start from,
## and the barn and corral (TuolumneStables).
static func dress(region: Region) -> void:
	if region.region_id != STABLES_REGION or region.entities.has_node(STABLES_SPOT):
		return
	var spot := Marker2D.new()
	spot.name = STABLES_SPOT
	spot.position = STABLES_AT + Vector2(10, 100)
	region.entities.add_child(spot)
	var stables := TuolumneStables.new()
	stables.position = STABLES_AT
	region.entities.add_child(stables)
	var yard := Rect2(STABLES_AT + YARD.position, YARD.size)
	for node in region.entities.get_children():
		if node is Node2D and (String(node.name).begins_with("Tree") or String(node.name).begins_with("Plant")) \
				and yard.has_point(node.position):
			node.free()
