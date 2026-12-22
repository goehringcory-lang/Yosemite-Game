extends Node
## The press book: the plants the player has pressed (or, for the ones that
## mustn't be picked, sketched), and the clues it gathers about the lost
## Guardian. Enid Michael hands over the plant press in The Plant Press (the
## "plant_press" unlock); the press book's quests (QuestData.press_line) run
## beside the climbing tick list, and the finale needs both.
##
## To add a plant: add it to PLANTS, give it the next free frame in
## tools/plants/plant_art.gd, and rebuild the sheet:
##   godot --headless --path . -s res://tools/plants/plant_art.gd
## PlantSpawner puts a few of each where it grows (see "grows").

signal changed

const ABILITY := "plant_press"
const SHEET := "res://assets/sprites/plants.png"
const SHEET_COLUMNS := 8
const FRAME := 32
## The pressed specimens, drawn big for the Press Book's sheets (one per plant,
## in PLANTS order, PRESSING_COLUMNS to a row) and the magnified detail of each.
## Drawn by tools/plants/pressings/build.py; family and detail captions in
## PRESSING_DATA.
const PRESSINGS := "res://assets/sprites/pressings.png"
const PRESSING_DETAILS := "res://assets/sprites/pressing_details.png"
const PRESSING_DATA := "res://data/park/pressings.json"
const PRESSING_COLUMNS := 8
const PRESSING_SIZE := Vector2i(144, 208)
const PRESSING_DETAIL_SIZE := 56
const SPRING := 1
const SUMMER := 2
const FALL := 4
const WINTER := 8
const GROWING := SPRING | SUMMER | FALL
const ALL_YEAR := SPRING | SUMMER | FALL | WINTER
## The areas on the Valley floor, and the trail scenes between them, all
## count as Yosemite Valley.
const VALLEY := "yosemite_valley"
const VALLEY_AREAS := ["yosemite_village", "curry_village", "the_ahwahnee", "ahwahnee_trail", "lamon_homestead",
	"el_capitan_meadow", "tunnel_view", "happy_isles", "mirror_lake", "leidig_meadow", "four_mile_trailhead",
	"bridalveil_fall", "housekeeping_camp", "ahwahnee_meadow", "upper_pines", "tenaya_creek",
	"tenaya_canyon", "snow_creek", "little_yosemite_valley", "merced_river", "half_dome", "yosemite_falls_trail", "crows_camp",
	"big_oak_flat_junction"]
## Areas that count as Wawona: the Mariposa Grove, down the road, and the
## mid-elevation woods and sequoia groves around Crane Flat.
const WAWONA_AREAS := ["mariposa_grove", "crane_flat", "tuolumne_grove", "merced_grove"]
## High-country areas outside Tuolumne Meadows that count under Tuolumne's hub.
const HIGH_COUNTRY_AREAS := ["tenaya_lake", "cathedral_lakes", "upper_long_meadow", "sunrise_lakes", "fletcher_creek", "echo_creek", "mcgee_lake", "glen_aulin", "may_lake", "sunrise_camp", "clouds_rest", "vogelsang", "lyell_canyon", "donohue_pass", "merced_lake", "tioga_pass", "gaylor_lakes", "mono_pass", "grand_canyon_tuolumne", "white_wolf", "yosemite_creek", "ten_lakes"]
## Rim areas outside Glacier Point that count under Glacier Point's hub (the
## north rim's red fir and Jeffrey pine woods too).
const RIM_AREAS := ["taft_point", "union_point", "illilouette", "bridalveil_creek", "dewey_point", "badger_pass", "ostrander_lake",
	"eagle_peak", "yosemite_point", "north_dome"]
## Low foothill-canyon areas that share El Portal's flora group.
const FOOTHILL_AREAS := ["hetch_hetchy", "pate_valley"]
const HUB_NAMES := {"yosemite_valley": "the Valley floor", "el_portal": "El Portal", "wawona": "Wawona",
	"glacier_point": "Glacier Point", "tuolumne_meadows": "Tuolumne Meadows"}
## How rare a plant is. Rarer plants grow in fewer patches, and glint gold.
const COMMON := 0
const UNCOMMON := 1
const RARE := 2
const VERY_RARE := 3
const RARITY_NAMES := ["Common", "Uncommon", "Rare", "Very rare"]
## How many patches of a plant grow in each region it grows in, by rarity.
const PATCHES := [3, 2, 1, 1]
const HABITAT_NAMES := {ItemData.Habitat.MEADOW: "open meadow", ItemData.Habitat.OAK_WOODLAND: "under the black oaks",
	ItemData.Habitat.CHAPARRAL: "dry brush", ItemData.Habitat.RIVERSIDE: "the water's edge",
	ItemData.Habitat.FOREST: "conifer shade", ItemData.Habitat.HIGH_COUNTRY: "high granite sand"}

## Every plant in the press book, in book order (the Valley floor, then down
## the canyon, the big trees, the rim, and the high country).
##   "note":      one or two lines of natural history, shown when it's found
##   "seasons":   when a specimen can be found (a mask of SPRING..WINTER)
##   "habitat":   an ItemData.Habitat
##   "grows":     region id -> a named spot it grows near ("" = anywhere there)
##   "rarity":    COMMON (the default), UNCOMMON, RARE or VERY_RARE: how many
##                patches of it grow in each region (see PATCHES)
##   "restored":  a Restoration site id: it grows only once that site has
##                come all the way back (Restoration.is_complete)
##   "protected": not to be picked. The player sketches it instead, and
##                "sketch" says why (by default, that it's too rare to pick).
## The frame in plants.png is the plant's place in this list.
const PLANTS: Array[Dictionary] = [
	{"id": "black_oak", "name": "California Black Oak", "latin": "Quercus kelloggii",
		"note": "Deep-lobed leaves with a bristle at each tip. Pink in spring, gold in fall.",
		"seasons": GROWING, "habitat": ItemData.Habitat.OAK_WOODLAND,
		"grows": {"lamon_homestead": "", "ahwahnee_meadow": "oaks", "pate_valley": "camp"}},
	{"id": "incense_cedar", "name": "Incense-cedar", "latin": "Calocedrus decurrens",
		"note": "Flat sprays of scale leaves, and red bark in long strips. Smells like a pencil.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.FOREST,
		"grows": {"curry_village": "campsite_center", "yosemite_village": "yosemite_museum", "leidig_meadow": "", "pate_valley": "trail_crew", "grand_canyon_tuolumne": "west", "little_yosemite_valley": "camp", "tenaya_canyon": "", "crane_flat": "campground", "tuolumne_grove": "", "merced_grove": "ranger_station", "yosemite_falls_trail": "trailhead", "mariposa_grove": "fallen_monarch", "crows_camp": "camp", "big_oak_flat_junction": "", "bridalveil_fall": "", "merced_river": "arrival"}},
	{"id": "ponderosa_pine", "name": "Ponderosa Pine", "latin": "Pinus ponderosa",
		"note": "Needles in threes, as long as your hand. Old bark breaks into yellow plates.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.FOREST,
		"grows": {"upper_pines": "", "yosemite_village": "camp_4", "ahwahnee_trail": "north_entry", "pate_valley": "camp", "crane_flat": "store", "big_oak_flat_junction": ""}},
	{"id": "canyon_live_oak", "name": "Canyon Live Oak", "latin": "Quercus chrysolepis",
		"note": "Evergreen. Holly-edged leaves and smooth ones on the same twig, gold dust underneath.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.FOREST,
		"grows": {"the_ahwahnee": "cascade", "four_mile_trailhead": "", "pate_valley": "canyon_trail", "snow_creek": "switchbacks", "tenaya_canyon": "rockfall", "yosemite_falls_trail": "columbia_rock", "big_oak_flat_junction": ""}},
	{"id": "greenleaf_manzanita", "name": "Greenleaf Manzanita", "latin": "Arctostaphylos patula",
		"note": "Smooth red bark, cool to the touch, and stiff round leaves held edge-on to the sun.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.CHAPARRAL,
		"grows": {"lamon_homestead": "", "glacier_point": "washburn_point"}},
	{"id": "western_azalea", "name": "Western Azalea", "latin": "Rhododendron occidentale",
		"note": "White flowers splashed with yellow, sweet as cloves. It blooms along the Merced in June.",
		"seasons": SPRING | SUMMER, "habitat": ItemData.Habitat.RIVERSIDE,
		"grows": {"ahwahnee_trail": "river_bank", "yosemite_village": "", "happy_isles": "", "pate_valley": "piute_creek", "grand_canyon_tuolumne": "california_falls_beach", "merced_lake": "west", "tenaya_canyon": "bridges", "merced_river": "wild_lost_valley_beach"}},
	{"id": "showy_milkweed", "name": "Showy Milkweed", "latin": "Asclepias speciosa",
		"note": "Pink starry globes on a felted stalk. Monarch caterpillars eat nothing but milkweeds.",
		"seasons": GROWING, "habitat": ItemData.Habitat.MEADOW,
		"grows": {"yosemite_village": "cooks_meadow", "the_ahwahnee": "ahwahnee_meadow", "curry_village": ""}},
	{"id": "broadleaf_lupine", "name": "Broadleaf Lupine", "latin": "Lupinus latifolius",
		"note": "Blue-violet spires and leaves like an open hand. A drop of dew sits in each palm.",
		"seasons": SPRING | SUMMER, "habitat": ItemData.Habitat.MEADOW,
		"grows": {"the_ahwahnee": "ahwahnee_meadow", "ahwahnee_trail": "meadow", "el_capitan_meadow": "meadow", "crane_flat": "meadow"}},
	{"id": "bracken_fern", "name": "Western Bracken Fern", "latin": "Pteridium aquilinum",
		"note": "Fiddleheads in spring, waist-high fronds by summer, rust-brown by October.",
		"seasons": GROWING, "habitat": ItemData.Habitat.MEADOW,
		"grows": {"lamon_homestead": "", "ahwahnee_trail": "meadow", "curry_village": "", "pate_valley": "camp", "little_yosemite_valley": "", "tenaya_canyon": "meadow", "crane_flat": "meadow"}},
	{"id": "pacific_dogwood", "name": "Mountain Dogwood", "latin": "Cornus nuttallii",
		"note": "The white 'petals' are bracts around a button of tiny flowers. The leaves turn rose in fall.",
		"seasons": GROWING, "habitat": ItemData.Habitat.FOREST,
		"grows": {"the_ahwahnee": "cascade", "mariposa_grove": "mariposa_grove", "tenaya_creek": "", "tenaya_canyon": "", "crane_flat": "tuolumne_grove_trailhead", "tuolumne_grove": "picnic", "merced_grove": "fork"}},
	{"id": "white_alder", "name": "White Alder", "latin": "Alnus rhombifolia",
		"note": "Toothed leaves and tiny woody cones like pine cones for a doll. Its roots hold the riverbank.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.RIVERSIDE,
		"grows": {"ahwahnee_trail": "river_bank", "ahwahnee_meadow": "river_bank", "pate_valley": "bridges", "grand_canyon_tuolumne": "west", "little_yosemite_valley": "river", "snow_creek": "footbridge", "tenaya_canyon": "bridges", "crows_camp": "", "big_oak_flat_junction": "", "bridalveil_fall": "cathedral_beach"}},
	{"id": "black_cottonwood", "name": "Black Cottonwood", "latin": "Populus trichocarpa",
		"note": "Sticky buds that smell of balsam, and in June the air along the river fills with its fluff.",
		"seasons": GROWING, "habitat": ItemData.Habitat.RIVERSIDE,
		"grows": {"yosemite_village": "", "leidig_meadow": "river_bank"}},
	{"id": "shining_willow", "name": "Shining Willow", "latin": "Salix lasiandra",
		"note": "Long glossy leaves, pale underneath. Every gravel bar on the Merced has a thicket of it.",
		"seasons": GROWING, "habitat": ItemData.Habitat.RIVERSIDE,
		"grows": {"curry_village": "", "ahwahnee_meadow": "river_bank", "merced_river": "wild_lost_valley_beach"}},
	{"id": "scouring_rush", "name": "Scouring Rush", "latin": "Equisetum hyemale",
		"note": "Jointed green tubes, gritty with silica. Campers scoured their pots with it.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.RIVERSIDE,
		"grows": {"curry_village": "", "ahwahnee_trail": "bridge_west"}},
	{"id": "white_fir", "name": "White Fir", "latin": "Abies concolor",
		"note": "Soft flat needles, blue-gray and two inches long. Bruise one: it smells of citrus.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.FOREST,
		"grows": {"curry_village": "", "upper_pines": "", "wawona": "", "little_yosemite_valley": "jmt", "crane_flat": "woods", "tuolumne_grove": "woods", "merced_grove": "woods", "eagle_peak": "arrival", "mariposa_grove": "upper_grove", "merced_river": "bunnell_camp"}},
	{"id": "douglas_fir", "name": "Douglas-fir", "latin": "Pseudotsuga menziesii",
		"note": "Not a true fir. Its cones have three-pointed bracts, like a mouse's hind legs and tail.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.FOREST, "rarity": UNCOMMON,
		"grows": {"yosemite_village": "lower_yosemite_fall", "tenaya_creek": "", "yosemite_falls_trail": "trailhead"}},
	{"id": "bigleaf_maple", "name": "Bigleaf Maple", "latin": "Acer macrophyllum",
		"note": "Leaves as wide as a dinner plate, and paired seeds that spin down like propellers.",
		"seasons": GROWING, "habitat": ItemData.Habitat.FOREST, "rarity": UNCOMMON,
		"grows": {"the_ahwahnee": "cascade", "bridalveil_fall": "fall_base", "pate_valley": "bridges", "tenaya_canyon": "bridges", "big_oak_flat_junction": "east"}},
	{"id": "california_bay", "name": "California Bay", "latin": "Umbellularia californica",
		"note": "Crush a leaf and step back: it's sharper than kitchen bay, and it'll make your head ache.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.FOREST, "rarity": UNCOMMON,
		"grows": {"the_ahwahnee": "", "four_mile_trailhead": "", "yosemite_falls_trail": "trailhead"}},
	{"id": "thimbleberry", "name": "Thimbleberry", "latin": "Rubus parviflorus",
		"note": "Soft maple-shaped leaves, white flowers, and a red berry that sits on your fingertip.",
		"seasons": GROWING, "habitat": ItemData.Habitat.FOREST,
		"grows": {"yosemite_village": "", "the_ahwahnee": "", "crows_camp": "camp"}},
	{"id": "wood_rose", "name": "Wood Rose", "latin": "Rosa gymnocarpa",
		"note": "A small pink rose in the pine shade. Its hips drop their sepals, so they look bald.",
		"seasons": GROWING, "habitat": ItemData.Habitat.FOREST,
		"grows": {"ahwahnee_trail": "", "curry_village": ""}},
	{"id": "deer_brush", "name": "Deer Brush", "latin": "Ceanothus integerrimus",
		"note": "Clouds of white and powder-blue flowers in May. Deer browse it to the nub.",
		"seasons": GROWING, "habitat": ItemData.Habitat.CHAPARRAL,
		"grows": {"tunnel_view": "", "lamon_homestead": "", "wawona": "", "pate_valley": "canyon_trail", "yosemite_falls_trail": "gully"}},
	{"id": "mugwort", "name": "Mugwort", "latin": "Artemisia douglasiana",
		"note": "Gray-backed leaves with a sage smell. People rubbed it on after poison oak; soap works better.",
		"seasons": GROWING, "habitat": ItemData.Habitat.MEADOW,
		"grows": {"lamon_homestead": "", "leidig_meadow": "meadow"}},
	{"id": "common_yarrow", "name": "Common Yarrow", "latin": "Achillea millefolium",
		"note": "Flat white flower heads over leaves as fine as feathers. It grows from the Valley to the crest.",
		"seasons": GROWING, "habitat": ItemData.Habitat.MEADOW,
		"grows": {"lamon_homestead": "", "the_ahwahnee": "ahwahnee_meadow", "tuolumne_meadows": "tuolumne_lodge"}},
	{"id": "western_buttercup", "name": "Western Buttercup", "latin": "Ranunculus occidentalis",
		"note": "Petals so glossy they shine back at the sun. Hold one under your chin.",
		"seasons": SPRING, "habitat": ItemData.Habitat.MEADOW,
		"grows": {"ahwahnee_trail": "meadow", "yosemite_village": "cooks_meadow"}},
	{"id": "blue_eyed_grass", "name": "Blue-eyed Grass", "latin": "Sisyrinchium bellum",
		"note": "Not a grass but an iris: six blue petals with a yellow eye, on a flat green blade.",
		"seasons": SPRING, "habitat": ItemData.Habitat.MEADOW,
		"grows": {"the_ahwahnee": "ahwahnee_meadow", "el_portal": "railroad"}},
	{"id": "california_goldenrod", "name": "Canada Goldenrod", "latin": "Solidago elongata",
		"note": "Plumes of tiny yellow flowers when the meadows go dry. The last bees of the year work it.",
		"seasons": SUMMER | FALL, "habitat": ItemData.Habitat.MEADOW,
		"grows": {"yosemite_village": "cooks_meadow", "el_capitan_meadow": ""}},
	{"id": "spreading_dogbane", "name": "Spreading Dogbane", "latin": "Apocynum androsaemifolium",
		"note": "Little pink bells on red stems, and milky sap. Its cousin, Indian hemp, made the best cordage.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.MEADOW,
		"grows": {"el_capitan_meadow": "meadow"}},
	{"id": "sticky_cinquefoil", "name": "Sticky Cinquefoil", "latin": "Drymocallis glandulosa",
		"note": "Five pale yellow petals like a strawberry's cousin, and leaves sticky to the touch.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.MEADOW,
		"grows": {"yosemite_village": "", "curry_village": ""}},
	{"id": "evening_primrose", "name": "Hooker's Evening Primrose", "latin": "Oenothera elata",
		"note": "Tall stalks of yellow cups that open at dusk, for the moths, and wilt by noon.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.MEADOW, "rarity": UNCOMMON,
		"grows": {"yosemite_village": "cooks_meadow", "leidig_meadow": ""}},
	{"id": "sneezeweed", "name": "Bigelow's Sneezeweed", "latin": "Helenium bigelovii",
		"note": "A brown dome ringed with yellow rays that point down like a skirt. It wants wet meadow.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.MEADOW, "rarity": UNCOMMON,
		"grows": {"ahwahnee_trail": "meadow", "wawona": ""}},
	{"id": "california_rose", "name": "California Wild Rose", "latin": "Rosa californica",
		"note": "Pink roses along the ditches in June, and red hips all winter for the birds.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.RIVERSIDE,
		"grows": {"lamon_homestead": ""}},
	{"id": "broadleaf_cattail", "name": "Broadleaf Cattail", "latin": "Typha latifolia",
		"note": "Brown velvet sausages on tall stalks. In winter they burst into fluff that lines the birds' nests.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.RIVERSIDE,
		"grows": {"lamon_homestead": ""}},
	{"id": "seep_monkeyflower", "name": "Seep-spring Monkeyflower", "latin": "Erythranthe guttata",
		"note": "Yellow snapdragon faces with red freckles in the throat, wherever water seeps from rock.",
		"seasons": SPRING | SUMMER, "habitat": ItemData.Habitat.RIVERSIDE,
		"grows": {"curry_village": "", "tuolumne_meadows": "soda_springs", "grand_canyon_tuolumne": "leconte_falls", "glen_aulin": "white_cascade", "north_dome": "indian_canyon"}},
	{"id": "crimson_columbine", "name": "Crimson Columbine", "latin": "Aquilegia formosa",
		"note": "Red spurs with yellow skirts, nodding over the spray. Hummingbirds sip the spur tips.",
		"seasons": SPRING | SUMMER, "habitat": ItemData.Habitat.RIVERSIDE, "rarity": UNCOMMON,
		"grows": {"yosemite_village": "lower_yosemite_fall", "glacier_point": "", "grand_canyon_tuolumne": "waterwheel_falls", "glen_aulin": "tuolumne_falls", "merced_lake": "inlet", "yosemite_point": "footbridge", "merced_river": "bunnell_cascade"}},
	{"id": "maidenhair_fern", "name": "Five-finger Maidenhair", "latin": "Adiantum aleuticum",
		"note": "Black wiry stems and fronds spread like a hand, in the spray at the foot of the falls.",
		"seasons": GROWING, "habitat": ItemData.Habitat.RIVERSIDE, "rarity": UNCOMMON,
		"grows": {"yosemite_village": "lower_yosemite_fall", "the_ahwahnee": "cascade", "bridalveil_fall": "fall_base"}},
	{"id": "indian_rhubarb", "name": "Indian Rhubarb", "latin": "Darmera peltata",
		"note": "Pink flowers on bare stalks first, then leaves like umbrellas standing in the stream.",
		"seasons": SPRING | SUMMER, "habitat": ItemData.Habitat.RIVERSIDE, "rarity": UNCOMMON,
		"grows": {"happy_isles": "isles", "wawona": ""}},
	{"id": "chokecherry", "name": "Western Chokecherry", "latin": "Prunus virginiana",
		"note": "Bottlebrushes of white flowers, then dark cherries so sour they pucker your whole face.",
		"seasons": GROWING, "habitat": ItemData.Habitat.RIVERSIDE, "rarity": UNCOMMON,
		"grows": {"mirror_lake": "lakeshore"}},
	{"id": "leopard_lily", "name": "Leopard Lily", "latin": "Lilium pardalinum",
		"note": "Orange turk's-caps spotted maroon, petals swept back, on stalks taller than you.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.RIVERSIDE, "rarity": RARE, "protected": true,
		"grows": {"happy_isles": "", "the_ahwahnee": "cascade"}},
	{"id": "stream_orchid", "name": "Stream Orchid", "latin": "Epipactis gigantea",
		"note": "Little green-and-rust orchids along a dripping wall. Look close: a face in every flower.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.RIVERSIDE, "rarity": RARE, "protected": true,
		"grows": {"happy_isles": "isles"}},
	{"id": "hazelnut", "name": "California Hazelnut", "latin": "Corylus cornuta",
		"note": "Soft, fuzzy leaves and nuts in a bristly husk. Its straight shoots were basket rods.",
		"seasons": GROWING, "habitat": ItemData.Habitat.FOREST, "rarity": UNCOMMON,
		"grows": {"tenaya_creek": "", "mariposa_grove": "mariposa_grove"}},
	{"id": "poison_oak", "name": "Western Poison Oak", "latin": "Toxicodendron diversilobum",
		"note": "Leaves of three, glossy, red in fall. Every part of it, even bare winter twigs, will blister you.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.OAK_WOODLAND, "protected": true,
		"sketch": "You'd rather not touch it. You draw it from a careful step away.",
		"grows": {"ahwahnee_meadow": "oaks", "el_portal": "", "hetch_hetchy": ""}},
	{"id": "oregon_grape", "name": "Oregon-grape", "latin": "Berberis aquifolium",
		"note": "Holly-like leaflets and sour blue berries. The yellow inner bark made a dye.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.FOREST,
		"grows": {"ahwahnee_meadow": "", "wawona": "wawona_hotel"}},
	{"id": "deergrass", "name": "Deergrass", "latin": "Muhlenbergia rigens",
		"note": "Big fountain-shaped clumps. The long straight flower stalks are the foundation of a basket coil.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.MEADOW, "rarity": UNCOMMON,
		"grows": {"ahwahnee_meadow": "meadow", "wawona": ""}},
	{"id": "wild_ginger", "name": "Hartweg's Wild Ginger", "latin": "Asarum hartwegii",
		"note": "Heart-shaped leaves veined silver, and a brown three-tailed flower hidden underneath.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.FOREST, "rarity": UNCOMMON,
		"grows": {"tenaya_creek": "", "mariposa_grove": "mariposa_grove"}},
	{"id": "california_fuchsia", "name": "California Fuchsia", "latin": "Epilobium canum",
		"note": "Scarlet trumpets on dry ledges at the very end of summer, the hummingbirds' last meal.",
		"seasons": SUMMER | FALL, "habitat": ItemData.Habitat.CHAPARRAL, "rarity": UNCOMMON,
		"grows": {"tunnel_view": "", "glacier_point": "", "snow_creek": "switchbacks", "yosemite_falls_trail": "upper_fall_view"}},
	{"id": "mountain_lady_slipper", "name": "Mountain Lady's Slipper", "latin": "Cypripedium montanum",
		"note": "A white pouch under twisted brown petals. A seed needs one fungus, and years, to grow.",
		"seasons": SPRING | SUMMER, "habitat": ItemData.Habitat.FOREST, "rarity": VERY_RARE, "protected": true,
		"grows": {"tenaya_creek": "creek"}},
	# Down the canyon: the foothills at El Portal.
	{"id": "western_redbud", "name": "Western Redbud", "latin": "Cercis occidentalis",
		"note": "Magenta flowers on bare twigs in March, then heart-shaped leaves and pods that hang all winter.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.MEADOW,
		"grows": {"el_portal": "arch_rock", "hetch_hetchy": "kolana"}},
	{"id": "california_poppy", "name": "California Poppy", "latin": "Eschscholzia californica",
		"note": "Four orange petals that fold shut at dusk and on cloudy days.",
		"seasons": SPRING | SUMMER, "habitat": ItemData.Habitat.MEADOW,
		"grows": {"el_portal": "railroad", "hetch_hetchy": "tueeulala"}},
	{"id": "california_buckeye", "name": "California Buckeye", "latin": "Aesculus californica",
		"note": "First tree to leaf out and first to drop its leaves, by midsummer. The big seeds hang on bare.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.MEADOW,
		"grows": {"el_portal": "arrival", "hetch_hetchy": "dam"}},
	{"id": "gray_pine", "name": "Gray Pine", "latin": "Pinus sabiniana",
		"note": "Thin gray-green needles you can see the sky through, a forked trunk, and cones the size of your head.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.MEADOW,
		"grows": {"el_portal": "yosemite_view_lodge", "hetch_hetchy": "rancheria"}},
	{"id": "interior_live_oak", "name": "Interior Live Oak", "latin": "Quercus wislizeni",
		"note": "Glossy green leaves on both sides, and acorns that take two years to ripen.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.OAK_WOODLAND,
		"grows": {"el_portal": "", "hetch_hetchy": ""}},
	{"id": "blue_oak", "name": "Blue Oak", "latin": "Quercus douglasii",
		"note": "Wavy leaves with a blue cast, on the hottest, driest slopes. It drops them to wait out drought.",
		"seasons": GROWING, "habitat": ItemData.Habitat.OAK_WOODLAND, "rarity": UNCOMMON,
		"grows": {"el_portal": "arrival"}},
	{"id": "whiteleaf_manzanita", "name": "Whiteleaf Manzanita", "latin": "Arctostaphylos viscida",
		"note": "Chalky gray-white leaves, sticky twigs, and pink bells in late winter before anything else.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.CHAPARRAL,
		"grows": {"el_portal": ""}},
	{"id": "toyon", "name": "Toyon", "latin": "Heteromeles arbutifolia",
		"note": "Leathery toothed leaves and red berries at Christmas, so it's called California holly.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.CHAPARRAL,
		"grows": {"el_portal": "yosemite_view_lodge"}},
	{"id": "chamise", "name": "Chamise", "latin": "Adenostoma fasciculatum",
		"note": "Needle leaves in bundles and a froth of white flowers. It burns hot and sprouts right back.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.CHAPARRAL,
		"grows": {"el_portal": ""}},
	{"id": "yerba_santa", "name": "Yerba Santa", "latin": "Eriodictyon californicum",
		"note": "Long leaves, varnished on top and felted below. Steeped, it was a tea for colds.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.CHAPARRAL,
		"grows": {"el_portal": "arch_rock"}},
	{"id": "bush_monkeyflower", "name": "Sticky Monkeyflower", "latin": "Diplacus aurantiacus",
		"note": "Apricot trumpets on a sticky shrub that holds on to the hottest rock in the canyon.",
		"seasons": SPRING | SUMMER, "habitat": ItemData.Habitat.CHAPARRAL,
		"grows": {"el_portal": ""}},
	{"id": "blue_elderberry", "name": "Blue Elderberry", "latin": "Sambucus mexicana",
		"note": "Flat cream flower heads, then dusty blue berries. Its hollow stems made clapper sticks.",
		"seasons": GROWING, "habitat": ItemData.Habitat.RIVERSIDE,
		"grows": {"el_portal": ""}},
	{"id": "wild_grape", "name": "California Wild Grape", "latin": "Vitis californica",
		"note": "A vine that climbs the alders to their tops. Small sour grapes, and leaves gone scarlet in fall.",
		"seasons": GROWING, "habitat": ItemData.Habitat.RIVERSIDE, "rarity": UNCOMMON,
		"grows": {"el_portal": "railroad"}},
	{"id": "spicebush", "name": "Western Spicebush", "latin": "Calycanthus occidentalis",
		"note": "Maroon flowers that smell of old wine, along the creek. Crushed, the leaves smell of spice.",
		"seasons": GROWING, "habitat": ItemData.Habitat.RIVERSIDE, "rarity": UNCOMMON,
		"grows": {"el_portal": "yosemite_view_lodge"}},
	{"id": "elegant_clarkia", "name": "Elegant Clarkia", "latin": "Clarkia unguiculata",
		"note": "Pink petals on thin stalks, like little spoons. Named for William Clark, of Lewis and Clark.",
		"seasons": SPRING | SUMMER, "habitat": ItemData.Habitat.MEADOW,
		"grows": {"el_portal": "railroad"}},
	{"id": "blue_dicks", "name": "Blue Dicks", "latin": "Dipterostemon capitatus",
		"note": "A tight head of violet flowers on a bare stalk. The corm was dug and eaten in spring.",
		"seasons": SPRING, "habitat": ItemData.Habitat.MEADOW,
		"grows": {"el_portal": "arch_rock"}},
	{"id": "harvest_brodiaea", "name": "Harvest Brodiaea", "latin": "Brodiaea elegans",
		"note": "Deep violet funnels that open after the grass has gone gold, when the harvest comes in.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.MEADOW,
		"grows": {"el_portal": ""}},
	{"id": "chinese_houses", "name": "Chinese Houses", "latin": "Collinsia heterophylla",
		"note": "Whorls of purple-and-white flowers stacked up the stem like the tiers of a pagoda.",
		"seasons": SPRING, "habitat": ItemData.Habitat.MEADOW, "rarity": UNCOMMON,
		"grows": {"el_portal": "yosemite_view_lodge"}},
	{"id": "fiesta_flower", "name": "Fiesta Flower", "latin": "Pholistoma auritum",
		"note": "Lavender saucers on a sprawling stem with tiny hooks. It catches on your sleeves.",
		"seasons": SPRING, "habitat": ItemData.Habitat.FOREST, "rarity": UNCOMMON,
		"grows": {"el_portal": ""}},
	{"id": "soap_plant", "name": "Soap Plant", "latin": "Chlorogalum pomeridianum",
		"note": "Wavy leaves and a bulb in a hairy coat. Crushed in water it lathers; the fibers made brushes.",
		"seasons": SPRING | SUMMER, "habitat": ItemData.Habitat.OAK_WOODLAND, "rarity": UNCOMMON,
		"grows": {"el_portal": ""}},
	{"id": "coffee_fern", "name": "Coffee Fern", "latin": "Pellaea andromedifolia",
		"note": "Stiff blue-green beads of fronds that curl up in drought and wait for rain.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.CHAPARRAL, "rarity": UNCOMMON,
		"grows": {"el_portal": "arch_rock"}},
	{"id": "pacific_madrone", "name": "Pacific Madrone", "latin": "Arbutus menziesii",
		"note": "Red bark that peels in curls to show green beneath, and orange berries in fall.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.FOREST, "rarity": RARE,
		"grows": {"hetch_hetchy": ""}},
	{"id": "superb_mariposa_lily", "name": "Superb Mariposa Lily", "latin": "Calochortus superbus",
		"note": "Three cupped petals painted with a dark eyespot, like a butterfly's wing. 'Mariposa.'",
		"seasons": SPRING | SUMMER, "habitat": ItemData.Habitat.MEADOW, "rarity": RARE,
		"grows": {"el_portal": "railroad", "wawona": ""}},
	{"id": "congdons_lewisia", "name": "Congdon's Lewisia", "latin": "Lewisia congdonii",
		"note": "Pink-striped flowers on wet cliffs of the Merced canyon, and almost nowhere else on earth.",
		"seasons": SPRING, "habitat": ItemData.Habitat.CHAPARRAL, "rarity": VERY_RARE, "protected": true,
		"grows": {"el_portal": "arch_rock"}},
	{"id": "yosemite_onion", "name": "Yosemite Onion", "latin": "Allium yosemitense",
		"note": "A pale onion on wet slab cracks, white to pink. It grows in Mariposa and Tuolumne counties only.",
		"seasons": SPRING, "habitat": ItemData.Habitat.CHAPARRAL, "rarity": VERY_RARE, "protected": true,
		"grows": {"el_portal": ""}},
	# The big trees: Wawona and the Mariposa Grove.
	{"id": "giant_sequoia", "name": "Giant Sequoia", "latin": "Sequoiadendron giganteum",
		"note": "Awl-shaped scales on rope-like twigs. The largest tree on earth grows from a seed like an oat flake.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.FOREST,
		"grows": {"mariposa_grove": "grizzly_giant", "tuolumne_grove": "big_red", "merced_grove": "cluster"}},
	{"id": "sugar_pine", "name": "Sugar Pine", "latin": "Pinus lambertiana",
		"note": "Needles in fives and the longest cones of any pine, hung from the tips of level branches.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.FOREST,
		"grows": {"mariposa_grove": "mariposa_grove", "glacier_point": "arrival", "wawona": ""}},
	{"id": "mountain_misery", "name": "Mountain Misery", "latin": "Chamaebatia foliolosa",
		"note": "Ferny, sticky, knee-high and pungent. It carpets the pine woods and tars your pants.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.FOREST,
		"grows": {"wawona": "history_center", "crane_flat": "south", "mariposa_grove": "wawona_point"}},
	{"id": "common_camas", "name": "Common Camas", "latin": "Camassia quamash",
		"note": "Starry blue flowers over a wet meadow. The bulbs were dug, pit-roasted, and eaten.",
		"seasons": SPRING, "habitat": ItemData.Habitat.MEADOW, "rarity": UNCOMMON,
		"grows": {"wawona": ""}},
	{"id": "sierra_plum", "name": "Sierra Plum", "latin": "Prunus subcordata",
		"note": "A thorny little plum tree, white with blossom in April, with tart red fruit by August.",
		"seasons": GROWING, "habitat": ItemData.Habitat.OAK_WOODLAND, "rarity": UNCOMMON,
		"grows": {"wawona": "wawona_hotel"}},
	{"id": "pacific_starflower", "name": "Pacific Starflower", "latin": "Lysimachia latifolia",
		"note": "A pink star held up over a whorl of leaves on a stem as thin as thread.",
		"seasons": SPRING | SUMMER, "habitat": ItemData.Habitat.FOREST, "rarity": UNCOMMON,
		"grows": {"mariposa_grove": "mariposa_grove"}},
	{"id": "washington_lily", "name": "Washington Lily", "latin": "Lilium washingtonianum",
		"note": "White trumpets that smell like a perfume shop and blush purple as they age.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.FOREST, "rarity": RARE, "protected": true,
		"grows": {"wawona": ""}},
	{"id": "spotted_coralroot", "name": "Spotted Coralroot", "latin": "Corallorhiza maculata",
		"note": "A leafless orchid, all red-brown stem and tiny spotted flowers. It feeds on fungi.",
		"seasons": SPRING | SUMMER, "habitat": ItemData.Habitat.FOREST, "rarity": RARE, "protected": true,
		"grows": {"mariposa_grove": "mariposa_grove", "merced_grove": "cluster"}},
	{"id": "sugar_stick", "name": "Sugar Stick", "latin": "Allotropa virgata",
		"note": "A white stalk striped red like a peppermint stick, with no green at all. Seldom seen.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.FOREST, "rarity": VERY_RARE, "protected": true,
		"grows": {"mariposa_grove": "grizzly_giant"}},
	{"id": "yosemite_ivesia", "name": "Yosemite Mousetail", "latin": "Ivesia unguiculata",
		"note": "Tiny white flowers on gravelly meadow edges up high, in a few corners of the central Sierra.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.MEADOW, "rarity": VERY_RARE, "protected": true,
		"grows": {"bridalveil_creek": "mcgurk_meadow", "badger_pass": "summit_meadow"}},
	{"id": "bolanders_clover", "name": "Bolander's Clover", "latin": "Trifolium bolanderi",
		"note": "A creeping clover with pale pink heads, in a few meadows off the Glacier Point Road.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.MEADOW, "rarity": VERY_RARE, "protected": true,
		"grows": {"bridalveil_creek": "mono_meadow", "badger_pass": "summit_meadow"}},
	# The rim: Glacier Point, Sentinel Dome, and Taft Point.
	{"id": "jeffrey_pine", "name": "Jeffrey Pine", "latin": "Pinus jeffreyi",
		"note": "Like a ponderosa, but put your nose in the bark: vanilla. The cone's prickles turn in.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.FOREST,
		"grows": {"glacier_point": "sentinel_dome", "taft_point": "profile_cliff", "union_point": "switchbacks", "illilouette": "panorama_point", "bridalveil_creek": "mono_meadow", "dewey_point": "dewey_point", "grand_canyon_tuolumne": "waterwheel_camp", "half_dome": "cables_foot", "little_yosemite_valley": "camp", "snow_creek": "shelf", "eagle_peak": "eagle_peak", "yosemite_point": "yosemite_point", "north_dome": "north_dome", "echo_creek": "wild_ridge_view", "merced_river": "wild_gorge_view"}},
	{"id": "red_fir", "name": "California Red Fir", "latin": "Abies magnifica",
		"note": "Stiff blue-green needles that curve up like a hockey stick, and cones that stand upright.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.FOREST,
		"grows": {"glacier_point": "washburn_point", "taft_point": "roosevelt_meadow", "union_point": "seep", "bridalveil_creek": "campground", "dewey_point": "camp", "badger_pass": "slopes", "ostrander_lake": "", "grand_canyon_tuolumne": "west", "clouds_rest": "forsyth_trail", "half_dome": "trailhead", "snow_creek": "tioga_trail", "eagle_peak": "meadows", "yosemite_point": "junction", "north_dome": "junction", "echo_creek": "echo_creek_camp", "mcgee_lake": "raisin_lake_camp"}},
	{"id": "pinemat_manzanita", "name": "Pinemat Manzanita", "latin": "Arctostaphylos nevadensis",
		"note": "A manzanita that lies down: a green mat over the granite under the firs and pines.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.FOREST,
		"grows": {"glacier_point": "sentinel_dome", "taft_point": "fissures", "union_point": "union_point", "illilouette": "illilouette_overlook", "dewey_point": "crocker_point", "grand_canyon_tuolumne": "east", "clouds_rest": "ridge", "half_dome": "cables_foot", "eagle_peak": "el_capitan", "north_dome": ""}},
	{"id": "snow_plant", "name": "Snow Plant", "latin": "Sarcodes sanguinea", "rarity": RARE, "protected": true,
		"note": "All scarlet, no green. It lives on the fungi at the pines' roots and comes up as the snow goes.",
		"seasons": SPRING | SUMMER, "habitat": ItemData.Habitat.FOREST,
		"grows": {"glacier_point": "arrival", "taft_point": "camp", "union_point": "seep", "bridalveil_creek": "arrival", "badger_pass": "", "crane_flat": "woods", "tuolumne_grove": "loop", "merced_grove": "", "mariposa_grove": "upper_grove"}},
	{"id": "huckleberry_oak", "name": "Huckleberry Oak", "latin": "Quercus vacciniifolia",
		"note": "An oak that stays a shrub, knee to chest high: a tangle of small leaves over the granite.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.CHAPARRAL,
		"grows": {"glacier_point": "washburn_point", "union_point": "switchbacks", "illilouette": "nevada_fall_top", "clouds_rest": "ridge", "snow_creek": "shelf", "eagle_peak": "spur", "yosemite_point": "overlook", "north_dome": "indian_rock", "dewey_point": "stanford_point", "merced_river": "wild_cascade_slabs"}},
	{"id": "bush_chinquapin", "name": "Bush Chinquapin", "latin": "Chrysolepis sempervirens",
		"note": "Leaves gold-dusted underneath and nuts in a burr as spiny as a sea urchin.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.CHAPARRAL,
		"grows": {"glacier_point": ""}},
	{"id": "mountain_whitethorn", "name": "Mountain Whitethorn", "latin": "Ceanothus cordulatus",
		"note": "Flat-topped, gray-green and thorny, with white flowers that smell of honey.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.CHAPARRAL,
		"grows": {"glacier_point": "sentinel_dome", "echo_creek": "echo_valley_camp"}},
	{"id": "sulphur_buckwheat", "name": "Sulphur Buckwheat", "latin": "Eriogonum umbellatum",
		"note": "Balls of yellow flowers held up over a mat of leaves, turning rust as they dry.",
		"seasons": SUMMER | FALL, "habitat": ItemData.Habitat.CHAPARRAL,
		"grows": {"glacier_point": "sentinel_dome", "north_dome": "indian_rock"}},
	{"id": "scarlet_gilia", "name": "Scarlet Gilia", "latin": "Ipomopsis aggregata",
		"note": "Red trumpets flecked with white, held out for the hummingbirds on dry summer slopes.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.CHAPARRAL,
		"grows": {"glacier_point": "", "snow_creek": "shelf"}},
	{"id": "tobacco_brush", "name": "Tobacco Brush", "latin": "Ceanothus velutinus",
		"note": "Glossy, varnished leaves that smell of cinnamon on a hot day. Its seeds wait for fire.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.CHAPARRAL, "rarity": UNCOMMON,
		"grows": {"glacier_point": "washburn_point"}},
	{"id": "mountain_pride", "name": "Mountain Pride", "latin": "Penstemon newberryi",
		"note": "Hot-pink tubes spilling out of a crack in bare granite, as if the rock were blooming.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.CHAPARRAL, "rarity": UNCOMMON,
		"grows": {"glacier_point": "sentinel_dome", "snow_creek": "switchbacks", "eagle_peak": "eagle_peak", "yosemite_point": "yosemite_point", "north_dome": "north_dome", "dewey_point": "dewey_point", "merced_river": "wild_upper_slides"}},
	{"id": "ocean_spray", "name": "Mountain Spray", "latin": "Holodiscus discolor var. microphyllus",
		"note": "Cream plumes of tiny flowers that fade to brown and stay on all winter.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.CHAPARRAL, "rarity": UNCOMMON,
		"grows": {"glacier_point": "apron_top"}},
	{"id": "western_white_pine", "name": "Western White Pine", "latin": "Pinus monticola",
		"note": "Soft blue-green needles in fives and long slender cones. Its bark breaks in checkers.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.FOREST, "rarity": UNCOMMON,
		"grows": {"glacier_point": "sentinel_dome", "taft_point": "overlook", "ostrander_lake": "hut", "clouds_rest": "junction", "half_dome": "trailhead", "badger_pass": "summit_meadow", "mcgee_lake": "wild_tenaya_view"}},
	{"id": "sierra_currant", "name": "Sierra Currant", "latin": "Ribes nevadense",
		"note": "Rosy pink tassels of flowers by the springs, and blue-black berries dusted white.",
		"seasons": GROWING, "habitat": ItemData.Habitat.RIVERSIDE, "rarity": UNCOMMON,
		"grows": {"glacier_point": "", "taft_point": "roosevelt_meadow"}},
	{"id": "sierra_gooseberry", "name": "Sierra Gooseberry", "latin": "Ribes roezlii",
		"note": "Purple berries covered in prickles, on a shrub that's all thorns. Bears eat them anyway.",
		"seasons": GROWING, "habitat": ItemData.Habitat.FOREST, "rarity": UNCOMMON,
		"grows": {"glacier_point": "arrival", "taft_point": "", "badger_pass": "lodge"}},
	{"id": "pinedrops", "name": "Pinedrops", "latin": "Pterospora andromedea",
		"note": "A sticky red-brown stalk hung with cream bells. No green, no leaves: it feeds on fungi.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.FOREST, "rarity": RARE, "protected": true,
		"grows": {"glacier_point": "washburn_point", "wawona": "", "badger_pass": "chinquapin"}},
	{"id": "yosemite_bog_orchid", "name": "Yosemite Bog Orchid", "latin": "Platanthera yosemitensis",
		"note": "Tiny yellow-green flowers that smell like sweaty feet, in a few wet meadows and nowhere else.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.RIVERSIDE, "rarity": VERY_RARE, "protected": true,
		"grows": {"bridalveil_creek": "mcgurk_meadow", "taft_point": "roosevelt_meadow"}},
	# The high country: Tuolumne Meadows, Tenaya Lake, and Cathedral Lakes.
	{"id": "lodgepole_pine", "name": "Lodgepole Pine", "latin": "Pinus contorta",
		"note": "Needles in twos, bark in thin scales like cornflakes. It rings every high meadow.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.HIGH_COUNTRY,
		"grows": {"tuolumne_meadows": "arrival", "tenaya_lake": "", "cathedral_lakes": "", "glen_aulin": "arrival", "bridalveil_creek": "campground", "may_lake": "trailhead", "sunrise_camp": "", "ostrander_lake": "lake", "badger_pass": "summit_meadow", "white_wolf": "lodge", "yosemite_creek": "", "lyell_canyon": "arrival", "vogelsang": "camp", "tioga_pass": "arrival", "mono_pass": "arrival", "grand_canyon_tuolumne": "arrival", "merced_lake": "camp", "ten_lakes": "camp", "clouds_rest": "junction", "upper_long_meadow": "meadow_head_camp", "fletcher_creek": "emeric_lake_camp", "echo_creek": "echo_valley_junction", "mcgee_lake": "mcgee_lake_camp"}},
	{"id": "sierra_juniper", "name": "Sierra Juniper", "latin": "Juniperus grandis",
		"note": "Cinnamon bark and a trunk as thick as it is tall, rooted in a crack in a granite dome.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.HIGH_COUNTRY,
		"grows": {"tuolumne_meadows": "lembert_dome", "tenaya_lake": "overlook", "cathedral_lakes": "overlook", "may_lake": "view_south", "grand_canyon_tuolumne": "leconte_falls", "glen_aulin": "white_cascade", "merced_lake": "west", "yosemite_creek": "falls_trail", "clouds_rest": "ridge", "echo_creek": "wild_high_trail_view", "mcgee_lake": "wild_mcgee_dome", "merced_river": "wild_gorge_view"}},
	{"id": "white_heather", "name": "White Mountain Heather", "latin": "Cassiope mertensiana",
		"note": "Cassiope: tiny white bells over leaves pressed tight as braid. Muir found her under Cathedral Peak.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.HIGH_COUNTRY,
		"grows": {"tuolumne_meadows": "cathedral_lakes_trailhead", "cathedral_lakes": "lower_lake"}},
	{"id": "alpine_shooting_star", "name": "Alpine Shooting Star", "latin": "Primula tetrandra",
		"note": "Magenta petals swept back from a dark point, like something falling. It likes wet feet.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.MEADOW,
		"grows": {"tuolumne_meadows": "soda_springs", "cathedral_lakes": "meadow", "sunrise_camp": "meadow", "white_wolf": "lukens_meadow", "lyell_canyon": "meadow", "vogelsang": "boothe_lake", "tioga_pass": "dana_meadows", "gaylor_lakes": "middle_gaylor", "mono_pass": "spillway_junction", "may_lake": "pond", "ten_lakes": "half_moon_meadow", "upper_long_meadow": "meadow", "fletcher_creek": "wild_lewis_meadow", "mcgee_lake": "wild_creek_pools"}},
	{"id": "lemmons_paintbrush", "name": "Lemmon's Paintbrush", "latin": "Castilleja lemmonii",
		"note": "Purple-pink brushes ankle high in the meadow grass. It taps its neighbors' roots.",
		"seasons": SUMMER | FALL, "habitat": ItemData.Habitat.MEADOW,
		"grows": {"tuolumne_meadows": "tuolumne_lodge", "cathedral_lakes": "meadow", "sunrise_camp": "meadow", "lyell_canyon": "meadow", "vogelsang": "tuolumne_pass", "tioga_pass": "dana_meadows", "gaylor_lakes": "saddle", "badger_pass": "summit_meadow", "upper_long_meadow": "meadow"}},
	{"id": "red_heather", "name": "Red Mountain Heather", "latin": "Phyllodoce breweri",
		"note": "Rose-pink saucers over needle-thin leaves, a mat of it along every granite seep.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.HIGH_COUNTRY,
		"grows": {"tuolumne_meadows": "cathedral_lakes_trailhead", "cathedral_lakes": "upper_lake", "may_lake": "lake", "ten_lakes": "lakes", "lyell_canyon": "canyon_head", "donohue_pass": "tarn_camp", "vogelsang": "fletcher_lake", "gaylor_lakes": "upper_gaylor", "sunrise_camp": "stair", "clouds_rest": "pond", "ostrander_lake": "lake", "upper_long_meadow": "wild_tresidder_tarns", "fletcher_creek": "wild_bench_tarn", "mcgee_lake": "wild_peak_tarns"}},
	{"id": "pussypaws", "name": "Pussypaws", "latin": "Calyptridium umbellatum",
		"note": "Fuzzy pink pads on granite sand. They lie down in the cool of morning and rise in the heat.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.HIGH_COUNTRY,
		"grows": {"tuolumne_meadows": "lembert_dome", "tenaya_lake": "olmsted_point", "cathedral_lakes": "overlook", "glen_aulin": "tuolumne_falls", "ten_lakes": "pass", "lyell_canyon": "canyon_head", "donohue_pass": "donohue_pass", "vogelsang": "vogelsang_pass", "tioga_pass": "dana_trail", "gaylor_lakes": "great_sierra_mine", "mono_pass": "golden_crown", "may_lake": "snow_flat", "sunrise_camp": "stair", "yosemite_creek": "", "clouds_rest": "summit", "ostrander_lake": "trail", "upper_long_meadow": "high_point", "fletcher_creek": "wild_dome_shoulder", "mcgee_lake": "wild_tenaya_view"}},
	{"id": "mule_ears", "name": "Mountain Mule Ears", "latin": "Wyethia mollis",
		"note": "Big woolly leaves like a mule's ears and yellow sunflowers, in dry openings. The leaves rattle in wind.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.HIGH_COUNTRY,
		"grows": {"white_wolf": "", "yosemite_creek": "", "tuolumne_meadows": ""}},
	{"id": "corn_lily", "name": "Corn Lily", "latin": "Veratrum californicum",
		"note": "Pleated leaves on stalks head-high, like corn in the meadow. Every part of it is poison.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.MEADOW,
		"grows": {"tuolumne_meadows": "soda_springs", "taft_point": "roosevelt_meadow", "bridalveil_creek": "mcgurk_meadow", "illilouette": "bridge", "badger_pass": "summit_meadow", "dewey_point": "swale", "white_wolf": "lukens_meadow", "lyell_canyon": "ireland_junction", "tioga_pass": "dana_fork", "mono_pass": "parker_junction", "may_lake": "snow_flat", "merced_lake": "", "sunrise_camp": "meadow", "ten_lakes": "half_moon_meadow", "yosemite_creek": "creek", "clouds_rest": "pond", "crane_flat": "meadow", "eagle_peak": "meadows", "upper_long_meadow": "meadow", "fletcher_creek": "wild_lewis_meadow", "echo_creek": "wild_fork_meadow", "mcgee_lake": "wild_polly_dome_lakes"}},
	{"id": "shorthair_sedge", "name": "Shorthair Sedge", "latin": "Carex filifolia var. erostrata",
		"note": "Fine green turf of dry, gravelly flats up high. Sedges have edges: roll a stem, it's three-sided.",
		"seasons": GROWING, "habitat": ItemData.Habitat.MEADOW,
		"grows": {"tuolumne_meadows": "", "cathedral_lakes": "meadow", "sunrise_camp": "meadow", "vogelsang": "", "lyell_canyon": "", "gaylor_lakes": ""}},
	{"id": "fireweed", "name": "Fireweed", "latin": "Chamaenerion angustifolium",
		"note": "Magenta spires that come up first after a burn. By fall the pods spill silky seed.",
		"seasons": SUMMER | FALL, "habitat": ItemData.Habitat.MEADOW,
		"grows": {"tuolumne_meadows": "tuolumne_lodge", "echo_creek": "echo_valley_camp"}},
	{"id": "lemmons_willow", "name": "Lemmon's Willow", "latin": "Salix lemmonii",
		"note": "A shrubby willow in thickets by the Tuolumne. Its catkins feed the first bees of the year.",
		"seasons": GROWING, "habitat": ItemData.Habitat.RIVERSIDE,
		"grows": {"tuolumne_meadows": "", "tenaya_lake": "east_beach", "cathedral_lakes": "lower_lake", "glen_aulin": "pool", "merced_lake": "inlet", "lyell_canyon": "lyell_fork_camp", "donohue_pass": "footbridge_camp", "vogelsang": "fletcher_lake", "tioga_pass": "dana_fork", "gaylor_lakes": "middle_gaylor", "mono_pass": "spillway_lake", "ten_lakes": "grant_lakes", "white_wolf": "middle_fork", "yosemite_creek": "creek", "little_yosemite_valley": "river", "yosemite_point": "footbridge", "ostrander_lake": "outlet", "upper_long_meadow": "wild_echo_creek", "fletcher_creek": "lewis_creek_camp", "echo_creek": "wild_confluence_pools", "mcgee_lake": "cathedral_creek_ford"}},
	{"id": "mountain_hemlock", "name": "Mountain Hemlock", "latin": "Tsuga mertensiana",
		"note": "Its top always nods over, as if bowing. Muir thought it the most beautiful conifer of all.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.HIGH_COUNTRY, "rarity": UNCOMMON,
		"grows": {"tuolumne_meadows": "cathedral_lakes_trailhead", "cathedral_lakes": "camp", "glen_aulin": "camp", "may_lake": "camp", "sunrise_camp": "camp", "vogelsang": "", "ten_lakes": "lakes", "clouds_rest": ""}},
	{"id": "quaking_aspen", "name": "Quaking Aspen", "latin": "Populus tremuloides",
		"note": "Round leaves on flat stalks that shiver in the lightest air, then turn gold all at once.",
		"seasons": GROWING, "habitat": ItemData.Habitat.RIVERSIDE, "rarity": UNCOMMON,
		"grows": {"tuolumne_meadows": "lembert_dome", "merced_lake": "inlet", "tioga_pass": ""}},
	{"id": "labrador_tea", "name": "Western Labrador Tea", "latin": "Rhododendron columbianum",
		"note": "White flower clusters over leathery leaves rolled under at the edges, in cold bogs.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.RIVERSIDE, "rarity": UNCOMMON,
		"grows": {"tuolumne_meadows": "", "tenaya_lake": "outlet", "vogelsang": "fletcher_lake", "white_wolf": "lukens_lake", "ostrander_lake": "outlet", "fletcher_creek": "wild_babcock_lake", "echo_creek": "wild_bench_tarns", "mcgee_lake": "wild_raisin_lake", "merced_river": "wild_bench_tarn"}},
	{"id": "alpine_laurel", "name": "Alpine Laurel", "latin": "Kalmia polifolia",
		"note": "Pink cups whose stamens are tucked in like sprung traps. A bee lands, and they flick pollen.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.RIVERSIDE, "rarity": UNCOMMON,
		"grows": {"tuolumne_meadows": "soda_springs", "donohue_pass": "upper_tarn", "vogelsang": "boothe_lake", "upper_long_meadow": "wild_echo_lake"}},
	{"id": "elephants_head", "name": "Elephant's Head", "latin": "Pedicularis groenlandica",
		"note": "Look close at the pink spike: every flower is a tiny elephant, trunk and ears and all.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.MEADOW, "rarity": UNCOMMON,
		"grows": {"tuolumne_meadows": "soda_springs", "lyell_canyon": "meadow", "vogelsang": "tuolumne_pass", "tioga_pass": "dana_meadows", "mono_pass": "spillway_lake", "sunrise_camp": "meadow", "white_wolf": "lukens_meadow", "upper_long_meadow": "meadow", "fletcher_creek": "meadow"}},
	{"id": "lewis_monkeyflower", "name": "Blushing Monkeyflower", "latin": "Erythranthe erubescens",
		"note": "Rose-pink faces with yellow-haired throats along cold streams. Long called Lewis's monkeyflower.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.RIVERSIDE, "rarity": UNCOMMON,
		"grows": {"tuolumne_meadows": "", "glacier_point": "", "echo_creek": "wild_merced_slides"}},
	{"id": "dwarf_bilberry", "name": "Dwarf Bilberry", "latin": "Vaccinium cespitosum",
		"note": "Ankle-high, with pink urns for flowers and blue berries by August, if the bears leave any.",
		"seasons": SUMMER | FALL, "habitat": ItemData.Habitat.MEADOW, "rarity": UNCOMMON,
		"grows": {"tuolumne_meadows": "tuolumne_lodge", "vogelsang": "tuolumne_pass", "gaylor_lakes": "middle_gaylor"}},
	{"id": "leichtlins_mariposa", "name": "Leichtlin's Mariposa Lily", "latin": "Calochortus leichtlinii",
		"note": "Three white petals each with a black spot over yellow, on dry granite gravel.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.HIGH_COUNTRY, "rarity": UNCOMMON,
		"grows": {"tuolumne_meadows": "lembert_dome"}},
	{"id": "whitebark_pine", "name": "Whitebark Pine", "latin": "Pinus albicaulis",
		"note": "Wind-bent at timberline. Nutcrackers bury its seeds by the thousand and forget a few.",
		"seasons": ALL_YEAR, "habitat": ItemData.Habitat.HIGH_COUNTRY, "rarity": RARE, "protected": true,
		"sketch": "Threatened across the West since 2022, by blister rust, beetles and warmth. You draw it and leave it be.",
		"grows": {"vogelsang": "", "donohue_pass": "", "gaylor_lakes": "", "tioga_pass": "", "mono_pass": "", "ten_lakes": "pass", "may_lake": "view_south"}},
	{"id": "sierra_gentian", "name": "Sierra Gentian", "latin": "Gentianopsis holopetala",
		"note": "Deep blue trumpets that twist shut at night and in shade, late in a meadow's summer.",
		"seasons": SUMMER | FALL, "habitat": ItemData.Habitat.MEADOW, "rarity": RARE,
		"grows": {"tuolumne_meadows": "soda_springs", "lyell_canyon": "meadow", "tioga_pass": "dana_meadows", "mono_pass": "spillway_junction"}},
	{"id": "explorers_gentian", "name": "Explorer's Gentian", "latin": "Gentiana calycosa",
		"note": "One blue-violet bell per stem, by a cold creek. Find it and you're far from the road.",
		"seasons": SUMMER | FALL, "habitat": ItemData.Habitat.RIVERSIDE, "rarity": RARE,
		"grows": {"tuolumne_meadows": "cathedral_lakes_trailhead", "donohue_pass": "footbridge_camp", "upper_long_meadow": "wild_echo_lake", "fletcher_creek": "emeric_junction"}},
	{"id": "white_bog_orchid", "name": "White Bog Orchid", "latin": "Platanthera dilatata",
		"note": "A spike of small white orchids that smell of cloves, standing in the wettest meadow.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.MEADOW, "rarity": UNCOMMON, "protected": true,
		"grows": {"tuolumne_meadows": "soda_springs", "white_wolf": "lukens_meadow"}},
	{"id": "sierra_primrose", "name": "Sierra Primrose", "latin": "Primula suffrutescens",
		"note": "Magenta primroses with yellow eyes, wedged in granite cracks where the snow lies late.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.HIGH_COUNTRY, "rarity": RARE, "protected": true,
		"grows": {"may_lake": "view_south", "clouds_rest": "", "vogelsang": "", "donohue_pass": ""}},
	# The food plants: what the forage in your pack grows on, from the Valley
	# to the high country. They came into the book last; the book shows each
	# hub's plants together, so they sit with their neighbors there.
	{"id": "miners_lettuce", "name": "Miner's Lettuce", "latin": "Claytonia perfoliata",
		"note": "Round leaves that wrap the stem like a saucer, with tiny white flowers set in the middle.",
		"seasons": SPRING, "habitat": ItemData.Habitat.OAK_WOODLAND,
		"grows": {"lamon_homestead": "", "ahwahnee_meadow": "oaks", "el_portal": "", "pate_valley": "camp"}},
	{"id": "mountain_strawberry", "name": "Mountain Strawberry", "latin": "Fragaria virginiana",
		"note": "Three toothed leaflets, white five-petaled flowers, and berries no bigger than a fingertip.",
		"seasons": SPRING | SUMMER, "habitat": ItemData.Habitat.MEADOW,
		"grows": {"yosemite_village": "cooks_meadow", "lamon_homestead": "", "tuolumne_meadows": ""}},
	{"id": "sierra_onion", "name": "Sierra Onion", "latin": "Allium campanulatum",
		"note": "A loose ball of pale pink stars on a bare stalk, over a small bulb that tastes sharp and sweet.",
		"seasons": SPRING | SUMMER, "habitat": ItemData.Habitat.MEADOW,
		"grows": {"lamon_homestead": "", "wawona": "", "glacier_point": ""}},
	{"id": "yampah", "name": "Parish's Yampah", "latin": "Perideridia parishii ssp. latifolia",
		"note": "Lacy white umbels over the wet meadow and a sweet, nutty root. Know it well: its cousins are deadly.",
		"seasons": SUMMER | FALL, "habitat": ItemData.Habitat.MEADOW,
		"grows": {"lamon_homestead": "", "leidig_meadow": "", "tuolumne_meadows": ""}},
	{"id": "yerba_buena", "name": "Wild Mint", "latin": "Mentha arvensis",
		"note": "Square stems and rings of pale lilac flowers in the leaf joints, in wet ground. Crush a leaf: pure mint.",
		"seasons": GROWING, "habitat": ItemData.Habitat.RIVERSIDE,
		"grows": {"ahwahnee_meadow": "river_bank", "happy_isles": "", "lamon_homestead": ""}},
	{"id": "coyote_mint", "name": "Mountain Coyote Mint", "latin": "Monardella odoratissima",
		"note": "Pompoms of pale lavender flowers on dry, rocky slopes, and a strong clean smell of mint.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.CHAPARRAL,
		"grows": {"tunnel_view": "", "glacier_point": "sentinel_dome"}},
	{"id": "california_blackberry", "name": "California Blackberry", "latin": "Rubus ursinus",
		"note": "The native bramble: it trails instead of arching, with three leaflets and sweet black berries.",
		"seasons": GROWING, "habitat": ItemData.Habitat.RIVERSIDE,
		"grows": {"ahwahnee_trail": "river_bank", "lamon_homestead": "", "el_portal": ""}},
	{"id": "whitebark_raspberry", "name": "Whitebark Raspberry", "latin": "Rubus leucodermis",
		"note": "Arching canes chalk-white as if dusted with flour, and dark purple berries that pull off like a cap.",
		"seasons": GROWING, "habitat": ItemData.Habitat.FOREST,
		"grows": {"the_ahwahnee": "", "curry_village": "", "wawona": ""}},
	{"id": "cow_clover", "name": "Cow Clover", "latin": "Trifolium wormskioldii",
		"note": "Big rose-purple clover heads in the wettest meadow grass. The young leaves are good to eat.",
		"seasons": SPRING | SUMMER, "habitat": ItemData.Habitat.MEADOW,
		"grows": {"ahwahnee_meadow": "meadow", "wawona": ""}},
	# Above the trees (Enid Michael's "Above the Trees"): the alpine
	# fell-fields over Vogelsang, Donohue, Gaylor, Tioga and Mono passes. Up
	# here a cushion can be decades old, so nearly everything is sketched.
	{"id": "sky_pilot", "name": "Sky Pilot", "latin": "Polemonium eximium", "rarity": VERY_RARE, "protected": true,
		"note": "Blue-violet globes with a musky smell, on the last rocks below the highest summits. Sierra only.",
		"sketch": "It grows only on the highest peaks, above 11,500 feet. You sketch it, kneeling, with the wind at your back.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.HIGH_COUNTRY,
		"grows": {"tioga_pass": ""}},
	{"id": "alpine_gold", "name": "Alpine Gold", "latin": "Hulsea algida", "rarity": UNCOMMON, "protected": true,
		"note": "Sticky, woolly leaves and one big yellow daisy, alone in the talus. It smells of pitch.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.HIGH_COUNTRY,
		"grows": {"mono_pass": "", "donohue_pass": "", "tioga_pass": "", "vogelsang": ""}},
	{"id": "covilles_columbine", "name": "Coville's Columbine", "latin": "Aquilegia pubescens", "rarity": UNCOMMON, "protected": true,
		"note": "Cream flowers held upright, with long spurs for hawkmoths. Where it meets crimson columbine, pink hybrids.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.HIGH_COUNTRY,
		"grows": {"vogelsang": "", "donohue_pass": "", "gaylor_lakes": "", "mono_pass": "", "ten_lakes": ""}},
	{"id": "rock_fringe", "name": "Rock Fringe", "latin": "Epilobium obcordatum", "protected": true,
		"note": "Rose-magenta flowers bigger than the plant, fringing the foot of a boulder.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.HIGH_COUNTRY,
		"grows": {"vogelsang": "", "donohue_pass": "", "ten_lakes": "", "gaylor_lakes": "", "clouds_rest": ""}},
	{"id": "alpine_paintbrush", "name": "Dwarf Alpine Paintbrush", "latin": "Castilleja nana", "protected": true,
		"note": "A finger-high paintbrush in dusty yellow and purple-gray. You have to kneel to see it.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.HIGH_COUNTRY,
		"grows": {"gaylor_lakes": "", "mono_pass": "", "tioga_pass": "", "donohue_pass": "", "vogelsang": ""}},
	{"id": "alpine_willow", "name": "Alpine Willow", "latin": "Salix petrophila", "protected": true,
		"note": "A whole willow an inch tall, its catkins standing higher than its leaves.",
		"seasons": GROWING, "habitat": ItemData.Habitat.HIGH_COUNTRY,
		"grows": {"gaylor_lakes": "", "mono_pass": "", "donohue_pass": "", "vogelsang": "", "lyell_canyon": ""}},
	{"id": "cushion_phlox", "name": "Cushion Phlox", "latin": "Phlox condensata", "rarity": UNCOMMON, "protected": true,
		"note": "A hard green cushion covered in white stars. One as wide as your hand may be older than you.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.HIGH_COUNTRY,
		"grows": {"gaylor_lakes": "", "mono_pass": "", "tioga_pass": "", "donohue_pass": ""}},
	{"id": "mountain_sorrel", "name": "Mountain Sorrel", "latin": "Oxyria digyna",
		"note": "Kidney-shaped leaves, tart as lemon, in wet rock cracks. The same plant grows on the Arctic tundra.",
		"seasons": SUMMER | FALL, "habitat": ItemData.Habitat.HIGH_COUNTRY,
		"grows": {"vogelsang": "", "donohue_pass": "", "gaylor_lakes": "", "mono_pass": "", "ten_lakes": ""}},
	{"id": "davidsons_penstemon", "name": "Davidson's Penstemon", "latin": "Penstemon davidsonii", "protected": true,
		"note": "Fat lavender trumpets lying on a mat of tiny leaves: mountain pride's alpine cousin.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.HIGH_COUNTRY,
		"grows": {"vogelsang": "", "donohue_pass": "", "gaylor_lakes": "", "mono_pass": "", "tioga_pass": "", "may_lake": "view_south"}},
	{"id": "roseroot", "name": "Western Roseroot", "latin": "Rhodiola integrifolia", "protected": true,
		"note": "Succulent stems topped with dark red flowers, beside a snowmelt trickle.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.HIGH_COUNTRY,
		"grows": {"vogelsang": "", "donohue_pass": "", "gaylor_lakes": "", "mono_pass": "", "lyell_canyon": ""}},
	{"id": "alpine_lewisia", "name": "Alpine Lewisia", "latin": "Lewisia pygmaea", "rarity": UNCOMMON, "protected": true,
		"note": "Pink-white stars flat on wet gravel, gone a few weeks after the snow. Congdon's lewisia's high cousin.",
		"seasons": SUMMER, "habitat": ItemData.Habitat.HIGH_COUNTRY,
		"grows": {"vogelsang": "", "gaylor_lakes": "", "donohue_pass": "", "mono_pass": ""}},
	{"id": "tundra_aster", "name": "Tundra Aster", "latin": "Oreostemma alpigenum var. andersonii",
		"note": "One lavender daisy per stem over grassy leaves: the commonest flower of a late high meadow.",
		"seasons": SUMMER | FALL, "habitat": ItemData.Habitat.MEADOW,
		"grows": {"lyell_canyon": "", "vogelsang": "", "gaylor_lakes": "", "tioga_pass": "", "tuolumne_meadows": ""}},
	{"id": "alpine_goldenrod", "name": "Alpine Goldenrod", "latin": "Solidago multiradiata",
		"note": "Goldenrod shrunk to a hand's height. Lay it beside the Valley's: the same plan, cut down by cold.",
		"seasons": SUMMER | FALL, "habitat": ItemData.Habitat.MEADOW,
		"grows": {"lyell_canyon": "", "vogelsang": "", "gaylor_lakes": "", "ten_lakes": "", "mono_pass": ""}},
	# Back from the old damage: grows only in a meadow the player has restored,
	# once it's thriving (Restoration; PlantSpawner skips it until then).
	{"id": "upswept_moonwort", "name": "Upswept Moonwort", "latin": "Botrychium ascendens",
		"note": "A thumb-high fern: one leaf of fan-shaped lobes swept upward, and a stalk of spore beads like tiny grapes.",
		"seasons": SUMMER | FALL, "habitat": ItemData.Habitat.MEADOW, "rarity": VERY_RARE, "protected": true,
		"sketch": "It grows only where the ground stays wet all summer, and there are only a few. You draw it on your knees and leave it standing.",
		"restored": "cathedral_meadow",
		"grows": {"cathedral_lakes": "meadow"}},
]

## What the press book's quests turn up about the lost Guardian, in order.
## Each is shown in the Journal once its quest is done.
const CLUES: Array[Dictionary] = [
	{"quest": "enid_press", "text": "The press came with a stack of old sheets. Each is labeled \"Collected for the Guardian of Yosemite\" and each is empty: just the faint outline of a plant."},
	{"quest": "hodges_herbarium", "text": "Ranger Hodges has the name of every Guardian the State appointed until 1906. None of them left these sheets."},
	{"quest": "hodges_canyon", "text": "The labels name places from El Portal to the Tuolumne. Whoever the Guardian was, they meant to walk the whole park."},
	{"quest": "clark_grove_sprigs", "text": "Clark never knew who the labels meant. He remembers a gap in the talus under the Royal Arches, and a tin box he left alone."},
	{"quest": "enid_rim", "text": "Enid laid your Jeffrey pine on an old sheet. It fits its outline needle for needle."},
	{"quest": "muir_cassiope", "text": "Muir: \"A guardian who gathers and never signs. I should like to meet that one.\""},
	{"quest": "grinnell_field_notes", "text": "Grinnell read the old labels and smiled: every one gives a place and a height, the way his own field notes do. The Guardian kept notes like a naturalist."},
	{"quest": "grinnell_life_zones", "text": "Sorted by height, the old sheets climb the mountain zone by zone, from the foothill chaparral to timberline. The Guardian walked a transect."},
	{"quest": "enid_above_trees", "text": "The top sheets hold outlines of plants that grow only above the trees. Whoever traced them stood on the passes."},
	{"quest": "grinnell_century", "text": "Grinnell: \"Notes like these pay off a century on, when someone walks the same line again.\" Someone has. It was you."},
	{"quest": "enid_full_press", "text": "Every outline is filled, and every one by you. One sheet is left with no outline at all."},
	{"quest": "lost_guardian", "text": "The last sheet holds a mirror. The lost Guardian was you all along."},
]

## Plant id -> {"where": region display name, "date": "Spring 3, Year 1"}.
var pressed: Dictionary = {}

var _by_id: Dictionary = {}
var _icons: Dictionary = {}
var _pressing_notes: Dictionary = {}


func _ready() -> void:
	add_to_group("persist")
	for i in PLANTS.size():
		_by_id[PLANTS[i].id] = i


func start_new_game() -> void:
	pressed = {}
	changed.emit()


## True once Enid Michael has handed over the plant press.
func has_press() -> bool:
	return QuestLog.is_unlocked(ABILITY)


## The plant's entry in PLANTS, or {} if there's no such plant.
func get_plant(id: String) -> Dictionary:
	return PLANTS[_by_id[id]] if _by_id.has(id) else {}


func has(id: String) -> bool:
	return pressed.has(id)


func has_all(ids: Array) -> bool:
	return ids.all(func(id: String) -> bool: return pressed.has(id))


## How many plants are in the book; with [param hub], only those that grow there.
func count(hub := "") -> int:
	if hub == "":
		return pressed.size()
	var n := 0
	for id: String in pressed:
		if hub in hubs_of(get_plant(id)):
			n += 1
	return n


## How many of the book's plants grow in [param hub] at all.
func total(hub := "") -> int:
	if hub == "":
		return PLANTS.size()
	return PLANTS.filter(func(plant: Dictionary) -> bool: return hub in hubs_of(plant)).size()


## The hubs [param plant] grows in (the Valley's smaller areas count as the Valley).
static func hubs_of(plant: Dictionary) -> Array[String]:
	var result: Array[String] = []
	for region_id: String in plant.get("grows", {}):
		var hub: String = VALLEY if region_id in VALLEY_AREAS else (
			"tuolumne_meadows" if region_id in HIGH_COUNTRY_AREAS else (
			"glacier_point" if region_id in RIM_AREAS else (
			"el_portal" if region_id in FOOTHILL_AREAS else (
			"wawona" if region_id in WAWONA_AREAS else region_id))))
		if not hub in result:
			result.append(hub)
	return result


static func in_season(plant: Dictionary, season: int) -> bool:
	return int(plant.seasons) & (1 << season) != 0


## COMMON, UNCOMMON, RARE or VERY_RARE.
static func rarity(plant: Dictionary) -> int:
	return int(plant.get("rarity", COMMON))


static func rarity_name(plant: Dictionary) -> String:
	return RARITY_NAMES[rarity(plant)]


## How many patches of [param plant] grow in each region it grows in.
static func patches(plant: Dictionary) -> int:
	return PATCHES[rarity(plant)]


## What the player writes instead of pressing a protected plant.
static func sketch_reason(plant: Dictionary) -> String:
	return plant.get("sketch", "Too rare to pick. You draw it in the press book and leave it standing.")


## How many plants of [param at_least] rarity or rarer are in the book, and
## how many there are: [found, total].
func rare_count(at_least := RARE) -> Array[int]:
	var found := 0
	var all := 0
	for plant: Dictionary in PLANTS:
		if rarity(plant) >= at_least:
			all += 1
			found += int(pressed.has(plant.id))
	return [found, all]


## Puts a plant in the book. Returns true the first time.
func press(id: String, where := "") -> bool:
	if not _by_id.has(id) or pressed.has(id):
		return false
	pressed[id] = {"where": where, "date": GameClock.get_date_string()}
	changed.emit()
	return true


## The plant's 32x32 drawing, from the sheet tools/plants/plant_art.gd makes.
func icon(id: String) -> Texture2D:
	if not _by_id.has(id):
		return null
	if not _icons.has(id):
		var index: int = _by_id[id]
		var atlas := AtlasTexture.new()
		atlas.atlas = load(SHEET)
		atlas.region = Rect2(index % SHEET_COLUMNS * FRAME, index / SHEET_COLUMNS * FRAME, FRAME, FRAME)
		_icons[id] = atlas
	return _icons[id]


## The plant's pressed specimen, drawn big for its sheet in the Press Book.
func pressing(id: String) -> Texture2D:
	return _frame(id, PRESSINGS, PRESSING_SIZE, "p")


## The magnified detail beside the specimen (a needle bundle, a flower's face).
func pressing_detail(id: String) -> Texture2D:
	return _frame(id, PRESSING_DETAILS, Vector2i(PRESSING_DETAIL_SIZE, PRESSING_DETAIL_SIZE), "d")


## The plant's family ("Rose family, Rosaceae") and what its detail shows.
func pressing_notes(id: String) -> Dictionary:
	if _pressing_notes.is_empty():
		var text := FileAccess.get_file_as_string(PRESSING_DATA)
		var parsed: Variant = JSON.parse_string(text) if text != "" else null
		_pressing_notes = parsed if parsed is Dictionary else {"": {}}
	return _pressing_notes.get(id, {})


func _frame(id: String, sheet: String, size: Vector2i, kind: String) -> Texture2D:
	if not _by_id.has(id):
		return null
	var key := kind + id
	if not _icons.has(key):
		var index: int = _by_id[id]
		var atlas := AtlasTexture.new()
		atlas.atlas = load(sheet)
		atlas.region = Rect2(index % PRESSING_COLUMNS * size.x, index / PRESSING_COLUMNS * size.y, size.x, size.y)
		_icons[key] = atlas
	return _icons[key]


## Where and when to look for a plant, for a page of the book that's still
## empty: "Conifer shade at Glacier Point. Spring and summer."
func hint(plant: Dictionary) -> String:
	var places := PackedStringArray()
	for hub in hubs_of(plant):
		places.append(HUB_NAMES.get(hub, hub))
	var habitat: String = HABITAT_NAMES.get(plant.habitat, "open ground")
	var text := "%s, %s. %s." % [habitat[0].to_upper() + habitat.substr(1), " and ".join(places), seasons_text(int(plant.seasons))]
	var site := str(plant.get("restored", ""))
	if site != "" and not Restoration.is_complete(site):
		text += " Only once %s has been restored." % Restoration.SITES[site].name
	return text


static func seasons_text(mask: int) -> String:
	if mask == ALL_YEAR:
		return "All year"
	var names := PackedStringArray()
	for i in 4:
		if mask & (1 << i) != 0:
			names.append(["Spring", "Summer", "Fall", "Winter"][i])
	if names.size() <= 1:
		return "".join(names) + " only"
	return ", ".join(names.slice(0, names.size() - 1)) + " and " + names[names.size() - 1].to_lower()


## What the press book's quests have turned up about the lost Guardian.
func clues() -> PackedStringArray:
	var result := PackedStringArray()
	for clue: Dictionary in CLUES:
		if QuestLog.is_completed(clue.quest):
			result.append(clue.text)
	return result


func save_data() -> Dictionary:
	return {"pressed": pressed}


func load_data(data: Dictionary) -> void:
	pressed = {}
	var saved: Dictionary = data.get("pressed", {})
	for id in saved:
		if _by_id.has(str(id)):
			pressed[str(id)] = saved[id]
	changed.emit()
