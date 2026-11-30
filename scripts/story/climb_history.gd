class_name ClimbHistory
extends RefCounted
## The history of Yosemite climbing, told chapter by chapter as you climb.
##
## The main line's climbs follow the Valley's climbing history in order: the
## Rock Climbing Section's ropes in the 1930s, Salathé's steel, the big walls,
## the argument over style, clean climbing, free climbing, and at the top the
## Nose climbed free. Each era opens in the Journal (under the guidebook) once
## the person who lived it has told you about it, with the routes from that era
## in your book. Firefall Slab is today's climbing school, before the history
## starts.
##
## An era opens when any quest in "quests" is finished, or when the quest in
## "heard" has reached that step (QuestLog.active[quest] >= step): Robbins
## sends you to hear Harding on the big walls before Nutcracker.

const ERAS: Array[Dictionary] = [
	{"id": "before_rope", "title": "Before the Rope", "years": "1869-1875",
		"text": "John Muir climbs Cathedral Peak alone, and George Anderson drills his way up the back of Half Dome.",
		"quests": ["muir_cathedral", "anderson_half_dome"], "routes": ["cathedral_peak"]},
	{"id": "ropes", "title": "Ropes Arrive", "years": "1931-1936",
		"text": "Sierra Club climbers learn the belay from a magazine article and a visiting Harvard man, then climb the Cathedral Spires and the Royal Arches with rope, pitons, and nerve.",
		"quests": ["leonard_belay"], "routes": ["swan_slab", "glacier_point_apron", "higher_cathedral_spire", "royal_arches"]},
	{"id": "steel", "title": "Hard Steel", "years": "1946-1950",
		"text": "A Swiss blacksmith forges pitons that don't bend, and climbs start to last for days: the Lost Arrow Chimney, then Sentinel Rock.",
		"quests": ["salathe_steel"], "routes": ["steck_salathe"]},
	{"id": "big_walls", "title": "The Big Walls", "years": "1957-1965",
		"text": "Half Dome's face in five days, then El Capitan: Warren Harding's siege of the Nose, finished in November 1958 after sixteen months.",
		"heard": {"quest": "robbins_clean", "step": 1}, "quests": ["robbins_clean"], "routes": ["snake_dike"]},
	{"id": "style", "title": "A Question of Style", "years": "1960-1970",
		"text": "Royal Robbins climbs the Nose in one push, and the argument over bolts and fixed ropes begins. It never really ends.",
		"heard": {"quest": "robbins_clean", "step": 2}, "quests": ["robbins_clean", "robbins_eyebolt"], "routes": []},
	{"id": "clean", "title": "Climbing Clean", "years": "1967-1972",
		"text": "Nutcracker goes up on nuts alone. Hammers go back in the pack, because pitons were scarring the cracks.",
		"quests": ["robbins_clean"], "routes": ["nutcracker"]},
	{"id": "free", "title": "Free Climbing", "years": "1973-1978",
		"text": "Camp 4's young climbers free the old aid lines, women climb and solo El Capitan, and spring-loaded cams go on sale.",
		"quests": ["johnson_astroman"], "routes": ["astroman", "separate_reality", "midnight_lightning"]},
	{"id": "nose_free", "title": "The Nose, Free", "years": "1993",
		"text": "What took forty-seven days with hammers and bolts is climbed with hands and feet alone.",
		"quests": ["harding_summit"], "routes": ["the_nose"]},
]

## Today's climbing school: the one main-line route that isn't history.
const SCHOOL_ROUTE := "firefall_slab"


## Whether [param era] has been told to you yet.
static func reached(era: Dictionary) -> bool:
	for quest_id: String in era.quests:
		if QuestLog.is_completed(quest_id):
			return true
	var heard: Dictionary = era.get("heard", {})
	if not heard.is_empty() and QuestLog.active.has(heard.quest):
		return int(QuestLog.active[heard.quest]) >= int(heard.step)
	return false


## The eras told so far, in history's order.
static func told() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for era: Dictionary in ERAS:
		if reached(era):
			out.append(era)
	return out


## The era [param route_id] belongs to, or an empty Dictionary.
static func era_of(route_id: String) -> Dictionary:
	for era: Dictionary in ERAS:
		if route_id in era.routes:
			return era
	return {}
