extends Node
## The Guardian's Year (autoload "Stewardship"): the work the player does
## for the park in the year after the finale, one arc a season, and the
## changes it leaves on the map.
##
## - Spring, trail crew: George Anderson hands over a rock bar, and you reset
##   washed-out granite steps at the foot of the Mist Trail (RockWork).
## - Summer, Cook's Meadow: Enid Michael has you pull the plants that came in
##   with people (the press book teaches you their native look-alikes) and
##   rope off the shortcuts walkers have worn across the wet ground. The
##   meadow greens up the season after.
## - Fall, fire in the big trees: Galen Clark, who never saw young sequoias
##   come up in his grove, has you clear the fuel from round the giants and
##   light a slow burn. The spring after, seedlings come up in the ash.
## - Winter, the bear boxes: Ranger Hodges has steel food lockers to set at
##   the Valley's campgrounds, where the last campers of the year leave their
##   coolers out.
##
## Each spot is a WorkSpot that StoryContent adds to its region on the first
## visit (see dress()). A spot shows its problem, and can be worked, only
## while a quest step asks for its task (QuestData "work" steps); once done
## it shows the fix for good. What's done is saved here, by spot id, with
## the season and year it was done, so the map can change a season later.

signal changed

## Each task: what the prompt says, the game minutes the work takes, and
## where its spots are (for the journal).
const TASKS := {
	"mist_steps": {"verb": "Reset the step", "minutes": 30, "where": "the foot of the Mist Trail, Happy Isles"},
	"meadow_weeds": {"verb": "Pull", "minutes": 15, "where": "Cook's Meadow, Yosemite Village"},
	"meadow_paths": {"verb": "Rope off the shortcut", "minutes": 20, "where": "Cook's Meadow, Yosemite Village"},
	"grove_fuel": {"verb": "Clear the fuel", "minutes": 40, "where": "around the Grizzly Giant, Mariposa Grove"},
	"grove_burn": {"verb": "Light the burn", "minutes": 180, "where": "below the Grizzly Giant, Mariposa Grove"},
	"bear_boxes": {"verb": "Set a bear box", "minutes": 30, "where": "Camp 4, Curry Village, Upper Pines and Housekeeping Camp"},
	# Year two and after: the snow course, the orchard and the river signs.
	"snow_core": {"verb": "Take a snow core", "minutes": 45, "where": "Badger Pass, Ostrander Lake and the Mariposa Grove"},
	"orchard_graft": {"verb": "Graft the rootstock", "minutes": 25, "where": "the Lamon Homestead"},
	"orchard_pick": {"verb": "Pick the tree", "minutes": 35, "where": "the Lamon Homestead"},
	"river_warn": {"verb": "Set a river sign", "minutes": 20, "where": "Happy Isles, Housekeeping Camp and El Capitan Meadow"},
	# Dara Whitlow's dark-sky readings (Stargazing; quest dara_dark_sky):
	# not Guardian's Year work, but the same kind of errand round the park.
	"sky_readings": {"verb": "Take a sky reading", "minutes": 10, "where": "the Village, Glacier Point, Ostrander Lake, Tuolumne Meadows and Vogelsang"},
	# The meadow below Cathedral Lakes (John Muir's "Hoofed Locusts" and "Sod
	# and Sedge"): a site that recovers over the seasons after (Restoration).
	# "dawn": only on the morning after a night out where the spot is.
	"meadow_gully": {"verb": "Plug the gully", "minutes": 60, "where": "the meadow below Cathedral Lakes"},
	"meadow_rut": {"verb": "Fill the old stock rut", "minutes": 60, "where": "the meadow below Cathedral Lakes"},
	"meadow_lodgepole": {"verb": "Pull the lodgepole seedling", "minutes": 10, "where": "the edges of the meadow below Cathedral Lakes"},
	"meadow_sedge": {"verb": "Plant sedge plugs", "minutes": 20, "where": "the bare ground below Cathedral Lakes"},
	"meadow_well": {"verb": "Read the water", "minutes": 15, "where": "the gully below Cathedral Lakes, at first light", "dawn": true},
	"meadow_seed": {"verb": "Scatter seed", "minutes": 10, "where": "the bare ground below Cathedral Lakes"},
	"meadow_trails": {"verb": "Rope off the shortcut", "minutes": 20, "where": "beside the trail below Cathedral Lakes"},
	# Tina's errands for the Bike Share (Bikes does these, and sets out what
	# they need: see BIKES): a bike ridden over to the Village's rack, and the
	# ones visitors left a long way from any.
	"bike_delivery": {"verb": "Return the bike", "minutes": 0, "where": "the Bike Share rack at Yosemite Village parking"},
	# The Tuolumne winter rangers' snow courses (WinterRangers).
	"snow_survey": {"verb": "Core the snow course", "minutes": 45, "where": "Tuolumne Meadows, Dana Meadows, Tenaya Lake and Snow Flat"},
	"bike_strays": {"verb": "Ride it in", "minutes": 0, "where": "Happy Isles, Swinging Bridge and the foot of the Mirror Lake road"},
}

## Kinds of spot that are Bikes' and not a WorkSpot: a hub's rack, and a
## stray bike standing on its heading "way".
const BIKES := ["bike_hub", "bike"]

## The plants pulled from Cook's Meadow: real invaders of Yosemite's
## meadows, each with the native plant the press book teaches you to tell it
## from ("native" is a Herbarium plant id).
const WEEDS := {
	"himalayan_blackberry": {"name": "Himalayan blackberry", "native": "california_blackberry",
		"tell": "the native one trails low with three leaflets; this one arches head-high, with five and thorns like a cat's"},
	"bull_thistle": {"name": "bull thistle", "native": "broadleaf_lupine",
		"tell": "it comes up where the lupine should be, spiny all over, with a purple brush on top"},
	"velvet_grass": {"name": "velvet grass", "native": "deergrass",
		"tell": "the native bunchgrass stands in tall clumps; this one is soft and gray-green, and it creeps until nothing else is left"},
}

## Every work spot: its id (unique, and the key it's saved under), task,
## region, position (feet, on open ground), and what it looks like ("kind").
## Weeds also say which plant they are.
const SPOTS := [
	{"id": "mist_step_1", "task": "mist_steps", "region": "happy_isles", "pos": Vector2(1700, 1000), "kind": "step"},
	{"id": "mist_step_2", "task": "mist_steps", "region": "happy_isles", "pos": Vector2(1696, 1080), "kind": "step"},
	{"id": "mist_step_3", "task": "mist_steps", "region": "happy_isles", "pos": Vector2(1690, 1160), "kind": "step"},
	{"id": "mist_step_4", "task": "mist_steps", "region": "happy_isles", "pos": Vector2(1680, 1240), "kind": "step"},
	{"id": "meadow_weed_1", "task": "meadow_weeds", "region": "yosemite_village", "pos": Vector2(1840, 1232), "kind": "weed", "plant": "himalayan_blackberry"},
	{"id": "meadow_weed_2", "task": "meadow_weeds", "region": "yosemite_village", "pos": Vector2(1968, 1264), "kind": "weed", "plant": "bull_thistle"},
	{"id": "meadow_weed_3", "task": "meadow_weeds", "region": "yosemite_village", "pos": Vector2(2096, 1248), "kind": "weed", "plant": "velvet_grass"},
	{"id": "meadow_weed_4", "task": "meadow_weeds", "region": "yosemite_village", "pos": Vector2(2240, 1232), "kind": "weed", "plant": "himalayan_blackberry"},
	{"id": "meadow_weed_5", "task": "meadow_weeds", "region": "yosemite_village", "pos": Vector2(1904, 1520), "kind": "weed", "plant": "velvet_grass"},
	{"id": "meadow_weed_6", "task": "meadow_weeds", "region": "yosemite_village", "pos": Vector2(2176, 1536), "kind": "weed", "plant": "bull_thistle"},
	{"id": "meadow_path_1", "task": "meadow_paths", "region": "yosemite_village", "pos": Vector2(1808, 1376), "kind": "path"},
	{"id": "meadow_path_2", "task": "meadow_paths", "region": "yosemite_village", "pos": Vector2(2032, 1504), "kind": "path"},
	{"id": "meadow_path_3", "task": "meadow_paths", "region": "yosemite_village", "pos": Vector2(2272, 1376), "kind": "path"},
	{"id": "grove_fuel_1", "task": "grove_fuel", "region": "mariposa_grove", "pos": Vector2(3168, 2120), "kind": "fuel"},
	{"id": "grove_fuel_2", "task": "grove_fuel", "region": "mariposa_grove", "pos": Vector2(3320, 2120), "kind": "fuel"},
	{"id": "grove_fuel_3", "task": "grove_fuel", "region": "mariposa_grove", "pos": Vector2(3100, 2240), "kind": "fuel"},
	{"id": "grove_fuel_4", "task": "grove_fuel", "region": "mariposa_grove", "pos": Vector2(3020, 2180), "kind": "fuel"},
	{"id": "grove_burn", "task": "grove_burn", "region": "mariposa_grove", "pos": Vector2(3080, 2120), "kind": "burn"},
	{"id": "bear_box_camp4", "task": "bear_boxes", "region": "yosemite_village", "pos": Vector2(624, 624), "kind": "bear_box"},
	{"id": "bear_box_curry", "task": "bear_boxes", "region": "curry_village", "pos": Vector2(1328, 1904), "kind": "bear_box"},
	{"id": "bear_box_pines", "task": "bear_boxes", "region": "upper_pines", "pos": Vector2(656, 1152), "kind": "bear_box"},
	{"id": "bear_box_housekeeping", "task": "bear_boxes", "region": "housekeeping_camp", "pos": Vector2(720, 272), "kind": "bear_box"},
	{"id": "snow_badger", "task": "snow_core", "region": "badger_pass", "pos": Vector2(2496, 688), "kind": "snow_stake"},
	{"id": "snow_ostrander", "task": "snow_core", "region": "ostrander_lake", "pos": Vector2(1360, 1072), "kind": "snow_stake"},
	{"id": "snow_grove", "task": "snow_core", "region": "mariposa_grove", "pos": Vector2(2160, 3040), "kind": "snow_stake"},
	{"id": "graft_1", "task": "orchard_graft", "region": "lamon_homestead", "pos": Vector2(256, 640), "kind": "graft"},
	{"id": "graft_2", "task": "orchard_graft", "region": "lamon_homestead", "pos": Vector2(336, 656), "kind": "graft"},
	{"id": "graft_3", "task": "orchard_graft", "region": "lamon_homestead", "pos": Vector2(416, 640), "kind": "graft"},
	{"id": "pick_1", "task": "orchard_pick", "region": "lamon_homestead", "pos": Vector2(512, 648), "kind": "apples"},
	{"id": "pick_2", "task": "orchard_pick", "region": "lamon_homestead", "pos": Vector2(600, 664), "kind": "apples"},
	{"id": "pick_3", "task": "orchard_pick", "region": "lamon_homestead", "pos": Vector2(688, 648), "kind": "apples"},
	{"id": "river_happy_isles", "task": "river_warn", "region": "happy_isles", "pos": Vector2(1456, 672), "kind": "river_sign"},
	{"id": "river_housekeeping", "task": "river_warn", "region": "housekeeping_camp", "pos": Vector2(912, 640), "kind": "river_sign"},
	{"id": "river_el_capitan", "task": "river_warn", "region": "el_capitan_meadow", "pos": Vector2(1552, 1216), "kind": "river_sign"},
	# the five sky readings (ids are Stargazing.SITES): the lit Village and
	# the dark ones, from the south rim to the high country
	{"id": "sky_village", "task": "sky_readings", "region": "yosemite_village", "pos": Vector2(1950, 812), "kind": "reading"},
	{"id": "sky_glacier_point", "task": "sky_readings", "region": "glacier_point", "pos": Vector2(2488, 1200), "kind": "reading"},
	{"id": "sky_ostrander", "task": "sky_readings", "region": "ostrander_lake", "pos": Vector2(1776, 1296), "kind": "reading"},
	{"id": "sky_tuolumne", "task": "sky_readings", "region": "tuolumne_meadows", "pos": Vector2(1968, 1200), "kind": "reading"},
	{"id": "sky_vogelsang", "task": "sky_readings", "region": "vogelsang", "pos": Vector2(2032, 1496), "kind": "reading"},
	{"id": "cathedral_plug_1", "task": "meadow_gully", "region": "cathedral_lakes", "pos": Vector2(1749, 1170), "kind": "plug"},
	{"id": "cathedral_plug_2", "task": "meadow_gully", "region": "cathedral_lakes", "pos": Vector2(1747, 1128), "kind": "plug"},
	{"id": "cathedral_plug_3", "task": "meadow_gully", "region": "cathedral_lakes", "pos": Vector2(1745, 1088), "kind": "plug"},
	{"id": "cathedral_rut", "task": "meadow_rut", "region": "cathedral_lakes", "pos": Vector2(1515, 1175), "kind": "rut_fill"},
	{"id": "cathedral_lodgepole_1", "task": "meadow_lodgepole", "region": "cathedral_lakes", "pos": Vector2(1352, 1120), "kind": "lodgepole"},
	{"id": "cathedral_lodgepole_2", "task": "meadow_lodgepole", "region": "cathedral_lakes", "pos": Vector2(1420, 1210), "kind": "lodgepole"},
	{"id": "cathedral_lodgepole_3", "task": "meadow_lodgepole", "region": "cathedral_lakes", "pos": Vector2(1460, 1250), "kind": "lodgepole"},
	{"id": "cathedral_lodgepole_4", "task": "meadow_lodgepole", "region": "cathedral_lakes", "pos": Vector2(1560, 1262), "kind": "lodgepole"},
	{"id": "cathedral_lodgepole_5", "task": "meadow_lodgepole", "region": "cathedral_lakes", "pos": Vector2(1830, 1150), "kind": "lodgepole"},
	{"id": "cathedral_lodgepole_6", "task": "meadow_lodgepole", "region": "cathedral_lakes", "pos": Vector2(1840, 1092), "kind": "lodgepole"},
	{"id": "cathedral_sedge_1", "task": "meadow_sedge", "region": "cathedral_lakes", "pos": Vector2(1770, 1160), "kind": "sedge"},
	{"id": "cathedral_sedge_2", "task": "meadow_sedge", "region": "cathedral_lakes", "pos": Vector2(1722, 1140), "kind": "sedge"},
	{"id": "cathedral_sedge_3", "task": "meadow_sedge", "region": "cathedral_lakes", "pos": Vector2(1772, 1100), "kind": "sedge"},
	{"id": "cathedral_sedge_4", "task": "meadow_sedge", "region": "cathedral_lakes", "pos": Vector2(1718, 1084), "kind": "sedge"},
	{"id": "cathedral_sedge_5", "task": "meadow_sedge", "region": "cathedral_lakes", "pos": Vector2(1700, 1180), "kind": "sedge"},
	{"id": "cathedral_well", "task": "meadow_well", "region": "cathedral_lakes", "pos": Vector2(1786, 1132), "kind": "well"},
	{"id": "cathedral_seed_1", "task": "meadow_seed", "region": "cathedral_lakes", "pos": Vector2(1440, 1120), "kind": "seed"},
	{"id": "cathedral_seed_2", "task": "meadow_seed", "region": "cathedral_lakes", "pos": Vector2(1520, 1150), "kind": "seed"},
	{"id": "cathedral_seed_3", "task": "meadow_seed", "region": "cathedral_lakes", "pos": Vector2(1800, 1170), "kind": "seed"},
	{"id": "cathedral_seed_4", "task": "meadow_seed", "region": "cathedral_lakes", "pos": Vector2(1690, 1230), "kind": "seed"},
	{"id": "cathedral_trail_1", "task": "meadow_trails", "region": "cathedral_lakes", "pos": Vector2(1610, 1150), "kind": "path"},
	{"id": "cathedral_trail_2", "task": "meadow_trails", "region": "cathedral_lakes", "pos": Vector2(1676, 1098), "kind": "path"},
	{"id": "cathedral_trail_3", "task": "meadow_trails", "region": "cathedral_lakes", "pos": Vector2(1672, 1212), "kind": "path"},
	{"id": "survey_tuolumne", "task": "snow_survey", "region": "tuolumne_meadows", "pos": Vector2(2200, 1180), "kind": "snow_course"},
	{"id": "survey_dana", "task": "snow_survey", "region": "tioga_pass", "pos": Vector2(3440, 946), "kind": "snow_course"},
	{"id": "survey_tenaya", "task": "snow_survey", "region": "tenaya_lake", "pos": Vector2(2910, 580), "kind": "snow_course"},
	{"id": "survey_snow_flat", "task": "snow_survey", "region": "may_lake", "pos": Vector2(3147, 1967), "kind": "snow_course"},
	{"id": "bike_village", "task": "bike_delivery", "region": "yosemite_village", "pos": Vector2(3528, 1356), "kind": "bike_hub"},
	{"id": "stray_happy_isles", "task": "bike_strays", "region": "happy_isles", "pos": Vector2(1086, 772), "kind": "bike", "way": Vector2i(1, 1)},
	{"id": "stray_swinging_bridge", "task": "bike_strays", "region": "yosemite_village", "pos": Vector2(742, 1722), "kind": "bike", "way": Vector2i(-1, 0)},
	{"id": "stray_mirror_lake", "task": "bike_strays", "region": "tenaya_creek", "pos": Vector2(3860, 470), "kind": "bike", "way": Vector2i(1, -1)},
]

## What the HUD says when a spot is done, by kind. Weeds say their own.
const DONE_TEXT := {
	"step": "The block drops onto its bed with a thud you feel in your boots. You stamp the gravel in around it. It doesn't rock.",
	"path": "Two stakes, a rope between them, and a card: Closed for restoration. The worn strip will grow back if people let it.",
	"fuel": "You drag the dead branches and the deep needle litter back from the trunk, and rake a bare line around the tree. The bark is a foot thick and scarred black from fires older than the park.",
	"burn": "The crew calls it, and you walk the drip torch along the line. The fire creeps low through the needles, popping and smoking, never higher than your knee. By dusk the grove floor is black, and the giants stand in it untouched.",
	"plug": "You lever rocks into a low wall across the gully, chink it with gravel, and lay sod over the top. When the snowmelt comes down, it'll slow here and spread out instead of cutting deeper.",
	"rut_fill": "You shovel the spoil back into the old stock rut, tamp it, and cap it with sod. The rut that drained this side of the meadow for a hundred years is level ground again.",
	"lodgepole": "You work the seedling loose and pull it, taproot and all. Left alone, it would have been a tree in twenty years, and the meadow a forest in a hundred.",
	"sedge": "You set the sedge plugs in a row along the bare bank, firm the mud round each one with your heel, and water them from your hat.",
	"well": "At first light you lift the cap off the pipe and lower the tape. The water stands higher in the ground than it did when you plugged the gully. You write the number in the book.",
	"seed": "You scatter seed collected from the next meadow over, rake it in lightly with your fingers, and step off the bare ground without treading on it.",
	"snow_stake": "You drive the tube down until it bites dirt, draw it out full, and hang it on the spring scale. Depth and weight go in the book.",
	"snow_course": "You run the tape out from the orange sign and core the snow all along it: tube down to the dirt, read the depth, weigh it full, take off the weight of the tube. What's left is water.",
	"graft": "You split the rootstock, seat the cutting so the green layers meet, bind it with twine and seal it with wax.",
	"apples": "You pick the tree from the bottom up, twisting each apple so the spur stays for next year. The sack gets heavy fast.",
	"river_sign": "You drive the post in above the high-water line. The card says the water is snowmelt, and faster than it looks.",
	"bear_box": "You bolt the new steel locker to its pad, stow the cooler and the bag of groceries that were sitting out, and latch it. A card on the lid says why. A black bear can smell a candy wrapper from a long way off.",
}

## The signs that change once an arc is done: region -> sign node name ->
## [quest id, extra paragraph].
const SIGN_NOTES := {
	"happy_isles": {"MistTrailSign": ["anderson_mist_steps",
		"The lowest steps are new this year, set by hand with a rock bar, and they don't wobble."]},
	"yosemite_village": {"CooksMeadowSign": ["enid_cooks_meadow",
		"Ropes close the old shortcuts across the meadow so the wet ground can heal. Thank you for staying on the boardwalk."]},
	"mariposa_grove": {"Sign_Grizzly_Giant": ["clark_grove_fire",
		"The ground around the Grizzly Giant is black from a prescribed fire. Sequoias need it: the heat opens their cones and bares the soil their seedlings need."]},
}

## Spot id -> {"season", "year"} it was done in.
var done: Dictionary = {}


func _ready() -> void:
	add_to_group("persist")


func start_new_game() -> void:
	done = {}
	changed.emit()


func get_spot(id: String) -> Dictionary:
	for spot: Dictionary in SPOTS:
		if spot.id == id:
			return spot
	return {}


## The spots for [param task], or in [param region_id] if a region is given.
static func spots_for(task: String, region_id := "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spot: Dictionary in SPOTS:
		if (task == "" or spot.task == task) and (region_id == "" or spot.region == region_id):
			out.append(spot)
	return out


func is_done(spot_id: String) -> bool:
	return done.has(spot_id)


## How many of [param task]'s spots are done.
func count(task: String) -> int:
	var n := 0
	for spot: Dictionary in spots_for(task):
		if is_done(spot.id):
			n += 1
	return n


## True while a quest step is asking for [param task]. A run of work steps
## opens one after another without going back to the giver in between: once
## the fuel is cleared from round the giants, the burn is ready to light.
func is_wanted(task: String) -> bool:
	for quest: QuestData in QuestLog.QUESTS:
		var step := next_work_step(quest)
		if step.get("task") == task:
			return true
	return false


## The first unfinished step in the run of "work" steps starting at
## [param quest]'s current step, or {} if the current step isn't work or the
## whole run is done.
func next_work_step(quest: QuestData) -> Dictionary:
	if not QuestLog.active.has(quest.id):
		return {}
	for i in range(int(QuestLog.active[quest.id]), quest.steps.size()):
		var step: Dictionary = quest.steps[i]
		if step.get("type") != "work":
			return {}
		if count(step.task) < int(step.get("count", 1)):
			return step
	return {}


## Marks a spot done, now. Returns false if it was done already.
func finish(spot_id: String) -> bool:
	if is_done(spot_id) or get_spot(spot_id).is_empty():
		return false
	done[spot_id] = {"season": GameClock.season, "year": GameClock.year}
	changed.emit()
	return true


## Undoes [param task]'s spots, for the year the work comes round again: the
## steps wash out, the weeds come back, somebody leaves a cooler out.
func forget(task: String) -> void:
	for spot: Dictionary in spots_for(task):
		done.erase(spot.id)
	changed.emit()


## Seasons since [param spot_id] was done (0 in the same season), or -1 if
## it isn't.
func seasons_since(spot_id: String) -> int:
	if not is_done(spot_id):
		return -1
	var when: Dictionary = done[spot_id]
	return (GameClock.year * 4 + GameClock.season) - (int(when.year) * 4 + int(when.season))


## True once a spot has had time to heal: the meadow greens up the season
## after it's weeded and roped, and sequoia seedlings come up the spring
## after the burn (the next year).
func grown_back(spot_id: String) -> bool:
	if not is_done(spot_id):
		return false
	var spot := get_spot(spot_id)
	if spot.get("kind") == "fuel" or spot.get("kind") == "burn":
		return GameClock.year > int(done[spot_id].year)
	# a restoration site's spots heal with the site (Restoration's stages)
	var site := Restoration.site_of_task(str(spot.get("task", "")))
	if site != "":
		return Restoration.stage(site) >= Restoration.Stage.SEDGES
	return seasons_since(spot_id) >= 1


## What the HUD says when [param spot] is done, and whether the press book
## helped tell a weed from its native look-alike.
func done_text(spot: Dictionary) -> String:
	if spot.kind != "weed":
		return DONE_TEXT.get(spot.kind, "Done.")
	var weed: Dictionary = WEEDS.get(spot.get("plant", ""), {})
	var look_alike: Dictionary = Herbarium.get_plant(weed.get("native", ""))
	var text := "You work the roots loose and pull the %s out whole." % weed.get("name", "plant")
	if Herbarium.has(weed.get("native", "")):
		text += " Your press book's %s is how you knew it: %s." % [look_alike.get("name", "native plant"), weed.get("tell", "")]
	else:
		text += " Enid showed you how to tell it from the native %s: %s." % [str(look_alike.get("name", "plant")).to_lower(), weed.get("tell", "")]
	return text


## Puts [param region]'s work spots in its Entities, and the extra lines on
## its signs. StoryContent calls it once, on the first visit.
func dress(region: Region) -> void:
	for spot: Dictionary in spots_for("", region.region_id):
		if spot.kind in BIKES or region.entities.has_node(WorkSpot.node_name(spot.id)):
			continue
		region.entities.add_child(WorkSpot.make(spot))
	var notes: Dictionary = SIGN_NOTES.get(region.region_id, {})
	for sign_name: String in notes:
		var board := region.find_child(sign_name, true, false) as InfoSign
		if board and board.extra_text == "":
			board.extra_text = notes[sign_name][1]
			board.extra_after_quest = notes[sign_name][0]


func save_data() -> Dictionary:
	return {"done": done}


func load_data(data: Dictionary) -> void:
	done = {}
	var saved: Dictionary = data.get("done", {})
	for id in saved:
		var when: Dictionary = saved[id]
		done[str(id)] = {"season": int(when.get("season", 0)), "year": int(when.get("year", 1))}
	changed.emit()
