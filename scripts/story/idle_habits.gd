class_name IdleHabits
extends RefCounted
## Small bits of business people do while standing about, so a climber chalks
## up, a photographer frames a shot and a cook shifts the tray in their arms
## instead of only blinking (NPC._idle_life plays one now and then).
##
##   IdleHabits.beats_for("dick_leonard", rng)   # [[col, seconds], ...] or []
##
## A beat is a short run of sheet columns (CharacterSheet.Col) and how long
## each shows. Only poses already on every sheet are used, so nothing new is
## drawn for anyone. The Native characters do none of these: their looks and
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

const CLIMBERS := ["dick_leonard", "jules_eichorn", "bestor_robinson", "royal_robbins", "john_salathe",
	"warren_harding", "beverly_johnson", "george_anderson", "wren_alvarez", "chongo", "crow",
	"traveler_climber_lead", "traveler_climber_second", "visitor_dirtbag", "visitor_shop_climber"]
const PICTURE_MAKERS := ["ansel_adams", "thomas_hill", "visitor_photographer", "visitor_painter"]
const NATURALISTS := ["enid_michael", "joseph_grinnell", "francois_matthes", "john_muir", "galen_clark"]
const COOKS := ["bridget_degnan", "jennie_curry", "ahwahnee_chef", "visitor_baker", "visitor_pavilion_cook",
	"james_lamon"]
const RANGERS := ["clare_hodges", "ranger_dick_ewart", "wilderness_ranger", "visitor_ranger",
	"traveler_ranger", "hetchy_ranger"]

## The Native characters, who keep to what was reviewed.
const REVIEWED := ["tenaya", "maggie_howard", "lucy_telles", "maria_lebrado", "carrie_bethel"]


## The bits of business [param id] has, each a beat.
static func habits_for(id: String) -> Array:
	if id == "" or id in REVIEWED:
		return []
	if id in CLIMBERS:
		return [CHALK, CHALK, STRETCH]
	if id in PICTURE_MAKERS:
		return [FRAME_VIEW, FRAME_VIEW, STRETCH]
	if id in NATURALISTS:
		return [LOOK_CLOSER, LOOK_CLOSER, POINT]
	if id in COOKS or id.ends_with("_cook"):
		return [SHIFT_LOAD, SHIFT_LOAD, STRETCH]
	if id in RANGERS or id.contains("ranger"):
		return [POINT, POINT, STRETCH]
	return [STRETCH]


## One beat for [param id], picked with [param rng], or [] if they have none.
static func beats_for(id: String, rng: RandomNumberGenerator) -> Array:
	var habits := habits_for(id)
	if habits.is_empty():
		return []
	return habits[rng.randi() % habits.size()].duplicate(true)
