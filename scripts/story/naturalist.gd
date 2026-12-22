class_name Naturalist
extends RefCounted
## The naturalist storyline's shared facts: the life zones, from the
## foothill chaparral at El Portal to the alpine fell-fields over Vogelsang,
## and which zone each plant in the press book (Herbarium) and each animal in
## the field log (FieldLog) belongs to.
##
## The zones are the ones Joseph Grinnell and Tracy Storer used for their
## survey of Yosemite's animals in 1914 to 1920 (Animal Life in the Yosemite,
## 1924): C. Hart Merriam's life zones, bands of plants and animals stacked up
## the mountain by height and cold. Their transect ran from the San Joaquin
## Valley across the park to Mono Lake. Ecologists now draw the bands with
## other names, but the stack is real: walking from El Portal up to the
## crest passes through as many kinds of country as a trip from Mexico to
## the Arctic.
##
## Everything here is a constant or reads the save from Herbarium and
## FieldLog, so it needs no saving of its own.

## The life zones from the bottom of the park to the top, as in Grinnell and
## Storer: id, name, the heights it spans in the park, what marks it, and a
## line for the journal.
const ZONES: Array[Dictionary] = [
	{"id": "foothill", "now": "foothill woodland", "name": "Upper Sonoran", "feet": "below about 3,500 ft",
		"marks": "gray pine, blue oak, chaparral",
		"note": "Hot, dry summers and rain, not snow, in winter. El Portal and the lower Merced canyon."},
	{"id": "transition", "now": "lower montane", "name": "Transition", "feet": "3,500 to 6,000 ft",
		"marks": "ponderosa pine, black oak, incense-cedar",
		"note": "The Valley floor, Wawona and Hetch Hetchy: oak and yellow pine, where most visitors spend their days."},
	{"id": "canadian", "now": "upper montane", "name": "Canadian", "feet": "6,000 to 8,000 ft",
		"marks": "red fir, white fir, sugar pine",
		"note": "Deep snow and deep shade: the fir forest of the rim, Crane Flat and the upper groves."},
	{"id": "hudsonian", "now": "subalpine", "name": "Hudsonian", "feet": "8,000 to 10,000 ft",
		"marks": "lodgepole pine, mountain hemlock, whitebark pine",
		"note": "Tuolumne Meadows and the High Sierra Camps: lodgepole around the meadows, a short summer, frost most nights."},
	{"id": "alpine", "now": "alpine", "name": "Arctic-Alpine", "feet": "above timberline, about 10,000 ft",
		"marks": "no trees: cushion plants, talus and snowfields",
		"note": "Over Vogelsang, Donohue and Mono passes: the climate of the Arctic, a few weeks of summer, pikas in the rocks."},
]
## The height (feet) each zone starts at; below the first is the foothills.
const ZONE_FROM := {"transition": 3500, "canadian": 6000, "hudsonian": 8000, "alpine": 10000}

## The zone of each plant and animal that belongs to one more than any other.
## Plants and animals left out take the zone of the lowest place they grow
## or live in (see zone_of).
const ZONE := {
	# foothill
	"western_redbud": "foothill", "california_poppy": "foothill", "california_buckeye": "foothill",
	"gray_pine": "foothill", "interior_live_oak": "foothill", "blue_oak": "foothill", "whiteleaf_manzanita": "foothill",
	"toyon": "foothill", "chamise": "foothill", "yerba_santa": "foothill", "bush_monkeyflower": "foothill",
	"wild_grape": "foothill", "spicebush": "foothill", "elegant_clarkia": "foothill", "blue_dicks": "foothill",
	"harvest_brodiaea": "foothill", "chinese_houses": "foothill", "fiesta_flower": "foothill", "soap_plant": "foothill",
	"coffee_fern": "foothill", "congdons_lewisia": "foothill", "yosemite_onion": "foothill", "poison_oak": "foothill",
	"blue_elderberry": "foothill", "superb_mariposa_lily": "foothill", "miners_lettuce": "foothill",
	"california_blackberry": "foothill", "deergrass": "foothill", "california_rose": "foothill", "quail": "foothill",
	"butterfly_1": "foothill", "sacramento_sucker": "foothill", "canyon_wren": "foothill",
	"western_fence_lizard": "foothill", "spotted_towhee": "foothill", "gray_fox": "foothill",
	# transition
	"black_oak": "transition", "incense_cedar": "transition", "ponderosa_pine": "transition",
	"canyon_live_oak": "transition", "western_azalea": "transition", "showy_milkweed": "transition",
	"broadleaf_lupine": "transition", "bracken_fern": "transition", "pacific_dogwood": "transition",
	"white_alder": "transition", "black_cottonwood": "transition", "shining_willow": "transition",
	"scouring_rush": "transition", "douglas_fir": "transition", "bigleaf_maple": "transition",
	"california_bay": "transition", "thimbleberry": "transition", "wood_rose": "transition", "deer_brush": "transition",
	"mugwort": "transition", "western_buttercup": "transition", "blue_eyed_grass": "transition",
	"california_goldenrod": "transition", "spreading_dogbane": "transition", "sticky_cinquefoil": "transition",
	"evening_primrose": "transition", "sneezeweed": "transition", "broadleaf_cattail": "transition",
	"maidenhair_fern": "transition", "indian_rhubarb": "transition", "chokecherry": "transition",
	"leopard_lily": "transition", "stream_orchid": "transition", "hazelnut": "transition", "oregon_grape": "transition",
	"wild_ginger": "transition", "california_fuchsia": "transition", "mountain_lady_slipper": "transition",
	"giant_sequoia": "transition", "sugar_pine": "transition", "mountain_misery": "transition",
	"common_camas": "transition", "sierra_plum": "transition", "pacific_starflower": "transition",
	"spotted_coralroot": "transition", "sugar_stick": "transition", "pacific_madrone": "transition",
	"sierra_onion": "transition", "yampah": "transition", "yerba_buena": "transition",
	"whitebark_raspberry": "transition", "cow_clover": "transition", "white_fir": "transition",
	"greenleaf_manzanita": "transition", "washington_lily": "transition", "pinedrops": "transition",
	"sierra_gooseberry": "transition", "mountain_strawberry": "transition", "crimson_columbine": "transition",
	"common_yarrow": "transition", "seep_monkeyflower": "transition", "stellers_jay": "transition",
	"acorn_woodpecker": "transition", "western_gray_squirrel": "transition", "california_ground_squirrel": "transition",
	"butterfly_0": "transition", "butterfly_2": "transition", "butterfly_3": "transition",
	"rainbow_trout": "transition", "brown_trout": "transition", "peregrine_falcon": "transition",
	"black_bear": "transition", "bobcat": "transition", "mule_deer": "transition", "robin": "transition",
	"great_horned_owl": "transition", "junco": "transition", "coyote": "transition", "sierran_treefrog": "transition",
	"common_raven": "transition", "white_throated_swift": "transition", "white_headed_woodpecker": "transition",
	"american_dipper": "transition", "mountain_quail": "transition", "western_tanager": "transition",
	"northern_flicker": "transition", "pileated_woodpecker": "transition", "belted_kingfisher": "transition",
	# canadian
	"jeffrey_pine": "canadian", "red_fir": "canadian", "pinemat_manzanita": "canadian", "snow_plant": "canadian",
	"huckleberry_oak": "canadian", "bush_chinquapin": "canadian", "mountain_whitethorn": "canadian",
	"scarlet_gilia": "canadian", "tobacco_brush": "canadian", "mountain_pride": "canadian", "ocean_spray": "canadian",
	"sierra_currant": "canadian", "yosemite_bog_orchid": "canadian", "yosemite_ivesia": "canadian",
	"bolanders_clover": "canadian", "corn_lily": "canadian", "mule_ears": "canadian", "coyote_mint": "canadian",
	"quaking_aspen": "canadian", "fireweed": "canadian", "labrador_tea": "canadian", "lewis_monkeyflower": "canadian",
	"leichtlins_mariposa": "canadian", "western_white_pine": "canadian", "sulphur_buckwheat": "canadian",
	"sierra_juniper": "canadian", "pussypaws": "canadian", "lodgepole_pine": "canadian", "great_gray_owl": "canadian",
	"douglas_squirrel": "canadian", "mountain_chickadee": "canadian", "golden_mantled_ground_squirrel": "canadian",
	"lodgepole_chipmunk": "canadian", "sooty_grouse": "canadian", "porcupine": "canadian",
	"common_merganser": "transition", "mallard": "transition", "great_blue_heron": "transition", "raccoon": "transition",
	"calliope_hummingbird": "canadian", "yellow_legged_frog": "hudsonian",
	"butterfly_4": "canadian", "butterfly_5": "transition", "butterfly_6": "alpine", "butterfly_7": "hudsonian", "butterfly_8": "transition",
	# hudsonian
	"mountain_hemlock": "hudsonian", "whitebark_pine": "hudsonian", "white_heather": "hudsonian", "upswept_moonwort": "hudsonian",
	"red_heather": "hudsonian", "alpine_shooting_star": "hudsonian", "lemmons_paintbrush": "hudsonian",
	"shorthair_sedge": "hudsonian", "lemmons_willow": "hudsonian", "alpine_laurel": "hudsonian",
	"elephants_head": "hudsonian", "dwarf_bilberry": "hudsonian", "sierra_gentian": "hudsonian",
	"explorers_gentian": "hudsonian", "white_bog_orchid": "hudsonian", "sierra_primrose": "hudsonian",
	"clarks_nutcracker": "hudsonian", "brook_trout": "hudsonian", "tundra_aster": "hudsonian",
	"alpine_goldenrod": "hudsonian", "yellow_bellied_marmot": "hudsonian", "beldings_ground_squirrel": "hudsonian",
	"yosemite_toad": "hudsonian", "mountain_bluebird": "hudsonian",
	# alpine
	"sky_pilot": "alpine", "alpine_gold": "alpine", "covilles_columbine": "alpine", "rock_fringe": "alpine",
	"alpine_paintbrush": "alpine", "alpine_willow": "alpine", "cushion_phlox": "alpine", "mountain_sorrel": "alpine",
	"davidsons_penstemon": "alpine", "roseroot": "alpine", "alpine_lewisia": "alpine", "american_pika": "alpine",
	"alpine_chipmunk": "alpine", "gray_crowned_rosy_finch": "alpine", "bighorn_sheep": "alpine",
}


## The zone's entry in ZONES, or {}.
static func get_zone(zone_id: String) -> Dictionary:
	for zone: Dictionary in ZONES:
		if zone.id == zone_id:
			return zone
	return {}


static func zone_ids() -> Array[String]:
	var out: Array[String] = []
	for zone: Dictionary in ZONES:
		out.append(zone.id)
	return out


## The life zone at [param feet] above the sea.
static func zone_at(feet: int) -> String:
	var out := "foothill"
	for zone: Dictionary in ZONES:
		if feet >= int(ZONE_FROM.get(zone.id, 0)):
			out = zone.id
	return out


## The life zone of area [param region_id] (a Valley area is the Valley floor's).
static func region_zone(region_id: String) -> String:
	return zone_at(Climate.elevation(region_id, region_id))


## The zone a plant or animal (by id) belongs to: its own in ZONE, or the
## zone of the lowest place it grows ("grows" for a plant, "regions" for an
## animal), or the Valley's.
static func zone_of(id: String) -> String:
	if ZONE.has(id):
		return ZONE[id]
	var places: Array = []
	var plant := Herbarium.get_plant(id)
	if not plant.is_empty():
		places = plant.get("grows", {}).keys()
	else:
		places = FieldLog.get_animal(id).get("regions", [])
	var lowest := ""
	for region_id: String in places:
		var zone := region_zone(region_id)
		if lowest == "" or zone_ids().find(zone) < zone_ids().find(lowest):
			lowest = zone
	return lowest if lowest != "" else "transition"


## "Life zone: Hudsonian (today's subalpine), 8,000 to 10,000 ft.": where a plant or animal lives, for
## its page in the journal.
static func zone_line(id: String) -> String:
	var zone := get_zone(zone_of(id))
	if zone.is_empty():
		return ""
	return "Life zone: %s (today's %s), %s." % [zone.name, zone.now, zone.feet]


## How many animals of [param zone_id] are in the field log, and how many
## there are: [logged, total].
static func animals_in(zone_id: String) -> Array[int]:
	var logged := 0
	var all := 0
	for animal: Dictionary in FieldLog.ANIMALS:
		if zone_of(animal.id) == zone_id:
			all += 1
			logged += int(FieldLog.has(animal.id))
	return [logged, all]


## How many plants of [param zone_id] are in the press book, and how many
## there are: [pressed, total].
static func plants_in(zone_id: String) -> Array[int]:
	var pressed := 0
	var all := 0
	for plant: Dictionary in Herbarium.PLANTS:
		if zone_of(plant.id) == zone_id:
			all += 1
			pressed += int(Herbarium.has(plant.id))
	return [pressed, all]


## zone id -> [found, total] for the plants and animals together, in zone
## order: the naturalist line's progress up the mountain.
static func zone_counts() -> Dictionary:
	var out := {}
	for zone_id in zone_ids():
		var plants := plants_in(zone_id)
		var animals := animals_in(zone_id)
		out[zone_id] = [plants[0] + animals[0], plants[1] + animals[1]]
	return out


## True when a quest's "logged" step is done (see QuestData).
static func logged_step_done(step: Dictionary) -> bool:
	if not step.get("animals", []).all(FieldLog.has):
		return false
	if _logged_count(step) < int(step.get("count", 0)):
		return false
	return _zones_missing(step).is_empty() and pressed_extras_done({"stayed": step.get("stayed", [])})


## " (still to find: Pika; 3 of 6 logged)" for a "logged" step's objective.
static func logged_progress(step: Dictionary) -> String:
	if logged_step_done(step):
		return " (all logged)"
	var parts := PackedStringArray()
	var missing := PackedStringArray()
	for id: String in step.get("animals", []):
		if not FieldLog.has(id):
			missing.append(str(FieldLog.get_animal(id).get("name", id)))
	if not missing.is_empty():
		parts.append("still to find: %s" % ", ".join(missing))
	var zones := _zones_missing(step)
	if not zones.is_empty():
		var names := PackedStringArray()
		for zone_id: String in zones:
			names.append(str(get_zone(zone_id).get("name", zone_id)))
		parts.append("no animal yet from the %s zone%s" % [" or ".join(names), "s" if names.size() > 1 else ""])
	var need := int(step.get("count", 0))
	var got := _logged_count(step)
	if need > 0 and got < need:
		parts.append("%d of %d logged" % [got, need])
	parts.append_array(pressed_extras_progress({"stayed": step.get("stayed", [])}))
	return " (%s)" % "; ".join(parts) if not parts.is_empty() else ""


## How many logged animals a step counts: all of them, or those of its zone.
static func _logged_count(step: Dictionary) -> int:
	var zone_id: String = step.get("zone", "")
	if zone_id == "":
		return FieldLog.count()
	return animals_in(zone_id)[0]


## The step's zones with no animal logged yet.
static func _zones_missing(step: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for zone_id: String in step.get("zones", []):
		if animals_in(zone_id)[0] == 0:
			out.append(zone_id)
	return out


## The parts of a "pressed" step past its plants and count (see QuestData):
## "zone" with "zone_count" (that many plants of one life zone), "zones"
## with "per_zone" (that many from each of those zones), and "stayed" (a
## night at each of those High Sierra Camps, by camp id).
static func pressed_extras_done(step: Dictionary) -> bool:
	return pressed_extras_progress(step).is_empty()


## What a "pressed" step still wants past its plants and count, as short
## phrases for its objective ([] when nothing).
static func pressed_extras_progress(step: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var zone_id: String = step.get("zone", "")
	if zone_id != "":
		var got := plants_in(zone_id)[0]
		var need := int(step.get("zone_count", 1))
		if got < need:
			out.append("%d of %d from the %s zone" % [got, need, get_zone(zone_id).get("name", zone_id)])
	var per := int(step.get("per_zone", 1))
	var short := PackedStringArray()
	for zid: String in step.get("zones", []):
		if plants_in(zid)[0] < per:
			short.append(str(get_zone(zid).get("name", zid)))
	if not short.is_empty():
		out.append("%d from each zone, still short in: %s" % [per, ", ".join(short)])
	for camp_id: String in step.get("stayed", []):
		if not QuestLog.is_unlocked("hsc_stay_" + camp_id):
			out.append("spend a night at %s camp" % camp_id.capitalize())
	return out
