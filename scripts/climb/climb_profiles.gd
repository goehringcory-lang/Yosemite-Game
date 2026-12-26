class_name ClimbProfiles
extends RefCounted
## What each real route looks and plays like on the climbing screen: where it
## is, what you see from it, what the rock is, and what every pitch asks of
## you. The rules read the pitch specs (climb_state.gd); the painters read the
## rest (climb_wall.gd, climb_landscape.gd, climb_props.gd, climb_sprites.gd).
##
## Facts are kept to what is well documented. Anything a guidebook disagrees
## about is left out of the blurbs; pitch names are the route's real features
## where I know them, and plain descriptions where I don't.
##
## Pitch spec keys (all optional):
##   name        shown when the pitch starts
##   style       slab | crack | flake | chimney | roof | dike | knobs | snow | ice
##   rows        moves on this pitch (default RouteData.moves_per_pitch)
##   cols        columns that have holds (default all five)
##   cracks      chance a hold is a crack (default by style)
##   bolts       "line" (a bolt every bolt_gap rows on your line) or "pins"
##   bolt_gap    rows between bolts on a bolted line (default 2)
##   pins        rows with an old fixed piece (piton or bolt) to clip
##   pin_kind    "pin" (rusty piton) or "bolt" (default "pin")
##   crux        row of the hard move. Harder pitches get more crux points
##               on top of it (see CRUXES_BY_DIFF); pitch_spec lists them all
##               in "cruxes".
##   crux_kind   timing | rhythm | mash | dyno | swing | layback (default
##               timing). swing and layback are played by SwingCheck and
##               LaybackCheck (see ClimbState.make_check)
##   crux_default what the crux points the grade adds are (default layback
##               on a flake, timing on anything else)
##   crux_name   the move's name, shown on the meter
##   rest        rows with a good stance (a bit of stamina back)
##   fixed       rows with a fixed rope (ascenders make them easy)
##   hard_aid    true: hard holds can be aided with aiders on this pitch
##   bivy        "ledge" or "hanging": where you sleep if the night falls here
##   deco        decoration hints for the painter
##   beta        one line of advice, shown at the pitch start
##   problem     a boulder problem's real holds, row by row from row 1:
##               column -> {"grip", "cost", "name"} (see ClimbState)
##   crux_points every hard move of a boulder problem: {"row", "kind",
##               "name", "extra" (stamina on top of the hold), "narrow"
##               (green taken off the meter), "need" (taps for a mash)}
##
## Route keys: food (energy worth bringing; tests check a careful climber
## tops out with it), place, rock, ground, finish, weather, sun (the hours the
## face is in the sun, [from, to]; [0, 0] for a face that never sees it; see
## WallWeather), belayer, descent, view (skyline landmarks), facts, pitches.

## Crux points on a pitch of each difficulty, 1 to 5. An authored crux always
## counts, so an easy pitch can still have its one hard move.
const CRUXES_BY_DIFF: Array[int] = [0, 0, 1, 2, 3]
## Crux points sit at least this many rows apart, and no lower than CRUX_FIRST.
const CRUX_GAP := 2
const CRUX_FIRST := 3
## What the crux points a pitch gets for its grade are called, by style.
## Names for the crux points a pitch's grade adds, by style. A pitch with
## several takes them in turn, so the Nose's twenty aren't all "Thin jams".
const CRUX_NAMES := {
	"slab": ["Thin smears", "A blank patch", "Polished friction", "The high step"],
	"crack": ["Thin jams", "A flared bit", "Fingerlocks", "The pin scars", "A thin seam"],
	"flake": ["The layback"], "chimney": ["The squeeze", "A flaring slot", "The chockstone"],
	"roof": ["Roof jams", "Feet cut loose", "The undercling"],
	"dike": ["The blank step", "Off the dike", "A thin bulge"],
	"knobs": ["The long reach", "A wobbly knob", "The steep step"],
	"snow": ["Steep snow", "Sun cups", "The rime band"], "ice": ["Blue ice", "A brittle step", "The water ice"],
}
## The route card asks for one spare snack for every few crux points.
const CRUXES_PER_SNACK := 4
const SNACK_ENERGY := 30

const BELAYERS := {
	"wren_alvarez": {"name": "Wren", "skin": "c8905e", "hair": "3a2418", "hat": "e8b040", "hat_kind": "headband", "top": "4a8a8a", "bottom": "7a6a52", "pack": "8a5a3a"},
	"dick_leonard": {"name": "Dick Leonard", "skin": "e0ac7e", "hair": "3a2a1a", "hat": "", "top": "5a738f", "bottom": "a89870", "socks": "7a6a5a"},
	"jules_eichorn": {"name": "Jules Eichorn", "skin": "e0ac7e", "hair": "8a6a3a", "hat": "", "top": "7a7a72", "bottom": "b0a078", "socks": "8a3a2a"},
	"royal_robbins": {"name": "Royal Robbins", "skin": "e0ac7e", "hair": "4a3a2a", "hat": "e8e8e0", "hat_kind": "cap", "top": "5a7aa0", "bottom": "d8d0b8", "glasses": true},
	"bestor_robinson": {"name": "Bestor Robinson", "skin": "e0ac7e", "hair": "4a3a2a", "hat": "6a5a48", "hat_kind": "fedora", "top": "b09a70", "bottom": "6a5a48", "glasses": true},
	"john_salathe": {"name": "John Salathé", "skin": "e0ac7e", "hair": "a8a098", "bald": true, "hat": "", "top": "8a8a7a", "bottom": "4a4a48", "apron": "5a3a22"},
	"beverly_johnson": {"name": "Beverly Johnson", "skin": "f0c8a0", "hair": "d8b060", "long": true, "hat": "3a6a9a", "hat_kind": "bandana", "top": "c84a3a", "bottom": "3a4a6a"},
	"warren_harding": {"name": "Warren Harding", "skin": "e0ac7e", "hair": "2a2018", "hat": "", "top": "a83a2a", "bottom": "4a5068", "beard": "2a2018", "pack": "5a6a3a"},
	"george_anderson": {"name": "George Anderson", "skin": "e0ac7e", "hair": "8a5a2a", "hat": "2a3040", "hat_kind": "cap", "top": "7a2a2a", "bottom": "3a3a48", "beard": "8a5a2a"},
	"john_muir": {"name": "John Muir", "skin": "e0ac7e", "hair": "8a6040", "hat": "", "top": "6a5a48", "bottom": "5a5040", "beard": "9a7050", "long_beard": true},
	"chongo": {"name": "Chongo", "skin": "d8a070", "hair": "4a3020", "long": true, "hat": "7a4a5a", "hat_kind": "bandana", "top": "7a4a5a", "bottom": "5a5a48", "beard": "4a3020"},
}

## Who ties in with you on a route whose partner has passed away.
const STAND_IN := "wren_alvarez"

## What a belayer says now and then. Keys are the events ClimbState reports.
const BANTER := {
	"wren_alvarez": {"start": "On belay! Smear with your feet, not your hands.", "clip": "Nice clip!", "fall": "Got you! Breathe.", "crux": "You've got this!", "top": "Off belay! That's a tick!", "flow": "You're in the zone! Keep it going!", "rest": "Shake it out.", "rock": "Rock! Tuck in!", "save": "Oh! You hung on!", "throw": "Whoa, you flew!"},
	"dick_leonard": {"start": "I have you from above. You can't fall far.", "clip": "", "fall": "Rope's tight. Take your time.", "crux": "Trust your feet.", "top": "Well climbed. Come on down.", "flow": "Smooth. You're climbing like it's easy.", "rest": "Rest on the rope if you need to.", "rock": "Rock! Heads down!", "save": "Good heavens. Well held.", "throw": "That's one way to do it."},
	"jules_eichorn": {"start": "On belay. Watch your feet.", "clip": "Good piece.", "fall": "Caught you. Easy, now.", "crux": "Steady, steady.", "top": "That's it! Off belay.", "flow": "That's the rhythm. Don't think, climb.", "rest": "Plenty of time.", "rock": "Rock! Get in close!", "save": "You held it! Breathe.", "throw": "Ha! Like a cat."},
	"royal_robbins": {"start": "Climb clean. Every piece comes out again.", "clip": "That one's solid.", "fall": "Caught. Clean climbers fall gracefully.", "crux": "Commit to it.", "top": "Clean. Not a scar on the rock.", "flow": "Now you're climbing. Every move precise.", "rest": "Breathe.", "rock": "Rock! In against the wall.", "save": "Held it. Now settle.", "throw": "Bold. Clean, too."},
	"bestor_robinson": {"start": "Ready when you are. It's a long way up.", "clip": "Sound.", "fall": "Held. Try that again.", "crux": "Easy does it.", "top": "A fine lead.", "flow": "Very tidy work up there.", "rest": "Plenty of daylight yet.", "rock": "Rock! Mind your head!", "save": "By a finger! Well done.", "throw": "My word."},
	"john_salathe": {"start": "Slow and steady. The rock will wait.", "clip": "Good iron.", "fall": "The rope held. Good.", "crux": "Squeeze. Breathe out.", "top": "Hm. Not bad.", "flow": "Ja. Like a goat.", "rest": "Eat something.", "rock": "Rock! In, in!", "save": "Strong hand. Good.", "throw": "Hm! Like a squirrel."},
	"beverly_johnson": {"start": "On belay. Climb like you're alone up there.", "clip": "Good.", "fall": "I've got you. Get back on it.", "crux": "Be bold!", "top": "That's the way.", "flow": "That's it. You're dancing now.", "rest": "Rest, then go.", "rock": "Rock! Tuck in!", "save": "Yes! Stay with it!", "throw": "Beautiful! Go again!"},
	"warren_harding": {"start": "Belay's on. Sure you don't want a drink first?", "clip": "Bolt? Beautiful.", "fall": "Whoa, got you! Hang there.", "crux": "Send it, you crazy kid!", "top": "You freed it. I'll be damned.", "flow": "Look at you go! Save some for the rest of us.", "rest": "Hang in there. Literally.", "rock": "Rock! Duck, kid!", "save": "Ha! Too stubborn to fall!", "throw": "You maniac! I love it!"},
	"george_anderson": {"start": "I've drilled holes steeper than this. Go on.", "clip": "Solid.", "fall": "Held. Mind the runout.", "crux": "One move at a time.", "top": "Top of the dome, near enough.", "flow": "Steady as a drill bit.", "rest": "Take a breath.", "rock": "Rock! Lie flat to it!", "save": "Held! Mind your feet, now.", "throw": "I'd have drilled a hole there."},
	"chongo": {"start": "Spotting! Hands up. Fall like a cat, not like a piano.", "clip": "", "fall": "Got you. Pad did its job. Impulse!", "crux": "Go, go, go!", "top": "You did the mantel! Nobody does the mantel!", "flow": "Flow state! The rock is talking to you!", "rest": "Breathe. Gravity's patient.", "rock": "", "save": "Whoa! Sticky!", "throw": "Airborne!"},
	"john_muir": {"start": "Go up, and the mountains will show you things.", "clip": "", "fall": "Steady! The mountain isn't going anywhere.", "crux": "Mind your feet.", "top": "Ah! What a temple.", "flow": "Ha! You move like water down the rock.", "rest": "Look around. Look!", "rock": "Stones! Bow to the mountain!", "save": "Ha! The rock wants to keep you!", "throw": "You leap like a bighorn!"},
}

const PROFILES := {
	"firefall_slab": {
		"food": 30,
		"place": "Camp Curry, lower Glacier Point Apron",
		"rock": "apron",
		"ground": "curry",
		"finish": "tree_ledge",
		"weather": "valley",
		"sun": [12, 18],
		"belayer": "wren_alvarez",
		"view": [
			{"k": "half_dome", "x": 430, "s": 1.25, "l": 0},
			{"k": "washington_column", "x": 352, "s": 0.8, "l": 0},
			{"k": "north_dome", "x": 285, "s": 1.0, "l": 1},
			{"k": "royal_arches", "x": 330, "s": 1.0, "l": 1},
			{"k": "sierra_crest", "x": 240, "s": 1.0, "l": 2},
		],
		"facts": [
			"The Firefall: embers pushed off Glacier Point every summer night until 1968.",
			"Glacier Point stands about 3,200 feet above Curry Village.",
			"The Apron is smooth, glacier-polished granite. It's all friction.",
		],
		"pitches": [
			{"name": "Cabin Row Friction", "style": "slab", "bolts": "line", "deco": ["lichen", "streaks"], "beta": "Bolted friction. Press your soles flat and trust them."},
			{"name": "The Bulge", "style": "slab", "bolts": "line", "crux": 8, "crux_name": "The bulge", "deco": ["streaks", "manzanita"], "beta": "Chalk up before the bulge, then smear through."},
		],
	},
	"swan_slab": {
		"food": 0,
		"place": "Swan Slab, behind Camp 4",
		"rock": "polished",
		"ground": "camp4",
		"finish": "anchor",
		"weather": "valley",
		"sun": [9, 17],
		"belayer": "dick_leonard",
		"view": [
			{"k": "glacier_point", "x": 410, "s": 1.3, "l": 0},
			{"k": "sentinel_rock", "x": 340, "s": 1.0, "l": 1},
			{"k": "cathedral_rocks", "x": 255, "s": 1.0, "l": 1},
			{"k": "sierra_crest", "x": 300, "s": 1.0, "l": 2},
		],
		"facts": [
			"Camp 4, just below, is on the National Register of Historic Places.",
			"The Sierra Club's Rock Climbing Section began teaching roped climbing in 1932.",
			"A top rope means a fall only ever drops you to the rope. It's how everyone learns.",
		],
		"pitches": [
			{"name": "Swan Slab", "style": "slab", "crux": 4, "crux_name": "The polished wave", "deco": ["streaks", "moss"], "beta": "A safe place to learn. Stop the meter in the green on the polished wave."},
		],
	},
	"glacier_point_apron": {
		"food": 30,
		"place": "Glacier Point Apron, above Curry Village",
		"rock": "apron",
		"ground": "curry",
		"finish": "rim",
		"weather": "valley",
		"sun": [12, 18],
		"belayer": "jules_eichorn",
		"view": [
			{"k": "half_dome", "x": 405, "s": 1.5, "l": 0},
			{"k": "liberty_cap", "x": 455, "s": 0.8, "l": 1},
			{"k": "north_dome", "x": 285, "s": 1.1, "l": 1},
			{"k": "royal_arches", "x": 350, "s": 1.0, "l": 1},
			{"k": "washington_column", "x": 330, "s": 0.9, "l": 2},
		],
		"facts": [
			"Half Dome rises nearly 4,800 feet above the Valley floor.",
			"The Four Mile Trail has linked Glacier Point to the Valley since 1872.",
			"The Apron's smooth granite was polished by glaciers.",
		],
		"pitches": [
			{"name": "The Grack", "style": "flake", "cracks": 0.55, "deco": ["flake", "manzanita"], "beta": "A long flake crack. Cams love it: place them often."},
			{"name": "Apron Friction", "style": "slab", "cracks": 0.2, "crux": 6, "crux_name": "Thin smears", "deco": ["streaks", "lichen"], "beta": "Blank for a stretch. Pick your cracks and rest between them."},
			{"name": "To the Rim", "style": "crack", "cracks": 0.35, "rest": [4], "deco": ["manzanita", "flowers"], "beta": "Crack and ledge up to the rail. Tourists will wave."},
		],
	},
	"nutcracker": {
		"food": 60,
		"place": "Manure Pile Buttress, west of Camp 4",
		"rock": "golden",
		"ground": "valley_forest",
		"finish": "tree_ledge",
		"weather": "valley",
		"sun": [9, 17],
		"belayer": "royal_robbins",
		"view": [
			{"k": "glacier_point", "x": 425, "s": 1.35, "l": 0},
			{"k": "sentinel_rock", "x": 340, "s": 1.0, "l": 1},
			{"k": "half_dome", "x": 470, "s": 0.7, "l": 0},
			{"k": "cathedral_rocks", "x": 260, "s": 0.9, "l": 2},
			{"k": "sierra_crest", "x": 300, "s": 1.0, "l": 2},
		],
		"facts": [
			"Royal and Liz Robbins climbed it in 1967, protecting it only with nuts.",
			"It's one of the Valley's most popular climbs: in summer there is often a queue.",
			"Clean climbing leaves no marks: whatever you place, you take back out.",
		],
		"pitches": [
			{"name": "Flakes to the Tree", "style": "crack", "cracks": 0.4, "deco": ["flake", "tree"], "beta": "Broken flakes up to a tree belay."},
			{"name": "The Finger Crack", "style": "crack", "cracks": 0.55, "deco": ["lichen"], "beta": "A thin crack that takes cams all the way."},
			{"name": "Hand-Crack Corner", "style": "crack", "cracks": 0.5, "rest": [5], "crux_default": "layback", "deco": ["streaks"], "beta": "A corner crack. Jam and layback."},
			{"name": "The Traverse", "style": "crack", "cracks": 0.4, "deco": ["manzanita"], "beta": "Move left and keep your feet high."},
			{"name": "The Mantel", "style": "crack", "cracks": 0.4, "crux": 6, "crux_kind": "mash", "crux_name": "The mantel", "deco": ["flake"], "beta": "Press down on the shelf, then stand up: tap Up quickly."},
		],
	},
	"higher_cathedral_spire": {
		"food": 60,
		"place": "Higher Cathedral Spire, Cathedral Rocks",
		"rock": "orange",
		"ground": "bridalveil_talus",
		"finish": "spire_top",
		"weather": "valley",
		"sun": [12, 16],
		"belayer": "jules_eichorn",
		"descent": "rappel",
		"view": [
			{"k": "el_capitan", "x": 395, "s": 1.5, "l": 0},
			{"k": "three_brothers", "x": 320, "s": 1.0, "l": 1},
			{"k": "half_dome", "x": 470, "s": 0.55, "l": 0},
			{"k": "sierra_crest", "x": 250, "s": 1.0, "l": 2},
		],
		"facts": [
			"In April 1934 three Sierra Club climbers made the first ascent, hauling a rack of pitons.",
			"It was the Sierra's first big climb to use aid: pitons, and ropes to hang from.",
			"A famous Dulfersitz rappel brought them down to well-wishers on the ground.",
		],
		"pitches": [
			{"name": "First Base", "style": "crack", "cracks": 0.4, "pins": [4], "deco": ["tree", "lichen"], "beta": "A corner crack to a tree. Their old pitons are still in the rock: clip them."},
			{"name": "The Bulge", "style": "crack", "cracks": 0.35, "pins": [3, 6], "crux": 5, "crux_name": "5.9 bulge", "deco": ["lichen"], "beta": "Two ways to the next tree, both 5.9. The old pitons save cams."},
			{"name": "Tree Belay", "style": "crack", "cracks": 0.4, "pins": [5], "deco": ["tree"], "beta": "Steady cracks between trees."},
			{"name": "The Bathtub", "style": "crack", "cracks": 0.4, "rest": [4], "pins": [2], "deco": ["streaks"], "beta": "A deep scoop in the granite: rest here before the top."},
			{"name": "Friction and Crack", "style": "slab", "cracks": 0.3, "deco": ["streaks"], "beta": "A slabby stretch with just enough cracks."},
			{"name": "Summit Pinnacle", "style": "crack", "cracks": 0.35, "pins": [4], "deco": ["lichen"], "beta": "A few last moves to the summit. Then rappel."},
		],
	},
	"steck_salathe": {
		"food": 150,
		"place": "Sentinel Rock, above the Four Mile Trail",
		"rock": "dark",
		"ground": "valley_forest",
		"finish": "chimney_top",
		"weather": "valley",
		"sun": [0, 0],
		"belayer": "john_salathe",
		"descent": "rappel",
		"view": [
			{"k": "yosemite_falls", "x": 355, "s": 1.3, "l": 0},
			{"k": "half_dome", "x": 445, "s": 0.9, "l": 0},
			{"k": "three_brothers", "x": 285, "s": 1.0, "l": 1},
			{"k": "north_dome", "x": 400, "s": 0.9, "l": 1},
			{"k": "sierra_crest", "x": 260, "s": 1.0, "l": 2},
		],
		"facts": [
			"In 1950, Allen Steck and John Salathé climbed it over several days, rationing their water.",
			"Salathé forged his hard steel pitons from old Model A axles.",
			"The Wilson Overhang and the Narrows are the route's famous cruxes.",
		],
		"pitches": [
			{"name": "Flake System", "style": "crack", "cracks": 0.45, "pins": [5], "deco": ["flake", "tree"], "beta": "Start up big flakes."},
			{"name": "Chockstone Chimney", "style": "chimney", "cols": [1, 2, 3], "cracks": 0.5, "deco": ["chimney"], "beta": "Chimneying: alternate Left and Right, back and feet."},
			{"name": "Wilson Overhang", "style": "crack", "cracks": 0.5, "crux": 5, "crux_name": "Wilson Overhang", "pins": [3], "deco": ["streaks"], "beta": "A wide crack steepens into an overhang that pushes you out."},
			{"name": "Flake Traverse", "style": "crack", "cracks": 0.4, "rest": [4], "deco": ["flake"], "beta": "A traverse on flakes. Rest at the stance."},
			{"name": "Wide Cracks", "style": "crack", "cracks": 0.55, "pins": [2, 6], "deco": ["lichen"], "beta": "Wide cracks eat your rack. Use the fixed pins."},
			{"name": "The Narrows", "style": "chimney", "cols": [1, 2, 3], "cracks": 0.4, "crux": 5, "crux_kind": "rhythm", "crux_name": "The Narrows", "deco": ["chimney"], "beta": "Squeeze up the narrow chimney: alternate Left and Right to the beat."},
			{"name": "Summit Chimney", "style": "chimney", "cols": [1, 2, 3], "cracks": 0.4, "deco": ["chimney"], "beta": "A last chimney to the summit."},
		],
	},
	"astroman": {
		"food": 180,
		"place": "Washington Column, east face",
		"rock": "pale",
		"ground": "valley_forest",
		"finish": "column_top",
		"weather": "valley",
		"sun": [7, 12],
		"belayer": "beverly_johnson",
		"descent": "rappel",
		"view": [
			{"k": "half_dome", "x": 395, "s": 1.7, "l": 0},
			{"k": "basket_dome", "x": 462, "s": 0.8, "l": 1},
			{"k": "north_dome", "x": 280, "s": 1.0, "l": 1},
			{"k": "clouds_rest", "x": 340, "s": 0.9, "l": 0},
			{"k": "sierra_crest", "x": 300, "s": 1.0, "l": 2},
		],
		"facts": [
			"Its first free ascent in 1975 made it one of the Valley's hardest long free climbs.",
			"The Harding Slot is a body-width flue where you can't even turn your head.",
			"The Boulder Problem and the Enduro Corner are two of the Valley's famous pitches.",
		],
		"pitches": [
			{"name": "Fingertip Start", "style": "crack", "cracks": 0.45, "pins": [4], "deco": ["lichen"], "beta": "Thin cracks from the start. Chalk up."},
			{"name": "The Boulder Problem", "style": "crack", "cracks": 0.4, "crux": 5, "crux_name": "Boulder Problem", "deco": ["streaks"], "beta": "A short, hard traverse into a fingertip crack. Small pieces."},
			{"name": "Enduro Corner", "style": "crack", "cracks": 0.55, "pins": [6], "crux_default": "layback", "deco": ["corner"], "beta": "A long, sustained corner. Layback it: pull just hard enough, and step."},
			{"name": "Changing Corners", "style": "crack", "cracks": 0.45, "crux": 6, "crux_name": "Changing corners", "deco": ["corner"], "beta": "Switch from one wall of the corner to the other on thin holds."},
			{"name": "The Sidewalk", "style": "slab", "cracks": 0.3, "rest": [3, 6], "deco": ["streaks"], "beta": "A ramp of easier ground. Eat and shake out."},
			{
				"name": "Harding Slot", "style": "chimney", "cols": [1, 2, 3], "cracks": 0.35, "deco": ["chimney"],
				"beta": "Chicken wing up the flare and lunge into the slot. Then don't stop: alternate Left and Right.",
				# The flare below the slot is offwidth: lock an arm in it bent
				# like a chicken wing, sink onto it, and lunge for the slot.
				"crux": 6, "crux_kind": "rhythm", "crux_name": "Harding Slot",
				"crux_points": [
					{"row": 3, "kind": "dyno", "name": "Chicken wing dyno"},
					{"row": 6, "kind": "rhythm", "name": "Harding Slot"},
				],
			},
			{"name": "The Headwall", "style": "crack", "cracks": 0.45, "pins": [3, 7], "deco": ["lichen"], "beta": "Steep to the very top."},
		],
	},
	"separate_reality": {
		"food": 30,
		"place": "Mist Wall, west end of the Valley",
		"rock": "roof",
		"ground": "mist_wall",
		"finish": "roof_lip",
		"weather": "valley",
		"sun": [10, 15],
		"belayer": "royal_robbins",
		"view": [
			{"k": "el_capitan", "x": 360, "s": 1.7, "l": 0},
			{"k": "three_brothers", "x": 290, "s": 1.0, "l": 1},
			{"k": "sierra_crest", "x": 440, "s": 1.0, "l": 2},
		],
		"facts": [
			"Ron Kauk made the first free ascent in 1978.",
			"The roof crack is about 20 feet long, high above the river canyon.",
			"In 1986 Wolfgang Güllich free-soloed it, a first.",
		],
		"pitches": [
			{"name": "The Roof", "style": "roof", "rows": 9, "cracks": 0.9, "crux": 7, "crux_name": "The lip", "deco": ["roof"], "beta": "Hang under the roof and jam out. Don't look down until you've turned the lip."},
		],
	},
	"midnight_lightning": {
		"food": 30,
		"place": "Columbia Boulder, Camp 4",
		"rock": "columbia",
		"ground": "camp4",
		"finish": "boulder_top",
		"weather": "valley",
		"sun": [11, 14],
		"belayer": "chongo",
		"view": [
			{"k": "sentinel_rock", "x": 360, "s": 1.4, "l": 0},
			{"k": "cathedral_rocks", "x": 250, "s": 1.0, "l": 1},
			{"k": "sierra_crest", "x": 320, "s": 1.0, "l": 2},
		],
		"facts": [
			"Ron Kauk made the first ascent in May 1978, after he and John Bachar fell off the mantel again and again.",
			"John \"Yabo\" Yablonski spotted the line; Kauk and Bachar doubted it would go. Bachar did the second ascent.",
			"It was the first V8 in North America, and nobody repeated it for five years.",
			"Lynn Hill made the first female ascent in 1998.",
			"In 2013 someone scrubbed off the chalk bolt. Climbers redrew it within days.",
		],
		"pitches": [
			{
				"name": "The overhanging face", "style": "crack", "deco": ["streaks", "lightning_bolt"],
				"beta": "No rope. Three hard moves: the bolt hold, the swing, and the mantel. Miss one and you're on the pad.",
				# The line up the overhanging face. Costs are before shoes; the
				# start holds are polished from every climber in Camp 4 pawing
				# them, the ledge is the one good hold, and the top is the
				# mantel over the lip, almost 16 feet up.
				"problem": [
					{1: {"grip": "crimp", "cost": 11}, 2: {"grip": "edge", "cost": 9, "name": "Polished start"}, 3: {"grip": "jug", "cost": 8}},
					{1: {"grip": "edge", "cost": 10}, 2: {"grip": "crimp", "cost": 10, "name": "Sidepull"}, 3: {"grip": "crimp", "cost": 13}, 4: {"grip": "edge", "cost": 11}},
					{2: {"grip": "edge", "cost": 10, "name": "Lightning bolt hold"}, 3: {"grip": "crimp", "cost": 13}, 4: {"grip": "crimp", "cost": 13}},
					{1: {"grip": "jug", "cost": 8, "name": "The ledge"}, 2: {"grip": "crimp", "cost": 11}, 3: {"grip": "edge", "cost": 12}, 4: {"grip": "edge", "cost": 12}},
					{0: {"grip": "crimp", "cost": 14}, 2: {"grip": "crimp", "cost": 12, "name": "Fingertip hold"}},
					{1: {"grip": "edge", "cost": 11}, 2: {"grip": "edge", "cost": 11}, 3: {"grip": "crimp", "cost": 12}},
					{1: {"grip": "edge", "cost": 11, "name": "The lip"}, 2: {"grip": "edge", "cost": 11, "name": "The lip"}},
				],
				"crux_points": [
					{"row": 3, "kind": "timing", "name": "The lightning bolt", "extra": 4},
					{"row": 5, "kind": "timing", "name": "The swing", "extra": 9, "narrow": 0.03},
					{"row": 7, "kind": "mash", "name": "The mantel", "extra": 6, "need": 13},
				],
			},
		],
	},
	"the_nose": {
		"food": 300,
		"place": "The Nose of El Capitan",
		"rock": "elcap",
		"ground": "el_cap_meadow",
		"finish": "el_cap_top",
		"weather": "valley",
		"sun": [10, 18],
		"belayer": "warren_harding",
		"descent": "walk",
		"view": [
			{"k": "cathedral_rocks", "x": 345, "s": 1.5, "l": 0},
			{"k": "bridalveil", "x": 380, "s": 1.0, "l": 0},
			{"k": "half_dome", "x": 458, "s": 0.55, "l": 0},
			{"k": "sierra_crest", "x": 260, "s": 1.0, "l": 2},
		],
		"facts": [
			"Warren Harding's team took 47 days over 16 months, in 1957 and 1958.",
			"The first free ascent came in 1993.",
			"Everyone goes by the Great Roof and the Changing Corners; both are famous cruxes.",
		],
		"pitches": [
			{"name": "Sickle Ledge", "style": "crack", "cracks": 0.5, "fixed": [1, 2, 3, 4, 5, 6], "rest": [8], "deco": ["tree"], "beta": "Fixed lines lead up to Sickle Ledge: hold Shift to jug them."},
			{"name": "Stoveleg Cracks", "style": "crack", "cracks": 0.55, "fixed": [2, 3, 4], "pins": [5], "deco": ["lichen"], "beta": "Thin cracks. Fixed lines help on the lower half."},
			{"name": "El Cap Tower", "style": "crack", "cracks": 0.5, "rest": [7], "bivy": "ledge", "deco": ["tree"], "beta": "A big ledge. A good place to eat and sleep."},
			{"name": "Texas and Boot Flakes", "style": "flake", "cracks": 0.6, "pins": [3], "deco": ["flake"], "beta": "Big flakes, then a crack in the boot. Layback the flakes: pull just hard enough, and step."},
			{"name": "The King Swing", "style": "crack", "cracks": 0.45, "crux": 5, "crux_kind": "swing", "crux_name": "King Swing", "deco": ["streaks"], "beta": "Lowered out on the rope: run with the swing (Left, Right) to build it, then grab the crack at the top of a swing."},
			{"name": "Camp IV", "style": "crack", "cracks": 0.5, "rest": [3], "deco": ["tree"], "beta": "Eagle Ledge and Camp IV: a big ledge, and a good rest."},
			{"name": "The Great Roof", "style": "roof", "cols": [0, 1, 2, 3, 4], "cracks": 0.85, "crux": 6, "crux_name": "Great Roof", "hard_aid": true, "bivy": "hanging", "deco": ["roof"], "beta": "A huge roof. Hold Shift to aid a hard move with your aiders."},
			{"name": "Pancake Flake", "style": "flake", "cracks": 0.55, "rest": [5], "pins": [3], "deco": ["flake"], "beta": "A huge flake to layback. Then it's mostly climbing."},
			{"name": "Changing Corners", "style": "crack", "cracks": 0.5, "crux": 5, "crux_name": "Changing Corners", "hard_aid": true, "deco": ["corner"], "beta": "Switch corner walls on tiny holds. Then it's only the headwall."},
		],
	},
	"royal_arches": {
		"food": 90,
		"place": "Royal Arches, behind the Ahwahnee",
		"rock": "arches",
		"ground": "ahwahnee",
		"finish": "arches_top",
		"weather": "valley",
		"sun": [9, 17],
		"belayer": "bestor_robinson",
		"descent": "rappel",
		"view": [
			{"k": "glacier_point", "x": 345, "s": 1.5, "l": 0},
			{"k": "half_dome", "x": 440, "s": 1.3, "l": 0},
			{"k": "washington_column", "x": 280, "s": 1.0, "l": 1},
			{"k": "sierra_crest", "x": 390, "s": 1.0, "l": 2},
		],
		"facts": [
			"The first ascent was in 1936.",
			"Climbers typically descend a long series of bolted rappels.",
			"The Ahwahnee below was built in 1927 as a grand lodge.",
		],
		"pitches": [
			{"name": "The Dihedral", "style": "crack", "cracks": 0.5, "pins": [5], "deco": ["corner"], "beta": "A big corner climbs the first stretch."},
			{"name": "Arch Cracks", "style": "crack", "cracks": 0.45, "deco": ["lichen"], "beta": "Cracks up the arch face."},
			{"name": "Rotten Chimney", "style": "chimney", "cols": [1, 2, 3], "cracks": 0.4, "rest": [6], "deco": ["chimney"], "beta": "A loose chimney. Alternate Left and Right."},
			{"name": "The Pendulum", "style": "crack", "cracks": 0.4, "crux": 5, "crux_kind": "swing", "crux_name": "Pendulum", "fixed": [4, 5, 6], "deco": ["streaks"], "beta": "Swing across on the rope: run with the swing, then grab the crack at its top."},
			{"name": "Upper Arches", "style": "crack", "cracks": 0.4, "rest": [4], "deco": ["manzanita"], "beta": "More cracks and ledges to the top."},
			{"name": "The Friction Traverse", "style": "slab", "bolts": "line", "bolt_gap": 2, "crux": 6, "crux_name": "Friction traverse", "deco": ["streaks"], "beta": "A long slab traverse. Clip the bolts and don't rush."},
		],
	},
	"snake_dike": {
		"food": 60,
		"place": "Half Dome, southwest face",
		"rock": "dome",
		"ground": "half_dome_forest",
		"finish": "dome_top",
		"weather": "valley",
		"sun": [11, 18],
		"belayer": "george_anderson",
		"descent": "cables",
		"view": [
			{"k": "liberty_cap", "x": 385, "s": 1.3, "l": 0},
			{"k": "mt_broderick", "x": 330, "s": 1.0, "l": 1},
			{"k": "nevada_fall", "x": 350, "s": 1.0, "l": 1},
			{"k": "clouds_rest", "x": 455, "s": 1.3, "l": 0},
			{"k": "sierra_crest", "x": 260, "s": 1.0, "l": 2},
		],
		"facts": [
			"First climbed in 1965; it was later bolted at the first party's request.",
			"Half Dome is a granodiorite monolith 8,839 feet above the sea.",
			"Climbers walk down the cables on the dome's back side.",
		],
		"pitches": [
			{"name": "Slab Start", "style": "slab", "bolts": "line", "bolt_gap": 3, "deco": ["lichen"], "beta": "Friction slabs to reach the dike."},
			{"name": "The Dike Begins", "style": "dike", "bolts": "line", "bolt_gap": 3, "deco": ["dike"], "beta": "Stay on the dike: it's the easy way."},
			{"name": "The First Runout", "style": "dike", "bolts": "line", "bolt_gap": 3, "crux": 6, "crux_name": "Runout", "deco": ["dike"], "beta": "Bolts are far apart. Clip every one."},
			{"name": "The Long Runout", "style": "dike", "bolts": "line", "bolt_gap": 3, "rest": [4], "deco": ["dike"], "beta": "Pitch after pitch of dike. Don't hurry."},
			{"name": "Ramp to the Gully", "style": "slab", "bolts": "line", "bolt_gap": 3, "deco": ["streaks"], "beta": "Easier ground to the gully."},
		],
	},
	"cathedral_peak": {
		"food": 30,
		"place": "Cathedral Peak, Tuolumne Meadows",
		"rock": "knobby",
		"ground": "tuolumne",
		"finish": "peak_summit",
		"weather": "alpine",
		"sun": [8, 15],
		"belayer": "john_muir",
		"descent": "walk",
		# As they stand from the summit, east round to south: Unicorn Peak,
		# the Cockscomb with Matthes Crest beyond it, the Echo Peaks nearest.
		"view": [
			{"k": "matthes_crest", "x": 385, "s": 1.0, "l": 0},
			{"k": "unicorn_peak", "x": 255, "s": 1.0, "l": 0},
			{"k": "cockscomb", "x": 335, "s": 1.2, "l": 0},
			{"k": "echo_peaks", "x": 450, "s": 1.0, "l": 1},
			{"k": "sierra_crest", "x": 300, "s": 1.0, "l": 2},
		],
		"facts": [
			"John Muir climbed Cathedral Peak in 1869 and called it a temple.",
			"Its summit stands about 10,900 feet above the sea.",
			"Afternoon thunderstorms build over the high country: climb early.",
		],
		"pitches": [
			{"name": "Approach Slabs", "style": "knobs", "cracks": 0.15, "deco": ["lichen", "krummholz"], "beta": "Low-angle slabs with big knobs."},
			{"name": "Lower Buttress", "style": "knobs", "cracks": 0.2, "deco": ["krummholz"], "beta": "Knobby granite: easy and fun."},
			{"name": "The Chimney", "style": "knobs", "cracks": 0.3, "crux": 5, "crux_name": "Chimney", "rest": [3], "deco": ["lichen"], "beta": "A short chimney: the buttress's one bottleneck."},
			{"name": "Upper Knobs", "style": "knobs", "cracks": 0.2, "deco": ["lichen"], "beta": "More knobs. The view starts to open up."},
			{"name": "Summit Block", "style": "knobs", "cracks": 0.2, "deco": ["summit"], "beta": "A tiny summit, as big as a kitchen table. Hold on."},
		],
	},
	"lyell_glacier": {
		"food": 60,
		"place": "Lyell Glacier, Mount Lyell",
		"rock": "ice",
		"ground": "moraine",
		"finish": "glacier_ridge",
		"weather": "alpine",
		"sun": [10, 15],
		"belayer": "john_muir",
		"descent": "walk",
		# The Lyell group from Lyell Canyon: Donohue Pass to the east, Lyell,
		# and Maclure just west of it and a little nearer.
		"view": [
			{"k": "mt_lyell", "x": 350, "s": 1.6, "l": 0},
			{"k": "mt_maclure", "x": 455, "s": 1.2, "l": 0},
			{"k": "donohue_pass", "x": 200, "s": 1.0, "l": 1},
			{"k": "sierra_crest", "x": 270, "s": 1.0, "l": 2},
		],
		"facts": [
			"At 13,114 feet, Mount Lyell is Yosemite's highest peak.",
			"In 1872 Muir drove stakes into the neighboring Maclure Glacier to prove glaciers move.",
			"The Lyell Glacier has shrunk dramatically since Muir's day.",
		],
		"pitches": [
			{"name": "Moraine and Snowfield", "style": "snow", "deco": ["moraine"], "beta": "Easy snow. Kick steps with your crampons."},
			{"name": "Sun Cups", "style": "snow", "deco": ["suncups"], "beta": "Bumpy snow. In the afternoon it turns to slush."},
			{"name": "The Crevasse Field", "style": "ice", "crux": 5, "crux_name": "Crevasse bridge", "deco": ["crevasse"], "beta": "Blue ice and crevasses. Mind the gaps and swing your axe."},
			{"name": "The Bergschrund", "style": "ice", "crux": 4, "crux_name": "The bergschrund", "deco": ["crevasse"], "beta": "The gap between glacier and rock. Step across."},
		],
	},
}


static func get_profile(route_id: String) -> Dictionary:
	return PROFILES.get(route_id, {})


## The spec for pitch [param index] of [param route_id], with defaults filled.
static func pitch_spec(route: RouteData, index: int) -> Dictionary:
	var profile: Dictionary = PROFILES.get(route.id, {})
	var list: Array = profile.get("pitches", [])
	var spec: Dictionary = (list[index] if index < list.size() else {}).duplicate(true)
	var default_style := "slab" if route.protection == "bolts" else "crack"
	spec["style"] = spec.get("style", default_style)
	spec["rows"] = int(spec.get("rows", route.moves_per_pitch))
	if spec.has("problem"):
		spec.rows = spec.problem.size() + 1
	if route.protection == "bolts" and not spec.has("bolts"):
		spec["bolts"] = "line"
	spec["diff"] = route.pitches[mini(index, route.pitches.size() - 1)]
	spec["name"] = spec.get("name", "Pitch %d" % (index + 1))
	spec["cruxes"] = _crux_rows(spec)
	return spec


## The rows of a pitch's crux points, lowest first: the authored one, plus as
## many more as its grade asks for, spread out and kept off the stances and
## the fixed ropes.
static func _crux_rows(spec: Dictionary) -> Array[int]:
	var rows: Array[int] = []
	var top := int(spec.rows)
	if spec.has("crux_points"):
		# A boulder problem names every hard move itself.
		for point: Dictionary in spec.crux_points:
			rows.append(int(point.row))
		rows.sort()
		return rows
	var authored := int(spec.get("crux", 0))
	if authored > 0 and authored < top:
		rows.append(authored)
	var want: int = CRUXES_BY_DIFF[clampi(int(spec.diff), 1, CRUXES_BY_DIFF.size()) - 1]
	var open: Array[int] = []
	for r in range(CRUX_FIRST, top):
		if not (r in spec.get("rest", []) or r in spec.get("fixed", [])):
			open.append(r)
	if rows.is_empty() and want > 0 and not open.is_empty():
		# With no authored crux, the first one sits a little above halfway.
		var mid := roundi(top * 0.6)
		var best: int = open[0]
		for r in open:
			if absi(r - mid) < absi(best - mid):
				best = r
		rows.append(best)
	while rows.size() < want:
		# The open row farthest from the crux points so far.
		var pick := 0
		var pick_gap := CRUX_GAP - 1
		for r in open:
			var gap := top
			for other in rows:
				gap = mini(gap, absi(r - other))
			if gap > pick_gap:
				pick = r
				pick_gap = gap
		if pick == 0:
			break
		rows.append(pick)
	rows.sort()
	return rows


## What the crux at [param row] of a pitch is called, and how it's played.
static func crux_at(spec: Dictionary, row: int) -> Dictionary:
	for point: Dictionary in spec.get("crux_points", []):
		if int(point.row) == row:
			return point
	if row == int(spec.get("crux", 0)):
		return {"kind": spec.get("crux_kind", "timing"), "name": spec.get("crux_name", "The crux")}
	var style: String = spec.get("style", "crack")
	var kind: String = spec.get("crux_default", "layback" if style == "flake" else "timing")
	if kind == "layback":
		return {"kind": kind, "name": "The layback"}
	var names: Array = CRUX_NAMES.get(style, ["The crux"])
	# Which added crux point this is on the pitch, so each gets its own name.
	var nth := 0
	for r: int in spec.get("cruxes", []):
		if r < row and r != int(spec.get("crux", 0)):
			nth += 1
	return {"kind": kind, "name": names[(nth + int(spec.get("diff", 0))) % names.size()]}


## Every crux point on [param route].
static func crux_count(route: RouteData) -> int:
	var n := 0
	for i in route.pitches.size():
		n += pitch_spec(route, i).cruxes.size()
	return n


## Food energy worth bringing: what the climbing takes, and a spare snack or
## two for the crux moves you miss.
static func recommended_food(route: RouteData) -> int:
	var food := int(get_profile(route.id).get("food", 0))
	return food + ceili(crux_count(route) / float(CRUXES_PER_SNACK)) * SNACK_ENERGY


## Whose rope it is on [param route] by the story, whether or not they've
## passed away since.
static func partner_id(route: RouteData) -> String:
	return get_profile(route.id).get("belayer", "")


## Who belays you on [param route] now: its partner, or Wren once they've
## passed away (Memorials).
static func belayer_id(route: RouteData) -> String:
	var id := partner_id(route)
	return STAND_IN if Memorials.is_gone(id) else id


static func belayer_look(route: RouteData) -> Dictionary:
	var id := belayer_id(route)
	var look: Dictionary = BELAYERS.get(id, {"name": "", "skin": "e0ac7e", "hair": "5a3a22", "hat": "", "top": "8a4a6a", "bottom": "4a4a58"}).duplicate()
	look["id"] = id
	return look


static func banter(route: RouteData, event: String) -> String:
	var id := belayer_id(route)
	return BANTER.get(id, {}).get(event, "")
