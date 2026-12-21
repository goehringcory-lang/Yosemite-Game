extends Node
## Your field log (autoload "FieldLog"): the birds, butterflies and other
## animals and fish you've seen, heard or caught, as in Alba or Animal Crossing's critterpedia.
## It sits in the Journal beside the friends and the tick list.
##
## You log a bird, a squirrel or a butterfly by walking (not running) up
## close enough to get a good look before it's off (Critters calls spot()).
## A peregrine falcon (Falcons) you log by watching one over the big walls
## for a moment, or from a climb (ClimbMinigame); a great gray owl (Owls) or
## a bobcat (Bobcats), rare as they are, by getting a look as it passes; a
## coyote (Coyotes) by seeing one mousing, or by its howl after dark. Some animals
## you only hear: stand still a few seconds outdoors and listen, by day for a
## mountain chickadee or at night for a great horned owl, the same calls the
## ambience plays. A mule deer (Deer) or a black bear (Bears) you log by
## getting a look at one as it wanders by, a bear also by its tracks after a
## night out, and fish by
## catching them on a fly rod (Fishing).

signal changed
## Sent the first time you log [param id].
signal logged(id: String)

## Seconds of standing still outdoors before you hear something.
const LISTEN_SECONDS := 4.0

## Every animal in the log: its group ("bird", "mammal", "butterfly" or
## "fish"), its name, Latin name, how you come by it ("seen",
## "heard", "tracks" or "caught", on a fly rod: see Fishing), the seasons (GameClock.Season) it's about, where and
## when to look, and a line of natural history. The ids of the seen ones are
## Critters' kinds; the butterflies are "butterfly_<column on the sheet>".
const ANIMALS := [
	{"id": "stellers_jay", "group": "bird", "name": "Steller's Jay", "latin": "Cyanocitta stelleri", "how": "seen", "seasons": [0, 1, 2, 3],
		"hint": "Open ground by day, all year.",
		"note": "A loud, crested blue jay of the conifer forest. It can mimic a red-tailed hawk well enough to scatter the other birds from a picnic table."},
	{"id": "junco", "group": "bird", "name": "Dark-eyed Junco", "latin": "Junco hyemalis", "how": "seen", "seasons": [0, 1, 2, 3],
		"hint": "Open ground by day, all year.",
		"note": "Flashes white tail feathers as it flies. The Sierra's are the Oregon form, with a black hood. Juncos nest on the Valley floor and all the way up to timberline."},
	{"id": "robin", "group": "bird", "name": "American Robin", "latin": "Turdus migratorius", "how": "seen", "seasons": [0, 1, 2],
		"hint": "Lawns and meadows by day, from spring to fall.",
		"note": "Runs, stops and cocks its head over the meadow, watching for worms. Robins nest as high as the timberline here."},
	{"id": "quail", "group": "bird", "name": "California Quail", "latin": "Callipepla californica", "how": "seen", "seasons": [0, 1, 2, 3],
		"hint": "Little coveys in the brush down the canyon, at El Portal and Hetch Hetchy, all year. A few reach the Valley.",
		"note": "California's state bird, with a black topknot that nods as it walks. A covey keeps in touch with soft calls and bursts up together."},
	{"id": "butterfly_0", "group": "butterfly", "name": "Western Tiger Swallowtail", "latin": "Papilio rutulus", "how": "seen", "seasons": [0, 1],
		"hint": "Drifting over on fair spring and summer days.",
		"note": "A big yellow butterfly striped in black. Males gather on damp sand by streams to sip salts."},
	{"id": "butterfly_1", "group": "butterfly", "name": "California Sister", "latin": "Adelpha californica", "how": "seen", "seasons": [0, 1, 2],
		"hint": "Drifting over on fair spring and summer days.",
		"note": "Black wings with an orange patch at each tip, said to look like a nun's habit. Its caterpillars feed on oaks."},
	{"id": "butterfly_2", "group": "butterfly", "name": "Lorquin's Admiral", "latin": "Limenitis lorquini", "how": "seen", "seasons": [0, 1],
		"hint": "Drifting over on fair spring and summer days.",
		"note": "Like the California Sister, but its orange runs right out to the wingtip edge. It guards a perch and chases off birds much bigger than itself. Its caterpillars eat willow, cottonwood and chokecherry."},
	{"id": "butterfly_3", "group": "butterfly", "name": "Cabbage White", "latin": "Pieris rapae", "how": "seen", "seasons": [0, 1, 2],
		"hint": "Drifting over on fair spring and summer days.",
		"note": "Not from here at all: it came from Europe in the 1860s and spread across the continent on garden cabbages."},
	{"id": "butterfly_4", "group": "butterfly", "name": "California Tortoiseshell", "latin": "Nymphalis californica", "how": "seen", "seasons": [1, 2],
		"hint": "Above the Valley in summer and fall, some years in great numbers.",
		"note": "Ragged orange wings with a dark border; shut, they look like a scrap of bark. In outbreak years thousands stream over the high passes."},
	{"id": "butterfly_5", "group": "butterfly", "name": "Mourning Cloak", "latin": "Nymphalis antiopa", "how": "seen", "seasons": [0, 1, 2],
		"hint": "Along creeks and forest edges from the first warm days of spring.",
		"note": "Maroon wings edged in cream, with a row of blue spots. It winters as an adult under bark, so it's out before any flower."},
	{"id": "butterfly_6", "group": "butterfly", "name": "Behr's Sulphur", "latin": "Colias behrii", "how": "seen", "seasons": [1],
		"hint": "In the high meadows around Tuolumne and the passes, in midsummer.",
		"note": "A small greenish sulphur found only in California's high Sierra. Its caterpillars feed on dwarf bilberry."},
	{"id": "butterfly_7", "group": "butterfly", "name": "Sierra Nevada Parnassian", "latin": "Parnassius behrii", "how": "seen", "seasons": [1],
		"hint": "On rocky ground near timberline, in midsummer.",
		"note": "Waxy white wings with red spots. Its caterpillars eat stonecrop, the fleshy little plant of the granite cracks."},
	{"id": "butterfly_8", "group": "butterfly", "name": "Boisduval's Blue", "latin": "Icaricia icarioides", "how": "seen", "seasons": [0, 1],
		"hint": "In meadows and by wet sand, wherever lupine grows.",
		"note": "A small blue whose caterpillars eat only lupine. Ants tend them for the sweet drops they give."},
	{"id": "common_merganser", "group": "bird", "name": "Common Merganser", "latin": "Mergus merganser", "how": "seen", "seasons": [0, 1, 2, 3],
		"hint": "On the Merced and its pools by day, all year.",
		"note": "A diving duck with a thin, toothed red bill for gripping fish. The drake is white with a dark green head; the hen is gray with a shaggy rusty crest."},
	{"id": "mallard", "group": "bird", "name": "Mallard", "latin": "Anas platyrhynchos", "how": "seen", "seasons": [0, 1, 2, 3],
		"hint": "On slow water by the Valley's meadows, at Mirror Lake and Wawona.",
		"note": "It doesn't dive. It tips tail-up and grazes the bottom. Please don't feed them: bread makes ducks sick and keeps them where the food is."},
	{"id": "great_blue_heron", "group": "bird", "name": "Great Blue Heron", "latin": "Ardea herodias", "how": "seen", "seasons": [0, 1, 2, 3],
		"hint": "Standing in the shallows along the meadows. Come slowly: it won't let you close.",
		"note": "Four feet tall with a six-foot spread of wing. It stands stone still, then stabs for a fish, a frog or a vole faster than you can follow."},
	{"id": "calliope_hummingbird", "group": "bird", "name": "Calliope Hummingbird", "latin": "Selasphorus calliope", "how": "seen", "seasons": [1],
		"hint": "At the meadow flowers in summer.",
		"note": "The smallest breeding bird in North America, about as heavy as a penny. It winters in Mexico and comes up the mountains as the flowers open."},
	{"id": "raccoon", "group": "mammal", "name": "Raccoon", "latin": "Procyon lotor", "how": "seen", "seasons": [0, 1, 2, 3],
		"hint": "After dark around the camps and lodges in the Valley and Wawona.",
		"note": "Its front paws feel out food as well as any hands, often at the water's edge. A raccoon that gets human food comes back for more, so lock it up."},
	{"id": "yellow_legged_frog", "group": "amphibian", "name": "Sierra Nevada Yellow-legged Frog", "latin": "Rana sierrae", "how": "seen", "seasons": [1, 2],
		"hint": "At the edges of the high lakes and wet meadows, on warm days.",
		"note": "Once nearly gone from the park, eaten by stocked trout and struck by a fungus. With fish removed from some lakes and frogs moved back, it is returning. It is endangered: look, don't touch."},
	{"id": "mountain_chickadee", "group": "bird", "name": "Mountain Chickadee", "latin": "Poecile gambeli", "how": "heard", "seasons": [0, 1, 2, 3],
		"hint": "Stand still outdoors by day and listen.",
		"note": "Sings a clear \"fee-bee-bee\" from the pines. A white eyebrow sets it apart from the chickadees of the lowlands."},
	{"id": "great_horned_owl", "group": "bird", "name": "Great Horned Owl", "latin": "Bubo virginianus", "how": "heard", "seasons": [0, 1, 2, 3],
		"hint": "Stand still outdoors after dark and listen.",
		"note": "Its deep \"hoo, hoo-hoo, hoo, hoo\" carries across the meadows at night, most of all in winter, when pairs court. It hunts anything from beetles to skunks."},
	{"id": "rainbow_trout", "group": "fish", "name": "Rainbow Trout", "latin": "Oncorhynchus mykiss", "how": "caught", "seasons": [0, 1, 2, 3],
		"hint": "Fish the Merced in the Valley, El Portal or Wawona. They hold in fast water, so try the rapids.",
		"note": "The Merced's own trout, with a rosy stripe down each side. In the Valley it's catch and release, so it goes back in the river."},
	{"id": "brown_trout", "group": "fish", "name": "Brown Trout", "latin": "Salmo trutta", "how": "caught", "seasons": [0, 1, 2, 3],
		"hint": "Fish the Merced in the Valley, El Portal or Wawona. The big ones lie deep in the holes.",
		"note": "Brought from Europe and stocked in California rivers from the 1890s. It's wary, and fights hard; you may keep it."},
	{"id": "sacramento_sucker", "group": "fish", "name": "Sacramento Sucker", "latin": "Catostomus occidentalis", "how": "caught", "seasons": [0, 1, 2],
		"hint": "Fish the deep, slow holes of the Merced or the South Fork, spring to fall.",
		"note": "A native fish that vacuums algae and insects off the river stones with its soft, downturned lips."},
	{"id": "brook_trout", "group": "fish", "name": "Brook Trout", "latin": "Salvelinus fontinalis", "how": "caught", "seasons": [0, 1, 2],
		"hint": "Fish the Tuolumne and the high-country creeks, spring to fall.",
		"note": "Not a trout at all but a char from the eastern states. Most high Sierra waters had no fish until people packed these up in cans."},
	{"id": "acorn_woodpecker", "group": "bird", "name": "Acorn Woodpecker", "latin": "Melanerpes formicivorus", "how": "seen", "seasons": [0, 1, 2, 3],
		"hint": "Under the Valley's oaks by day, all year.",
		"note": "A clown-faced woodpecker that lives in family groups. They drill a tree full of holes and wedge an acorn in each, a granary that can hold thousands."},
	{"id": "clarks_nutcracker", "group": "bird", "name": "Clark's Nutcracker", "latin": "Nucifraga columbiana", "how": "seen", "seasons": [0, 1, 2, 3],
		"hint": "Open ground in the high country by day: Tuolumne, Glacier Point, Half Dome, the passes.",
		"note": "A gray cousin of the crows, with black and white wings. It buries tens of thousands of whitebark pine seeds each fall and remembers thousands of caches months later, under the snow. The ones it misses become whitebark pines."},
	{"id": "peregrine_falcon", "group": "bird", "name": "Peregrine Falcon", "latin": "Falco peregrinus", "how": "seen", "seasons": [0, 1, 2, 3],
		"hint": "Look up under the big walls by day: El Capitan, the Cathedral Rocks, Glacier Point, Half Dome. Or watch for one from a long climb.",
		"note": "The fastest animal alive: it folds its wings and stoops on other birds at over 200 miles an hour. DDT all but wiped peregrines out of California by the 1970s; now pairs nest on the Valley's walls again, and climbers keep off routes near their nests in spring."},
	{"id": "great_gray_owl", "group": "bird", "name": "Great Gray Owl", "latin": "Strix nebulosa yosemitensis", "how": "seen", "seasons": [0, 1, 2, 3],
		"hint": "Hunting the meadows at Crane Flat, Wawona and along the Big Oak Flat Road, most at dawn and dusk.",
		"note": "The biggest owl in North America by length, with a face like a satellite dish. Only a couple of hundred live in California, nearly all in and around Yosemite. It hunts voles by ear, even under a foot of snow."},
	{"id": "western_gray_squirrel", "group": "mammal", "name": "Western Gray Squirrel", "latin": "Sciurus griseus", "how": "seen", "seasons": [0, 1, 2, 3],
		"hint": "Among the Valley's oaks and pines by day, all year.",
		"note": "A big silver-gray tree squirrel with a white belly and a plume of a tail. It buries acorns one at a time all fall, and the ones it forgets grow into oaks."},
	{"id": "california_ground_squirrel", "group": "mammal", "name": "California Ground Squirrel", "latin": "Otospermophilus beecheyi", "how": "seen", "seasons": [0, 1, 2],
		"hint": "Open ground in the Valley, at Glacier Point and Wawona, from spring to fall. They sleep through the winter.",
		"note": "Speckled brown with a silvery cape. Please don't feed them: they bite more visitors than any other animal in the park, and a squirrel fed by people gets sick on it."},
	{"id": "douglas_squirrel", "group": "mammal", "name": "Douglas Squirrel", "latin": "Tamiasciurus douglasii", "how": "seen", "seasons": [0, 1, 2, 3],
		"hint": "In the conifer forests up high and at Wawona, all year.",
		"note": "The chickaree: a small squirrel with an orange belly and a scolding chatter. It cuts green cones and stores them in damp heaps, and John Muir called it the \"master forester\" for the trees that grow from them."},
	{"id": "golden_mantled_ground_squirrel", "group": "mammal", "name": "Golden-mantled Ground Squirrel", "latin": "Callospermophilus lateralis", "how": "seen", "seasons": [0, 1, 2],
		"hint": "Among the high country's granite, from spring to fall: Tuolumne, Glacier Point, Half Dome.",
		"note": "Often taken for a chipmunk, but it has no stripes on its face, only its coppery head and a white stripe down each side. It fattens all summer and sleeps under the snow all winter."},
	{"id": "bobcat", "group": "mammal", "name": "Bobcat", "latin": "Lynx rufus", "how": "seen", "seasons": [0, 1, 2, 3],
		"hint": "Rare and shy. Walk the meadows at dawn and dusk, and in winter, when they hunt voles under the snow.",
		"note": "Twice the size of a house cat, with a short bobbed tail and tufted ears. It hunts by stealth, frozen still for minutes before it pounces. Bobcats live all over the park; seeing one is luck."},
	{"id": "mule_deer", "group": "mammal", "name": "Mule Deer", "latin": "Odocoileus hemionus", "how": "seen", "seasons": [0, 1, 2, 3],
		"hint": "Grazing their way across the meadows and woods, most often at dawn and dusk. Fawns in summer, bucks in antlers in fall.",
		"note": "Named for its big, mule-like ears. Startled, it bounds off on all four feet at once. Deer here seem tame, but they kick and gore: rangers say they hurt more visitors than bears do."},
	{"id": "black_bear", "group": "mammal", "name": "American Black Bear", "latin": "Ursus americanus", "how": "seen", "seasons": [0, 1, 2, 3],
		"hint": "One may wander by anywhere outdoors, most often at dawn and dusk, and in fall. Or stay out too late and look for tracks the next morning.",
		"note": "Most of Yosemite's bears are brown or cinnamon, not black. There are no grizzlies left: the last known grizzly in the Yosemite region was shot around 1895."},
	# The naturalist's line up the mountain (Joseph Grinnell's quests): the
	# voices you log by standing still ("call" is the Sound call that is
	# them), and the animals of the talus, the high meadows, the rapids and
	# the passes. "regions" is where each really lives (Critters spawns the
	# seen ones only there, and Naturalist takes its life zone from them).
	{"id": "canyon_wren", "group": "bird", "name": "Canyon Wren", "latin": "Catherpes mexicanus", "how": "heard", "call": "call_canyon_wren", "seasons": [0, 1, 2, 3],
		"regions": ["el_portal", "hetch_hetchy", "tunnel_view", "bridalveil_fall", "mirror_lake", "tenaya_canyon", "snow_creek", "pate_valley"],
		"hint": "Stand still under a big wall or down the canyon by day and listen.",
		"note": "A cascade of whistles tumbling down the scale and echoing off the granite. Climbers know the song far better than the bird, a rusty wren with a long bill for probing cracks."},
	{"id": "coyote", "group": "mammal", "name": "Coyote", "latin": "Canis latrans", "how": "seen", "call": "call_coyote", "seasons": [0, 1, 2, 3],
		"regions": ["el_capitan_meadow", "ahwahnee_meadow", "leidig_meadow", "wawona", "crane_flat", "tuolumne_meadows", "lyell_canyon", "el_portal"],
		"hint": "Mousing in a meadow early or late in the day, most of all in winter. Or stand still outdoors after dark and listen.",
		"note": "Yips and howls after dark, from the foothills to the crest. By day one may be mousing in a meadow: it listens for a vole under the grass or snow, then leaps and pins it with both forefeet. A fed coyote learns to beg at the roadside, and that's where it dies."},
	{"id": "sierran_treefrog", "group": "amphibian", "name": "Sierran Treefrog", "latin": "Pseudacris sierra", "how": "heard", "call": "call_frogs", "seasons": [0, 1],
		"regions": ["yosemite_village", "mirror_lake", "leidig_meadow", "wawona", "hetch_hetchy", "el_portal", "tuolumne_meadows", "may_lake"],
		"hint": "Stand still by wet ground on a warm night and listen.",
		"note": "A thumb-sized frog with a black eye mask and a voice a hundred times its size: \"krek-ek\". It lives everywhere from the foothill ponds to tarns above timberline."},
	{"id": "common_raven", "group": "bird", "name": "Common Raven", "latin": "Corvus corax", "how": "heard", "call": "call_raven", "seasons": [0, 1, 2, 3],
		"regions": ["yosemite_village", "glacier_point", "tuolumne_meadows", "el_capitan_meadow", "half_dome"],
		"hint": "Stand still by day and listen, most of all up high, in winter, or on a wall.",
		"note": "A croak on the wind, and a black bird rolling over on its back in the updraft for the fun of it. Ravens learn which packs zip and which don't; hang your food."},
	{"id": "white_throated_swift", "group": "bird", "name": "White-throated Swift", "latin": "Aeronautes saxatalis", "how": "heard", "call": "call_swift", "seasons": [0, 1, 2],
		"regions": ["el_capitan_meadow", "glacier_point", "tuolumne_meadows", "half_dome"],
		"hint": "Listen high on the big walls, or out on a long climb.",
		"note": "A shrill twitter screaming past the wall. Swifts nest in deep cracks on the cliffs and eat, drink and even court on the wing; they hardly ever land anywhere else."},
	{"id": "yosemite_toad", "group": "amphibian", "name": "Yosemite Toad", "latin": "Anaxyrus canorus", "how": "heard", "call": "call_toad", "seasons": [1],
		"regions": ["tuolumne_meadows", "lyell_canyon", "tioga_pass", "gaylor_lakes", "sunrise_camp", "vogelsang"],
		"hint": "Stand still by a flooded high meadow in early summer, just as the snow goes, and listen. Never handle one.",
		"note": "A long, sweet trill: canorus means \"tuneful\". Charles Camp of Grinnell's survey named it in 1916 from Porcupine Flat. Males are plain olive, females blotched black. It is federally threatened."},
	{"id": "american_pika", "group": "mammal", "name": "American Pika", "latin": "Ochotona princeps", "how": "seen", "call": "call_pika", "seasons": [0, 1, 2],
		"regions": ["vogelsang", "donohue_pass", "gaylor_lakes", "mono_pass", "tioga_pass", "may_lake", "ten_lakes", "cathedral_lakes"],
		"hint": "Sit still by a rockslide up high and listen for a nasal \"eenk\", then look for it on a rock.",
		"note": "A rabbit cousin the size of a potato. It never hibernates: all summer it cuts flowers, dries them in the sun and stacks hay under the rocks. A few hours of real heat can kill one."},
	{"id": "yellow_bellied_marmot", "group": "mammal", "name": "Yellow-bellied Marmot", "latin": "Marmota flaviventris", "how": "seen", "call": "call_marmot", "seasons": [0, 1, 2],
		"regions": ["tuolumne_meadows", "lyell_canyon", "vogelsang", "donohue_pass", "gaylor_lakes", "mono_pass", "tioga_pass", "may_lake"],
		"hint": "Sunning on a boulder beside a high meadow, or listen for its whistle.",
		"note": "A fat, grizzled ground squirrel the size of a house cat. It whistles when a hawk passes and sleeps through more than half the year."},
	{"id": "beldings_ground_squirrel", "group": "mammal", "name": "Belding's Ground Squirrel", "latin": "Urocitellus beldingi", "how": "seen", "seasons": [0, 1],
		"regions": ["tuolumne_meadows", "lyell_canyon", "tioga_pass", "gaylor_lakes", "vogelsang", "mono_pass"],
		"hint": "Standing bolt upright in the short grass of a high meadow, in early summer.",
		"note": "The \"picket pin\", awake barely four months a year. At Tioga Pass, biologists learned that the females who whistle the alarm are warning their own kin."},
	{"id": "alpine_chipmunk", "group": "mammal", "name": "Alpine Chipmunk", "latin": "Neotamias alpinus", "how": "seen", "seasons": [1, 2],
		"regions": ["vogelsang", "donohue_pass", "gaylor_lakes", "mono_pass", "tioga_pass"],
		"hint": "Small and pale, on bare rock above the last trees, in summer.",
		"note": "It lives only in the high Sierra and nowhere else on earth. Since Grinnell's survey the lowest places it lives have moved about 1,600 feet upslope, and its range has shrunk."},
	{"id": "lodgepole_chipmunk", "group": "mammal", "name": "Lodgepole Chipmunk", "latin": "Neotamias speciosus", "how": "seen", "seasons": [0, 1, 2],
		"regions": ["glacier_point", "white_wolf", "may_lake", "glen_aulin", "sunrise_camp", "tenaya_lake", "cathedral_lakes", "tuolumne_meadows", "merced_lake"],
		"hint": "Up a lodgepole trunk around the high camps. Look for stripes on its face.",
		"note": "The chipmunk of the high camps. Stripes run right across its face, where the golden-mantled ground squirrel has none."},
	{"id": "western_fence_lizard", "group": "reptile", "name": "Western Fence Lizard", "latin": "Sceloporus occidentalis", "how": "seen", "seasons": [0, 1, 2],
		"regions": ["el_portal", "hetch_hetchy", "pate_valley", "tunnel_view", "yosemite_village", "wawona", "four_mile_trailhead"],
		"hint": "Doing push-ups on a sunny boulder down low, spring to fall.",
		"note": "The \"blue-belly\". A protein in its blood kills the Lyme disease bacteria in the ticks that feed on it, so where fence lizards are common, fewer ticks carry Lyme."},
	{"id": "american_dipper", "group": "bird", "name": "American Dipper", "latin": "Cinclus mexicanus", "how": "seen", "seasons": [0, 1, 2, 3],
		"regions": ["happy_isles", "bridalveil_fall", "tenaya_creek", "glen_aulin", "grand_canyon_tuolumne", "lyell_canyon", "merced_lake", "yosemite_creek"],
		"hint": "A gray bird bobbing on a wet rock in fast water, all year.",
		"note": "Muir's water-ouzel, his favorite bird. It walks underwater along the stream bed hunting insect larvae, and sings all winter beside the ice."},
	{"id": "mountain_bluebird", "group": "bird", "name": "Mountain Bluebird", "latin": "Sialia currucoides", "how": "seen", "seasons": [1, 2],
		"regions": ["tuolumne_meadows", "gaylor_lakes", "tioga_pass", "lyell_canyon", "vogelsang"],
		"hint": "Hovering over a high meadow in summer like a scrap of sky.",
		"note": "Sky-blue all over. It hovers and drops on grasshoppers, and nests in old woodpecker holes in the lodgepoles."},
	{"id": "gray_crowned_rosy_finch", "group": "bird", "name": "Gray-crowned Rosy-Finch", "latin": "Leucosticte tephrocotis", "how": "seen", "seasons": [1, 2],
		"regions": ["donohue_pass", "vogelsang", "mono_pass", "gaylor_lakes", "tioga_pass"],
		"hint": "At the edge of a summer snowbank on the passes.",
		"note": "It nests higher than any other Sierra bird, in cliffs above the glaciers, and picks up the insects the wind drops on the snow."},
	{"id": "white_headed_woodpecker", "group": "bird", "name": "White-headed Woodpecker", "latin": "Dryobates albolarvatus", "how": "seen", "seasons": [0, 1, 2, 3],
		"regions": ["upper_pines", "curry_village", "yosemite_village", "wawona", "mariposa_grove", "crane_flat"],
		"hint": "On the trunk of a big pine, all year.",
		"note": "The only North American woodpecker with a black body and an all-white head. It pries the seeds out of pine cones more than it drills."},
	{"id": "mountain_quail", "group": "bird", "name": "Mountain Quail", "latin": "Oreortyx pictus", "how": "seen", "seasons": [0, 1, 2],
		"regions": ["tunnel_view", "four_mile_trailhead", "snow_creek", "glacier_point", "illilouette", "yosemite_creek", "wawona"],
		"hint": "In the brush on the Valley walls and the rim, spring to fall.",
		"note": "It wears a tall, straight plume where the California quail's curls forward. Each fall it walks down the mountain for the winter, and each spring it walks back up."},
	# More of the park's animals, each only where and when it really lives.
	{"id": "western_tanager", "group": "bird", "name": "Western Tanager", "latin": "Piranga ludoviciana", "how": "seen", "seasons": [0, 1, 2],
		"regions": ["yosemite_village", "upper_pines", "wawona", "crane_flat", "glacier_point", "white_wolf"],
		"hint": "In the conifers from late spring to early fall, from the Valley up to the fir forest. It comes down to drink.",
		"note": "A male is a flame-red face on a lemon-yellow body, with black wings. The red is a rare pigment it gets from the insects it eats. It winters in Mexico and Central America and comes back each May to nest high in the pines and firs."},
	{"id": "northern_flicker", "group": "bird", "name": "Northern Flicker", "latin": "Colaptes auratus", "how": "seen", "seasons": [0, 1, 2, 3],
		"regions": ["el_portal", "yosemite_village", "wawona", "crane_flat", "tuolumne_meadows"],
		"hint": "On the ground in a meadow or under the trees, by day. It leaves the high country in winter.",
		"note": "A woodpecker that feeds on the ground, licking up ants with a long, sticky, barbed tongue. Ours is the red-shafted form: when it flies, the undersides of its wings and tail flash salmon-red, and a white rump shows."},
	{"id": "pileated_woodpecker", "group": "bird", "name": "Pileated Woodpecker", "latin": "Dryocopus pileatus", "how": "seen", "seasons": [0, 1, 2, 3],
		"regions": ["yosemite_village", "upper_pines", "happy_isles", "wawona", "mariposa_grove", "crane_flat"],
		"hint": "Scarce. On a big old trunk or a snag, in the Valley's old forest, at Wawona and in the sequoia groves.",
		"note": "As big as a crow, with a flaming red crest. It chisels deep oblong holes in dead trees and logs to get at carpenter ants, and its wild, ringing laugh carries a long way through the old forest. Owls, ducks and martens nest in the holes it leaves."},
	{"id": "belted_kingfisher", "group": "bird", "name": "Belted Kingfisher", "latin": "Megaceryle alcyon", "how": "seen", "seasons": [0, 1, 2, 3],
		"regions": ["happy_isles", "leidig_meadow", "el_capitan_meadow", "el_portal", "wawona"],
		"hint": "On a rock over the Merced, down low, all year. Listen for its dry rattle along the river.",
		"note": "It watches the water from a perch, then plunges headfirst after a small fish. It's one of the few birds where the female is the more colorful: she wears a rusty band across her belly that the male lacks. It nests at the end of a tunnel it digs in a riverbank."},
	{"id": "spotted_towhee", "group": "bird", "name": "Spotted Towhee", "latin": "Pipilo maculatus", "how": "seen", "seasons": [0, 1, 2, 3],
		"regions": ["el_portal", "hetch_hetchy", "pate_valley", "tunnel_view", "wawona"],
		"hint": "Scratching under the brush down low, all year: El Portal, Hetch Hetchy, Tunnel View, the trails up the walls.",
		"note": "It rakes the dry leaves with both feet at once, a little backward hop, loud enough to sound like something much bigger. A black hood, white spots on its back, rusty sides, and a ruby-red eye."},
	{"id": "sooty_grouse", "group": "bird", "name": "Sooty Grouse", "latin": "Dendragapus fuliginosus", "how": "seen", "seasons": [0, 1, 2],
		"regions": ["crane_flat", "white_wolf", "glacier_point", "badger_pass", "may_lake", "tenaya_lake"],
		"hint": "Walking the floor of the fir and lodgepole forest, spring to fall. It sits tight until you're almost on it.",
		"note": "In spring the male hoots from high in a fir, a deep, far-carrying hoot that seems to come from everywhere at once. Backward from most birds, it moves uphill for the winter, into the big conifers, and lives on their needles until spring."},
	{"id": "gray_fox", "group": "mammal", "name": "Gray Fox", "latin": "Urocyon cinereoargenteus", "how": "seen", "seasons": [0, 1, 2, 3],
		"regions": ["el_portal", "hetch_hetchy", "pate_valley", "yosemite_village", "wawona", "tunnel_view"],
		"hint": "Down low among the oaks and brush, at dusk and after dark, all year. A headlamp catches its eyes.",
		"note": "A small fox, grizzled silver-gray with rusty sides and a black stripe down the top of its tail. It's the only American fox that climbs trees, hugging the trunk and hooking in with its claws, and it may den in a hollow oak well off the ground."},
	{"id": "bighorn_sheep", "group": "mammal", "name": "Sierra Nevada Bighorn Sheep", "latin": "Ovis canadensis sierrae", "how": "seen", "seasons": [1, 2],
		"regions": ["gaylor_lakes", "mono_pass"],
		"hint": "Rare, and only up high: above the trees at the Gaylor Lakes and Mono Pass, over 10,000 feet, in summer and fall, never far from the steep rock they escape to.",
		"note": "Disease from domestic sheep, hunting and hard winters left only about a hundred in the 1990s, and it has been federally endangered since 2000. Herds were moved back to the crest, and a few hundred live there now. A ram's curling horns can weigh more than all the rest of his bones."},
	{"id": "porcupine", "group": "mammal", "name": "North American Porcupine", "latin": "Erethizon dorsatum", "how": "seen", "seasons": [0, 1, 2, 3],
		"regions": ["crane_flat", "white_wolf", "tuolumne_meadows", "glacier_point", "badger_pass", "yosemite_creek"],
		"hint": "Rare. Waddling through the fir and lodgepole forest at dusk or after dark.",
		"note": "A slow, nearsighted rodent in a coat of some 30,000 quills. It can't throw them, but they come loose at a touch, and their barbs work them deeper. In winter it lives on the inner bark of pines; it gnaws anything salty, from antlers to sweaty boots and axe handles."},
]

## Animal id -> {"day": Friendship.today(), "where": place name} when you
## first logged it.
var seen: Dictionary = {}

var _still := 0.0
## Seconds you've stood still, for the calls (not reset by listening).
var _quiet := 0.0


func _ready() -> void:
	add_to_group("persist")
	# Sound is an autoload after this one: connect once it's there.
	(func() -> void: Sound.call_played.connect(_on_call_played)).call_deferred()


func start_new_game() -> void:
	seen = {}
	_still = 0.0
	changed.emit()


func get_animal(id: String) -> Dictionary:
	for animal: Dictionary in ANIMALS:
		if animal.id == id:
			return animal
	return {}


func has(id: String) -> bool:
	return seen.has(id)


func count() -> int:
	return seen.size()


func total() -> int:
	return ANIMALS.size()


## The groups in the order the Wildlife journal shows them.
const GROUPS := ["bird", "mammal", "amphibian", "reptile", "butterfly", "fish"]
const GROUP_NAMES := {"bird": "Birds", "mammal": "Mammals", "amphibian": "Frogs and toads", "reptile": "Reptiles", "butterfly": "Butterflies", "fish": "Fish"}


## How many of [param group] you've logged.
func count_in(group: String) -> int:
	var n := 0
	for animal: Dictionary in ANIMALS:
		if animal.group == group and seen.has(animal.id):
			n += 1
	return n


## How many animals [param group] has in all.
func total_in(group: String) -> int:
	return ANIMALS.filter(func(a: Dictionary) -> bool: return a.group == group).size()


## The animals of [param group], in log order.
func in_group(group: String) -> Array:
	return ANIMALS.filter(func(a: Dictionary) -> bool: return a.group == group)


## A picture of animal [param id] for the Wildlife journal: its sprite
## from the critters, the big animals or WildlifeSheet, or a fish's icon.
func icon(id: String) -> Texture2D:
	if WildlifeSheet.has(id):
		return WildlifeSheet.icon(id)
	var atlas := AtlasTexture.new()
	if id.begins_with("butterfly_"):
		atlas.atlas = CritterSheet.sheet()
		atlas.region = CritterSheet.region(int(id.trim_prefix("butterfly_"))).grow(-1)
	elif id == "black_bear":
		atlas.atlas = Bear.SHEET
		atlas.region = Bear.cell(0, 0)
	elif id == "mule_deer":
		atlas.atlas = MuleDeer.SHEET
		atlas.region = MuleDeer.cell(MuleDeer.LOOK, 2)
	else:
		var item := ItemDB.get_item(id)
		return item.icon if item else null
	return atlas


## Logs [param id] if it's new, with a note at the bottom of the screen
## (unless [param quiet], when the caller says so itself). [param how]
## overrides the animal's own "how" for the note (a bear's "tracks").
## Returns true if it was new.
func spot(id: String, quiet := false, how := "") -> bool:
	var animal := get_animal(id)
	if animal.is_empty() or seen.has(id):
		return false
	seen[id] = {"day": Friendship.today(), "where": _place()}
	if not quiet:
		var verb: String = {"seen": "Spotted", "heard": "Heard", "tracks": "Found tracks of"}.get(how if how != "" else animal.how, "Logged")
		get_tree().call_group("hud", "show_message", "%s: %s. It's in your Wildlife journal (N)." % [verb, animal.name])
		Sound.play("discover", -4.0, 0.0)
	logged.emit(id)
	changed.emit()
	return true


## The Sound calls that are the first two voices in the log (the others say
## so with their own "call").
const OLD_CALLS := {"mountain_chickadee": "call_chickadee", "great_horned_owl": "call_owl"}
## Seconds of standing still before a call that plays is one you log.
const HEAR_STILL := 1.5


## The Sound call that is [param animal]'s voice, or "".
static func call_of(animal: Dictionary) -> String:
	return animal.get("call", OLD_CALLS.get(animal.id, ""))


## The animals you can hear right now outdoors, out of the heavy rain: the
## ones whose calls the ambience might play here and now (Sound.call_choices:
## the chickadee by day, the owl, coyotes and frogs at night, pikas and
## marmots in the high talus, and so on), in their seasons.
func audible() -> PackedStringArray:
	var out := PackedStringArray()
	var world := get_tree().get_first_node_in_group("world")
	var region: Region = world.region if world and "region" in world else null
	if region == null or region.indoors or Weather.today().rain > 0.5:
		return out
	var choices: Dictionary = Sound.call_choices()
	for animal: Dictionary in ANIMALS:
		var call := call_of(animal)
		if call == "" or not GameClock.season in animal.seasons:
			continue
		if float(choices.get(call, 0)) > 0.0:
			out.append(animal.id)
	return out


## A call the ambience just played: if you've been standing still a moment,
## it's the one you log.
func _on_call_played(call: String) -> void:
	for animal: Dictionary in ANIMALS:
		if call_of(animal) == call and not seen.has(animal.id) and GameClock.season in animal.seasons:
			if _quiet < HEAR_STILL:
				# on the move: the first few times, a card says to stop and
				# listen (Lessons)
				_teach_listening(false)
				return
			spot(animal.id, false, "heard")
			_teach_listening(true)
			return


## The listening lesson: begun by a call you walked past (or your first one
## heard), its first step done by a call heard standing still.
func _teach_listening(heard: bool) -> void:
	if count() > 3:
		Lessons.learn("listen")
		return
	Lessons.begin("listen")
	if heard:
		Lessons.did("listen", "still")


func _process(delta: float) -> void:
	var world := get_tree().get_first_node_in_group("world")
	var player: Player = world.player if world and "player" in world else null
	if player == null or not player.can_act or player.velocity != Vector2.ZERO:
		_still = 0.0
		_quiet = 0.0
		return
	# Something on the HUD is being read (the morning's news, a find): listen
	# once it has faded, so a heard call doesn't talk over it.
	var hud: Node = world.get("hud")
	if hud and "message_label" in hud and hud.message_label.modulate.a > 0.05:
		_still = 0.0
		_quiet = 0.0
		return
	_still += delta
	_quiet += delta
	if _still < LISTEN_SECONDS:
		return
	_still = 0.0
	listen()


## Standing still and listening: logs the first new animal you can hear.
## Returns its id, or "".
func listen() -> String:
	for id in audible():
		if not seen.has(id):
			spot(id)
			_teach_listening(true)
			return id
	return ""


func _place() -> String:
	var world := get_tree().get_first_node_in_group("world")
	var region: Region = world.region if world and "region" in world else null
	if region == null:
		return ""
	return region.display_name if region.display_name != "" else region.region_id.capitalize()


## "Spring, Summer" for the Journal.
static func seasons_text(seasons: Array) -> String:
	if seasons.size() == 4:
		return "All year"
	var names := PackedStringArray()
	for season: int in seasons:
		names.append(GameClock.SEASON_NAMES[season])
	return ", ".join(names)


func save_data() -> Dictionary:
	return {"seen": seen}


func load_data(data: Dictionary) -> void:
	seen = {}
	var saved: Dictionary = data.get("seen", {})
	for key in saved:
		var entry = saved[key]
		seen[str(key)] = {"day": int(entry.get("day", 0)), "where": str(entry.get("where", ""))} if entry is Dictionary else {"day": 0, "where": ""}
	changed.emit()
