class_name WildlifeSheet
extends RefCounted
## Where each animal is on assets/sprites/wildlife.png (painted by
## tools/wildlife/animals): a row per animal of 48x32 cells, feet on row 30
## of each cell, facing right.
##
##   squirrels:       0 sitting up nibbling, 1 sitting up alert, 2 and 3 from
##                    the bound, 4 on all fours; CYCLE on, the bound:
##                    stretched, landing, gathered, pushing off
##   birds:           0 standing, 1 pecking, 2 wings up, 3 wings down, 6 head
##                    up, looking round; the woodpeckers also 4 clinging to a
##                    trunk, 5 drumming on it; the dipper 4 mid-bob, knees
##                    bent; CYCLE on, a wingbeat: up, out, down, drawn in
##   pika:            as the squirrels: 0 hunched on a rock, 1 calling, and
##                    running with a sprig of hay in its mouth
##   marmot:          0 sprawled out sunning, 1 upright and whistling, 4 on
##                    all fours; CYCLE on, loping
##   fence lizard:    0 basking, 1 a push-up; CYCLE on, scurrying
##   coyote:          0 to 2 from its trot, 3 head cocked, listening, 4 the
##                    mousing pounce, 5 looking at you, 6 sitting, howling
##   peregrine:       0 gliding, 1 wings up, 2 stooping, 3 wings down, 4 perched
##   great gray owl:  0 sitting, 1 face turned, 4 plunging, 5 eyes shut;
##                    CYCLE on, a wingbeat
##   bobcat:          0 to 2 from its walk, 3 stalking (and EXTRA, the next
##                    paw), 4 looking at you, 5 pouncing, 6 sitting
##   gray fox, bighorn, porcupine: 0 to 2 from the walk, 3 head down, 4
##                    looking at you, 5 sitting (fox), springing up a ledge
##                    (bighorn) or quills up (porcupine; EXTRA with its tail
##                    lashed the other way, 6 chewing)
##   the four-footed hunters, the bighorn and the porcupine: CYCLE on, eight
##                    frames of the walk or trot; GALLOP on, four of the
##                    gallop (three of the bighorn's bound)
##   REST (lying down, or a bird dozing) and DRINK (the hunters, the bighorn
##                    and the porcupine) come after EXTRA
##   heard birds, and the fish with no backpack icon: a single picture
##                    each, for the Wildlife journal

const PATH := "res://assets/sprites/wildlife.png"
const CELL := Vector2(48, 32)
## How far the feet are above the bottom of a cell.
const FEET := 1.0
const COLUMNS := 22
## Where a row's walk, bound or wingbeat starts, where its gallop does, and
## the odd frame after them.
const CYCLE := 7
const GALLOP := 15
const EXTRA := 19
## Lying down (or, a bird, dozing), and head down at the water.
const REST := 20
const DRINK := 21
const WALK_FRAMES := 8
const GALLOP_FRAMES := 4
const FLY_FRAMES := 4
## The empty margin either side of an animal that isn't at full stretch.
const MARGIN := 4.0
const ROWS := [
	"western_gray_squirrel",
	"california_ground_squirrel",
	"douglas_squirrel",
	"golden_mantled_ground_squirrel",
	"acorn_woodpecker",
	"clarks_nutcracker",
	"peregrine_falcon",
	"great_gray_owl",
	"bobcat",
	"mountain_chickadee",
	"great_horned_owl",
	"rainbow_trout",
	"brown_trout",
	"brook_trout",
	"sacramento_sucker",
	# The naturalist's line (FieldLog): squirrel frames for the pika, marmot,
	# Belding's, chipmunks and fence lizard, bird frames for the five new
	# birds, and a single picture each for the voices you only hear.
	"american_pika",
	"yellow_bellied_marmot",
	"beldings_ground_squirrel",
	"alpine_chipmunk",
	"lodgepole_chipmunk",
	"western_fence_lizard",
	"american_dipper",
	"mountain_bluebird",
	"gray_crowned_rosy_finch",
	"white_headed_woodpecker",
	"mountain_quail",
	"canyon_wren",
	"common_raven",
	"white_throated_swift",
	"coyote",
	"sierran_treefrog",
	"yosemite_toad",
	# The first four ground birds, repainted here at the 32px art's size
	# (they were on critters.png, where the upscale had turned the jay purple).
	"stellers_jay",
	"junco",
	"robin",
	"quail",
	# More of the park's animals: six birds, and three out wandering.
	"western_tanager",
	"northern_flicker",
	"pileated_woodpecker",
	"belted_kingfisher",
	"spotted_towhee",
	"sooty_grouse",
	"gray_fox",
	"bighorn_sheep",
	"porcupine",
	# Water birds and more: two ducks (0 afloat, 1 dabbling, 6 the head
	# bobbed), the heron (0 standing, 1 striking, 4 a step, 6 neck up), the
	# hummingbird, the raccoon and the high lakes' frog.
	"common_merganser",
	"mallard",
	"great_blue_heron",
	"calliope_hummingbird",
	"raccoon",
	"yellow_legged_frog",
]


## The sheet, loaded with the class (not by path, so the painter can run
## before it exists; and not on first use, since a texture first loaded in
## the middle of a _draw() can show as a white box).
static var _sheet: Texture2D = load(PATH) if ResourceLoader.exists(PATH) else null


static func sheet() -> Texture2D:
	if _sheet == null:
		_sheet = load(PATH)
	return _sheet


static func row(id: String) -> int:
	return ROWS.find(id)


static func has(id: String) -> bool:
	return ROWS.has(id)


## The source rectangle of [param frame] of [param id].
static func region(id: String, frame := 0) -> Rect2:
	return Rect2(frame * CELL.x, row(id) * CELL.y, CELL.x, CELL.y)


## Draws [param frame] of [param id] on [param item] with its feet on
## [param at], mirrored when [param facing] is -1.
static func draw(item: CanvasItem, id: String, frame: int, at: Vector2, facing := 1, alpha := 1.0) -> void:
	item.draw_set_transform(at.round(), 0.0, Vector2(facing, 1))
	item.draw_texture_rect_region(sheet(), Rect2(-CELL.x / 2.0, -CELL.y + FEET + 1.0, CELL.x, CELL.y), region(id, frame), Color(1, 1, 1, alpha))
	item.draw_set_transform(Vector2.ZERO)


## A picture of [param id] for the Wildlife journal.
static func icon(id: String, frame := 0) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet()
	atlas.region = region(id, frame).grow_individual(-MARGIN, 0, -MARGIN, 0)
	return atlas
