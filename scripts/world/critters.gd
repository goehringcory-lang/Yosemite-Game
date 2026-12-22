class_name Critters
extends Node2D
## The little lives around you outdoors, like Stardew Valley's: birds that
## hop and peck about on open ground and flutter off when you come close, and
## butterflies drifting over the meadows on fair spring and summer days. They
## are a few pixels each, drawn here, and come and go around the view; none in
## the rain, after dark, or indoors. World adds one.
##
## The birds are the Valley's own: Steller's jays and dark-eyed juncos all
## year, robins from spring to fall, California quail in little coveys,
## acorn woodpeckers down among the Valley's oaks, and Clark's nutcrackers up
## in the high country.
##
## Squirrels too, each where it lives: western gray squirrels in the Valley's
## oaks and pines, California ground squirrels on open ground below the high
## country, Douglas squirrels (chickarees) in the conifer forests up high and
## at Wawona, and golden-mantled ground squirrels among the high granite. The
## ground squirrels sleep through the winter. A squirrel sits up to nibble,
## scampers a little way, sits up again, and dashes off when you come close.
##
## Each keeps to its own way of living ("habit"): a woodpecker flies in to a
## trunk, hitches up it and drums; a dipper stands on a rock in fast water,
## bobbing, and walks in under the surface; a mountain bluebird hangs on the
## wind over a meadow and drops on a grasshopper; a covey of quail runs before
## it flies. A pika keeps to the talus, calls, and carries flowers to its
## haypile; a marmot sprawls on a boulder in the sun, stands to whistle when
## you're still far off, and is down its burrow when you're near; a tree
## squirrel runs for the nearest trunk and goes up it. They come when the
## hour suits them: more birds early and late than at noon, lizards and
## butterflies once the day has warmed, pikas only while it's cool. And at
## dusk on a warm evening, bats.
##
## And they hear one another. A Steller's jay that sees you coming scolds
## ("shack-shack-shack") before it goes, and the juncos and squirrels near it
## take the hint; a Douglas squirrel chatters and flicks its tail at you from
## its log. A bird you flush sends the little birds round it low into cover
## in a ripple, and a deer bounding off does the same (alarm). When a hawk's
## shadow slides over (SkyLife), everything on the ground freezes, then
## dives for cover, and the ground squirrels sit bolt upright. Activity
## follows the weather: a burst of feeding (robins out on the wet meadow)
## right after a high-country storm passes, fewer birds in the heat of a hot
## midday or in a strong wind, juncos in bigger flocks in winter, and
## everyone under cover while an afternoon shower is falling.

const Terrain := preload("res://scripts/world/terrain.gd")
## The Ground layer's tiles that are the park's terrain (the row is its kind).
const SOURCE_TERRAIN := 1

## Most birds and butterflies about at once.
const MAX_BIRDS := 5
const MAX_BUTTERFLIES := 4
const MAX_SQUIRRELS := 3
const MAX_BATS := 3
## A marmot stands and whistles when you're this close, long before it runs.
const MARMOT_ALERT := 150.0
## How high a bluebird hangs over the grass.
const HOVER_HEIGHT := 26.0
## A woodpecker hitches no higher up a trunk than this.
const TRUNK_REACH := 72.0
## How close the player can come before a squirrel dashes off.
const SQUIRREL_FLEE := 70.0
const SQUIRREL_RUN := 70.0
const SQUIRREL_FLEE_SPEED := 190.0
## Seconds between tries at adding one while there are fewer.
const SPAWN_EVERY := 2.5
## How close the player can come before a bird takes off.
const FLEE_DISTANCE := 60.0
## Walk (not run) this close to a bird, or a butterfly, and it goes in your
## field log (FieldLog).
const SPOT_DISTANCE := 110.0
const SPOT_BUTTERFLY := 80.0
## A bird you flush sends the little birds this near it into cover.
const RIPPLE := 100.0
## A Steller's jay scolds when you're this many of its spook distances off;
## a Douglas squirrel chatters at this many of its own.
const JAY_SCOLD := 2.4
const CHICKAREE_SCOLD := 1.8
const JAY_ALARM := 150.0
## Birds that sound the alarm rather than heed it.
const SENTINELS := ["stellers_jay"]
## Hours after a high-country storm breaks when everything comes out to
## feed (Climate.since_storm), and the extra birds about then.
const AFTER_STORM := [0.2, 1.5]
const AFTER_STORM_BIRDS := 2
## Hotter than this, and fewer birds are about (they sit quiet in the shade).
const HOT_F := 88.0
## Wind stronger than this (Wind.strength_now) keeps some birds down.
const WINDY := 1.25
## Birds keep this far from the player when they land.
const SPAWN_CLEAR := 140.0
const FLY_SPEED := 180.0
const HOP := 12.0

## Each bird: its row on the sheet (or -1 for one painted on
## WildlifeSheet), the seasons it's about, and where (see _lives_here).
## Every bird is painted on WildlifeSheet now (row -1); the sheet here
## keeps the butterflies. Options, all optional:
##   "habit"   "trunk" (clings to a tree of "trees"), "water" (a rock in a
##             river, creek or fall), "hover" (hangs over open ground),
##             "swim" (sits on the water), "wade" (stands in the shallows),
##             "sip" (hovers from flower to flower)
##   "ground"  the kinds of ground (Terrain) it likes best; with "strict"
##             it lands on no other
##   "gait"    "run" for the birds that run and stop; the rest hop
##   "flock"   how many come together, least and most
##   "flee"    its spook distance, as a share of FLEE_DISTANCE
##   "covey"   true if it runs from you before it flies
##   "weight"  how likely it is to be the one that comes, beside the other
##             kinds about (1 if left out): the scarce ones are less
##   "high_winter" false if it leaves the high country in winter
const BIRDS := {
	"stellers_jay": {"row": -1, "seasons": [0, 1, 2, 3], "flee": 0.65},
	"junco": {"row": -1, "seasons": [0, 1, 2, 3], "flock": [2, 3]},
	"robin": {"row": -1, "seasons": [0, 1, 2], "gait": "run", "ground": [Terrain.MEADOW, Terrain.WET_MEADOW, Terrain.LAWN]},
	"quail": {"row": -1, "seasons": [0, 1, 2, 3], "gait": "run", "flock": [3, 4], "covey": true, "flee": 1.15,
		"ground": [Terrain.FOOTHILL, Terrain.SCRUB], "only": ["el_portal", "hetch_hetchy", "pate_valley", "wawona", "tunnel_view", "bridalveil_fall", "el_capitan_meadow"]},
	"acorn_woodpecker": {"row": -1, "seasons": [0, 1, 2, 3], "where": "low", "habit": "trunk", "flock": [1, 2],
		"trees": ["TreeBlackOak", "TreeLiveOak", "TreeBlueOak", "TreeSnag", "TreePonderosa", "TreeGrayPine"]},
	"clarks_nutcracker": {"row": -1, "seasons": [0, 1, 2, 3], "where": "high", "flee": 0.8},
	# The naturalist's line (FieldLog): each only where it really lives.
	"american_dipper": {"row": -1, "seasons": [0, 1, 2, 3], "habit": "water", "gait": "run", "only": ["happy_isles", "bridalveil_fall", "tenaya_creek", "glen_aulin", "grand_canyon_tuolumne", "lyell_canyon", "merced_lake", "yosemite_creek"]},
	"mountain_bluebird": {"row": -1, "seasons": [1, 2], "habit": "hover", "strict": true, "ground": [Terrain.MEADOW, Terrain.WET_MEADOW, Terrain.ALPINE],
		"only": ["tuolumne_meadows", "gaylor_lakes", "tioga_pass", "lyell_canyon", "vogelsang"]},
	"gray_crowned_rosy_finch": {"row": -1, "seasons": [1, 2], "flock": [2, 3], "strict": true, "ground": [Terrain.SNOW, Terrain.ALPINE, Terrain.SCREE, Terrain.GRANITE],
		"only": ["donohue_pass", "vogelsang", "mono_pass", "gaylor_lakes", "tioga_pass"]},
	"white_headed_woodpecker": {"row": -1, "seasons": [0, 1, 2, 3], "habit": "trunk",
		"trees": ["TreePonderosa", "TreeSugarPine", "TreeIncenseCedar", "TreeWhiteFir", "TreeSequoia", "TreeSnag"],
		"only": ["upper_pines", "curry_village", "yosemite_village", "wawona", "mariposa_grove", "crane_flat"]},
	"mountain_quail": {"row": -1, "seasons": [0, 1, 2], "gait": "run", "flock": [2, 3], "covey": true, "flee": 1.15, "ground": [Terrain.SCRUB, Terrain.FIR],
		"only": ["tunnel_view", "four_mile_trailhead", "snow_creek", "glacier_point", "illilouette", "yosemite_creek", "wawona"]},
	# More of the park's birds. A western tanager is here only from spring to
	# early fall (it winters in Mexico), in the conifers up to the fir belt.
	"western_tanager": {"row": -1, "seasons": [0, 1, 2], "ground": [Terrain.FOREST, Terrain.FIR, Terrain.CAMP],
		"only": ["yosemite_village", "upper_pines", "curry_village", "housekeeping_camp", "leidig_meadow", "el_capitan_meadow", "ahwahnee_meadow",
			"happy_isles", "mirror_lake", "southside_woods", "little_yosemite_valley", "wawona", "mariposa_grove", "crane_flat", "tuolumne_grove",
			"merced_grove", "glacier_point", "badger_pass", "bridalveil_creek", "white_wolf", "hetch_hetchy"]},
	# A flicker feeds on the ground, licking up ants, from the Valley's
	# meadows to the lodgepoles; it leaves the snowbound high country.
	"northern_flicker": {"row": -1, "seasons": [0, 1, 2, 3], "ground": [Terrain.MEADOW, Terrain.LAWN, Terrain.FOREST, Terrain.SUBALPINE, Terrain.FOOTHILL],
		"high_winter": false},
	# Pileateds need big old trees and snags, so they're scarce: the Valley's
	# old forest, Wawona and the sequoia groves.
	"pileated_woodpecker": {"row": -1, "seasons": [0, 1, 2, 3], "habit": "trunk", "weight": 0.35, "flee": 1.2,
		"trees": ["TreePonderosa", "TreeSugarPine", "TreeIncenseCedar", "TreeWhiteFir", "TreeSequoia", "TreeSnag", "TreeBlackOak"],
		"only": ["yosemite_village", "upper_pines", "curry_village", "housekeeping_camp", "happy_isles", "southside_woods", "mirror_lake", "wawona",
			"mariposa_grove", "tuolumne_grove", "merced_grove", "crane_flat"]},
	# A kingfisher watches the slow river from a perch and plunges for fish,
	# down where the water doesn't freeze.
	"belted_kingfisher": {"row": -1, "seasons": [0, 1, 2, 3], "habit": "water", "weight": 0.6,
		"only": ["happy_isles", "leidig_meadow", "el_capitan_meadow", "ahwahnee_meadow", "upper_pines", "yosemite_village", "curry_village",
			"el_portal", "wawona", "pate_valley"]},
	# A towhee scratches in the dry leaves under the brush, down low.
	"spotted_towhee": {"row": -1, "seasons": [0, 1, 2, 3], "ground": [Terrain.SCRUB, Terrain.FOOTHILL, Terrain.FOREST],
		"only": ["el_portal", "hetch_hetchy", "pate_valley", "tunnel_view", "four_mile_trailhead", "yosemite_falls_trail", "wawona", "bridalveil_fall",
			"el_capitan_meadow", "union_point", "snow_creek"]},
	# A sooty grouse walks the floor of the fir and lodgepole forest and
	# sits tight until you're almost on it. (In winter it goes up into the
	# conifers and lives on their needles, out of sight.)
	"sooty_grouse": {"row": -1, "seasons": [0, 1, 2], "gait": "run", "covey": true, "flee": 0.55, "weight": 0.5, "ground": [Terrain.FIR, Terrain.SUBALPINE, Terrain.FOREST],
		"only": ["crane_flat", "white_wolf", "glacier_point", "badger_pass", "bridalveil_creek", "taft_point", "dewey_point", "ostrander_lake",
			"yosemite_creek", "yosemite_point", "eagle_peak", "north_dome", "may_lake", "tenaya_lake", "mcgee_lake", "illilouette", "merced_river",
			"tuolumne_grove", "mariposa_grove"]},
	# The water birds. Mergansers fish the fast, clear river and the lakes
	# all year; mallards dabble in the slow water; both sit on it ("swim").
	"common_merganser": {"row": -1, "seasons": [0, 1, 2, 3], "habit": "swim", "weight": 0.7, "flock": [1, 3],
		"only": ["happy_isles", "upper_pines", "curry_village", "leidig_meadow", "el_capitan_meadow", "bridalveil_fall", "el_portal", "wawona", "hetch_hetchy"]},
	"mallard": {"row": -1, "seasons": [0, 1, 2, 3], "habit": "swim", "weight": 0.7, "flock": [2, 3], "flee": 0.7,
		"only": ["leidig_meadow", "el_capitan_meadow", "ahwahnee_meadow", "upper_pines", "housekeeping_camp", "yosemite_village", "mirror_lake", "wawona"]},
	# A great blue heron stands in the shallows, steps, and strikes.
	"great_blue_heron": {"row": -1, "seasons": [0, 1, 2, 3], "habit": "wade", "weight": 0.35, "flee": 1.6,
		"only": ["leidig_meadow", "el_capitan_meadow", "ahwahnee_meadow", "upper_pines", "southside_woods", "wawona", "el_portal", "hetch_hetchy"]},
	# The calliope hummingbird comes up to the meadow flowers for the summer.
	"calliope_hummingbird": {"row": -1, "seasons": [1], "habit": "sip", "weight": 0.6, "flee": 0.5, "strict": true,
		"ground": [Terrain.MEADOW, Terrain.WET_MEADOW],
		"only": ["yosemite_village", "ahwahnee_meadow", "leidig_meadow", "wawona", "crane_flat", "white_wolf", "tuolumne_meadows", "glacier_point", "mariposa_grove"]},
}
## The birds' frame with the head up, looking round.
const LOOK_UP := 6
## Seconds of wingbeats in flight, then of rest; and who rests by gliding.
const BEAT_FOR := 0.55
const REST_FOR := 0.22
const GLIDERS := ["stellers_jay", "clarks_nutcracker", "sooty_grouse"]
## Each squirrel (painted on WildlifeSheet): the seasons it's out and where.
## Options, all optional:
##   "habit"   "talus" (keeps to the rockslides), "rock" (likes a boulder to
##             sit on), "log" (likes a fallen log or a stump)
##   "ground"  the kinds of ground it likes best; with "strict" it's
##             seen on no other (but for its boulder, log or talus)
##   "burrow"  true if it bolts down a hole (or under the rocks) and is gone
##   "tree"    true if it runs for the nearest trunk and goes up it
##   "bask"    true if it lies sprawled until something stirs it (frame 0),
##             and stands up tall on the alert (frame 1)
##   "call"    the Sound it makes, on the alert or to its neighbors
##   "min_f", "max_f"  the air temperatures it's out in
const SQUIRRELS := {
	"western_gray_squirrel": {"seasons": [0, 1, 2, 3], "where": "low", "tree": true},
	"california_ground_squirrel": {"seasons": [0, 1, 2], "where": "low", "also": ["glacier_point", "wawona", "mariposa_grove"], "burrow": true},
	"douglas_squirrel": {"seasons": [0, 1, 2, 3], "where": "high", "also": ["wawona", "mariposa_grove"], "tree": true, "habit": "log"},
	"golden_mantled_ground_squirrel": {"seasons": [0, 1, 2], "where": "high", "burrow": true, "habit": "rock"},
	# The naturalist's line (FieldLog): the talus, the high meadows and the
	# sunny boulders down the canyon, each only where it really lives.
	"american_pika": {"seasons": [0, 1, 2], "habit": "talus", "burrow": true, "call": "call_pika", "max_f": 78.0, "flee": 0.7,
		"only": ["vogelsang", "donohue_pass", "gaylor_lakes", "mono_pass", "tioga_pass", "may_lake", "ten_lakes", "cathedral_lakes"]},
	"yellow_bellied_marmot": {"seasons": [0, 1, 2], "habit": "rock", "burrow": true, "bask": true, "call": "call_marmot", "min_f": 40.0, "max_f": 84.0,
		"strict": true, "ground": [Terrain.MEADOW, Terrain.ALPINE, Terrain.GRANITE],
		"only": ["tuolumne_meadows", "lyell_canyon", "vogelsang", "donohue_pass", "gaylor_lakes", "mono_pass", "tioga_pass", "may_lake"]},
	"beldings_ground_squirrel": {"seasons": [0, 1], "burrow": true, "strict": true, "ground": [Terrain.MEADOW, Terrain.WET_MEADOW, Terrain.ALPINE],
		"only": ["tuolumne_meadows", "lyell_canyon", "tioga_pass", "gaylor_lakes", "vogelsang", "mono_pass"]},
	"alpine_chipmunk": {"seasons": [1, 2], "habit": "rock", "burrow": true, "strict": true, "ground": [Terrain.ALPINE, Terrain.GRANITE, Terrain.SUBALPINE],
		"only": ["vogelsang", "donohue_pass", "gaylor_lakes", "mono_pass", "tioga_pass"]},
	"lodgepole_chipmunk": {"seasons": [0, 1, 2], "habit": "log", "tree": true,
		"only": ["glacier_point", "white_wolf", "may_lake", "glen_aulin", "sunrise_camp", "tenaya_lake", "cathedral_lakes", "tuolumne_meadows", "merced_lake"]},
	# The Sierra Nevada yellow-legged frog, back in the high lakes and wet
	# meadows: it suns at the edge and goes in with a plop.
	"yellow_legged_frog": {"seasons": [1, 2], "burrow": true, "strict": true, "min_f": 45.0, "flee": 0.6, "ground": [Terrain.WET_MEADOW],
		"only": ["gaylor_lakes", "ten_lakes", "may_lake", "cathedral_lakes", "vogelsang", "mcgee_lake", "ostrander_lake", "lyell_canyon"]},
	"western_fence_lizard": {"seasons": [0, 1, 2], "habit": "rock", "burrow": true, "min_f": 60.0, "strict": true, "ground": [Terrain.GRANITE, Terrain.FOOTHILL, Terrain.SCRUB, Terrain.SAND],
		"only": ["el_portal", "hetch_hetchy", "pate_valley", "tunnel_view", "yosemite_village", "wawona", "four_mile_trailhead"]},
}
## Butterflies fly once the air is this warm.
const BUTTERFLY_MIN_F := 55.0
## Bats come out at dusk (and again before dawn) from spring to fall, when
## the evening is this warm and it's below this height.
const BAT_HOURS := [5, 19, 20]
const BAT_MIN_F := 48.0
const BAT_MAX_FT := 9000
## Water a dipper works: the fast kinds.
const DIPPER_WATER := [Terrain.RIVER, Terrain.CREEK, Terrain.FALLS]
## Water a duck floats on.
const SWIM_WATER := [Terrain.RIVER, Terrain.CREEK, Terrain.LAKE]
const TALUS := [Terrain.TALUS, Terrain.SCREE]
## The high country, above the Valley's oaks: where the nutcrackers, the
## chickarees and the golden-mantled ground squirrels live.
const HIGH_REGIONS := ["tuolumne_meadows", "tuolumne_lodge", "glacier_point", "half_dome", "little_yosemite_valley",
	"crane_flat", "tuolumne_grove", "merced_grove", "big_oak_flat_junction", "tenaya_lake", "taft_point", "cathedral_lakes", "upper_long_meadow", "sunrise_lakes", "fletcher_creek", "echo_creek", "merced_river", "mcgee_lake", "glen_aulin", "union_point", "illilouette", "bridalveil_creek", "may_lake", "sunrise_camp", "clouds_rest", "vogelsang", "lyell_canyon", "donohue_pass", "merced_lake", "tioga_pass", "gaylor_lakes", "mono_pass", "snow_creek", "dewey_point", "badger_pass", "ostrander_lake", "mariposa_grove", "grand_canyon_tuolumne", "yosemite_point", "eagle_peak", "north_dome", "white_wolf", "yosemite_creek", "ten_lakes"]
## The butterflies, in their rows on CritterSheet (FieldLog's
## "butterfly_<row>"), where and when each flies: seasons, and the elevation
## in feet. "puddle" ones gather to sip on damp sand, the rest settle among
## the meadow flowers.
const BUTTERFLIES := [
	{"name": "western tiger swallowtail", "seasons": [0, 1], "max_ft": 8500, "puddle": true},
	{"name": "California sister", "seasons": [0, 1, 2], "max_ft": 7000, "puddle": true},
	{"name": "Lorquin's admiral", "seasons": [0, 1], "max_ft": 8000},
	{"name": "cabbage white", "seasons": [0, 1, 2], "max_ft": 7000},
	{"name": "California tortoiseshell", "seasons": [1, 2], "min_ft": 3500, "puddle": true},
	{"name": "mourning cloak", "seasons": [0, 1, 2]},
	{"name": "Behr's sulphur", "seasons": [1], "min_ft": 8000},
	{"name": "Sierra Nevada parnassian", "seasons": [1], "min_ft": 7500},
	{"name": "Boisduval's blue", "seasons": [0, 1], "puddle": true},
]
const BUTTERFLY_KINDS := 9
## Ground a butterfly settles on: flowers, and damp sand for a puddler.
const BLOOMS := [Terrain.MEADOW, Terrain.WET_MEADOW, Terrain.ALPINE, Terrain.LAWN]
const DAMP := [Terrain.SAND, Terrain.WET_MEADOW]

## Each critter: {kind, pos, vel, state, time, ...}.
var _birds: Array[Dictionary] = []
var _flies: Array[Dictionary] = []
var _squirrels: Array[Dictionary] = []
var _bats: Array[Dictionary] = []
## Things to sit on in the area you're in, found once per area: kind
## ("trunk", "rock", "log", "river_rock") -> [{at, rect, name}], in this
## node's own coordinates. "at" is the foot of the thing, "rect" its picture.
var _perches := {}
var _perch_region: Node
## Everything tall in the area (trees, buildings, big boulders) as {rect,
## base}: its picture, and the y of its foot. Ground behind one is hidden.
var _tall: Array[Dictionary] = []
## Taller than this, a thing hides the ground behind it.
const TALL := 56.0
var _spawn_timer := 1.0
var _rng := RandomNumberGenerator.new()
var _last_region: Node
var _had_any := false


## A bird in the air gathers speed over TAKEOFF_TIME seconds from this
## fraction of it; a squirrel gets up to its run over SQUIRREL_RAMP seconds.
const TAKEOFF_FLOOR := 0.3
const TAKEOFF_TIME := 0.35
const SQUIRREL_RAMP := 0.18


func _ready() -> void:
	z_index = 4
	_rng.randomize()
	# shaded by the sun like the scenery round them, not lifted half again
	# as bright (lit_drawn.gdshader)
	var lit := LitSprites.drawn_material(WildlifeSheet.PATH)
	if lit:
		material = lit
		light_mask |= LitSprites.LIT_LAYER
	add_to_group("photo_subjects")
	add_to_group("wildlife_alarm")
	var world := _world()
	if world and world.has_signal("seam_crossed"):
		world.seam_crossed.connect(_on_seam_crossed)


## Over a seam the birds and squirrels in view stay where they are (moved
## with the world) instead of vanishing with the area left behind; those
## off over the old map go off screen in their own time.
func _on_seam_crossed(shift: Vector2) -> void:
	shift_places(_birds, shift)
	shift_places(_flies, shift)
	shift_places(_squirrels, shift)
	shift_places(_bats, shift)
	_last_region = _world().region
	_perch_region = null


## Moves every place (Vector2) in each of [param items] by [param by], but
## not their speeds ("vel").
static func shift_places(items: Array, by: Vector2) -> void:
	for item: Dictionary in items:
		for key: String in item:
			if key != "vel" and item[key] is Vector2:
				item[key] += by


## What a camera pointed this way sees (Photos): every bird, squirrel and
## butterfly about, where it's drawn.
func photo_subjects() -> Array:
	var out := []
	for bird in _birds:
		out.append({"kind": "animal", "id": bird.kind, "name": str(FieldLog.get_animal(bird.kind).get("name", "A bird")), "at": to_global(bird.pos + Vector2(0, -8))})
	for squirrel in _squirrels:
		out.append({"kind": "animal", "id": squirrel.kind, "name": str(FieldLog.get_animal(squirrel.kind).get("name", "A squirrel")), "at": to_global(squirrel.pos + Vector2(0, -8))})
	for fly in _flies:
		var id := "butterfly_%d" % fly.wings
		out.append({"kind": "animal", "id": id, "name": str(FieldLog.get_animal(id).get("name", "A butterfly")), "at": to_global(fly.pos)})
	return out


## Puts a bird of [param kind] at [param at] (for tests).
func add_bird(kind: String, at: Vector2) -> Dictionary:
	var bird := {"kind": kind, "pos": at, "vel": Vector2.ZERO, "state": "peck", "time": 1.0, "facing": 1, "hop": 0.0, "flap": 0.0, "alt": 0.0, "home": at}
	_birds.append(bird)
	return bird


## Puts a squirrel of [param kind] at [param at] (for tests).
func add_squirrel(kind: String, at: Vector2) -> Dictionary:
	var squirrel := {"kind": kind, "pos": at, "vel": Vector2.ZERO, "state": "sit", "time": 1.5, "facing": 1, "steps": 0.0, "alert": false, "age": 10.0, "perched": false}
	_squirrels.append(squirrel)
	return squirrel


## How many of each are about (for tests).
func counts() -> Dictionary:
	return {"birds": _birds.size(), "butterflies": _flies.size(), "squirrels": _squirrels.size(), "bats": _bats.size()}


## One of [param kinds] (of BIRDS), the scarce ones ("weight") less often.
func _weighted(kinds: Array) -> String:
	var total := 0.0
	for kind: String in kinds:
		total += float(BIRDS[kind].get("weight", 1.0))
	var roll := _rng.randf() * total
	for kind: String in kinds:
		roll -= float(BIRDS[kind].get("weight", 1.0))
		if roll < 0.0:
			return kind
	return kinds[kinds.size() - 1]


## True if a bird or squirrel of [param info] (an entry of BIRDS or
## SQUIRRELS) lives in [param region_id]: "only" lists every place it
## lives, if it has one; otherwise "where" is "low" for below the
## high country, "high" for HIGH_REGIONS, or absent for anywhere; "also"
## names more places.
static func lives_in(info: Dictionary, region_id: String) -> bool:
	if info.has("only"):
		return region_id in info.only
	if region_id in info.get("also", []):
		return true
	match info.get("where", ""):
		"low":
			return not region_id in HIGH_REGIONS and not region_id.begins_with("tuolumne")
		"high":
			return region_id in HIGH_REGIONS or region_id.begins_with("tuolumne")
	return true


func _region_id() -> String:
	var world := _world()
	var region: Region = world.region if world and "region" in world else null
	return region.region_id if region else ""


func _world() -> Node:
	return get_parent()


func _outdoors_by_day() -> bool:
	var world := _world()
	var region: Region = world.region if world and "region" in world else null
	if region == null or region.indoors:
		return false
	if Weather.rain_now() > 0.0:
		return false
	var hour := GameClock.hour
	return hour >= 6 and hour < 19


func _view() -> Rect2:
	var camera := get_viewport().get_camera_2d()
	var size := get_viewport_rect().size
	if camera == null:
		return Rect2(Vector2.ZERO, size)
	var zoom := camera.zoom
	var extent := size / zoom
	return Rect2(camera.get_screen_center_position() - extent / 2.0, extent)


func _player_position() -> Vector2:
	var world := _world()
	return world.player.global_position if world and "player" in world and world.player else Vector2.INF


## True if [param at] is open ground: on a map, not out on the water or up a
## cliff, and nothing solid there.
func _open(at: Vector2) -> bool:
	if not _on_land(at):
		return false
	var query := PhysicsPointQueryParameters2D.new()
	query.position = at
	query.collision_mask = 1
	query.collide_with_areas = false
	return get_world_2d().direct_space_state.intersect_point(query, 1).is_empty()


## True if [param at] is on the ground of the region the player is in, or of
## the one laid beside it at a seam: not in the woods or the sky past the
## maps' edges (see SeamBackdrop), nor in a river, a lake or on a cliff
## (their rims are solid but their middles aren't). Without a World, anywhere.
func _on_land(at: Vector2) -> bool:
	var world := _world()
	if world == null or not "region" in world or world.region == null:
		return true
	var maps: Array[Region] = [world.region]
	if "seam" in world and world.seam != null and is_instance_valid(world.seam.neighbor) and world.seam.neighbor.is_inside_tree():
		maps.append(world.seam.neighbor)
	for map in maps:
		var ground := map.get_ground()
		if ground == null:
			continue
		var cell := ground.local_to_map(ground.to_local(at))
		var source := ground.get_cell_source_id(cell)
		if source == -1:
			continue
		return not (source == SOURCE_TERRAIN and Terrain.is_solid(ground.get_cell_atlas_coords(cell).y))
	return false


func _process(delta: float) -> void:
	var world := _world()
	if world and "region" in world and world.region != _last_region:
		_last_region = world.region
		_birds.clear()
		_flies.clear()
		_squirrels.clear()
		_bats.clear()
		_spawn_timer = 0.8
	var active := _outdoors_by_day()
	if active or _bat_time():
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			_spawn_timer = SPAWN_EVERY
			if active:
				_try_spawn()
			else:
				_try_bat()
	if _birds.is_empty() and _flies.is_empty() and _squirrels.is_empty() and _bats.is_empty():
		if _had_any:
			_had_any = false
			queue_redraw()
		return
	var view := _view().grow(80.0)
	var player := _player_position()
	if not active:
		# dusk, rain or indoors: the birds still about fly off, quietly
		for bird in _birds:
			if bird.state != "fly":
				_take_off(bird, bird.pos + Vector2(_rng.randf_range(-8.0, 8.0), 12.0), false)
	for bird in _birds:
		_update_bird(bird, delta, player)
	for fly in _flies:
		_update_butterfly(fly, delta, active, player)
	for squirrel in _squirrels:
		_update_squirrel(squirrel, delta, player, active)
	for bat in _bats:
		_update_bat(bat, delta)
	if active and not _running():
		_spot(player)
	var view160 := view.grow(160.0)
	var view80 := view.grow(80.0)
	for i in range(_birds.size() - 1, -1, -1):
		var b: Dictionary = _birds[i]
		# birds left behind off screen go quietly
		if not view160.has_point(b.pos) or (b.state == "fly" and not view.has_point(b.pos)):
			_birds.remove_at(i)
	for i in range(_flies.size() - 1, -1, -1):
		if not view80.has_point(_flies[i].pos):
			_flies.remove_at(i)
	for i in range(_squirrels.size() - 1, -1, -1):
		var q: Dictionary = _squirrels[i]
		if q.get("gone", false) or (not view.has_point(q.pos) and (q.state == "flee" or not view160.has_point(q.pos))):
			_squirrels.remove_at(i)
	var bat_time := _bat_time()
	for i in range(_bats.size() - 1, -1, -1):
		if not view80.has_point(_bats[i].pos) and (not bat_time or _bats[i].time > 4.0):
			_bats.remove_at(i)
	_had_any = not (_birds.is_empty() and _flies.is_empty() and _squirrels.is_empty() and _bats.is_empty())
	queue_redraw()


func _running() -> bool:
	var world := _world()
	var walker: Player = world.player if world and "player" in world else null
	return walker != null and walker.velocity != Vector2.ZERO and Input.is_action_pressed("run")


## Effective spook and spot distances, tuned by the Quiet Step perk.
static func flee_distance() -> float:
	return FLEE_DISTANCE * (1.0 - Perks.bonus("quiet_step"))


static func squirrel_flee() -> float:
	return SQUIRREL_FLEE * (1.0 - Perks.bonus("quiet_step"))


static func spot_distance() -> float:
	return SPOT_DISTANCE * (1.3 if Perks.has("quiet_step") else 1.0) * Wardrobe.spot_reach()


static func spot_butterfly() -> float:
	return SPOT_BUTTERFLY * (1.3 if Perks.has("quiet_step") else 1.0) * Wardrobe.spot_reach()


## Logs the birds and butterflies close enough to get a good look at.
func _spot(player: Vector2) -> void:
	var reach := spot_distance()
	var fly_reach := spot_butterfly()
	for bird in _birds:
		if not bird.state in ["fly", "arrive", "dive"] and bird.pos.distance_to(player) < reach:
			FieldLog.spot(bird.kind)
	for fly in _flies:
		if fly.pos.distance_to(player) < fly_reach:
			FieldLog.spot("butterfly_%d" % fly.wings)
	for squirrel in _squirrels:
		if not squirrel.state in ["flee", "climb"] and squirrel.pos.distance_to(player) < reach:
			FieldLog.spot(squirrel.kind)


# ------------------------------------------------------------- where and when

## The kind of ground (Terrain) at [param at], on the map you're in or the
## one laid beside it; -1 off the maps.
func _kind_at(at: Vector2) -> int:
	var world := _world()
	if world == null or not "region" in world or world.region == null:
		return -1
	var maps: Array[Region] = [world.region]
	if "seam" in world and world.seam != null and is_instance_valid(world.seam.neighbor) and world.seam.neighbor.is_inside_tree():
		maps.append(world.seam.neighbor)
	for map in maps:
		var ground := map.get_ground()
		if ground == null:
			continue
		var cell := ground.local_to_map(ground.to_local(to_global(at)))
		if ground.get_cell_source_id(cell) == SOURCE_TERRAIN:
			return ground.get_cell_atlas_coords(cell).y
	return -1


## Finds the trees, boulders, logs and river rocks of the area you're in
## (they're named for what they are), for the animals that sit on them.
func _find_perches() -> void:
	_perches = {"trunk": [], "rock": [], "log": [], "river_rock": []}
	_tall.clear()
	var world := _world()
	var region: Region = world.region if world and "region" in world else null
	_perch_region = region
	if region == null or region.entities == null:
		return
	var nodes: Array[Node] = region.entities.get_children()
	var dressing := region.entities.get_node_or_null("WildDressing")
	if dressing:
		nodes.append_array(dressing.get_children())
	for node in nodes:
		var sprite := node.get_node_or_null("Sprite") as Sprite2D
		if sprite == null or sprite.texture == null or not node is Node2D:
			continue
		var global_rect: Rect2 = sprite.get_global_transform() * sprite.get_rect()
		var rect := Rect2(to_local(global_rect.position), global_rect.size)
		var at := to_local((node as Node2D).global_position)
		if rect.size.y >= TALL:
			_tall.append({"rect": rect, "base": at.y})
		var title := String(node.name)
		var kind := ""
		if title.begins_with("Tree"):
			kind = "trunk"
		elif title.begins_with("RockRiver"):
			kind = "river_rock"
		elif title.begins_with("RockGranite") or title.begins_with("RockMossy") or title.begins_with("Boulder"):
			kind = "rock"
		elif title.begins_with("LogFallen") or title.begins_with("LogStump"):
			kind = "log"
		else:
			continue
		_perches[kind].append({"at": at, "rect": rect, "name": title})


func _perch_list(kind: String) -> Array:
	var world := _world()
	if world and "region" in world and world.region != _perch_region:
		_find_perches()
	return _perches.get(kind, [])


## True if a critter already has [param at] (or the spot right by it).
func _taken(at: Vector2) -> bool:
	for bird in _birds:
		if bird.pos.distance_to(at) < 20.0:
			return true
	for squirrel in _squirrels:
		if squirrel.pos.distance_to(at) < 20.0:
			return true
	return false


## A perch of [param kind] in [param view], away from [param player], whose
## name starts with one of [param names] (any, if empty); {} if none.
func _pick_perch(kind: String, view: Rect2, player: Vector2, names: Array = []) -> Dictionary:
	var inner := view.grow(-28.0)
	var found := []
	for perch: Dictionary in _perch_list(kind):
		var at: Vector2 = perch.at
		if not inner.has_point(at) or at.distance_to(player) < SPAWN_CLEAR or _taken(at):
			continue
		var ok := names.is_empty()
		for prefix: String in names:
			if String(perch.name).begins_with(prefix):
				ok = true
				break
		if ok:
			found.append(perch)
	return found[_rng.randi() % found.size()] if not found.is_empty() else {}


## Where a critter would sit on top of [param perch] (a boulder, a log).
func _perch_top(perch: Dictionary) -> Vector2:
	var rect: Rect2 = perch.rect
	return Vector2(rect.get_center().x + _rng.randf_range(-0.16, 0.16) * rect.size.x, rect.position.y + rect.size.y * 0.34)


## True if [param at] is behind something tall (the crown of a tree, a
## roof, a big boulder), where a critter on the ground would show through
## the leaves or seem to stand on the shingles.
func _under_canopy(at: Vector2) -> bool:
	_perch_list("trunk")
	for thing in _tall:
		var rect: Rect2 = thing.rect
		if rect.has_point(at) and at.y < float(thing.base) - 10.0:
			return true
	return false


## Open ground in [param view] away from [param player], on one of the
## kinds of ground in [param prefer] if any is about; else any open ground,
## unless [param strict]. Vector2.INF if there's nowhere.
func _ground_spot(view: Rect2, player: Vector2, prefer: Array = [], strict := false) -> Vector2:
	var fallback := Vector2.INF
	for i in 10 if not prefer.is_empty() else 3:
		var at := Vector2(_rng.randf_range(view.position.x + 32, view.end.x - 32), _rng.randf_range(view.position.y + 48, view.end.y - 32))
		if at.distance_to(player) <= SPAWN_CLEAR or not _open(at) or _under_canopy(at):
			continue
		if prefer.is_empty() or _kind_at(at) in prefer:
			return at
		if fallback == Vector2.INF:
			fallback = at
	return Vector2.INF if strict else fallback


## A spot out on ground of [param kinds] the player can't walk on (a
## rockslide, fast water) but near ground they can, so it can be seen from
## close by. Vector2.INF if there's none in [param view].
func _edge_spot(view: Rect2, player: Vector2, kinds: Array) -> Vector2:
	for i in 16:
		var at := Vector2(_rng.randf_range(view.position.x + 32, view.end.x - 32), _rng.randf_range(view.position.y + 48, view.end.y - 32))
		if at.distance_to(player) <= SPAWN_CLEAR * 0.8 or not _kind_at(at) in kinds or _taken(at):
			continue
		for dir: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var beside := _kind_at(at + dir * 44.0)
			if beside >= 0 and not Terrain.is_solid(beside) and not beside in kinds:
				return at
	return Vector2.INF


## True if it's the hour and the weather for [param info] (an entry of
## BIRDS or SQUIRRELS): not too cold for a lizard, not too warm for a pika.
static func out_now(info: Dictionary) -> bool:
	if not info.get("high_winter", true) and GameClock.season == GameClock.Season.WINTER and Climate.is_high():
		return false
	var f := Climate.temperature_f()
	return f >= float(info.get("min_f", -100.0)) and f <= float(info.get("max_f", 200.0))


## How many birds may be about: the most early and late in the day, fewer
## through the middle of it, and fewer in winter.
static func bird_cap() -> int:
	var hour := GameClock.hour
	var cap := MAX_BIRDS if hour < 10 or hour >= 16 else MAX_BIRDS - 2
	if GameClock.season == GameClock.Season.WINTER:
		cap -= 1
	if after_storm():
		cap += AFTER_STORM_BIRDS
	elif hour >= 11 and hour < 16 and Climate.temperature_f() > HOT_F:
		cap -= 1
	if Wind.strength_now() > WINDY:
		cap -= 1
	return maxi(cap, 1)


## True just after a high-country storm has passed, when the birds come out
## to feed and the robins work the wet meadow.
static func after_storm() -> bool:
	var since := Climate.since_storm()
	return since >= AFTER_STORM[0] and since <= AFTER_STORM[1] and Weather.rain_now() <= 0.0


func _bat_time() -> bool:
	var world := _world()
	var region: Region = world.region if world and "region" in world else null
	if region == null or region.indoors or Weather.today().rain > 0.0:
		return false
	return GameClock.hour in BAT_HOURS and GameClock.season != GameClock.Season.WINTER \
		and Climate.temperature_f() >= BAT_MIN_F and Climate.elevation() <= BAT_MAX_FT


# ------------------------------------------------------------- arrivals

func _try_spawn() -> void:
	var view := _view()
	var player := _player_position()
	var season := GameClock.season
	var here := _region_id()
	if _birds.size() < bird_cap() and _rng.randf() < 0.7:
		var kinds := []
		for kind: String in BIRDS:
			if season in BIRDS[kind].seasons and lives_in(BIRDS[kind], here) and out_now(BIRDS[kind]):
				kinds.append(kind)
		if not kinds.is_empty():
			var pick := _weighted(kinds)
			if "robin" in kinds and after_storm() and _rng.randf() < 0.5:
				pick = "robin"
			_spawn_bird(pick, view, player)
	if _squirrels.size() < MAX_SQUIRRELS and _rng.randf() < 0.4:
		var kinds := []
		for kind: String in SQUIRRELS:
			if season in SQUIRRELS[kind].seasons and lives_in(SQUIRRELS[kind], here) and out_now(SQUIRRELS[kind]):
				kinds.append(kind)
		if not kinds.is_empty():
			_spawn_squirrel(kinds[_rng.randi() % kinds.size()], view, player)
	var kinds := butterflies_out(season, Climate.elevation())
	if not kinds.is_empty() and _flies.size() < MAX_BUTTERFLIES and _rng.randf() < 0.5 and Climate.temperature_f() >= BUTTERFLY_MIN_F:
		var from_left := _rng.randf() < 0.5
		var y := _rng.randf_range(view.position.y + 40, view.end.y - 40)
		var fly := add_butterfly(kinds[_rng.randi() % kinds.size()], Vector2(view.position.x - 16 if from_left else view.end.x + 16, y))
		fly.vel = Vector2(_rng.randf_range(16, 32) * (1 if from_left else -1), 0)


## The butterflies flying in [param season] at [param feet] of elevation.
static func butterflies_out(season: int, feet: float) -> Array:
	var out := []
	for i in BUTTERFLIES.size():
		var info: Dictionary = BUTTERFLIES[i]
		if season in info.seasons and feet >= float(info.get("min_ft", 0)) and feet <= float(info.get("max_ft", 99999)):
			out.append(i)
	return out


## Puts a butterfly of [param kind] (a row of BUTTERFLIES) at [param at].
func add_butterfly(kind: int, at: Vector2) -> Dictionary:
	var fly := {"pos": at, "vel": Vector2(24, 0), "time": _rng.randf() * 10.0, "wings": kind, "seed": _rng.randf() * TAU,
		"state": "fly", "wait": _rng.randf_range(1.5, 5.0), "land": Vector2.ZERO}
	_flies.append(fly)
	return fly


## Sends in a bird of [param kind] (or its little flock), on the wing, to
## land where its kind lands. Returns how many came.
func _spawn_bird(kind: String, view: Rect2, player: Vector2) -> int:
	var info: Dictionary = BIRDS[kind]
	var flock_range: Array = info.get("flock", [1, 1])
	if kind == "junco" and GameClock.season == GameClock.Season.WINTER:
		flock_range = [3, 5] # winter flocks, working the bare ground under the trees
	var flock := mini(_rng.randi_range(flock_range[0], flock_range[1]), bird_cap() - _birds.size())
	var came := 0
	match info.get("habit", ""):
		"trunk":
			for i in flock:
				var tree := _pick_perch("trunk", view, player, info.get("trees", []))
				if tree.is_empty():
					break
				var side := 1 if _rng.randf() < 0.5 else -1
				# on the side of the trunk, facing the bark
				var bird := _fly_in(kind, tree.at + Vector2(-7.0 * side, -_rng.randf_range(26.0, 46.0)), "cling")
				bird.facing = side
				bird.home = tree.at
				bird.time += _rng.randf_range(0.4, 1.2)
				bird.stay = _rng.randf_range(9.0, 18.0)
				came += 1
			if came > 0:
				return came
			# no tree of its kind in sight: it works the ground instead
		"water":
			var rock := _pick_perch("river_rock", view, player)
			var at := _perch_top(rock) if not rock.is_empty() else _edge_spot(view, player, DIPPER_WATER)
			if at == Vector2.INF:
				return 0
			var bird := _fly_in(kind, at, "bob")
			bird.rock = rock.is_empty()
			bird.facing = 1 if _rng.randf() < 0.5 else -1
			return 1
		"swim":
			var at := _edge_spot(view, player, DIPPER_WATER + [Terrain.LAKE])
			if at == Vector2.INF:
				return 0
			for i in flock:
				var spot := at + Vector2((i - flock / 2.0) * 24.0, _rng.randf_range(-6.0, 6.0))
				if _kind_at(spot) in SWIM_WATER:
					var bird := _fly_in(kind, spot, "swim")
					bird.time += i * 0.15
					bird.glide = bird.time
					came += 1
			return came
		"wade":
			var at := _edge_spot(view, player, [Terrain.RIVER, Terrain.CREEK, Terrain.WET_MEADOW, Terrain.LAKE])
			if at == Vector2.INF:
				return 0
			_fly_in(kind, at, "wade")
			return 1
		"sip":
			var at := _ground_spot(view, player, info.get("ground", []), info.get("strict", false))
			if at == Vector2.INF:
				return 0
			var bird := _fly_in(kind, at, "sip")
			bird.home = at
			bird.to = at
			return 1
		"hover":
			var at := _ground_spot(view, player, info.get("ground", []), info.get("strict", false))
			if at == Vector2.INF:
				return 0
			var bird := _fly_in(kind, at, "hover")
			bird.alt = HOVER_HEIGHT
			bird.home = at
			return 1
	var at := _ground_spot(view, player, info.get("ground", []), info.get("strict", false))
	if at == Vector2.INF:
		return 0
	for i in flock:
		# a flock spreads out a little, never one bird on another
		var spot := at + Vector2((i - flock / 2.0) * 22.0 + _rng.randf_range(-4, 4), _rng.randf_range(-10, 10))
		if _open(spot):
			var bird := _fly_in(kind, spot, "peck")
			bird.time += i * 0.12
			bird.glide = bird.time
			came += 1
	return came


## A bird of [param kind] coming down out of the air to [param at], to do
## [param then] once it's there ("peck", "cling", "bob" or "hover").
func _fly_in(kind: String, at: Vector2, then: String) -> Dictionary:
	var bird := add_bird(kind, at)
	var side := 1 if _rng.randf() < 0.5 else -1
	bird.state = "arrive"
	bird.then = then
	bird.from = Vector2(side * _rng.randf_range(110.0, 190.0), -_rng.randf_range(120.0, 200.0))
	bird.time = _rng.randf_range(0.8, 1.2)
	bird.glide = bird.time
	bird.facing = -side
	return bird


## Brings out a squirrel (or a pika, a marmot, a lizard) of [param kind]
## where its kind lives: on the talus, up on a boulder or a log, or out on
## the ground it likes. Returns it, or {} if there's nowhere for it here.
func _spawn_squirrel(kind: String, view: Rect2, player: Vector2) -> Dictionary:
	var info: Dictionary = SQUIRRELS[kind]
	var at := Vector2.INF
	var perched := false
	match info.get("habit", ""):
		"talus":
			at = _edge_spot(view, player, TALUS)
			if at == Vector2.INF:
				var rock := _pick_perch("rock", view, player)
				if rock.is_empty():
					return {}
				at = _perch_top(rock)
				perched = true
		"rock":
			var rock := _pick_perch("rock", view, player) if _rng.randf() < 0.75 else {}
			if rock.is_empty() and not info.get("bask", false) and _rng.randf() < 0.5:
				rock = _pick_perch("log", view, player)
			if not rock.is_empty():
				at = _perch_top(rock)
				perched = true
			elif info.get("bask", false):
				at = _edge_spot(view, player, TALUS)
		"log":
			var log_perch := _pick_perch("log", view, player) if _rng.randf() < 0.6 else {}
			if not log_perch.is_empty():
				at = _perch_top(log_perch)
				perched = true
	if at == Vector2.INF:
		at = _ground_spot(view, player, info.get("ground", []), info.get("strict", false))
	if at == Vector2.INF:
		return {}
	var squirrel := add_squirrel(kind, at)
	squirrel.facing = 1 if _rng.randf() < 0.5 else -1
	squirrel.time = _rng.randf_range(1.0, 3.0)
	squirrel.age = 0.0
	squirrel.perched = perched
	squirrel.on_talus = _kind_at(at) in TALUS
	return squirrel


func _try_bat() -> void:
	if _bats.size() >= MAX_BATS or _rng.randf() > 0.6:
		return
	var view := _view()
	var from_left := _rng.randf() < 0.5
	_bats.append({"pos": Vector2(view.position.x - 12 if from_left else view.end.x + 12, _rng.randf_range(view.position.y + 30, view.end.y - 120)),
		"dir": 0.0 if from_left else PI, "time": 0.0, "turn": 0.0, "jink": 0.0})


# ------------------------------------------------------------- birds

func _update_bird(bird: Dictionary, delta: float, player: Vector2) -> void:
	bird.time -= delta
	bird.flap += delta
	var info: Dictionary = BIRDS[bird.kind]
	var flee: float = flee_distance() * float(info.get("flee", 1.0))
	var near: float = bird.pos.distance_to(player)
	if bird.has("spook") and not bird.state in ["fly", "arrive"]:
		# it heard the alarm: off it goes, low, into cover
		bird.spook = float(bird.spook) - delta
		if bird.spook <= 0.0:
			var from: Vector2 = bird.spook_from
			bird.erase("spook")
			_take_off(bird, from, false, true)
			return
	match bird.state:
		"freeze":
			# still as a stone under a hawk, then a dash for cover
			if near < flee * 0.7 or bird.time <= 0.0:
				_take_off(bird, bird.get("spook_from", player), false, true)
			return
		"scold":
			if near < flee:
				_take_off(bird, player)
				return
			bird.facing = 1 if player.x >= bird.pos.x else -1
			if bird.time <= 0.0:
				bird.state = "peck"
				bird.time = _rng.randf_range(0.8, 1.6)
			return
		"arrive":
			if near < flee:
				_take_off(bird, player)
			elif bird.time <= 0.0:
				bird.state = bird.get("then", "peck")
				bird.time = _rng.randf_range(0.5, 2.0)
				if bird.state == "hover":
					bird.time = _rng.randf_range(2.0, 4.0)
		"peck", "hop", "run":
			if near < flee:
				_take_off(bird, player)
				return
			# a jay with its eye on you scolds before it thinks of a drink or a doze
			if bird.kind in SENTINELS and near < flee * JAY_SCOLD and not bird.get("scolded", false):
				_scold(bird, player)
				return
			if bird.state == "peck" and bird.time <= 0.0 and not bird.get("hoverer", false) and _idle_bird(bird):
				return
			bird.wary = maxf(float(bird.get("wary", 0.0)) - delta, 0.0)
			if info.get("covey", false) and near < flee * 2.2 and bird.wary <= 0.0:
				_covey_runs(bird, player)
				return
			if bird.state == "hop":
				bird.hop += delta
				var t: float = bird.hop / 0.18
				bird.pos += bird.vel * delta
				if t >= 1.0:
					bird.state = "peck"
					bird.vel = Vector2.ZERO
			elif bird.state == "run":
				var next: Vector2 = bird.pos + bird.vel * delta
				if bird.time <= 0.0 or not _open(next):
					bird.state = "peck"
					bird.vel = Vector2.ZERO
					bird.time = _rng.randf_range(0.6, 1.8)
				else:
					bird.pos = next
			elif bird.time <= 0.0:
				if bird.get("hoverer", false):
					# back up onto the wind
					bird.state = "hover"
					bird.hoverer = false
					bird.time = _rng.randf_range(2.0, 4.0)
					var to: Vector2 = bird.pos + Vector2(_rng.randf_range(-70.0, 70.0), _rng.randf_range(-40.0, 40.0))
					bird.home = to if _open(to) else bird.pos
					return
				# a hop (or a run) to somewhere near, or a peck at the ground
				bird.time = _rng.randf_range(0.6, 2.2)
				if _rng.randf() < 0.55:
					var running: bool = info.get("gait", "hop") == "run"
					var reach := _rng.randf_range(18.0, 40.0) if running else HOP
					var step := Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.5, 0.5)).normalized() * reach
					if _open(bird.pos + step):
						bird.facing = 1 if step.x >= 0.0 else -1
						if running:
							bird.state = "run"
							bird.vel = step.normalized() * 55.0
							bird.time = reach / 55.0
						else:
							bird.state = "hop"
							bird.hop = 0.0
							bird.vel = step / 0.18
				else:
					bird.pecked = 0.25
			if bird.get("pecked", 0.0) > 0.0:
				bird.pecked = bird.pecked - delta
		"rest", "drink":
			if near < flee:
				_take_off(bird, player)
			elif bird.time <= 0.0:
				bird.state = "peck"
				bird.time = _rng.randf_range(0.6, 1.8)
		"swim":
			if near < flee:
				_take_off(bird, player)
				return
			# paddling along, turning at the shallows, now and then under
			bird.dab = float(bird.get("dab", 0.0)) - delta
			var next: Vector2 = bird.pos + Vector2(bird.facing * 9.0, sin(bird.flap * 0.8) * 3.0) * delta
			if bird.dab > 0.0:
				pass
			elif _kind_at(next + Vector2(bird.facing * 12.0, 0.0)) in SWIM_WATER:
				bird.pos = next
			else:
				bird.facing = -bird.facing
			if bird.time <= 0.0:
				bird.time = _rng.randf_range(2.0, 6.0)
				if _rng.randf() < 0.45:
					bird.dab = _rng.randf_range(0.8, 1.8)
		"wade":
			if near < flee:
				_take_off(bird, player)
				return
			# a long stillness, a slow step, a sudden stab at a fish
			bird.strike = float(bird.get("strike", 0.0)) - delta
			bird.step = float(bird.get("step", 0.0)) - delta
			if bird.step > 0.0:
				var next: Vector2 = bird.pos + Vector2(bird.facing * 10.0 * delta, 0.0)
				if _open(next):
					bird.pos = next
			if bird.time <= 0.0:
				bird.time = _rng.randf_range(2.0, 5.0)
				var roll := _rng.randf()
				if roll < 0.25:
					bird.strike = 0.45
				elif roll < 0.65:
					bird.step = 0.8
				elif roll < 0.8:
					bird.facing = -bird.facing
		"sip":
			if near < flee:
				_take_off(bird, player)
				return
			# from flower to flower, stopping dead in the air at each
			var to: Vector2 = bird.get("to", bird.pos)
			bird.pos = (bird.pos as Vector2).move_toward(to, 130.0 * delta)
			if bird.time <= 0.0:
				bird.time = _rng.randf_range(0.6, 1.6)
				var next: Vector2 = bird.home + Vector2(_rng.randf_range(-40.0, 40.0), _rng.randf_range(-20.0, 20.0))
				if _open(next):
					bird.to = next
					bird.facing = 1 if next.x >= bird.pos.x else -1
		"cling", "drum":
			if near < flee:
				_take_off(bird, player)
				return
			bird.stay = float(bird.get("stay", 12.0)) - delta
			if bird.stay <= 0.0:
				_take_off(bird, bird.pos + Vector2(-bird.facing * 10.0, 14.0), false)
			elif bird.time <= 0.0:
				var roll := _rng.randf()
				bird.state = "cling"
				bird.time = _rng.randf_range(0.5, 1.4)
				if roll < 0.4 and bird.pos.y > bird.home.y - TRUNK_REACH:
					bird.pos.y -= 4.0 # a hitch up the bark
				elif roll < 0.75:
					bird.state = "drum"
					bird.time = _rng.randf_range(0.5, 0.9)
		"bob":
			if near < flee:
				_take_off(bird, player)
			elif bird.time <= 0.0:
				if _rng.randf() < 0.55:
					# in it goes, to walk the bottom after larvae
					bird.state = "dive"
					bird.time = _rng.randf_range(1.6, 3.2)
					bird.rings = 0.0
					Sound.play_at("bird_dive", to_global(bird.pos), 0.0, 360.0)
				else:
					bird.facing = -bird.facing
					bird.time = _rng.randf_range(2.5, 5.0)
		"dive":
			bird.rings = float(bird.get("rings", 0.0)) + delta
			if bird.time <= 0.0:
				bird.state = "bob"
				bird.time = _rng.randf_range(3.0, 7.0)
				bird.rings = 0.0
		"hover":
			if near < flee:
				_take_off(bird, player)
				return
			bird.alt = move_toward(bird.alt, HOVER_HEIGHT, 70.0 * delta)
			var home: Vector2 = bird.home
			if bird.pos.distance_to(home) > 1.0:
				bird.facing = 1 if home.x >= bird.pos.x else -1
				bird.pos = bird.pos.move_toward(home, 60.0 * delta)
			elif bird.time <= 0.0:
				bird.state = "stoop"
		"stoop":
			bird.alt = move_toward(bird.alt, 0.0, 130.0 * delta)
			if bird.alt <= 0.0:
				bird.state = "peck"
				bird.hoverer = true
				bird.pecked = 0.35
				bird.time = _rng.randf_range(0.9, 1.6)
		"fly":
			# off the ground it gathers speed over a moment (flap), not at once
			bird.air = float(bird.get("air", 0.0)) + delta
			bird.pos += bird.vel * delta * clampf(TAKEOFF_FLOOR + bird.air / TAKEOFF_TIME * (1.0 - TAKEOFF_FLOOR), TAKEOFF_FLOOR, 1.0)
			bird.vel.y -= 60.0 * delta * (0.25 if info.get("habit", "") in ["water", "swim"] else 1.0)


## Now and then a bird on the ground stops feeding: to drink, if there's
## water a hop away, or to fluff up and doze. Returns true if it did.
func _idle_bird(bird: Dictionary) -> bool:
	var roll := _rng.randf()
	for side: int in [1, -1]:
		if roll < 0.3 and _kind_at(bird.pos + Vector2(side * 16.0, 0.0)) in [Terrain.RIVER, Terrain.LAKE, Terrain.CREEK]:
			bird.state = "drink"
			bird.facing = side
			bird.time = _rng.randf_range(1.8, 3.6)
			return true
	if roll > 0.93:
		bird.state = "rest"
		bird.time = _rng.randf_range(4.0, 9.0)
		return true
	return false


## A covey that's seen you runs off in a string, heads up, before it flies.
func _covey_runs(bird: Dictionary, player: Vector2) -> void:
	var away: Vector2 = (bird.pos - player).normalized()
	for other in _birds:
		if other.kind != bird.kind or other.state in ["fly", "arrive"] or other.pos.distance_to(bird.pos) > 70.0:
			continue
		var dir := away.rotated(_rng.randf_range(-0.25, 0.25))
		other.wary = 2.5
		if _open(other.pos + dir * 30.0):
			other.state = "run"
			other.vel = dir * 78.0
			other.time = _rng.randf_range(0.7, 1.1)
			other.facing = 1 if dir.x >= 0.0 else -1


## A jay that's seen you raises its crest and scolds, and every little bird
## and squirrel near it hears.
func _scold(bird: Dictionary, player: Vector2) -> void:
	bird.scolded = true
	bird.state = "scold"
	bird.time = _rng.randf_range(1.4, 2.0)
	bird.facing = 1 if player.x >= bird.pos.x else -1
	Sound.play("call_jay", -7.0, 0.06)
	alarm(bird.pos, JAY_ALARM, "ground", bird)


## The alarm goes round: something at [param at] (the player, a deer
## bounding off, a jay scolding; [param kind] "ground") or a hawk's shadow
## overhead ("air") stirs every bird and squirrel within [param radius].
## On a ground alarm the little birds flush low into cover in a ripple,
## nearest first, and the squirrels sit up (a tree squirrel near it runs);
## under a hawk the birds freeze, then dive for cover, and the ground
## squirrels sit bolt upright or bolt down their holes. Sentinels (the jays)
## don't flush on a ground alarm: they're the ones sounding it. Returns how
## many heard it.
func alarm(at: Vector2, radius: float, kind := "ground", from: Dictionary = {}) -> int:
	var heard := 0
	for bird in _birds:
		if is_same(bird, from) or bird.state in ["fly", "arrive", "dive", "freeze"] or bird.has("spook"):
			continue
		var d: float = bird.pos.distance_to(at)
		if d > radius:
			continue
		if kind == "air":
			heard += 1
			match bird.state:
				"cling", "drum":
					bird.state = "cling" # pressed flat to the bark
					bird.time = _rng.randf_range(2.0, 3.5)
				"swim":
					bird.dab = _rng.randf_range(1.5, 2.5)
				"wade":
					bird.step = 0.0
				"hover", "stoop", "sip":
					bird.spook = 0.05
					bird.spook_from = at
				"bob":
					bird.state = "dive"
					bird.time = _rng.randf_range(2.0, 3.0)
					bird.rings = 0.0
				_:
					bird.state = "freeze"
					bird.time = _rng.randf_range(1.2, 2.6)
					bird.spook_from = at
					bird.pecked = 0.0
			continue
		if bird.kind in SENTINELS or bird.state in ["cling", "drum", "bob", "swim", "wade"]:
			continue
		heard += 1
		bird.spook = _rng.randf_range(0.05, 0.25) + d / 380.0
		bird.spook_from = at
	for squirrel in _squirrels:
		if is_same(squirrel, from) or squirrel.state in ["flee", "climb"] or squirrel.get("gone", false):
			continue
		var d: float = squirrel.pos.distance_to(at)
		if d > radius:
			continue
		heard += 1
		var info: Dictionary = SQUIRRELS[squirrel.kind]
		if kind == "air" and info.get("burrow", false) and d < radius * 0.6:
			_squirrel_flee(squirrel, at)
		elif kind == "ground" and info.get("tree", false) and d < radius * 0.5:
			_squirrel_flee(squirrel, at)
		else:
			# up on its haunches, looking
			squirrel.state = "sit"
			squirrel.alert = true
			squirrel.time = _rng.randf_range(2.0, 3.5) if kind == "air" else _rng.randf_range(1.2, 2.2)
			squirrel.facing = 1 if at.x >= squirrel.pos.x else -1
	return heard


func _take_off(bird: Dictionary, player: Vector2, loud := true, low := false) -> void:
	# one that was hanging in the air or still coming down goes from there
	if bird.state == "arrive":
		var t: float = clampf(bird.time / maxf(float(bird.get("glide", 1.0)), 0.01), 0.0, 1.0)
		bird.pos += bird.get("from", Vector2.ZERO) * t * t
	bird.pos.y -= float(bird.get("alt", 0.0))
	bird.alt = 0.0
	bird.state = "fly"
	bird.air = 0.0
	var away: Vector2 = (bird.pos - player).normalized()
	if away == Vector2.ZERO:
		away = Vector2.RIGHT
	# a dipper goes low and straight, up or down the stream; the rest go up
	var up := 0.15 if BIRDS[bird.kind].get("habit", "") in ["water", "swim"] or low else 0.8
	bird.vel = (away + Vector2(0, -up)).normalized() * FLY_SPEED * _rng.randf_range(0.8, 1.2) * (0.85 if low else 1.0)
	bird.low = low
	bird.facing = 1 if bird.vel.x >= 0.0 else -1
	# a covey goes up together
	for other in _birds:
		if other != bird and not other.state in ["fly", "arrive", "dive"] and other.kind == bird.kind and other.pos.distance_to(bird.pos) < 48.0:
			other.state = "fly"
			other.air = -_rng.randf_range(0.0, 0.12) # a beat behind the first
			other.vel = (bird.vel.rotated(_rng.randf_range(-0.4, 0.4))) * _rng.randf_range(0.9, 1.1)
			other.facing = bird.facing
	if loud:
		Sound.play("flutter", -4.0, 0.15)
		# and the little birds round it take the hint
		alarm(bird.pos, RIPPLE, "ground", bird)


# ------------------------------------------------------------- squirrels

## A squirrel sits up and nibbles, looks about, scampers a little way and
## sits up again; come close and it dashes off, away from you, at a run: up
## the nearest tree if it's a tree squirrel, down its hole if it has one.
func _update_squirrel(squirrel: Dictionary, delta: float, player: Vector2, active: bool) -> void:
	squirrel.time -= delta
	squirrel.age = float(squirrel.get("age", 10.0)) + delta
	var info: Dictionary = SQUIRRELS[squirrel.kind]
	var flee: float = squirrel_flee() * float(info.get("flee", 1.0))
	var near: float = squirrel.pos.distance_to(player)
	match squirrel.state:
		"sit", "call":
			if near < flee or not active:
				_squirrel_flee(squirrel, player)
				return
			if info.get("bask", false) and near < MARMOT_ALERT and not squirrel.get("warned", false):
				# up on its haunches, and a whistle the whole meadow hears
				squirrel.warned = true
				squirrel.alert = true
				squirrel.state = "sit"
				squirrel.time = 4.0
				squirrel.facing = 1 if player.x >= squirrel.pos.x else -1
				Sound.play(str(info.call), -5.0, 0.04)
				return
			if squirrel.time <= 0.0:
				if squirrel.state == "call":
					squirrel.state = "sit"
					squirrel.alert = false
					squirrel.time = _rng.randf_range(1.5, 3.5)
					return
				var roll := _rng.randf()
				if squirrel.kind == "douglas_squirrel" and near < flee * CHICKAREE_SCOLD and not squirrel.get("scolded", false):
					# a chickaree's scolding chatter, tail flicking with it
					squirrel.scolded = true
					squirrel.state = "call"
					squirrel.alert = true
					squirrel.time = 1.4
					squirrel.facing = 1 if player.x >= squirrel.pos.x else -1
					Sound.play("rustle", -11.0, 0.1, 2.6)
					alarm(squirrel.pos, RIPPLE, "ground", squirrel)
					return
				if info.get("habit", "") == "talus" and roll < 0.3:
					# a pika's "eenk!", head thrown back
					squirrel.state = "call"
					squirrel.alert = true
					squirrel.time = 0.6
					Sound.play(str(info.call), -9.0, 0.06)
					return
				if roll < 0.5 and (not squirrel.get("perched", false) or squirrel.get("on_talus", false)):
					var step := Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.6, 0.6)).normalized() * _rng.randf_range(24.0, 56.0)
					var to: Vector2 = squirrel.pos + step
					var ok: bool = (_kind_at(to) in TALUS) if squirrel.get("on_talus", false) else _open(to)
					if ok and to.distance_to(player) > flee + 10.0:
						squirrel.state = "run"
						squirrel.vel = step.normalized() * SQUIRREL_RUN
						squirrel.go = 0.0
						squirrel.time = step.length() / SQUIRREL_RUN
						squirrel.facing = 1 if step.x >= 0.0 else -1
						return
				# a basker mostly lies flat; the rest look about as often as not
				squirrel.alert = _rng.randf() < 0.25 if info.get("bask", false) and not squirrel.get("warned", false) else not squirrel.alert
				squirrel.time = _rng.randf_range(0.8, 2.4)
		"run", "flee":
			var next: Vector2 = squirrel.pos + squirrel.vel * delta
			if squirrel.state == "run" and not squirrel.get("on_talus", false) and not _open(next):
				squirrel.state = "sit"
				squirrel.time = 1.0
				return
			# gets up to a run over a moment, not in one frame
			squirrel.go = float(squirrel.get("go", 0.0)) + delta
			var ramp := clampf(0.35 + squirrel.go / SQUIRREL_RAMP * 0.65, 0.35, 1.0)
			squirrel.pos += squirrel.vel * delta * ramp
			squirrel.steps += delta * ramp
			if squirrel.state == "run":
				if near < flee:
					_squirrel_flee(squirrel, player)
				elif squirrel.time <= 0.0:
					squirrel.state = "sit"
					squirrel.alert = true
					squirrel.time = _rng.randf_range(1.0, 2.5)
			elif squirrel.has("tree") and absf(squirrel.pos.x - squirrel.tree.x) < 8.0 and absf(squirrel.pos.y - squirrel.tree.y) < 10.0:
				# at the foot of the trunk: up it goes
				squirrel.state = "climb"
				squirrel.pos = Vector2(squirrel.tree.x - 3.0, squirrel.pos.y)
				squirrel.time = 0.75
			elif info.get("burrow", false) and squirrel.time <= 0.0:
				squirrel.gone = true # down its hole, or under the rocks
		"climb":
			squirrel.pos.y -= 95.0 * delta
			squirrel.steps += delta
			if squirrel.time <= 0.0:
				squirrel.gone = true # into the branches


func _squirrel_flee(squirrel: Dictionary, player: Vector2) -> void:
	var info: Dictionary = SQUIRRELS[squirrel.kind]
	squirrel.state = "flee"
	var away: Vector2 = (squirrel.pos - player).normalized()
	if away == Vector2.ZERO or not away.is_finite():
		away = Vector2.RIGHT
	squirrel.erase("tree")
	if info.get("tree", false):
		# the nearest trunk that's away from you, if there's one close
		var best := 240.0
		for tree: Dictionary in _perch_list("trunk"):
			var to: Vector2 = tree.at - squirrel.pos
			if to.length() < best and to.length() > 12.0 and to.normalized().dot(away) > 0.75:
				best = to.length()
				squirrel.tree = tree.at
		if squirrel.has("tree"):
			away = (squirrel.tree - squirrel.pos).normalized()
	squirrel.vel = away * SQUIRREL_FLEE_SPEED
	squirrel.go = 0.0
	squirrel.facing = 1 if away.x >= 0.0 else -1
	# a burrower only has a body length or two to go
	squirrel.time = _rng.randf_range(0.3, 0.5)
	Sound.play("rustle", -10.0, 0.2, 1.6)


## A butterfly wobbles along, now and then drops to a flower or a patch of
## damp sand to sip (opening its wings to the sun between sips), and is off
## again after a while, or at once if you walk up to it too fast.
func _update_butterfly(fly: Dictionary, delta: float, active: bool, player := Vector2.INF) -> void:
	fly.time += delta
	fly.wait = float(fly.wait) - delta
	var state: String = fly.state
	if state == "sip":
		if fly.wait <= 0.0 or not active or (fly.pos.distance_to(player) < 40.0 and _running()) or fly.pos.distance_to(player) < 16.0:
			fly.state = "fly"
			fly.wait = _rng.randf_range(4.0, 9.0)
			fly.vel = Vector2((1.0 if fly.pos.x >= player.x else -1.0) * _rng.randf_range(16.0, 32.0), -10.0)
		return
	if state == "land":
		fly.pos = (fly.pos as Vector2).move_toward(fly.land, 40.0 * delta)
		if fly.pos.distance_to(fly.land) < 1.0:
			fly.state = "sip"
			fly.wait = _rng.randf_range(5.0, 12.0)
		elif not active:
			fly.state = "fly"
		return
	var wobble := Vector2(0, sin(fly.time * 2.3 + fly.seed) * 28.0 + sin(fly.time * 5.1) * 12.0)
	fly.pos += (fly.vel + wobble) * delta
	fly.vel.y = move_toward(fly.vel.y, 0.0, 8.0 * delta)
	if not active:
		fly.vel.y -= 40.0 * delta # off they go at dusk or in the rain
	elif fly.wait <= 0.0:
		fly.wait = 0.5
		var at: Vector2 = fly.pos + Vector2(signf(fly.vel.x) * _rng.randf_range(10.0, 40.0), _rng.randf_range(10.0, 36.0))
		var ground: Array = DAMP if BUTTERFLIES[fly.wings].get("puddle", false) and _rng.randf() < 0.6 else BLOOMS
		if _kind_at(at) in ground and _open(at) and at.distance_to(player) > 60.0:
			fly.state = "land"
			fly.land = at.round()


## A bat hunts in jinks and swerves, never straight for long.
func _update_bat(bat: Dictionary, delta: float) -> void:
	bat.time += delta
	bat.jink -= delta
	if bat.jink <= 0.0:
		bat.jink = _rng.randf_range(0.15, 0.5)
		bat.turn = _rng.randf_range(-5.0, 5.0)
	bat.dir += bat.turn * delta
	bat.pos += Vector2.RIGHT.rotated(bat.dir) * 150.0 * delta


# ------------------------------------------------------------- drawing

func _draw() -> void:
	for squirrel in _squirrels:
		_draw_squirrel(squirrel)
	for bird in _birds:
		_draw_bird(bird)
	for fly in _flies:
		var at: Vector2 = fly.pos
		var facing := 1 if fly.vel.x >= 0.0 else -1
		if fly.state == "sip":
			# mostly wings shut, now and then spread to bask
			var basking := fmod(fly.time + fly.seed, 4.0) < 1.3
			draw_rect(Rect2((at + Vector2(-4, -1)).round(), Vector2(8, 2)), Color(0, 0, 0, 0.2))
			CritterSheet.draw(self, fly.wings, 0 if basking else CritterSheet.SIP, at, facing, 1.0, Vector2(12, 14) if basking else CritterSheet.FEET)
			continue
		# a faint shadow on the ground below
		var drop: float = (fly.land.y - at.y) if fly.state == "land" else 18.0
		draw_rect(Rect2((at + Vector2(-3, drop)).round(), Vector2(6, 2)), Color(0, 0, 0, 0.16))
		CritterSheet.draw(self, fly.wings, CritterSheet.flutter(fly.time + fly.seed), at, facing)
	for bat in _bats:
		_draw_bat(bat)


func _draw_bird(bird: Dictionary) -> void:
	var at: Vector2 = bird.pos
	var frame := 0
	var lift := 0.0
	var shadow := 0.0
	match bird.state:
		"fly":
			frame = _wingbeat(bird)
		"arrive":
			frame = _wingbeat(bird)
			var t: float = clampf(bird.time / maxf(float(bird.get("glide", 1.0)), 0.01), 0.0, 1.0)
			at += bird.get("from", Vector2.ZERO) * t * t
			lift = -float(bird.get("alt", 0.0))
		"hop":
			lift = -sin(clampf(bird.hop / 0.18, 0.0, 1.0) * PI) * 6.0
			shadow = 1.0
		"run":
			lift = -float(int(bird.flap * 12.0) % 2)
			shadow = 1.0
		"cling":
			frame = 4
		"scold":
			# crest up and bouncing on the spot, scolding
			lift = -float(int(bird.flap * 8.0) % 2)
			shadow = 1.0
		"swim":
			if float(bird.get("dab", 0.0)) > 0.0:
				frame = 1
			elif fmod(bird.flap, 3.4) < 0.5:
				frame = LOOK_UP
			_draw_rings(at + Vector2(0, -2.0), fmod(bird.flap, 1.6))
		"wade":
			shadow = 1.0
			if float(bird.get("strike", 0.0)) > 0.0:
				frame = 1
			elif float(bird.get("step", 0.0)) > 0.0:
				frame = 4 if int(bird.flap * 2.5) % 2 == 0 else 0
			elif fmod(bird.flap, 7.0) < 1.6:
				frame = LOOK_UP
		"sip":
			frame = WildlifeSheet.CYCLE + int(bird.flap * 30.0) % WildlifeSheet.FLY_FRAMES
			lift = -12.0 - sin(bird.flap * 5.0) * 1.0
			shadow = 0.4
		"rest":
			frame = WildlifeSheet.REST
			shadow = 1.0
		"drink":
			# a dip for a billful, then head up to swallow
			frame = 1 if fmod(bird.flap, 1.6) < 0.7 else LOOK_UP
			shadow = 1.0
		"freeze":
			frame = LOOK_UP
			shadow = 1.0
		"drum":
			frame = 5 if int(bird.flap * 16.0) % 2 == 0 else 4
		"bob":
			# the knee-bend a dipper is named for, about once a second
			frame = 4 if fmod(bird.flap, 1.05) < 0.24 else 0
			if bird.get("rock", false):
				_draw_river_rock(at, bird.flap)
		"dive":
			if bird.get("rock", false):
				_draw_river_rock(at, bird.flap)
			_draw_rings(at + Vector2(bird.facing * 12.0, 3.0), float(bird.get("rings", 0.0)))
			return
		"hover", "stoop":
			frame = WildlifeSheet.CYCLE + int(bird.flap * 28.0) % WildlifeSheet.FLY_FRAMES
			lift = -float(bird.alt) - (sin(bird.flap * 7.0) * 1.5 if bird.state == "hover" else 0.0)
			shadow = 0.5
		_:
			shadow = 1.0
			if bird.get("pecked", 0.0) > 0.0:
				frame = 1
			elif fmod(bird.flap + absf(at.x) * 0.13, 3.1) < 0.7:
				frame = LOOK_UP
	# a shadow on the ground while it's on the ground (fainter under one
	# hanging in the air above it)
	if shadow > 0.0:
		draw_rect(Rect2((at + Vector2(-6, -2)).round(), Vector2(12, 2)), Color(0, 0, 0, 0.2 * shadow))
		draw_rect(Rect2((at + Vector2(-4, 0)).round(), Vector2(8, 2)), Color(0, 0, 0, 0.12 * shadow))
	WildlifeSheet.draw(self, bird.kind, frame, at + Vector2(0, lift), bird.facing)


## The wing frame of a bird on the wing: a few beats, then a moment's rest.
## Most small birds shut their wings and bound along; the quail, the grouse
## and the big jays hold theirs out and glide.
func _wingbeat(bird: Dictionary) -> int:
	if fmod(bird.flap, BEAT_FOR + REST_FOR) > BEAT_FOR:
		var glides: bool = BIRDS[bird.kind].get("covey", false) or bird.kind in GLIDERS
		return WildlifeSheet.CYCLE + (1 if glides else 3)
	return WildlifeSheet.CYCLE + int(bird.flap * 22.0) % WildlifeSheet.FLY_FRAMES


## A wet rock out in the current for a dipper to stand on, the water
## lapping white at either end of it.
func _draw_river_rock(at: Vector2, time: float) -> void:
	var p := at.round()
	draw_rect(Rect2(p + Vector2(-9, 0), Vector2(18, 5)), Color("4c5058"))
	draw_rect(Rect2(p + Vector2(-8, -2), Vector2(16, 4)), Color("7e8288"))
	draw_rect(Rect2(p + Vector2(-6, -3), Vector2(11, 2)), Color("a4a8aa"))
	var lap := int(time * 3.0) % 2
	draw_rect(Rect2(p + Vector2(-12 - lap, 3), Vector2(4, 1)), Color(1, 1, 1, 0.7))
	draw_rect(Rect2(p + Vector2(9 + lap, 2), Vector2(4, 1)), Color(1, 1, 1, 0.7))
	draw_rect(Rect2(p + Vector2(-5, 5), Vector2(9, 1)), Color(1, 1, 1, 0.35))


## The rings where a dipper went under, spreading and fading.
func _draw_rings(at: Vector2, age: float) -> void:
	for i in 2:
		var t := fmod(age * 0.8 + i * 0.5, 1.0)
		var w := 6.0 + t * 16.0
		var alpha := (1.0 - t) * 0.6
		var p := at.round()
		draw_rect(Rect2(p + Vector2(-w / 2.0, -w * 0.18), Vector2(w, 1)), Color(1, 1, 1, alpha))
		draw_rect(Rect2(p + Vector2(-w / 2.0, w * 0.18), Vector2(w, 1)), Color(1, 1, 1, alpha))
		draw_rect(Rect2(p + Vector2(-w / 2.0 - 1, -w * 0.18 + 1), Vector2(1, maxf(w * 0.36 - 1, 1))), Color(1, 1, 1, alpha))
		draw_rect(Rect2(p + Vector2(w / 2.0, -w * 0.18 + 1), Vector2(1, maxf(w * 0.36 - 1, 1))), Color(1, 1, 1, alpha))


func _draw_squirrel(squirrel: Dictionary) -> void:
	var at: Vector2 = squirrel.pos
	var frame := 1 if squirrel.alert else 0
	if squirrel.state == "call" and squirrel.kind == "douglas_squirrel":
		frame = int(squirrel.time * 10.0) % 2 # the tail flicking as it chatters
	if not squirrel.state in ["sit", "call"]:
		frame = WildlifeSheet.CYCLE + int(squirrel.steps * 15.0) % 4
	elif frame == 0 and SQUIRRELS[squirrel.kind].get("bask", false) and not squirrel.get("perched", false):
		frame = 4 # a marmot off its boulder is on its feet, grazing, not sprawled
	# it comes out of its hole, or the grass, rather than out of thin air;
	# and a burrower is gone down it as quickly
	var alpha := clampf(float(squirrel.get("age", 10.0)) / 0.45, 0.0, 1.0)
	if squirrel.state == "flee" and SQUIRRELS[squirrel.kind].get("burrow", false) and not squirrel.has("tree"):
		alpha = minf(alpha, clampf(squirrel.time / 0.15, 0.0, 1.0))
	if squirrel.state == "climb":
		# head up the trunk, feet on the bark
		alpha = clampf(squirrel.time / 0.2, 0.0, 1.0)
		draw_set_transform(at.round(), -PI / 2.0, Vector2.ONE)
		draw_texture_rect_region(WildlifeSheet.sheet(), Rect2(-WildlifeSheet.CELL.x / 2.0, -WildlifeSheet.CELL.y + 2.0, WildlifeSheet.CELL.x, WildlifeSheet.CELL.y),
			WildlifeSheet.region(squirrel.kind, frame), Color(1, 1, 1, alpha))
		draw_set_transform(Vector2.ZERO)
		return
	draw_rect(Rect2((at + Vector2(-6, -2)).round(), Vector2(12, 2)), Color(0, 0, 0, 0.2 * alpha))
	WildlifeSheet.draw(self, squirrel.kind, frame, at, squirrel.facing, alpha)


## A bat against the last of the light, wings beating, with its faint shadow
## jinking over the ground below.
func _draw_bat(bat: Dictionary) -> void:
	var p: Vector2 = bat.pos.round()
	draw_rect(Rect2(p + Vector2(-5, 26), Vector2(10, 2)), Color(0, 0, 0, 0.14))
	CritterSheet.draw(self, CritterSheet.BAT, int(bat.time * 14.0) % 4, p)
