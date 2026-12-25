class_name IdleHabits
extends RefCounted
## Small bits of business people do while standing about, so a climber chalks
## up, a photographer frames a shot and a cook shifts the tray in their arms
## instead of only blinking (NPC._idle_life plays one now and then).
##
##   IdleHabits.beats_for("dick_leonard", rng)   # [[col, seconds], ...] or []
##
## A beat is a short run of sheet columns (CharacterSheet.Col) and how long
## each shows. Some need their gear set out beside them (ActivityProps): a
## woodcutter splits rounds at a chopping block, a camp cook stirs the pot
## on the coals (see GEAR_BEATS); the person turns to it first. The Native characters do none of these: their looks and
## manner went through tribal review, so they keep to blinking, breathing and
## looking round (see SmallTalk.AWAITING_REVIEW).

const C := CharacterSheet.Col

## Chalking up: a hand to the bag at the hip, out, and in again.
const CHALK := [[C.REACH, 0.35], [C.STAND, 0.2], [C.REACH, 0.35]]
## A stretch with both arms up.
const STRETCH := [[C.ARMS_UP, 0.8]]
## Raising a camera or a brush to frame the view.
const FRAME_VIEW := [[C.ARMS_UP, 1.1], [C.STAND, 0.25], [C.ARMS_UP, 0.6]]
## Down on one knee for a closer look at a flower or a stone.
const LOOK_CLOSER := [[C.CROUCH, 1.6]]
## A tray, a sack or a basket shifted in the arms.
const SHIFT_LOAD := [[C.CARRY, 1.2]]
## Pointing something out up the trail.
const POINT := [[C.REACH, 1.0]]
## Coiling a rope: a loop laid over the hand, the other hand pulling the
## next one through.
const COIL := [[C.COIL_A, 0.4], [C.COIL_B, 0.35], [C.COIL_A, 0.4], [C.COIL_B, 0.35], [C.COIL_A, 0.4],
	[C.COIL_B, 0.35], [C.COIL_A, 0.6]]
## Down by a wheel to see what's rubbing, up again, and a squeeze of the brake.
const TUNE := [[C.CROUCH, 1.7], [C.STAND, 0.25], [C.REACH, 0.7]]
## Splitting rounds: the axe held up a moment, the stroke, a hold on the
## bite, then a breather; three strokes, none quite like the last.
const CHOP := [[C.CHOP_UP, 0.38], [C.CHOP_DOWN, 0.34], [C.STAND, 0.75], [C.CHOP_UP, 0.32],
	[C.CHOP_DOWN, 0.3], [C.STAND, 1.1], [C.CHOP_UP, 0.45], [C.CHOP_DOWN, 0.4]]
## Stirring the pot round, and a pause to look at it.
const STIR := [[C.STIR_A, 0.3], [C.STIR_B, 0.3], [C.STIR_A, 0.3], [C.STIR_B, 0.3], [C.STIR_A, 0.3],
	[C.STIR_B, 0.3], [C.STAND, 0.6], [C.STIR_A, 0.3], [C.STIR_B, 0.3], [C.STIR_A, 0.3], [C.STIR_B, 0.3]]
## A hand up to a friend: three swings and a hold.
const WAVE := [[C.WAVE_A, 0.14], [C.WAVE_B, 0.14], [C.WAVE_A, 0.14], [C.WAVE_B, 0.14], [C.WAVE_A, 0.14],
	[C.WAVE_B, 0.14], [C.WAVE_A, 0.25]]

const CLIMBERS := ["dick_leonard", "jules_eichorn", "bestor_robinson", "royal_robbins", "john_salathe",
	"warren_harding", "beverly_johnson", "george_anderson", "wren_alvarez", "chongo", "crow",
	"traveler_climber_lead", "traveler_climber_second", "visitor_dirtbag", "visitor_shop_climber"]
const PICTURE_MAKERS := ["ansel_adams", "thomas_hill", "visitor_photographer", "visitor_painter"]
const NATURALISTS := ["enid_michael", "joseph_grinnell", "francois_matthes", "john_muir", "galen_clark"]
const COOKS := ["tie_sing", "bridget_degnan", "jennie_curry", "ahwahnee_chef", "visitor_baker", "visitor_pavilion_cook",
	"james_lamon"]
const RANGERS := ["clare_hodges", "ranger_dick_ewart", "wilderness_ranger", "visitor_ranger",
	"traveler_ranger", "hetchy_ranger"]

const BIKE_FIXERS := ["tina"]

## People who split firewood at a chopping block while at work.
const WOODCUTTERS := ["james_lamon", "visitor_ccc_worker", "visitor_camper"]
## Cooks who stir a pot over the coals while at work (the rest carry
## their trays).
const POT_COOKS := ["tie_sing", "ahwahnee_chef", "visitor_pavilion_cook"]
## People who carry a box to work: walking to a stop where they work, they
## have one hugged to the chest (CharacterSheet.HAUL_WALK).
const HAULERS := ["visitor_postmaster", "visitor_ccc_worker", "visitor_housekeeper", "tuolumne_packer",
	"tuolumne_packer_lead", "curry_store_clerk", "curry_shop_clerk", "village_store_clerk"]

## The Native characters, who keep to what was reviewed.
const REVIEWED := ["tenaya", "maggie_howard", "lucy_telles", "maria_lebrado", "carrie_bethel"]


## The bits of business [param id] has, each a beat.
static func habits_for(id: String) -> Array:
	if id == "" or id in REVIEWED:
		return []
	if id in WOODCUTTERS:
		return [CHOP, CHOP, STRETCH]
	if is_pot_cook(id):
		return [STIR, STIR, STRETCH]
	if id in CLIMBERS:
		return [CHALK, COIL, CHALK, STRETCH]
	if id in PICTURE_MAKERS:
		return [FRAME_VIEW, FRAME_VIEW, STRETCH]
	if id in NATURALISTS:
		return [LOOK_CLOSER, LOOK_CLOSER, POINT]
	if id in COOKS or id.ends_with("_cook"):
		return [SHIFT_LOAD, SHIFT_LOAD, STRETCH]
	if id in RANGERS or id.contains("ranger"):
		return [POINT, POINT, STRETCH]
	if id in BIKE_FIXERS:
		return [TUNE, TUNE, STRETCH]
	return [STRETCH]


## True if [param id] cooks over a pot at their post.
static func is_pot_cook(id: String) -> bool:
	return id in POT_COOKS or (id.ends_with("_cook") and id.begins_with("hsc_"))


## True if [param id] carries a box walking to work.
static func is_hauler(id: String) -> bool:
	return id in HAULERS or id.ends_with("_housekeeper")


## True if [param beats] are worked at gear set out beside them (a chopping
## block, a pot): played only while it's out, turned toward it.
static func needs_gear(beats: Array) -> bool:
	for beat: Array in beats:
		if int(beat[0]) in [C.CHOP_DOWN, C.STIR_A]:
			return true
	return false


## One beat for [param id], picked with [param rng], or [] if they have none.
static func beats_for(id: String, rng: RandomNumberGenerator) -> Array:
	var habits := habits_for(id)
	if habits.is_empty():
		return []
	return habits[rng.randi() % habits.size()].duplicate(true)
