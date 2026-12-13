class_name CampLife
extends Node
## The everyday life of a High Sierra Camp, through the day (World adds one
## beside CampSetupCrew). The three crew who keep each camp (CampCrews) walk
## their own day as Travelers; this puts in everybody else, on a clock-driven
## day of their own (people(), CampLifePerson):
##
## - Guests. At dawn they come out of the tent cabins and stretch, have
##   coffee at the dining tent, then the ones going on round the loop pack up
##   and set off up the trail to the next camp, staggered through the morning.
##   A layover guest or two reads by the water. Day hikers come in for lunch
##   on the rocks by the dining tent and head back out. All afternoon new
##   guests walk in, packs on, find their tent cabin and sit down; at dinner
##   everyone's out front of the dining tent; after it they sit round the camp
##   fire, and late ones stagger in by headlamp; by half past nine they've
##   settled into their cabins for the night.
## - The rest of the crew (CREW, four more at each camp). Before dawn they're
##   in the kitchen, at breakfast they serve, then dishes at the wash stand,
##   linens to the cabins, unloading the mules; in the afternoon some head out
##   into the high country on their afternoon off and come back for dinner
##   service, when the whole crew's out front together. After the dishes
##   they play cards and hacky sack, and late at night the whole crew (the
##   three Travelers too, done for the day) walk out to their own fire ring
##   some way from camp, CREW_FIRE, and sit round it with a few beers.
##
## Invented people, not historical figures. The crew's fire ring is a
## Node2D "CrewFireRing" under the region's Entities (place_crew_fire), lit
## like the guests' fire (WaxBoxFire, and the grease bomb). Vogelsang, above
## the park's 9,600 ft line for wood fires, has no fire: its crew sit out on
## the slabs above Fletcher Lake by a lantern instead.
##
## Everything comes from the clock and the date (who's in camp today, where
## each of them is now), so nothing is saved, and a nap or a trip finds
## everyone where the hour has them. On a festival day the camp's evening is
## the festival's (CampFestivalSite), and on a night of an after-party the
## crew are there (CrewTraditions), so this camp's evening and night are left
## out then.

const SHEET_DIR := "res://assets/sprites/people/camp_life/"
const CHECK_EVERY := 0.5
## Frames to let a new area settle in before its people are put out (walking
## over a seam, the frame the area changes is the camera's hand-over), and
## how many people are put out a frame after that.
const SETTLE_FRAMES := 6
const PER_FRAME := 1
## Hours (minutes of the day; past midnight is 24:00 on, as GameClock counts)
## that mark the day's parts (see state_for).
const DAY_FROM := 5 * 60
const NIGHT_TO := 25 * 60 + 15
## The camp's evening ends early on a festival day (the festival has it).
const FESTIVAL_FROM := 16 * 60 + 30
## Heavy rain keeps people in under canvas rather than out at the fire.
const RAIN_IN := 0.4
## How far round the crew's fire they sit, and how many seats it has.
const CREW_RING := 54.0
const CREW_SEATS := 8

## Guests: a name and a look (tools/npcgen/looks.gd keys). Baked to
## SHEET_DIR guest_<i>.png and, with the pack off, guest_<i>_bare.png by
## tools/art32/camp_life_people.gd.
const GUESTS := [
	{"name": "Marge", "look": {"skin": "f0c8a0", "hair": "c8c4bc", "hair_style": "bun", "hat": "wide", "hat_color": "d8c8a0",
		"top": "6a8ab0", "top_style": "shirt", "bottom": "7a6a52", "shoes": "5a4030", "pack": "pack", "pack_color": "4a6a3a"}},
	{"name": "Dev", "look": {"skin": "a8703f", "hair": "1a1410", "hat": "cap", "hat_color": "c84a2a",
		"top": "e0d8c0", "top_style": "shirt", "bottom": "4a5068", "shoes": "3a3a3a", "pack": "frame_pack", "pack_color": "c8a030"}},
	{"name": "Rosa", "look": {"skin": "c8905e", "hair": "3a2018", "hair_style": "braid", "hat": "headband", "hat_color": "7a4a9a",
		"top": "3a8a7a", "top_style": "shirt", "bottom": "5a4a3a", "shoes": "4a3020", "pack": "pack", "pack_color": "b04a3a"}},
	{"name": "Walt", "look": {"skin": "e0ac7e", "hair": "8a8a88", "beard": "short", "beard_color": "a8a8a0", "hat": "fedora", "hat_color": "8a7a5a",
		"top": "8a6a48", "top_style": "plaid", "top2": "5a3a28", "bottom": "6a6a5a", "shoes": "4a3020", "pack": "frame_pack", "pack_color": "6a7a8a"}},
	{"name": "Keiko", "look": {"skin": "f0c8a0", "hair": "1a1410", "hair_style": "short", "hat": "wide", "hat_color": "e8e0c8",
		"top": "c8604a", "top_style": "shirt", "bottom": "3b4660", "shoes": "3a2a20", "pack": "pack", "pack_color": "3a5a8a"}},
	{"name": "Hank", "look": {"skin": "7e4c2a", "hair": "2a2218", "beard": "mustache", "beard_color": "2a2218", "hat": "cowboy", "hat_color": "6a5a40",
		"top": "5a7a4a", "top_style": "shirt", "bottom": "4a4038", "shoes": "3a2a20", "pack": "frame_pack", "pack_color": "8a5a30"}},
	{"name": "Lise", "look": {"skin": "f0c8a0", "hair": "d8b070", "hair_style": "long", "hat": "beanie", "hat_color": "3a8ab0",
		"top": "e8c040", "top_style": "sweater", "top2": "b08a20", "bottom": "4a4a52", "shoes": "5a4030", "pack": "pack", "pack_color": "7a3a5a"}},
	{"name": "Tom", "look": {"skin": "e0ac7e", "hair": "6a4a2a", "glasses": true, "hat": "cap", "hat_color": "2a4a3a",
		"top": "8a9aa8", "top_style": "jacket", "top2": "5a6a78", "bottom": "8a7a58", "shoes": "4a3a2a", "pack": "frame_pack", "pack_color": "a83a2a"}},
	{"name": "Ana", "look": {"skin": "a8703f", "hair": "2a1a14", "hair_style": "long", "hat": "wide", "hat_color": "a89068",
		"top": "f0ece0", "top_style": "blouse", "top2": "c8604a", "bottom": "5a6a7a", "shoes": "4a3020", "pack": "pack", "pack_color": "5a8a4a"}},
	{"name": "Gus", "look": {"skin": "c8905e", "hair": "5a3a22", "beard": "long", "beard_color": "5a3a22", "hat": "beanie", "hat_color": "6a7a3a",
		"top": "a83a2a", "top_style": "stripes", "top2": "e8e0c8", "bottom": "3b4660", "shoes": "3a2a20", "pack": "frame_pack", "pack_color": "4a4a52"}},
]
## The crew's looks: aprons on the kitchen crew, bandanas and work shirts.
## Baked to SHEET_DIR crew_<i>.png.
const CREW_LOOKS := [
	{"skin": "e0ac7e", "hair": "8a4a2a", "hair_style": "bun", "bandana": "c83030", "top": "4a6a5a", "top_style": "shirt",
		"bottom": "4a4a52", "shoes": "3a2a20", "apron": "e8e0d0"},
	{"skin": "a8703f", "hair": "1a1410", "hair_style": "short", "hat": "cap", "hat_color": "2a3a5a", "top": "d8d0b8", "top_style": "shirt",
		"bottom": "5a4a3a", "shoes": "3a2a20", "apron": "f0ece0"},
	{"skin": "f0c8a0", "hair": "d8b070", "hair_style": "braid", "hat": "beanie", "hat_color": "c86a2a", "top": "7a4a6a", "top_style": "sweater",
		"top2": "5a3048", "bottom": "3b4660", "shoes": "4a3020"},
	{"skin": "c8905e", "hair": "3a2a1a", "beard": "short", "beard_color": "3a2a1a", "hat": "cap", "hat_color": "6a7a3a",
		"top": "a83a2a", "top_style": "plaid", "top2": "3a1a1a", "bottom": "4a5068", "shoes": "3a2a20"},
	{"skin": "7e4c2a", "hair": "1a1410", "hair_style": "wild", "bandana": "3a6a9a", "top": "e0d8c0", "top_style": "stripes",
		"top2": "2a4a6a", "bottom": "6a5a48", "shoes": "3a2a20", "apron": "d8d0c0"},
	{"skin": "e0ac7e", "hair": "c89a5a", "hair_style": "long", "hat": "headband", "hat_color": "e0c040", "top": "3a7a8a", "top_style": "shirt",
		"bottom": "5a5040", "shoes": "4a3a2a"},
	{"skin": "f0c8a0", "hair": "6a3a1a", "beard": "goatee", "beard_color": "6a3a1a", "hat": "beanie", "hat_color": "3a3a3a",
		"top": "6a5a48", "top_style": "vest", "top2": "4a3e30", "bottom": "4a4a3a", "shoes": "3a2a20"},
	{"skin": "a8703f", "hair": "2a1a14", "hair_style": "bun", "hat": "scarf", "hat_color": "5a8a4a", "top": "c8a860", "top_style": "shirt",
		"bottom": "3b4660", "shoes": "4a3020", "apron": "e8e0d0"},
]
## Each camp's other four crew, by name, with which of CREW_LOOKS they wear.
## Their days are CREW_DAYS in order: the breakfast cook, the dishwasher,
## the porter (linens and the mules) and the trail hand who's out in the
## high country.
const CREW := {
	"glen_aulin": [["Moss", 0], ["Javi", 1], ["Hattie", 2], ["Cal", 3]],
	"may_lake": [["Bea", 7], ["Theo", 4], ["Nell", 5], ["Rudy", 6]],
	"sunrise": [["Ines", 0], ["Ollie", 3], ["Fern", 2], ["Abe", 4]],
	"merced_lake": [["Lou", 1], ["Pip", 5], ["Jo", 7], ["Sam", 6]],
	"vogelsang": [["Kit", 7], ["Ray", 4], ["Wynn", 2], ["Dot", 3]],
}

## The places in each camp, by name, for the days: "arrive" the trail the
## loop's hikers come in on (from the camp before), "leave" the one they go
## on by, "day" where day hikers come from, "high" the trail the crew walk
## out on for an afternoon in the high country, "scenic" where a layover
## guest or a crew member on a break sits, "evening" the guests' fire (an
## Entities node) or a spot, "crew_fire" the crew's own spot, in the region's
## pixels (open, dry ground some way out of camp: camp_life_test checks).
const PLACES := {
	"glen_aulin": {"arrive": "south", "leave": "may_lake_trail", "day": "south", "high": "white_cascade",
		"scenic": ["pool", "white_cascade"], "evening": "BeachFireRing", "crew_fire": Vector2(2240, 576)},
	"may_lake": {"arrive": "glen_aulin_trail", "leave": "trailhead", "day": "trailhead", "high": "hoffmann_trail",
		"scenic": ["lake", "view_south"], "evening": "FireRing", "crew_fire": Vector2(2896, 272)},
	"sunrise": {"arrive": "sunrise_lakes_trail", "leave": "merced_lake_trail", "day": "north", "high": "jmt_south",
		"scenic": ["meadow", "backpackers"], "evening": "CampFire", "crew_fire": Vector2(1536, 544)},
	"merced_lake": {"arrive": "merced_river_trail", "leave": "vogelsang_trail", "day": "merced_river_trail", "high": "fletcher_creek_trail",
		"scenic": ["lake", "inlet"], "evening": "CampfireRing", "crew_fire": Vector2(1576, 656)},
	"vogelsang": {"arrive": "merced_lake_trail", "leave": "north", "day": "north", "high": "vogelsang_pass",
		"scenic": ["fletcher_lake", "boothe_lake"], "evening": "store", "crew_fire": Vector2(2112, 1272)},
}
## Camps above the wood-fire line: the crew sit by a lantern, no fire ring.
const NO_FIRE := ["vogelsang"]
## Vogelsang's DJ (Extras, after dark until 10 PM in front of the dining
## tent): guests keep this far from his set.
const KEEP_CLEAR := {"vogelsang": [Vector2(1396, 1968), 120.0]}
## Two people closer than this have been put in one another.
const CLAIM := 13.0
## Rings of people round a fire are flattened top to bottom like the ground.
const RING_FLAT := 0.7

## Where people gather at the named places, from a camp marker (a
## HighSierraCamps role) and an offset, and how they stand: "ring" round a
## middle (radius), or "spread" in rows (width, depth).
const SPOTS := {
	"dining": ["dining_tent", Vector2(0, 60), "spread", Vector2(150, 44)],
	"serve": ["dining_tent", Vector2(0, 34), "spread", Vector2(90, 10)],
	"lunch": ["dining_tent", Vector2(-96, 92), "spread", Vector2(70, 40)],
	"kitchen": ["kitchen", Vector2(0, 38), "spread", Vector2(44, 12)],
	"wash": ["kitchen", Vector2(44, 52), "spread", Vector2(18, 4)],
	"games": ["dining_tent", Vector2(-96, 140), "ring", Vector2(22, 0)],
	"corral": ["corral", Vector2(-30, 40), "spread", Vector2(40, 14)],
	"fire": ["", Vector2.ZERO, "ring", Vector2(50, 0)],
	"crew_fire": ["", Vector2.ZERO, "ring", Vector2(CREW_RING, 0)],
	"scenic": ["", Vector2.ZERO, "ring", Vector2(30, 0)],
	"bp": ["", Vector2.ZERO, "ring", Vector2(30, 0)],
}
## Per camp, a games spot that suits it better.
const GAMES_AT := {"vogelsang": ["dining_tent", Vector2(110, 90)], "merced_lake": ["kitchen", Vector2(-40, 150)]}

## The days, as steps: [time "H:MM" (24:00 on is past midnight), what, where,
## pose, words]. "what" is "appear" (comes out there), "go" (walks there),
## "leave" (walks there and is gone) or "gone"; "pack" in the pose's place
## for the pack on (walking in or out). Times get a few minutes either way
## per person and day (JITTER), so nobody moves in step.
const JITTER := 12
const GUEST_DAYS := {
	# off round the loop to the next camp after breakfast
	"leaving": [
		["5:55", "appear", "tent", "stretch", "morning"],
		["6:50", "go", "dining", "mug", "breakfast"],
		["7:40", "go", "tent", "pack", "packing"],
		["8:15", "leave", "leave", "pack", "leaving"],
	],
	# a day off here
	"layover": [
		["6:25", "appear", "tent", "stretch", "morning"],
		["7:05", "go", "dining", "mug", "breakfast"],
		["8:40", "go", "scenic", "read", "layover"],
		["12:05", "go", "lunch", "eat", "lunch"],
		["13:20", "go", "scenic2", "sit", "layover"],
		["17:35", "go", "dining", "stand", "dinner"],
		["19:15", "go", "fire", "sit", "evening"],
		["21:10", "leave", "tent", "", "bed"],
	],
	# in for lunch from the trailhead, and back out
	"day_hiker": [
		["10:45", "appear", "day", "pack", "day_coming"],
		["10:45", "go", "lunch", "eat_pack", "lunch"],
		["13:30", "leave", "day", "pack", "day_going"],
	],
	# in from the camp before, all afternoon
	"arriving": [
		["14:20", "appear", "arrive", "pack", "arriving"],
		["14:20", "go", "tent", "unpack", "settling"],
		["15:10", "go", "tent", "sit", "settled"],
		["17:35", "go", "dining", "stand", "dinner"],
		["19:15", "go", "fire", "sit", "evening"],
		["21:15", "leave", "tent", "", "bed"],
	],
	# in late, by headlamp, after supper's been cleared: a plate kept back
	"late": [
		["19:25", "appear", "arrive", "pack_lamp", "late"],
		["19:25", "go", "dining", "eat_pack", "late_supper"],
		["20:40", "go", "fire", "sit", "evening"],
		["21:20", "leave", "tent", "", "bed"],
	],
}
## How many of each come through a day, and when the "arriving" ones walk in
## (minutes apart).
const GUEST_MIX := [["leaving", 3], ["layover", 2], ["day_hiker", 2], ["arriving", 3], ["late", 1]]
const ARRIVE_EVERY := 42
const LEAVE_EVERY := 24
const DAY_HIKER_EVERY := 15

const CREW_DAYS := [
	# the breakfast cook
	[
		["5:05", "appear", "kitchen", "stir", "early"],
		["8:30", "go", "wash", "dishes", "dishes"],
		["10:20", "go", "kitchen", "stir", "lunches"],
		["13:00", "go", "scenic", "sit", "break"],
		["16:10", "go", "kitchen", "stir", "cooking"],
		["17:30", "go", "serve", "serve", "serving"],
		["19:25", "go", "games", "cards", "games"],
		["21:20", "go", "crew_fire", "beer", "fire"],
		["24:40", "leave", "kitchen", "lamp", "night"],
	],
	# the dishwasher
	[
		["6:05", "appear", "serve", "serve", "serving"],
		["8:15", "go", "wash", "dishes", "dishes"],
		["9:45", "go", "tent", "haul", "linens"],
		["11:40", "go", "wash", "dishes", "dishes"],
		["13:30", "leave", "high", "walk", "hiking_out"],
		["16:05", "appear", "high", "walk", "hiking_back"],
		["16:05", "go", "kitchen", "stir", "cooking"],
		["17:25", "go", "serve", "serve", "serving"],
		["19:05", "go", "wash", "dishes", "dishes"],
		["20:05", "go", "games", "hacky", "games"],
		["21:25", "go", "crew_fire", "beer", "fire"],
		["24:30", "leave", "kitchen", "lamp", "night"],
	],
	# the porter: linens to the cabins, the mules unloaded
	[
		["6:15", "appear", "serve", "serve", "serving"],
		["8:40", "go", "tent", "haul", "linens"],
		["10:50", "go", "corral", "haul", "mules"],
		["12:30", "go", "scenic2", "sit", "break"],
		["15:30", "go", "tent", "haul", "linens"],
		["17:30", "go", "serve", "serve", "serving"],
		["19:30", "go", "games", "cards", "games"],
		["21:20", "go", "crew_fire", "beer", "fire"],
		["24:45", "leave", "kitchen", "lamp", "night"],
	],
	# the trail hand, out in the high country most of the day
	[
		["6:30", "appear", "serve", "serve", "serving"],
		["8:05", "leave", "high", "walk", "hiking_out"],
		["15:40", "appear", "high", "walk", "hiking_back"],
		["15:40", "go", "wash", "dishes", "dishes"],
		["17:30", "go", "serve", "serve", "serving"],
		["19:40", "go", "games", "hacky", "games"],
		["21:30", "go", "crew_fire", "guitar", "fire"],
		["24:40", "leave", "kitchen", "lamp", "night"],
	],
]
## The three crew who walk their day as Travelers (CampCrews), once they're
## done: out to the crew's fire with the rest.
const NAMED_NIGHT := [
	["21:35", "appear", "serve", "stand", "fire"],
	["21:35", "go", "crew_fire", "beer", "fire"],
	["24:50", "leave", "kitchen", "lamp", "night"],
]

## What they say, by the words of the step they're on.
const GUEST_LINES := {
	"morning": ["Slept like a rock. Woke up to the creek and a bird I couldn't name.",
		"First one up. The light on the granite at this hour is worth the cold.",
		"Coffee. Then I'll be a person."],
	"breakfast": ["Pancakes at nine thousand feet. I'm never going home.",
		"They ring the bell and everybody comes out of their tents like marmots.",
		"Grab a sack lunch on the way out, they said. I grabbed two."],
	"packing": ["Everything I own for a week fits in this pack. I'm rethinking my closet.",
		"Packing up. Next camp's a long day, but they say the views earn it.",
		"Socks, lunch, water, moleskin. Moleskin especially."],
	"leaving": ["Off to the next camp. See you down the trail!",
		"Six camps, seven days. Today's the long one.",
		"If you see a hat on the trail, it's mine. Keep walking, I'll get it."],
	"layover": ["Layover day. I'm not walking anywhere today, on purpose.",
		"I brought a book I've been meaning to read for ten years. Page four.",
		"I've been watching that same patch of water for an hour. Best hour of the trip."],
	"lunch": ["Sack lunch on a warm rock. That's the whole plan.",
		"The cookies in these lunches are a known hazard. I had three.",
		"Lunch with a view. Every lunch up here is lunch with a view."],
	"dinner": ["Family style. You sit down with strangers and get up with friends.",
		"Smell that? The whole trail smelled it the last mile in.",
		"They ring that bell and I'm a dog. I'll admit it."],
	"evening": ["The stars come out a few at a time, then all at once.",
		"Somebody's always telling a bear story at the fire. Tonight it's me.",
		"Wool socks, warm fire, nowhere to be. This is the life."],
	"bed": ["Lights out. Canvas, wool blankets, the creek for a radio.",
		"Bed. The trail starts early and the crew starts earlier.",
		"Goodnight! Mind the tent ropes in the dark."],
	"day_coming": ["Just in for lunch. Day hike from the trailhead.",
		"We heard they sell lemonade here. Is that true? Say it's true."],
	"day_going": ["Back to the car before dark. Next year we're staying the night.",
		"Heading out. My legs say we should've booked a cabin."],
	"arriving": ["Made it! Which way to the tent cabins?",
		"Long day. The last mile was the longest mile in the park.",
		"We came over from the last camp. Every switchback had an opinion."],
	"settling": ["Dropping the pack is the best part of the whole day.",
		"Tent cabin with a real bed. Don't wake me till dinner."],
	"settled": ["Boots off. Feet up. Nobody talk to me about miles.",
		"Is it dinner yet? It feels like it should be dinner."],
	"late": ["Late in. We stopped at every lake on the way. Every single lake.",
		"Headlamp time. Is there any supper left? Please say there's supper left."],
	"late_supper": ["The crew kept plates back for us. These people are saints.",
		"Cold roast, warm cake. Best meal of my life, ask me again tomorrow."],
}
const CREW_TALK := {
	"early": ["Kitchen's been going since five. The coffee was first.",
		"Bacon for thirty, and the griddle only fits twelve. It's a dance."],
	"serving": ["Plates out the window, seconds on the side. Pass it down!",
		"Family style. Eat up, you've got miles today.",
		"Dinner bell's the best sound in camp. For the crew it means the rush is on."],
	"dishes": ["Three tubs: wash, rinse, sanitize. Then do it again, sixty plates' worth.",
		"Dish pit. You'd be surprised how much talking gets done over a dish tub.",
		"Hot water off the stove, cold water off the creek. The dishes don't care."],
	"lunches": ["Sack lunches for tomorrow. Cookie, apple, sandwich, a little note if I'm feeling it.",
		"Lunch prep. Thirty sandwiches, and somebody always wants it without mustard."],
	"linens": ["Fresh sheets for the new folks. They walk in tired; the bed should be ready.",
		"Armful of blankets. Every one of these came up on a mule."],
	"mules": ["String's in! Everybody grab a box. Eggs go to the cook, nobody drops the eggs.",
		"Propane, flour, laundry going out. The mules are the real crew."],
	"break": ["Afternoon off. Best thing about the job is the office.",
		"Taking my break where the view is. That's the rule up here."],
	"hiking_out": ["Afternoon off. I'm going up the trail till I find a lake nobody's named.",
		"Out for a few hours. Back for dinner service, I promise."],
	"hiking_back": ["Back from the high country. Saw a pika steal a whole flower. Dinner's on!",
		"Made it back for dinner. Every afternoon off is a different lake."],
	"cooking": ["Dinner's on. Soup, roast, the cake everybody writes home about.",
		"Up here water boils cooler, so the beans take all afternoon."],
	"games": ["Cards after dishes. Crew rules: the dealer doesn't have to do breakfast.",
		"Hacky sack. Nobody's any good, that's what makes it fun.",
		"We play the same card game every night. Nobody remembers who's winning."],
	"fire": ["Crew fire. Out here we're far enough from the cabins nobody hears us laugh.",
		"Grab a seat. A few beers, a good fire, the stars. That's the crew's evening.",
		"Every camp has its crew spot. This one's ours. Don't tell the guests how good it is.",
		"Days off we hike to the next camp and sit at their fire instead.",
		"Somebody burns a wax box most nights. Watch the fireball, it's the best show in the Sierra.",
		"Breakfast is at six. That's tomorrow's problem."],
	"night": ["Bed. The coffee doesn't make itself at five.",
		"Night! Watch your step, the granite's darker than it looks."],
}
## At the crew's lantern on the slabs at Vogelsang, instead of the fire.
const VOGELSANG_FIRE := ["No fires up here, we're too high. So it's a lantern, a few beers and more stars than anywhere.",
	"Above the wood line, no campfire. We just lie back on the slab and count satellites.",
	"Cold up here at night, even in August. Grab a blanket and a beer."]

## Out of the camps' season, while Tioga Road is open (early summer before a
## camp opens, and the fall after it closes), the camp's crew and guests are
## gone but the area isn't empty: backpackers use the backpackers' camp
## beside it (tents, stoves, filtering water at the creek), through-hikers
## on the PCT (Glen Aulin) and JMT (Sunrise) stop for lunch and walk on, and
## for CLOSING_DAYS after the camps close the crew are still there striking
## camp. Fewer as fall goes on (LATE_FALL). No fires out of season, no
## meals: backpackers cook on their own stoves.
## The backpackers' camp in each camp's area: an Entities node, or for
## Vogelsang (none mapped) a scenic place and an offset from it.
const BACKPACKERS := {"glen_aulin": ["BackpackersFireRing", Vector2.ZERO], "may_lake": ["MayLakeBackpackersCamp", Vector2.ZERO],
	"sunrise": ["SunriseBackpackersCamp", Vector2.ZERO], "merced_lake": ["MercedLakeBackpackersCamp", Vector2.ZERO],
	"vogelsang": ["boothe_lake", Vector2(-60, -40)]}
## Long trails through a camp's area, for the through-hikers who pass.
const THROUGH := {"glen_aulin": "PCT", "sunrise": "JMT"}
## Days after the camps close that the crew are still striking camp.
const CLOSING_DAYS := 4
## From this fall day on, fewer come through: the high country's emptying.
const LATE_FALL := 18
## Backpackers' tents set round their camp, from this far off its middle
## (the player's own tent site is the middle).
const BP_TENT_RING := 84.0
const BP_TENTS := [preload("res://assets/sprites/buildings/camp4_tent_dome_0.png"),
	preload("res://assets/sprites/buildings/camp4_tent_dome_1.png"),
	preload("res://assets/sprites/buildings/camp4_tent_dome_2.png"),
	preload("res://assets/sprites/buildings/camp4_tent_dome_3.png")]
const TERRAIN := preload("res://scripts/world/terrain.gd")
const BP_NAMES := ["Priya", "Jonah", "Mei", "Eli", "Sage", "Marco", "Tess", "Kofi", "Wren", "Dale", "Inga", "Ruben"]
## How many backpackers through a day out of season: [kind, count].
const BP_MIX := [["bp_leaving", 3], ["bp_layover", 2], ["bp_passing", 3], ["bp_arriving", 3]]
const BP_DAYS := {
	# camped here last night, on their way after breakfast on the stove
	"bp_leaving": [
		["6:10", "appear", "bp_tent", "stretch", "bp_morning"],
		["6:40", "go", "bp_tent", "stir", "bp_stove"],
		["7:45", "go", "bp_tent", "pack", "bp_packing"],
		["8:30", "leave", "leave", "pack", "bp_leaving"],
	],
	# a day off at the lake or the creek
	"bp_layover": [
		["7:00", "appear", "bp_tent", "stretch", "bp_morning"],
		["7:20", "go", "bp_tent", "stir", "bp_stove"],
		["9:10", "go", "scenic", "read", "bp_layover"],
		["12:30", "go", "lunch", "eat", "bp_lunch"],
		["14:30", "go", "lunch", "sit", "bp_layover"],
		["17:40", "go", "bp_tent", "stir", "bp_supper"],
		["19:00", "go", "bp", "sit", "bp_evening"],
		["20:50", "leave", "bp_tent", "", "bp_bed"],
	],
	# through for a rest on the dining tent's rocks, a snack and water, and
	# on (staggered from mid-morning through the afternoon, BP_PASS_EVERY)
	"bp_passing": [
		["9:15", "appear", "arrive", "pack", "bp_passing"],
		["9:15", "go", "lunch", "eat_pack", "bp_passing_lunch"],
		["10:35", "leave", "leave", "pack", "bp_passing_on"],
	],
	# in for the night through the afternoon
	"bp_arriving": [
		["15:30", "appear", "arrive", "pack", "bp_arriving"],
		["15:30", "go", "bp_tent", "unpack", "bp_pitching"],
		["16:30", "go", "scenic", "sit", "bp_filtering"],
		["17:50", "go", "bp_tent", "stir", "bp_supper"],
		["19:10", "go", "bp", "sit", "bp_evening"],
		["20:55", "leave", "bp_tent", "", "bp_bed"],
	],
}
const BP_ARRIVE_EVERY := 55
const BP_LEAVE_EVERY := 30
const BP_PASS_EVERY := 125
## The crew striking camp after it closes: canvas down, mattresses stacked,
## the water lines drained, all of it loaded for the mules.
const CLOSING_DAY := [
	["6:50", "appear", "kitchen", "mug", "closing_morning"],
	["7:40", "go", "tent", "haul", "closing"],
	["10:30", "go", "corral", "haul", "closing_mules"],
	["12:10", "go", "lunch", "eat", "closing_lunch"],
	["13:00", "go", "tent", "haul", "closing"],
	["16:20", "go", "kitchen", "stir", "closing_supper"],
	["17:40", "go", "dining", "eat", "closing_supper"],
	["19:15", "go", "games", "cards", "closing_evening"],
	["21:10", "leave", "kitchen", "lamp", "night"],
]
const BP_LINES := {
	"bp_morning": ["Frost on the tent fly this morning. Worth it for the stars.",
		"Up before the sun. My stove and I have an arrangement."],
	"bp_stove": ["Oatmeal and instant coffee. Backpacker gourmet.",
		"Stove's going. Water boils slow up here, so I wait slow too."],
	"bp_packing": ["Bear can's always the last thing in and the first thing out.",
		"Tent's wet with dew. It'll dry on top of my pack."],
	"bp_leaving": ["Off up the trail. Good camping, neighbor!",
		"Long day ahead. The map says the next lake's worth it."],
	"bp_layover": ["Zero day. My feet asked nicely.",
		"I've been reading the same page for an hour. The water keeps interrupting."],
	"bp_lunch": ["Tortilla, peanut butter, a view. Trail lunch.",
		"Lunch on a warm rock. That's the whole plan."],
	"bp_passing": ["Just through. Filling water and on to the next camp.",
		"Passing by. Every mile up here's a good one."],
	"bp_passing_lunch": ["Lunch stop. I've got a schedule and the schedule says snacks.",
		"Taking my shoes off for twenty minutes. Best twenty minutes of the day."],
	"bp_passing_on": ["Onward! Happy trails.",
		"See you down the trail, maybe."],
	"bp_arriving": ["Made it to camp. Is that spot by the rocks taken?",
		"Long climb in. Tent first, then food, then nothing."],
	"bp_pitching": ["Tent up, pad out, bear can over by the rocks. Home.",
		"Pitching camp. Flat spot, soft duff, no roots. Jackpot."],
	"bp_filtering": ["Filtering water. Clearest creek I've ever seen and I still filter it.",
		"Pump, pump, pump. Two liters for supper, one for the morning."],
	"bp_supper": ["Freeze-dried lasagna. Tastes like a feast up here.",
		"Supper on the stove. The marmots are taking notes."],
	"bp_evening": ["No fires this time of year, so we sit and watch the stars instead.",
		"Quiet up here with the camp closed. Just us and the creek."],
	"bp_bed": ["Headlamp off. Night, neighbor.",
		"Bed. The cold comes in fast once the sun's gone."],
}
## Extra words for a through-hiker on a long trail (THROUGH), by trail.
const THROUGH_LINES := {
	"PCT": ["Walking from Mexico to Canada. This is the prettiest stretch so far.",
		"PCT. Glen Aulin's on my list of best camps. I can see why."],
	"JMT": ["On the JMT, Yosemite to Whitney. Two hundred miles to go.",
		"JMT hiker. Cathedral Pass this morning, and I'm still grinning."],
}
const CLOSING_TALK := {
	"closing_morning": ["Camp's closed for the season. We're the last ones out.",
		"Last week of the season. Coffee first, then we take it all down."],
	"closing": ["Canvas off, frames stay. The snow'd tear the tents to bits.",
		"Mattresses stacked, stoves drained. Winter gets nothing to chew on.",
		"Every pot, every blanket goes down on a mule. Then the snow can have it."],
	"closing_mules": ["String comes up empty and goes down full. Load it right or Hank tells you about it.",
		"Boxes for the mules. Label everything, or nobody finds it next June."],
	"closing_lunch": ["Lunch on the porch. No guests to cook for, so it's sandwiches.",
		"Quiet without the guests. I miss the noise, a little."],
	"closing_supper": ["Last suppers. We eat whatever's left in the kitchen. Tonight that's pancakes.",
		"No more family style. Just us at one table."],
	"closing_evening": ["Cards on the last nights. Loser drains the water lines.",
		"One more night up here. Then it's the long walk out."],
	"night": ["Bed. The coffee doesn't make itself.",
		"Night! Watch your step, the granite's darker than it looks."],
}

## Off for a "before" picture (tools/shots/camp_life_shot).
static var enabled := true

var _region: Region
var _check := 0.0
var _state := ""
var people: Array[CampLifePerson] = []
## The wash stand and other bits set out for the day.
var _dressing: Node2D
var _settle := 0
## People still to put out today (roster entries), with the places they use.
var _queue: Array = []
var _places: Places
var _camp := ""
var _index := 0


func _world() -> Node:
	return get_parent()


func _process(delta: float) -> void:
	var world := _world()
	var region: Region = world.region if world and "region" in world else null
	if region != _region:
		_region = region
		_clear()
		_settle = SETTLE_FRAMES
		return
	if _settle > 0:
		_settle -= 1
		if _settle == 0:
			refresh(true)
		return
	if not _queue.is_empty():
		_put_out(PER_FRAME)
		return
	_check -= delta
	if _check <= 0.0:
		_check = CHECK_EVERY
		refresh()


## What [param camp]'s day looks like now: "" (nobody about: the camp's not
## open), else "<camp>:<date>:<day kind>", day kind "day", "festival" (the
## evening is the festival's), "after" (the crew are at an after-party) or
## "wet" (in from the rain at night); out of season "closed" (backpackers
## only) or "closing" (backpackers and the crew striking camp). A change
## rebuilds the day.
static func state_for(camp: String) -> String:
	if camp == "" or not HighSierraCamps.has_camp(camp):
		return ""
	if HighSierraCamps.phase(camp) != HighSierraCamps.OPEN:
		var off := off_season(camp)
		return "" if off == "" else "%s:%d:%d:%d:%s" % [camp, GameClock.year, GameClock.season, GameClock.day, off]
	var kind := "day"
	if CampFestivalSite.state_for(camp) != "":
		kind = "festival"
	elif CrewTraditions.after_party_at(camp) != "":
		kind = "after"
	elif Weather.today().get("rain", 0.0) > RAIN_IN:
		kind = "wet"
	return "%s:%d:%d:%d:%s" % [camp, GameClock.year, GameClock.season, GameClock.day, kind]


## Out of [param camp]'s season today: "closing" (the CLOSING_DAYS after the
## camps close), "closed" (otherwise, while Tioga Road's open and people can
## walk in), or "" (the high country's snowed in, or the camp's open).
static func off_season(camp: String) -> String:
	if HighSierraCamps.phase(camp) == HighSierraCamps.OPEN or not Park.is_open("tioga_road"):
		return ""
	var shut: Array = HighSierraCamps.closes()
	if GameClock.season == shut[0] and GameClock.day > int(shut[1]) and GameClock.day <= int(shut[1]) + CLOSING_DAYS:
		return "closing"
	return "closed"


## Puts out (or changes, or takes away) the people for the camp here.
## [param staged]: a few people a frame (see PER_FRAME), not all at once.
func refresh(staged := false) -> void:
	if _region == null or not is_instance_valid(_region) or not _region.is_inside_tree() or _region.indoors:
		_clear()
		return
	var camp := HighSierraCamps.camp_in(_region.region_id)
	var want := state_for(camp) if enabled else ""
	if want == _state and (want == "" or not people.is_empty()):
		return
	_clear()
	_state = want
	if want == "":
		return
	_build(camp, want.get_slice(":", 4))
	if not staged:
		_put_out(_queue.size())


func _clear() -> void:
	_queue.clear()
	_places = null
	for person in people:
		if is_instance_valid(person):
			person.queue_free()
	people.clear()
	if is_instance_valid(_dressing):
		_dressing.queue_free()
	_dressing = null
	_state = ""


## Today's people at [param camp]: for each, a name, a sheet (with the pack
## on and off), their words and their day as steps (see GUEST_DAYS), times
## in minutes. Pure data, from the date and [param kind] (state_for).
static func roster(camp: String, kind: String) -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:%d:%d:%d" % [camp, GameClock.year, GameClock.season, GameClock.day])
	if kind in ["closed", "closing"]:
		return _off_roster(camp, kind, rng)
	# who's in camp today: a shuffle of the guests
	var order := range(GUESTS.size())
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: int = order[i]
		order[i] = order[j]
		order[j] = t
	var g := 0
	var tent := 0
	for mix: Array in GUEST_MIX:
		for k in int(mix[1]):
			var look: int = order[g % order.size()]
			g += 1
			var steps := _steps(GUEST_DAYS[mix[0]], rng)
			var shift := 0
			match mix[0]:
				"leaving":
					shift = k * LEAVE_EVERY
				"arriving":
					shift = k * ARRIVE_EVERY
				"day_hiker":
					shift = k * DAY_HIKER_EVERY
			if shift != 0:
				# the walk out (or in) later, the rest of the day as it was
				for s: Dictionary in steps:
					if (mix[0] == "leaving" and s.what == "leave") or mix[0] == "day_hiker" \
							or (mix[0] == "arriving" and s.at < 17 * 60):
						s.at += shift
			out.append({"id": "camp_guest_%s_%d" % [mix[0], k], "name": GUESTS[look].name, "kind": "guest",
				"sheet": SHEET_DIR + "guest_%d.png" % look, "bare": SHEET_DIR + "guest_%d_bare.png" % look,
				"tent": tent, "steps": steps, "lines": GUEST_LINES})
			if mix[0] != "day_hiker":
				tent += 1
	var crew: Array = CREW.get(camp, [])
	for i in mini(crew.size(), CREW_DAYS.size()):
		out.append({"id": "camp_crew_%s_%d" % [camp, i], "name": crew[i][0], "kind": "crew",
			"sheet": SHEET_DIR + "crew_%d.png" % int(crew[i][1]), "bare": "",
			"tent": i * 3 + 1, "steps": _steps(CREW_DAYS[i], rng), "lines": CREW_TALK})
	for role: String in CampCrews.ROLES:
		var path := "res://data/characters/staff/hsc_%s_%s.tres" % [camp, role]
		if ResourceLoader.exists(path):
			out.append({"id": "hsc_%s_%s" % [camp, role], "name": "", "kind": "named", "character": path,
				"sheet": "", "bare": "", "tent": 0, "steps": _steps(NAMED_NIGHT, rng), "lines": CREW_TALK})
	for person: Dictionary in out:
		person.steps = _for_kind(person.steps, person.kind, kind)
	return out


## Out of season (state_for "closed"/"closing"): backpackers at the
## backpackers' camp, through-hikers passing on a long trail, and while it's
## "closing" the camp's four crew striking camp.
static func _off_roster(camp: String, kind: String, rng: RandomNumberGenerator) -> Array:
	var out := []
	var late := GameClock.season == GameClock.Season.FALL and GameClock.day >= LATE_FALL
	var quiet := camp in ["merced_lake", "vogelsang"]
	var names := range(BP_NAMES.size())
	var looks := range(GUESTS.size())
	for list: Array in [names, looks]:
		for i in range(list.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var t: int = list[i]
			list[i] = list[j]
			list[j] = t
	var n := 0
	var tent := 0
	for mix: Array in BP_MIX:
		var count := int(mix[1])
		if mix[0] == "bp_passing" and THROUGH.has(camp):
			count += 2
		if late:
			count = count / 2 if mix[0] != "bp_passing" else maxi(1, count - 1)
		if quiet and mix[0] in ["bp_arriving", "bp_leaving"]:
			count = maxi(count - 1, 0 if late else 1)
		for k in count:
			var look: int = looks[n % looks.size()]
			var who: String = BP_NAMES[names[n % names.size()]]
			n += 1
			var steps := _steps(BP_DAYS[mix[0]], rng)
			var every: int = {"bp_leaving": BP_LEAVE_EVERY, "bp_arriving": BP_ARRIVE_EVERY, "bp_passing": BP_PASS_EVERY}.get(mix[0], 0)
			if every != 0 and k > 0:
				for s: Dictionary in steps:
					if mix[0] != "bp_leaving" or s.what == "leave":
						s.at += k * every
			var lines: Dictionary = BP_LINES
			if mix[0] == "bp_passing" and THROUGH.has(camp):
				lines = BP_LINES.duplicate()
				lines["bp_passing_lunch"] = THROUGH_LINES[THROUGH[camp]]
			out.append({"id": "camp_backpacker_%s_%d" % [mix[0], k], "name": who, "kind": "guest", "affiliation": "Backpacker",
				"sheet": SHEET_DIR + "guest_%d.png" % look, "bare": SHEET_DIR + "guest_%d_bare.png" % look,
				"tent": tent, "steps": steps, "lines": lines})
			if mix[0] != "bp_passing":
				tent += 1
	if kind == "closing":
		var crew: Array = CREW.get(camp, [])
		for i in crew.size():
			out.append({"id": "camp_crew_%s_%d" % [camp, i], "name": crew[i][0], "kind": "crew",
				"sheet": SHEET_DIR + "crew_%d.png" % int(crew[i][1]), "bare": "",
				"tent": i * 3 + 1, "steps": _steps(CLOSING_DAY, rng), "lines": CLOSING_TALK})
	if Weather.today().get("rain", 0.0) > RAIN_IN:
		for person: Dictionary in out:
			person.steps = _for_kind(person.steps, "guest", "wet")
	return out


## When each backpackers' tent in a roster is up, [from, to] in minutes by
## tent: struck as its owner packs to leave, pitched as a new one comes in,
## up all day for a layover. Passers-by have none.
static func bp_tent_windows(list: Array) -> Array:
	var out := []
	for person: Dictionary in list:
		var id := str(person.id)
		if not id.begins_with("camp_backpacker_") or id.contains("passing"):
			continue
		var from := 0.0
		var to := 99999.0
		for step: Dictionary in person.steps:
			if id.contains("bp_leaving") and step.what == "leave":
				to = float(step.at) - 20.0
			if id.contains("bp_arriving") and step.pose == "unpack":
				from = float(step.at) + 15.0
		while out.size() <= int(person.tent):
			out.append([0.0, 99999.0])
		out[int(person.tent)] = [from, to]
	return out


## [param days] as step dictionaries with times in minutes, each moved by
## up to JITTER minutes (a step at the same time as the one before stays
## with it: appearing somewhere and setting off from there).
static func _steps(days: Array, rng: RandomNumberGenerator) -> Array:
	var out := []
	var last := -1
	var last_at := -1
	for step: Array in days:
		var at := _minutes(step[0])
		var moved := at + rng.randi_range(-JITTER, JITTER) if at != last else last_at
		moved = maxi(moved, last_at)
		last = at
		last_at = moved
		out.append({"at": moved, "what": step[1], "where": step[2], "pose": step[3], "say": step[4]})
	return out


## Steps of a day trimmed to [param kind]: a festival day ends this camp's
## day early (everyone's at the festival), an after-party or a wet night
## keeps the crew from their fire.
static func _for_kind(steps: Array, who: String, kind: String) -> Array:
	if kind == "day":
		return steps
	var cut := FESTIVAL_FROM if kind == "festival" else 21 * 60
	if kind == "wet" and who == "guest":
		cut = 19 * 60
	var out := []
	for step: Dictionary in steps:
		if step.at >= cut:
			if not out.is_empty() and out.back().what != "leave" and out.back().what != "gone":
				out.append({"at": cut, "what": "gone", "where": "", "pose": "", "say": ""})
			break
		out.append(step)
	return out


## [param minutes] as "H:MM".
static func _clock(minutes: int) -> String:
	return "%d:%02d" % [minutes / 60, minutes % 60]


static func _minutes(at: String) -> int:
	return int(at.get_slice(":", 0)) * 60 + int(at.get_slice(":", 1))


## Minutes of the day now, from 4 AM on (past midnight counts on from 24:00,
## as GameClock does before you sleep).
static func now() -> float:
	var m := GameClock.smooth_minutes()
	return m + 24 * 60 if m < 4 * 60 else m


func _build(camp: String, kind: String) -> void:
	var places := Places.new(_region, camp)
	if not places.ok:
		return
	_queue = roster(camp, kind)
	places.off_season = kind in ["closed", "closing"]
	places.bp_windows = bp_tent_windows(_queue)
	_dressing = places.dress()
	_region.entities.add_child(_dressing)
	_places = places
	_camp = camp
	_index = 0


## Puts out the next [param count] people waiting in the queue.
func _put_out(count: int) -> void:
	while count > 0 and not _queue.is_empty():
		var info: Dictionary = _queue.pop_front()
		if _places == null or _region == null or not is_instance_valid(_region):
			_queue.clear()
			return
		var person := CampLifePerson.make(info, _camp)
		if person == null:
			continue
		person.timeline = _places.timeline(info, _index)
		if person.timeline.is_empty():
			person.free()
			continue
		_region.entities.add_child(person)
		people.append(person)
		_index += 1
		count -= 1


## The crew's fire ring away from camp, put into [param region] as it's set
## up (World, before WaxBoxFire.attach): a cold ring of stones the fire is
## drawn on (WaxBoxFire, lit 8 PM to 1 AM while the camp is open), log seats
## round it, a cooler and a woodpile. None above the wood line (NO_FIRE).
static func place_crew_fire(region: Node) -> Node2D:
	var id: String = str(region.get("region_id")) if region else ""
	var camp := HighSierraCamps.camp_in(id) if HighSierraCamps else ""
	if camp == "" or camp in NO_FIRE or not PLACES.has(camp) or not enabled:
		return null
	var entities: Node = region.get_node_or_null("Entities")
	if entities == null or entities.get_node_or_null("CrewFireRing") != null:
		return null
	var ring := CrewFireRing.new()
	ring.name = "CrewFireRing"
	ring.position = PLACES[camp].crew_fire
	entities.add_child(ring)
	ring.dress(entities)
	return ring


## Where the people go at one camp, worked out once a day from the camp's
## markers and its tent cabins (in the region's own pixels), and the ways
## between them over open ground.
class Places:
	var region: Region
	var camp := ""
	var ok := false
	var grid: WalkGrid
	var tents: Array[Vector2] = []
	var _routes := {}
	## Spots handed out today, so no two people stand in one another.
	var _given := {}
	var _taken: Array[Vector2] = []
	## Out of season: no wash stand or crew lantern, backpackers' tents up.
	var off_season := false
	var bp_windows: Array = []
	var _bp_tents: Array[Vector2] = []

	func _init(in_region: Region, in_camp: String) -> void:
		region = in_region
		camp = in_camp
		grid = WalkGrid.of(region)
		ok = HighSierraCamps.has_camp(camp) and PLACES.has(camp) and _spot("dining", 0, 1) != Vector2.INF
		for node in region.entities.get_children():
			var n := str(node.name)
			if node is Node2D and (n.begins_with("TentCabin") or n.begins_with("GuestTent")) and not n.contains("Bed"):
				tents.append(region.to_local((node as Node2D).global_position) + Vector2(0, 26))
		tents.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x + a.y * 0.3 < b.x + b.y * 0.3)

	## The day's bits put out round camp: the wash stand by the kitchen.
	func dress() -> Node2D:
		var root := Node2D.new()
		root.name = "CampLifeDressing"
		root.y_sort_enabled = true
		if off_season:
			_dress_backpackers(root)
			return root
		var wash := _spot("wash", 0, 1)
		if wash != Vector2.INF:
			var stand := WashStand.new()
			stand.name = "WashStand"
			stand.position = wash + Vector2(0, -12)
			root.add_child(stand)
		if camp in NO_FIRE:
			# the crew's lantern out on the slabs, lit after dark
			var pole := CampFestivalSite._Lantern.new()
			pole.name = "CrewLantern"
			pole.color = Color(1.0, 0.8, 0.5)
			pole.position = PLACES[camp].crew_fire + Vector2(0, 8)
			var light := NightLight.new()
			light.name = "Light"
			light.position = Vector2(0, -26)
			light.strength = 0.8
			light.radius = 110.0
			light.flicker = 0.2
			light.lit_hours = Vector2i(20, 1)
			light.color = Color(1.0, 0.78, 0.46)
			pole.add_child(light)
			root.add_child(pole)
		return root

	## The backpackers' tents round their camp, each up while its owner's
	## camped (bp_windows).
	func _dress_backpackers(root: Node2D) -> void:
		for i in bp_windows.size():
			var at := _bp_tent(i)
			if at == Vector2.INF:
				return
			var tex: Texture2D = BP_TENTS[absi(hash("%s:%d" % [camp, i])) % BP_TENTS.size()]
			var tent := BpTent.new()
			tent.name = "BackpackerTent%d" % i
			tent.texture = tex
			tent.scale = Vector2(0.75, 0.75)
			tent.offset = Vector2(0, -tex.get_height() / 2.0 + 3.0)
			tent.position = at + Vector2(0, -26)
			tent.window = bp_windows[i]
			root.add_child(tent)

	## The middle of the backpackers' camp, region pixels, or INF.
	func _bp_middle() -> Vector2:
		var bp: Array = BACKPACKERS.get(camp, ["", Vector2.ZERO])
		var node := region.entities.get_node_or_null(str(bp[0])) as Node2D
		if node:
			return region.to_local(node.global_position) + bp[1]
		var at := _marker(str(bp[0]))
		return at + bp[1] if at != Vector2.INF else _marker(str(PLACES[camp].scenic[0]))

	## Where backpacker tent [param i] is pitched (the spot in front of it,
	## where its owner stands), on open ground round their camp.
	func _bp_tent(i: int) -> Vector2:
		while _bp_tents.size() <= i:
			var middle := _bp_middle()
			if middle == Vector2.INF:
				return Vector2.INF
			var k := _bp_tents.size()
			var a := TAU * float(k) / 6.0 + 0.9 + float(k / 6) * 0.5
			var r := BP_TENT_RING + float(k / 6) * 44.0
			var at := _open(middle + Vector2(cos(a), sin(a) * RING_FLAT) * r)
			# nobody pitches on the trail: round the ring a little till off it
			for nudge in 12:
				if not _on_trail(at) and not _near_tent(at):
					break
				a += 0.35
				at = _open(middle + Vector2(cos(a), sin(a) * RING_FLAT) * (r + float(nudge) * 6.0))
			_bp_tents.append(_claim(at))
		return _bp_tents[i]

	## True if the ground under a tent pitched in front of [param local] is
	## trail or water.
	func _on_trail(local: Vector2) -> bool:
		var ground: TileMapLayer = region.get_ground()
		if ground == null:
			return false
		for dx in [-24.0, 0.0, 24.0]:
			for dy in [0.0, -24.0, -48.0]:
				var cell := ground.local_to_map(ground.to_local(region.to_global(local + Vector2(dx, dy))))
				if ground.get_cell_source_id(cell) != ForageSpawner.SOURCE_TERRAIN:
					continue
				var row := ground.get_cell_atlas_coords(cell).y
				if row == TERRAIN.TRAIL or row in ForageSpawner.WATER_TERRAIN:
					return true
		return false

	func _near_tent(local: Vector2) -> bool:
		return _bp_tents.any(func(o: Vector2) -> bool: return absf(o.x - local.x) < 46.0 and absf(o.y - local.y) < 30.0)

	## [param where] for person [param slot] of [param of] at it, in the
	## region's pixels, on open ground; INF if the camp has no such place.
	func _spot(where: String, slot: int, of: int, tent := 0) -> Vector2:
		var key := "%s:%d:%d:%d" % [where, slot, of, tent]
		if _given.has(key):
			return _given[key]
		var at := _find(where, slot, of, tent)
		if at != Vector2.INF and where not in ["arrive", "leave", "day", "high", "bp_tent"]:
			at = _claim(at)
		_given[key] = at
		return at

	## [param at], or the open ground nearest it nobody else has been given.
	func _claim(at: Vector2) -> Vector2:
		for ring in 6:
			for k in maxi(1, ring * 6):
				var a := TAU * float(k) / float(maxi(1, ring * 6))
				var p := at + Vector2(cos(a), sin(a)) * float(ring) * 9.0
				if ring > 0:
					p = _open(p)
				if grid.is_open(region.to_global(p)) and _keep_clear(p) == p \
						and not _taken.any(func(o: Vector2) -> bool: return o.distance_to(p) < CLAIM):
					_taken.append(p)
					return p
		_taken.append(at)
		return at

	func _find(where: String, slot: int, of: int, tent := 0) -> Vector2:
		var places: Dictionary = PLACES[camp]
		var middle := Vector2.INF
		var shape: Array = SPOTS.get(where, ["", Vector2.ZERO, "ring", Vector2(20, 0)])
		match where:
			"tent":
				if tents.is_empty():
					return _spot("dining", slot, of)
				middle = tents[tent % tents.size()]
				return _open(middle + Vector2(float(slot % 3 - 1) * 10.0, 0.0))
			"arrive", "leave", "day", "high":
				return _marker(str(places[where]))
			"bp_tent":
				return _bp_tent(tent)
			"bp":
				middle = _bp_middle()
				shape = SPOTS.bp
			"scenic", "scenic2":
				var list: Array = places.scenic
				middle = _marker(str(list[(1 if where == "scenic2" else 0) % list.size()]))
				shape = SPOTS.scenic
			"fire":
				middle = _marker(str(places.evening))
				shape = SPOTS.fire
			"crew_fire":
				middle = places.crew_fire
				var ring := region.entities.get_node_or_null("CrewFireRing") as Node2D
				if ring:
					middle = region.to_local(ring.global_position) + Vector2(0, -6)
			"games":
				var at: Array = GAMES_AT.get(camp, [shape[0], shape[1]])
				middle = _role(at[0], at[1])
			_:
				middle = _role(shape[0], shape[1])
		if middle == Vector2.INF:
			return Vector2.INF
		var at := middle
		if shape[2] == "ring":
			var r: float = shape[3].x
			var a := TAU * (float(slot) + 0.5) / float(maxi(of, 1)) + 0.3
			at = middle + Vector2(cos(a), sin(a) * RING_FLAT) * r
		else:
			var size: Vector2 = shape[3]
			var cols := maxi(1, int(size.x / 22.0))
			var col := slot % cols
			var row := slot / cols
			# rows staggered, so a crowd isn't a grid
			var x := (float(col) - float(cols - 1) / 2.0) * 22.0 + (11.0 if row % 2 == 1 else 0.0)
			at = middle + Vector2(x, float(row) * 14.0 - size.y / 2.0 + 7.0)
		at = _keep_clear(at)
		return _open(at)

	func _keep_clear(at: Vector2) -> Vector2:
		if not KEEP_CLEAR.has(camp):
			return at
		var keep: Array = KEEP_CLEAR[camp]
		var from: Vector2 = keep[0]
		var reach: float = keep[1]
		var off := at - from
		if off.length() < reach:
			at = from + (off.normalized() if off.length() > 0.5 else Vector2.RIGHT) * reach
		return at

	func _open(local: Vector2) -> Vector2:
		var g := grid.nearest_open(region.to_global(local), 6)
		return region.to_local(g)

	func _marker(marker_name: String) -> Vector2:
		var marker := region.get_spawn(marker_name)
		if marker:
			return _open(region.to_local(marker.global_position))
		var node := region.entities.get_node_or_null(marker_name) as Node2D
		if node:
			return region.to_local(node.global_position) + Vector2(0, -6)
		return Vector2.INF

	func _role(role: String, offset: Vector2) -> Vector2:
		var marker_name := HighSierraCamps.marker(camp, role)
		var marker := region.get_spawn(marker_name) if marker_name != "" else null
		if marker == null:
			return Vector2.INF
		return region.to_local(marker.global_position) + offset

	## How many people gather at [param where] for slots: enough room.
	static func _crowd(where: String) -> int:
		match where:
			"dining":
				return 14
			"serve":
				return 6
			"fire", "crew_fire":
				return CREW_SEATS
			"lunch":
				return 6
			"games":
				return 4
			"bp":
				return 6
		return 4

	## Person [param info]'s day (CampLife.roster) as CampLifePerson
	## segments: {"from", "to", "kind" (stand, walk, gone), "at" or
	## "points", "pose", "say", "face" (toward a point, or ZERO)}.
	func timeline(info: Dictionary, index: int) -> Array:
		var out := []
		var here := Vector2.INF
		var t := 0.0
		var steps: Array = info.steps
		for i in steps.size():
			var step: Dictionary = steps[i]
			var start := maxf(float(step.at), t)
			var where: String = step.where
			var to := Vector2.INF
			if where != "":
				to = _spot(where, index % _crowd(where), _crowd(where), int(info.tent))
				if to == Vector2.INF:
					continue
			var face := _face_point(where)
			# what came before runs until now
			if not out.is_empty() and out.back().to < 0.0:
				out.back().to = start
			match step.what:
				"appear":
					if not out.is_empty() and out.back().kind != "gone":
						out.append({"from": start, "to": start, "kind": "gone"})
					here = to
					out.append({"from": start, "to": -1.0, "kind": "stand", "at": to, "pose": step.pose, "say": step.say, "face": face})
					t = start
				"go", "leave":
					if here == Vector2.INF:
						here = to
					var points := _route(here, to)
					var length := Travelers.length_of(points)
					var takes := length / Travelers.PX_PER_MINUTE
					var walk_pose: String = "pack" if step.pose in ["pack", "eat_pack", "pack_lamp"] else ("lamp" if step.pose == "lamp" else "walk")
					if length > 1.0:
						out.append({"from": start, "to": start + takes, "kind": "walk", "points": points, "pose": walk_pose, "say": step.say})
					here = to
					t = start + takes
					if step.what == "leave":
						out.append({"from": t, "to": -1.0, "kind": "gone"})
					else:
						out.append({"from": t, "to": -1.0, "kind": "stand", "at": to, "pose": step.pose, "say": step.say, "face": face})
				"gone":
					out.append({"from": start, "to": -1.0, "kind": "gone"})
					t = start
		if not out.is_empty() and out.back().to < 0.0:
			out.back().to = float(NIGHT_TO) + 60.0
		return out

	## What someone at [param where] looks toward: the middle of a fire, the
	## dining tent from in front of it, the water from a scenic spot.
	func _face_point(where: String) -> Vector2:
		match where:
			"fire":
				return _marker(str(PLACES[camp].evening))
			"crew_fire":
				return _crew_middle()
			"dining", "lunch":
				return _role("dining_tent", Vector2(0, -20))
			"games":
				var at: Array = GAMES_AT.get(camp, [SPOTS.games[0], SPOTS.games[1]])
				return _role(at[0], at[1])
			"kitchen", "wash":
				return _role("kitchen", Vector2(0, -40))
			"scenic", "scenic2":
				var list: Array = PLACES[camp].scenic
				return _marker(str(list[(1 if where == "scenic2" else 0) % list.size()]))
			"bp":
				return _bp_middle()
		return Vector2.ZERO

	func _crew_middle() -> Vector2:
		var ring := region.entities.get_node_or_null("CrewFireRing") as Node2D
		if ring:
			return region.to_local(ring.global_position) + Vector2(0, -6)
		return PLACES[camp].crew_fire

	## The way from [param a] to [param b] over open ground (region pixels),
	## kept for the day.
	func _route(a: Vector2, b: Vector2) -> PackedVector2Array:
		var key := "%d,%d>%d,%d" % [int(a.x), int(a.y), int(b.x), int(b.y)]
		if _routes.has(key):
			return _routes[key]
		var way := grid.route(region.to_global(a), region.to_global(b))
		var points := PackedVector2Array([a])
		for p in way:
			points.append(region.to_local(p))
		if points[points.size() - 1].distance_to(b) > 1.0:
			points.append(b)
		_routes[key] = points
		return points


## A backpacker's dome tent, up only while its owner's camped: [from, to]
## minutes of the day (CampLife.now()).
class BpTent extends Sprite2D:
	var window := [0.0, 99999.0]
	var _check := 0.0

	func _ready() -> void:
		_show()

	func _process(delta: float) -> void:
		_check -= delta
		if _check <= 0.0:
			_check = 0.5
			_show()

	func _show() -> void:
		var t := CampLife.now()
		visible = t >= float(window[0]) and t < float(window[1])


## A dish-washing stand by the kitchen: a plank bench with three tubs (wash,
## rinse, sanitize), steam off the hot one, a rack of plates drying.
class WashStand extends Node2D:
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var wood := Color("8a6a48")
		var dark := Color("5a4230")
		draw_rect(Rect2(-26, -4, 52, 3), wood)
		draw_rect(Rect2(-24, -1, 2, 7), dark)
		draw_rect(Rect2(22, -1, 2, 7), dark)
		var tub := Color("9aa4a8")
		var water := [Color("c8d8d0"), Color("b8ccd4"), Color("b0c8c0")]
		for i in 3:
			var x := -24 + i * 17
			draw_rect(Rect2(x, -11, 14, 7), tub)
			draw_rect(Rect2(x + 1, -11, 12, 2), water[i])
			draw_rect(Rect2(x, -5, 14, 1), tub.darkened(0.25))
		# plates drying in a rack to one side
		draw_rect(Rect2(28, -14, 10, 10), dark)
		for k in 4:
			draw_rect(Rect2(29 + k * 2, -16, 1, 9), Color("f0ece0"))
		# steam off the hot tub, a pixel at a time
		for k in 3:
			var f := fmod(_t * 0.6 + k * 0.33, 1.0)
			var p := Vector2(-18 + roundf(sin(_t * 2.0 + k) * 2.0), -12 - roundf(f * 12.0))
			draw_rect(Rect2(p, Vector2(1, 1)), Color(1, 1, 1, 0.5 * (1.0 - f)))
		GroundShadow.draw_under(self)


## The crew's own fire ring, out of camp: stones, log seats round it, a
## cooler of beer and a woodpile. WaxBoxFire draws the fire on it.
class CrewFireRing extends StaticBody2D:
	const RING := preload("res://assets/sprites/buildings/camp4_fire_ring_cold.png")
	const STUMP := preload("res://assets/sprites/ahwahnee/log_stump.png")
	const COOLER := preload("res://assets/sprites/clutter/camp_cooler.png")
	const WOOD := preload("res://assets/sprites/clutter/firewood.png")

	func _init() -> void:
		collision_mask = 0

	func _ready() -> void:
		var sprite := Sprite2D.new()
		sprite.name = "Sprite"
		sprite.texture = RING
		sprite.offset = Vector2(0, -RING.get_height() / 2.0 + 6.0)
		add_child(sprite)
		var shape := CollisionShape2D.new()
		shape.name = "Collision"
		var box := RectangleShape2D.new()
		box.size = Vector2(30, 12)
		shape.shape = box
		shape.position = Vector2(0, -4)
		add_child(shape)

	## The fire itself (and the flare of a wax box), if WaxBoxFire.attach
	## (which runs just after this is placed) hasn't put one on. Looked at
	## each time the area comes into the world (it's set up out of it).
	func _enter_tree() -> void:
		_light.call_deferred()

	func _light() -> void:
		if is_inside_tree() and get_node_or_null("WaxBoxFire") == null:
			var region := _region()
			var fire := WaxBoxFire.new()
			fire.name = "WaxBoxFire"
			fire.region_id = region.region_id if region else ""
			fire._fit(self)
			add_child(fire)

	func _region() -> Region:
		var node := get_parent()
		while node and not node is Region:
			node = node.get_parent()
		return node

	## Seats and the rest set beside the ring in [param entities] (so they
	## sort by their own feet).
	func dress(entities: Node) -> void:
		# a round of stumps to sit on, where the crew sit (Places, "crew_fire")
		for i in CREW_SEATS:
			var a := TAU * (float(i) + 0.5) / float(CREW_SEATS) + 0.3
			var stump := Sprite2D.new()
			stump.name = "CrewFireSeat%d" % i
			stump.texture = STUMP
			stump.scale = Vector2(0.4, 0.4)
			stump.offset = Vector2(0, -STUMP.get_height() / 2.0 + 4.0)
			stump.position = (position + Vector2(0, -6) + Vector2(cos(a), sin(a) * RING_FLAT) * CREW_RING + Vector2(0, -2)).round()
			entities.add_child(stump)
		var cooler := Sprite2D.new()
		cooler.name = "CrewFireCooler"
		cooler.texture = COOLER
		cooler.offset = Vector2(0, -COOLER.get_height() / 2.0 + 2.0)
		cooler.position = position + Vector2(-92, 22)
		entities.add_child(cooler)
		var wood := Sprite2D.new()
		wood.name = "CrewFireWood"
		wood.texture = WOOD
		wood.offset = Vector2(0, -WOOD.get_height() / 2.0 + 2.0)
		wood.position = position + Vector2(94, 20)
		entities.add_child(wood)
