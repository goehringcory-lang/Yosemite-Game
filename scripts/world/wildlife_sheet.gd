class_name WildlifeSheet
extends RefCounted
## Where each animal is on assets/sprites/wildlife.png (painted by
## tools/npcgen/wildlife_art.gd): a row per animal of 40x32 cells, feet on
## row 30 of each cell, facing right.
##
##   squirrels:       0 sitting up nibbling, 1 sitting up alert, 2 and 3 bounding
##   birds:           0 standing, 1 pecking, 2 wings up, 3 wings down; the
##                    woodpeckers also 4 clinging to a trunk, 5 drumming on
##                    it; the dipper 4 mid-bob, knees bent
##   pika:            0 hunched on a rock, 1 calling, 2 and 3 running with a
##                    sprig of hay in its mouth
##   marmot:          0 sprawled out sunning, 1 upright and whistling, 2 and
##                    3 loping
##   coyote:          0 step, 1 passing, 2 other step, 3 head cocked,
##                    listening, 4 the mousing pounce, 5 looking at you,
##                    6 sitting, howling
##   peregrine:       0 gliding, 1 wings up, 2 stooping, 3 wings down, 4 perched
##   great gray owl:  0 sitting, 1 face turned, 2 wings up, 3 wings down, 4 plunging
##   bobcat:          0 step, 1 passing, 2 other step, 3 stalking, 4 looking at
##                    you, 5 pouncing, 6 sitting
##   gray fox, bighorn, porcupine: 0 step, 1 passing, 2 other step, 3 head
##                    down, 4 looking at you, 5 sitting (fox), springing up a
##                    ledge (bighorn) or quills up (porcupine)
##   heard birds, and the fish with no backpack icon: a single picture
##                    each, for the Wildlife journal

const PATH := "res://assets/sprites/wildlife.png"
const CELL := Vector2(40, 32)
## How far the feet are above the bottom of a cell.
const FEET := 1.0
const COLUMNS := 7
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
	"sacramento_sucker",
	# The naturalist's line (FieldLog): squirrel frames for the pika, marmot,
	# Belding's and chipmunks, bird frames for the five new birds, the fence
	# lizard (0 basking, 1 push-up, 2 and 3 scurrying, read as squirrel
	# frames), and a single picture each for the voices you only hear.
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
	# More of the park's animals: six birds (bird frames; the pileated also
	# 4 and 5 on a trunk, the kingfisher 4 peering down at the water), then
	# the gray fox (0 step, 1 passing, 2 other step, 3 nose down, 4 looking
	# at you, 5 sitting), the bighorn ram (0 step, 1 passing, 2 other step,
	# 3 grazing, 4 looking at you, 5 springing up a ledge) and the porcupine
	# (0 step, 1 between, 2 other step, 3 nibbling, 4 looking at you, 5 quills
	# up).
	"western_tanager",
	"northern_flicker",
	"pileated_woodpecker",
	"belted_kingfisher",
	"spotted_towhee",
	"sooty_grouse",
	"gray_fox",
	"bighorn_sheep",
	"porcupine",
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
	atlas.region = region(id, frame)
	return atlas
