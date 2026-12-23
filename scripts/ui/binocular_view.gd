class_name BinocularView
extends CanvasLayer
## Looking through one of Glacier Point's coin-operated viewers. The whole
## view from the railing is painted once as a panorama, three screens wide,
## by the climbing screen's sky and skyline painters (ClimbSky,
## ClimbLandscape) for the hour and the weather: Sentinel Rock and El Capitan
## down the Valley to the west, Yosemite Falls and the Royal Arches across
## it, Half Dome and Clouds Rest up Tenaya Canyon, the Merced's staircase of
## falls to the east under the snowy Sierra crest, and Curry Village 3,200
## feet straight down. You see it through two round lenses.
##
## Pan along the skyline, tilt down to the Valley floor, and switch between
## 8x and 16x. Hold a peak or a waterfall in the crosshairs and the viewer
## names it: brackets close round it, and the plaque below gives its height,
## how far off it is, its bearing, and a line about it. Everything you've
## named stays named (Park.spotted_peaks), and the tally at the right counts
## them.
##
##   var view := BinocularView.new()
##   view.setup("glacier_point", 65.0)   # facing Half Dome
##   add_child(view)
##   await view.finished

signal finished

const SCREEN := Vector2(480, 270)
const SHADER := preload("res://assets/shaders/binoculars.gdshader")
const P := preload("res://scripts/climb/art/climb_paint.gd")

## The two lenses, and the crosshair between them.
const LENS_LEFT := Vector2(182, 116)
const LENS_RIGHT := Vector2(298, 116)
const LENS_RADIUS := 100.0
const CENTER := Vector2(240, 116)
## Where the plaque under the lenses begins.
const PLAQUE_Y := 222.0
const ZOOMS := [1.0, 2.0]
const ZOOM_NAMES := ["8x", "16x"]
## Panorama pixels per second at 8x (half that, on screen, at 16x).
const PAN_SPEED := 120.0
const TILT_SPEED := 0.85
const TILT_MIN := -0.75
const TILT_MAX := 0.9
## Seconds a new landmark has to stay in the crosshairs to be named.
const LOCK := 0.6
## How far either side of the crosshair a landmark still counts as in it.
const REACH := 28.0
## The camera's height in the panorama, and how the layers (far, middle,
## near, the floor) sit level and rise as you tilt down: nearer things move
## more, so the drop feels like a drop.
const CAM_Y := 130.0
const LAYER_DROP := [0.0, 0.0, 0.0, 82.0]
const LAYER_TILT := [70.0, 95.0, 125.0, 200.0]
## The lip of Glacier Point itself, at the foot of the view when you look
## down: where it sits level, and how fast it rises.
const RIM_Y := 262.0
const RIM_TILT := 104.0
const SKY_TOP := -80.0
const SKY_TILT := 50.0
const SKY_H := 330
const IRIS := 0.35
## A view painted from the real terrain (VistaPicture) moves this many pixels
## for a whole unit of tilt.
const BAKE_TILT := 110.0

const INK := Color("2a1b14")
const GOLD := Color("e8c068")
const PAPER := Color("efe4c8")
const DIM := Color("9a8f7a")
const FAINT := Color(0.937, 0.894, 0.784, 0.32)

## Each viewpoint and what's in it. The panorama runs from bearing "from" to
## "to" (past 360 for the far side of north), at "density" pixels per degree
## ([bearing, density] knots, eased between), so the compass runs smoothly
## and crowded stretches of skyline get more room. Every target stands at
## its true bearing from the railing. One with a landmark kind "k" is painted
## by ClimbLandscape (in layer "l", at scale "s"); "on" names the landmark a
## target is a part of; "floor" puts one on the Valley floor (at that height
## in the floor picture), "floor_river" on the river. "ax" is where across
## its landmark the anchor (the brackets) goes, its fall (or arches, or
## summit) as the real skyline from here has it if not given, and
## "ay" how far down from there. "stat" is the height (or the drop, for a
## fall), "mi" how far off, in miles. "text_fall" and "text_winter", when
## there, replace "text" in that season. "village" is where Curry Village
## stands in ClimbLandscape's floor picture, so it can be slid under its
## bearing. "fore" is what stands in front of you (VistaArt.rim), "ridges"
## what the country between the landmarks is ("granite" or "forest", one
## for all three depths or one each), "floor_marks" things on the floor at
## their bearings ({"k": "lake" | "tarn" | "meadow" | "hotel" | "dome", "b",
## "d" px below the floor's far edge, "w", "h"}), and "tilt" how far down
## a vista's sweep (VistaView) looks.
const VIEWS := {
	"glacier_point": {
		"title": "Glacier Point", "elevation": "7,214 ft", "vantage": "glacier_point",
		"from": 242.0, "to": 506.0, "ground": "curry", "village": 335, "fore": "rail",
		"density": [[242, 7], [258, 8], [264, 15], [282, 15], [288, 3.5], [320, 3.5], [325, 10], [340, 10], [346, 4], [358, 4],
			[366, 11], [378, 13], [392, 12], [398, 8], [406, 10], [418, 14], [428, 14], [432, 11], [440, 15], [450, 12],
			[456, 13], [468, 12], [476, 10], [490, 8], [506, 8]],
		"backdrop": [{"k": "north_rim", "b": 302.0, "s": 1.1, "l": 1}, {"k": "high_sierra", "b": 92.0, "s": 1.0, "l": 0}, {"k": "high_sierra", "b": 113.0, "s": 0.8, "l": 0}],
		"targets": [
			{"id": "sentinel_rock", "name": "Sentinel Rock", "k": "sentinel_rock", "l": 2, "s": 0.95, "bearing": 266, "stat": "7,038 ft", "mi": 1.5,
				"text": "A granite obelisk on the Valley's south wall, 3,000 feet above the floor. In spring Sentinel Fall drops down the cliff beside it."},
			{"id": "el_capitan", "name": "El Capitan", "k": "el_capitan", "l": 1, "s": 0.72, "bearing": 274, "stat": "7,573 ft", "mi": 3.5,
				"text": "Three thousand feet of sheer granite down the Valley. Warren Harding's team topped out the Nose in 1958, after 47 days of work on the wall."},
			{"id": "eagle_peak", "name": "Eagle Peak", "k": "three_brothers", "l": 1, "s": 0.75, "bearing": 280, "stat": "7,779 ft", "mi": 2.6,
				"text": "The highest of the Three Brothers, three tilted blocks of granite stepped up the north wall, each broken off along the same set of joints."},
			{"id": "yosemite_falls", "name": "Yosemite Falls", "k": "yosemite_falls", "l": 1, "s": 0.8, "bearing": 325, "stat": "2,425 ft drop", "mi": 2.2, "ay": 0.25,
				"text": "Upper Fall, Middle Cascades and Lower Fall together drop 2,425 feet: one of the tallest waterfalls in North America. Loudest in May and June.",
				"text_fall": "Upper Fall, Middle Cascades and Lower Fall together drop 2,425 feet. By fall the creek runs low or dry; the first big storms bring it back."},
			{"id": "yosemite_point", "name": "Yosemite Point", "k": "north_rim", "l": 1, "s": 0.9, "bearing": 339, "stat": "6,936 ft", "mi": 2.2,
				"text": "The rim just east of the falls. Below it, Lost Arrow Spire stands out from the wall like a blade, 200 feet clear of the cliff at its tip."},
			{"id": "royal_arches", "name": "Royal Arches", "k": "royal_arches", "l": 2, "s": 1.0, "bearing": 4, "stat": "1,500 ft tall", "mi": 1.4, "ay": 0.3,
				"text": "Great arcs of granite that peeled off the wall in sheets, like the layers of an onion. The Ahwahnee Hotel sits in the trees at their foot."},
			{"id": "north_dome", "name": "North Dome", "k": "north_dome", "l": 1, "s": 1.05, "bearing": 20, "stat": "7,542 ft", "mi": 2.1,
				"text": "A rounded crown above the Royal Arches, shaped as the granite shed its outer shells one by one. The view of Half Dome from its top is famous."},
			{"id": "basket_dome", "name": "Basket Dome", "k": "basket_dome", "l": 1, "s": 0.85, "bearing": 25, "stat": "7,612 ft", "mi": 2.6,
				"text": "A smaller dome on the north rim, above the mouth of Tenaya Canyon and Mirror Lake."},
			{"id": "mt_hoffmann", "name": "Mount Hoffmann", "k": "mt_hoffmann", "l": 0, "s": 1.3, "bearing": 27, "stat": "10,850 ft", "mi": 8.7,
				"text": "Near the geographic center of the park. From its summit, on a clear day, you can see most of Yosemite at once."},
			{"id": "washington_column", "name": "Washington Column", "k": "washington_column", "l": 2, "s": 0.9, "bearing": 34, "stat": "5,912 ft", "mi": 1.5,
				"text": "A tall pillar of granite beside the Royal Arches. Astroman, one of the great free climbs, goes straight up its east face."},
			{"id": "mt_watkins", "name": "Mount Watkins", "k": "mt_watkins", "l": 1, "s": 1.0, "bearing": 50, "stat": "8,500 ft", "mi": 4.1,
				"text": "Named for Carleton Watkins, whose photographs in the 1860s helped win the Valley its protection. Its south face drops into Tenaya Canyon."},
			{"id": "clouds_rest", "name": "Clouds Rest", "k": "clouds_rest", "l": 0, "s": 1.5, "bearing": 61, "stat": "9,926 ft", "mi": 5.3,
				"text": "Higher than Half Dome, standing behind it. Its northwest face falls nearly a mile into Tenaya Canyon, one of the biggest granite faces anywhere."},
			{"id": "half_dome", "name": "Half Dome", "k": "half_dome", "l": 1, "s": 1.35, "bearing": 65, "stat": "8,842 ft", "mi": 2.5,
				"text": "Its northwest face is nearly sheer for 2,000 feet. Royal Robbins's team climbed it in 1957: the first Grade VI climb in the country."},
			{"id": "mt_broderick", "name": "Mount Broderick", "k": "mt_broderick", "l": 2, "s": 1.0, "bearing": 74, "stat": "6,706 ft", "mi": 2.9,
				"text": "A rounded knob beside Liberty Cap, its granite smoothed and polished by the ice that once filled the canyon to its shoulders."},
			{"id": "liberty_cap", "name": "Liberty Cap", "k": "liberty_cap", "l": 1, "s": 1.3, "bearing": 76, "stat": "7,076 ft", "mi": 3.3,
				"text": "A smooth granite dome standing over Nevada Fall. The Mist Trail and the John Muir Trail both pass beneath it."},
			{"id": "mt_florence", "name": "Mount Florence", "k": "mt_florence", "l": 0, "s": 0.85, "bearing": 85, "stat": "12,561 ft", "mi": 13.3,
				"text": "Named for Florence Hutchings, the first child of settlers born in Yosemite Valley, in 1864. She grew up climbing all over it."},
			{"id": "mt_maclure", "name": "Mount Maclure", "k": "mt_maclure", "l": 0, "s": 0.8, "bearing": 87, "stat": "12,880 ft", "mi": 16.0,
				"text": "In 1872 John Muir set stakes in the glacier on its flank and watched them move: proof that living ice still worked in the Sierra."},
			{"id": "mt_lyell", "name": "Mount Lyell", "k": "mt_lyell", "l": 0, "s": 0.75, "bearing": 89, "stat": "13,114 ft", "mi": 16.5,
				"text": "The highest peak in the park. The Lyell Glacier on its north side feeds the Tuolumne River."},
			{"id": "vernal_fall", "name": "Vernal Fall", "k": "vernal_fall", "l": 2, "s": 1.0, "bearing": 97, "stat": "317 ft drop", "mi": 1.6, "ay": 0.1,
				"text": "The Merced drops 317 feet in a broad curtain. In spring its spray soaks everyone on the Mist Trail's granite stairs beside it."},
			{"id": "nevada_fall", "name": "Nevada Fall", "k": "nevada_fall", "l": 1, "s": 1.0, "bearing": 100, "stat": "594 ft drop", "mi": 2.3, "ay": 0.2,
				"text": "The Merced pours 594 feet over a granite lip and twists as it falls. The John Muir Trail crosses the river just above it."},
			{"id": "mt_clark", "name": "Mount Clark", "k": "mt_clark", "l": 0, "s": 0.75, "bearing": 106, "stat": "11,522 ft", "mi": 8.4,
				"text": "A sharp fin of the Clark Range, named for Galen Clark, the first Guardian of Yosemite."},
			{"id": "mt_starr_king", "name": "Mount Starr King", "k": "mt_starr_king", "l": 1, "s": 1.45, "bearing": 120, "stat": "9,092 ft", "mi": 4.7,
				"text": "A steep bald dome, named for Thomas Starr King, whose letters from Yosemite in 1860 helped draw the country's eye to it."},
			{"id": "illilouette_fall", "name": "Illilouette Fall", "k": "illilouette_fall", "l": 2, "s": 1.3, "bearing": 123, "stat": "370 ft drop", "mi": 0.8, "ay": 0.1,
				"text": "Illilouette Creek drops 370 feet into its own gorge, hidden from the Valley floor. This is one of the few places you can see it."},
			{"id": "curry_village", "name": "Curry Village", "floor": 306, "bearing": 7, "stat": "3,200 ft below", "mi": 0.5,
				"text": "Camp Curry, founded in 1899. On summer nights the Firefall poured off the cliff right where you're standing, to cheers from down there."},
			{"id": "merced_river", "name": "The Merced River", "floor_river": true, "bearing": 20, "stat": "3,200 ft below", "mi": 0.8,
				"text": "Down from its falls, the Merced winds slow through the Valley's meadows, and on west to the San Joaquin."},
		],
	},
	"olmsted_point": {
		"title": "Olmsted Point", "elevation": "8,400 ft", "vantage": "olmsted_point",
		"hint": "Pan along the skyline: down Tenaya Canyon to the south, around to Tenaya Lake and the high country east. Hold a peak in the crosshairs to name it.",
		"from": 170.0, "to": 440.0, "wrap": 160.0, "ground": "granite", "fore": "slab", "alpine": true, "ridges": ["granite", "granite", "forest"],
		"floor_marks": [{"k": "lake", "b": 62.0, "d": 44, "w": 84, "h": 8}],
		"density": [[170, 8], [178, 12], [192, 12], [200, 14], [224, 14], [232, 6], [246, 2.5], [316, 2.5], [324, 9], [338, 9],
			[346, 2.5], [404, 2.5], [412, 10], [436, 10], [440, 8]],
		"backdrop": [{"k": "high_sierra", "b": 420.0, "s": 0.9, "l": 0}, {"k": "high_sierra", "b": 186.0, "s": 0.7, "l": 0}],
		"targets": [
			{"id": "clouds_rest", "name": "Clouds Rest", "k": "clouds_rest", "l": 1, "s": 1.45, "bearing": 185, "stat": "9,926 ft", "mi": 3.0,
				"text": "From here you see its whole north side: one sweep of bare granite falling more than 4,000 feet into Tenaya Canyon. The trail to its summit starts at Tenaya Lake."},
			{"id": "half_dome", "name": "Half Dome", "k": "half_dome", "l": 0, "s": 0.72, "bearing": 211, "stat": "8,842 ft", "mi": 5.2,
				"text": "Seen from behind: the rounded back the cables climb, with the sheer northwest face in profile on the right. The Valley sees only its cut face."},
			{"id": "mt_watkins", "name": "Mount Watkins", "k": "mt_watkins", "l": 1, "s": 1.1, "bearing": 218, "stat": "8,500 ft", "mi": 3.5,
				"text": "Across Tenaya Canyon from Half Dome, above Mirror Lake. Named for Carleton Watkins, whose photographs in the 1860s helped win the Valley its protection."},
			{"id": "mt_hoffmann", "name": "Mount Hoffmann", "k": "mt_hoffmann", "l": 1, "s": 1.2, "bearing": 331, "stat": "10,850 ft", "mi": 2.8,
				"text": "Near the geographic center of the park. Named for Charles Hoffmann, the topographer of the California Geological Survey, who climbed it in 1863."},
			{"id": "tenaya_peak", "name": "Tenaya Peak", "k": "tenaya_peak", "l": 1, "s": 1.0, "bearing": 71, "stat": "10,301 ft", "mi": 2.3,
				"text": "The granite peak over Tenaya Lake. Its slabs sweep straight down toward the water, and the lake fills the basin the glacier scooped out at its foot."},
		],
	},
	"taft_point": {
		"title": "Taft Point", "elevation": "7,503 ft", "vantage": "taft_point",
		"hint": "Pan across the Valley from the lip of The Fissures: Bridalveil and Cathedral Rocks west, El Capitan straight across, and Yosemite Falls east. Hold a landmark to name it.",
		"from": 265.0, "to": 435.0, "ground": "valley_forest", "fore": "rail",
		"floor_marks": [{"k": "meadow", "b": 330.0, "d": 84, "w": 110, "h": 12}],
		"density": [[265, 8], [278, 12], [300, 12], [322, 14], [344, 14], [360, 10], [385, 12], [418, 12], [435, 8]],
		"backdrop": [{"k": "north_rim", "b": 344.0, "s": 1.0, "l": 0}, {"k": "north_rim", "b": 374.0, "s": 0.9, "l": 0}],
		"targets": [
			{"id": "bridalveil_fall_rim", "name": "Bridalveil Fall", "k": "bridalveil", "l": 1, "s": 0.9, "bearing": 278, "stat": "620 ft drop", "mi": 2.4, "ay": 0.25,
				"text": "Pohono, the blowing wind. Seen from high on the south rim, the whole plume swings sideways across its granite amphitheater."},
			{"id": "cathedral_rocks_rim", "name": "Cathedral Rocks", "k": "cathedral_rocks", "l": 2, "s": 1.0, "bearing": 296, "stat": "6,638 ft", "mi": 1.7,
				"text": "Three massive granite buttresses stepping down from the south rim, with the two Cathedral Spires perched off their flank."},
			{"id": "ribbon_fall", "name": "Ribbon Fall", "k": "vernal_fall", "l": 1, "s": 0.9, "bearing": 314, "stat": "1,612 ft drop", "mi": 2.6, "ay": 0.25,
				"text": "The longest single-drop waterfall in North America, tucked into a shadowed alcove just west of El Capitan. Fed only by snowmelt, it vanishes by mid-summer."},
			{"id": "el_capitan", "name": "El Capitan", "k": "el_capitan", "l": 2, "s": 1.25, "bearing": 332, "stat": "7,573 ft", "mi": 1.9,
				"text": "Straight across the Valley from Taft Point, barely two miles away. Even at 8x you can trace the Nose prow and the great roof high on the face."},
			{"id": "eagle_peak", "name": "The Three Brothers", "k": "three_brothers", "l": 1, "s": 1.0, "bearing": 356, "stat": "7,779 ft", "mi": 1.7,
				"text": "Three tilted granite gables rising in step above Leidig Meadow to Eagle Peak, the highest point on the Valley's north rim."},
			{"id": "yosemite_falls", "name": "Yosemite Falls", "k": "yosemite_falls", "l": 1, "s": 0.95, "bearing": 30, "stat": "2,425 ft drop", "mi": 2.3, "ay": 0.25,
				"text": "All three drops laid open across the Valley: Upper Fall plunging from its notch, the Middle Cascades, and Lower Fall thundering into the pines."},
			{"id": "sentinel_rock", "name": "Sentinel Rock", "k": "sentinel_rock", "l": 2, "s": 1.05, "bearing": 56, "stat": "7,038 ft", "mi": 1.2,
				"text": "Standing just east along the south rim, its sheer north face catching the afternoon light above Sentinel Beach."},
		],
	},
	"union_point": {
		"title": "Union Point", "elevation": "6,316 ft", "vantage": "taft_point",
		"hint": "Pan along the north wall from the knob on the Four Mile Trail: El Capitan far west, Yosemite Falls straight across, and Half Dome around to the east. Hold a landmark to name it.",
		"from": 280.0, "to": 445.0, "ground": "valley_forest",
		"density": [[280, 8], [300, 12], [330, 14], [355, 12], [380, 12], [410, 12], [445, 8]],
		"backdrop": [{"k": "north_rim", "b": 350.0, "s": 1.0, "l": 0}, {"k": "north_rim", "b": 390.0, "s": 0.9, "l": 0}],
		"targets": [
			{"id": "el_capitan", "name": "El Capitan", "k": "el_capitan", "l": 1, "s": 0.95, "bearing": 292, "stat": "7,573 ft", "mi": 3.4,
				"text": "Far down the Valley to the west, its whole south face in profile. From here the Nose is the sharp prow on the left."},
			{"id": "sentinel_rock", "name": "Sentinel Rock", "k": "sentinel_rock", "l": 2, "s": 1.15, "bearing": 318, "stat": "7,038 ft", "mi": 0.6,
				"text": "Right next door along the south rim, so close you look across at its summit rather than up at it."},
			{"id": "eagle_peak", "name": "The Three Brothers", "k": "three_brothers", "l": 1, "s": 0.95, "bearing": 336, "stat": "7,779 ft", "mi": 2.1,
				"text": "Eagle Peak and its two lower brothers, stepping down to the Valley floor above Leidig Meadow."},
			{"id": "yosemite_falls", "name": "Yosemite Falls", "k": "yosemite_falls", "l": 1, "s": 1.1, "bearing": 2, "stat": "2,425 ft drop", "mi": 1.3,
				"text": "Straight across the Valley, all three drops in one look: the best view of the falls from the south rim, which is why the Four Mile Trail stops here."},
			{"id": "royal_arches", "name": "Royal Arches", "k": "royal_arches", "l": 2, "s": 1.0, "bearing": 52, "stat": "1,500 ft arches", "mi": 2.0,
				"text": "Great curved sheets of granite stacked above the Ahwahnee, peeling off the wall like layers of an onion."},
			{"id": "half_dome", "name": "Half Dome", "k": "half_dome", "l": 1, "s": 1.2, "bearing": 78, "stat": "8,842 ft", "mi": 3.3,
				"text": "Around to the east past Glacier Point, its sheer face catching the evening light."},
		],
	},
	"columbia_rock": {
		"title": "Columbia Rock", "elevation": "5,031 ft", "vantage": "taft_point",
		"hint": "Pan up the Valley from the railing a mile up the Yosemite Falls Trail: the Royal Arches and Half Dome east, Glacier Point and Sentinel Rock across, Cathedral Rocks west. Hold a landmark to name it.",
		"from": 70.0, "to": 230.0, "wrap": 0.0, "ground": "valley_forest", "fore": "rail",
		"density": [[70, 8], [90, 12], [120, 14], [150, 12], [180, 12], [210, 12], [230, 8]],
		"backdrop": [{"k": "north_rim", "b": 140.0, "s": 1.0, "l": 0}, {"k": "high_sierra", "b": 96.0, "s": 0.8, "l": 0}],
		"targets": [
			{"id": "royal_arches", "name": "Royal Arches", "k": "royal_arches", "l": 2, "s": 0.9, "bearing": 80, "stat": "1,500 ft arches", "mi": 1.9,
				"text": "Up the Valley on this same north wall, the great curved sheets of granite above the Ahwahnee."},
			{"id": "half_dome", "name": "Half Dome", "k": "half_dome", "l": 1, "s": 1.0, "bearing": 89, "stat": "8,842 ft", "mi": 3.7,
				"text": "Straight up the Valley, its sheer face turned toward you. From down here it already stands higher than the rim behind you."},
			{"id": "glacier_point", "name": "Glacier Point", "k": "glacier_point", "l": 1, "s": 1.0, "bearing": 123, "stat": "7,214 ft", "mi": 1.8,
				"text": "The overlook on the south rim, 2,000 feet above you even here. The Four Mile Trail zigzags up the wall below it."},
			{"id": "sentinel_rock", "name": "Sentinel Rock", "k": "sentinel_rock", "l": 2, "s": 1.1, "bearing": 147, "stat": "7,038 ft", "mi": 1.7,
				"text": "Straight across the Valley: the granite obelisk on the south wall, with Sentinel Fall beside it in spring."},
			{"id": "cathedral_rocks", "name": "Cathedral Rocks", "k": "cathedral_rocks", "l": 2, "s": 1.0, "bearing": 215, "stat": "6,638 ft", "mi": 2.4,
				"text": "Down the Valley to the southwest, the three buttresses over Bridalveil Fall."},
		],
	},
	"yosemite_point": {
		"title": "Yosemite Point", "elevation": "6,936 ft", "vantage": "taft_point",
		"hint": "Pan across from the railing east of the falls: North Dome and Clouds Rest east, Half Dome up-canyon, Glacier Point and Sentinel Rock across the Valley. Hold a landmark to name it.",
		"from": 60.0, "to": 200.0, "wrap": 0.0, "ground": "valley_forest", "fore": "rail",
		"density": [[60, 8], [80, 12], [110, 14], [140, 12], [170, 12], [200, 8]],
		"backdrop": [{"k": "north_rim", "b": 165.0, "s": 1.0, "l": 0}, {"k": "high_sierra", "b": 100.0, "s": 0.9, "l": 0}],
		"targets": [
			{"id": "north_dome", "name": "North Dome", "k": "north_dome", "l": 1, "s": 1.0, "bearing": 77, "stat": "7,542 ft", "mi": 2.0,
				"text": "East along this rim, the round dome over the Royal Arches. The trail goes on to its top."},
			{"id": "clouds_rest", "name": "Clouds Rest", "k": "clouds_rest", "l": 0, "s": 1.3, "bearing": 82, "stat": "9,926 ft", "mi": 5.3,
				"text": "The long ridge behind Half Dome, a thousand feet higher than it, falling nearly a mile into Tenaya Canyon."},
			{"id": "half_dome", "name": "Half Dome", "k": "half_dome", "l": 1, "s": 1.25, "bearing": 104, "stat": "8,842 ft", "mi": 2.9,
				"text": "Up the Valley, its sheer northwest face catching the afternoon light."},
			{"id": "liberty_cap", "name": "Liberty Cap", "k": "liberty_cap", "l": 1, "s": 1.0, "bearing": 119, "stat": "7,076 ft", "mi": 4.1,
				"text": "The smooth dome over Nevada Fall, on the Merced's way down from the high country."},
			{"id": "glacier_point", "name": "Glacier Point", "k": "glacier_point", "l": 1, "s": 1.1, "bearing": 160, "stat": "7,214 ft", "mi": 1.9,
				"text": "Across the Valley, the railed overlook on the south rim, a little higher than you are."},
			{"id": "sentinel_rock", "name": "Sentinel Rock", "k": "sentinel_rock", "l": 2, "s": 1.1, "bearing": 178, "stat": "7,038 ft", "mi": 2.2,
				"text": "Due south across the Valley, the granite obelisk over Sentinel Beach."},
		],
	},
	"eagle_peak": {
		"title": "Eagle Peak", "elevation": "7,779 ft", "vantage": "taft_point",
		"hint": "Pan from the top of the Three Brothers: Clouds Rest and Half Dome far up the Valley, Glacier Point and Sentinel Rock across, Cathedral Rocks and Bridalveil Fall south, El Capitan close by to the west. Hold a landmark to name it.",
		"from": 70.0, "to": 230.0, "wrap": 0.0, "ground": "valley_forest",
		"density": [[70, 8], [95, 12], [130, 14], [170, 12], [200, 12], [230, 8]],
		"backdrop": [{"k": "north_rim", "b": 150.0, "s": 1.0, "l": 0}, {"k": "high_sierra", "b": 100.0, "s": 0.9, "l": 0}],
		"targets": [
			{"id": "clouds_rest", "name": "Clouds Rest", "k": "clouds_rest", "l": 0, "s": 1.2, "bearing": 81, "stat": "9,926 ft", "mi": 7.3,
				"text": "Far up the Valley, the high ridge standing behind Half Dome."},
			{"id": "half_dome", "name": "Half Dome", "k": "half_dome", "l": 0, "s": 0.95, "bearing": 95, "stat": "8,842 ft", "mi": 4.8,
				"text": "At the head of the Valley, the whole length of it between you."},
			{"id": "glacier_point", "name": "Glacier Point", "k": "glacier_point", "l": 1, "s": 1.0, "bearing": 120, "stat": "7,214 ft", "mi": 3.0,
				"text": "The south rim's overlook, lower than you are here on the highest point of the north rim."},
			{"id": "sentinel_rock", "name": "Sentinel Rock", "k": "sentinel_rock", "l": 1, "s": 1.0, "bearing": 133, "stat": "7,038 ft", "mi": 2.8,
				"text": "Across the Valley and a little east, the obelisk on the south wall."},
			{"id": "cathedral_rocks", "name": "Cathedral Rocks", "k": "cathedral_rocks", "l": 2, "s": 1.1, "bearing": 186, "stat": "6,638 ft", "mi": 2.5,
				"text": "Straight across the Valley, the three granite buttresses stepping down from the south rim."},
			{"id": "bridalveil_fall_rim", "name": "Bridalveil Fall", "k": "bridalveil", "l": 2, "s": 0.9, "bearing": 210, "stat": "620 ft drop", "mi": 2.8, "ay": 0.25,
				"text": "Pohono, the blowing wind, swinging sideways in its granite alcove at the Valley's mouth."},
			{"id": "el_capitan", "name": "El Capitan", "k": "el_capitan", "l": 2, "s": 1.1, "bearing": 217, "stat": "7,569 ft", "mi": 1.5,
				"text": "Close by to the southwest, its summit just lower than you are. The trail goes on there."},
		],
	},
	"el_capitan_summit": {
		"title": "El Capitan", "elevation": "7,569 ft", "vantage": "taft_point",
		"hint": "Pan from the top of El Capitan: Half Dome far up the Valley, Glacier Point and Sentinel Rock across, Cathedral Rocks and Bridalveil Fall straight below. Hold a landmark to name it.",
		"from": 70.0, "to": 220.0, "wrap": 0.0, "ground": "valley_forest", "fore": "slab",
		"density": [[70, 8], [95, 12], [130, 14], [170, 12], [200, 12], [220, 8]],
		"backdrop": [{"k": "north_rim", "b": 130.0, "s": 1.0, "l": 0}, {"k": "high_sierra", "b": 90.0, "s": 0.9, "l": 0}],
		"targets": [
			{"id": "half_dome", "name": "Half Dome", "k": "half_dome", "l": 0, "s": 0.85, "bearing": 82, "stat": "8,842 ft", "mi": 5.7,
				"text": "At the far head of the Valley, seven miles of it laid out between you."},
			{"id": "clouds_rest", "name": "Clouds Rest", "k": "clouds_rest", "l": 0, "s": 1.1, "bearing": 83, "stat": "9,926 ft", "mi": 9.0,
				"text": "The long ridge far up the Valley, standing behind Half Dome."},
			{"id": "glacier_point", "name": "Glacier Point", "k": "glacier_point", "l": 1, "s": 0.9, "bearing": 94, "stat": "7,214 ft", "mi": 3.5,
				"text": "The overlook on the south rim, up the Valley."},
			{"id": "sentinel_rock", "name": "Sentinel Rock", "k": "sentinel_rock", "l": 1, "s": 1.0, "bearing": 103, "stat": "7,038 ft", "mi": 3.0,
				"text": "The obelisk on the south wall, up the Valley from Cathedral Rocks."},
			{"id": "cathedral_rocks", "name": "Cathedral Rocks", "k": "cathedral_rocks", "l": 2, "s": 1.2, "bearing": 153, "stat": "6,638 ft", "mi": 1.4,
				"text": "Straight across the Valley from El Capitan, the two great walls facing each other over the Merced."},
			{"id": "bridalveil_fall_rim", "name": "Bridalveil Fall", "k": "bridalveil", "l": 2, "s": 1.0, "bearing": 201, "stat": "620 ft drop", "mi": 1.3, "ay": 0.25,
				"text": "Just across and down the Valley, blowing in its alcove under Cathedral Rocks."},
		],
	},
	"north_dome": {
		"title": "North Dome", "elevation": "7,542 ft", "vantage": "",
		"hint": "Pan from the top of North Dome: Mount Watkins and Clouds Rest east, Half Dome face-on across Tenaya Canyon, Liberty Cap and Mount Starr King behind, Glacier Point down the Valley. Hold a landmark to name it.",
		"from": 60.0, "to": 220.0, "wrap": 0.0, "ground": "valley_forest", "fore": "slab",
		"floor_marks": [{"k": "tarn", "b": 122.0, "d": 92, "w": 14, "h": 3}],
		"density": [[60, 8], [90, 12], [120, 6], [150, 6], [180, 12], [220, 8]],
		"backdrop": [{"k": "high_sierra", "b": 120.0, "s": 1.0, "l": 0}, {"k": "north_rim", "b": 200.0, "s": 0.9, "l": 0}],
		"targets": [
			{"id": "mt_watkins", "name": "Mount Watkins", "k": "mt_watkins", "l": 1, "s": 1.1, "bearing": 74, "stat": "8,500 ft", "mi": 2.1,
				"text": "Across Tenaya Canyon to the east, its south face dropping toward Mirror Lake."},
			{"id": "clouds_rest", "name": "Clouds Rest", "k": "clouds_rest", "l": 0, "s": 1.4, "bearing": 84, "stat": "9,926 ft", "mi": 3.3,
				"text": "Up Tenaya Canyon, the long granite ridge higher than Half Dome."},
			{"id": "half_dome", "name": "Half Dome", "k": "half_dome", "l": 1, "s": 1.6, "bearing": 143, "stat": "8,842 ft", "mi": 1.5,
				"text": "Face-on across Tenaya Canyon, close enough to trace the Regular Northwest Face route, the first Grade VI in the country, climbed in 1957."},
			{"id": "liberty_cap", "name": "Liberty Cap", "k": "liberty_cap", "l": 1, "s": 1.0, "bearing": 146, "stat": "7,076 ft", "mi": 2.9,
				"text": "Peeking out past Half Dome's shoulder, the dome over Nevada Fall."},
			{"id": "mt_starr_king", "name": "Mount Starr King", "k": "mt_starr_king", "l": 0, "s": 1.2, "bearing": 163, "stat": "9,092 ft", "mi": 4.8,
				"text": "The steep bald dome far to the south, beyond the Illilouette."},
			{"id": "glacier_point", "name": "Glacier Point", "k": "glacier_point", "l": 1, "s": 1.0, "bearing": 212, "stat": "7,214 ft", "mi": 2.6,
				"text": "Down the Valley across the canyon mouth, the overlook on the south rim."},
		],
	},
	"cathedral_pass": {
		"title": "Cathedral Pass Overlook", "elevation": "9,700 ft", "vantage": "cathedral_pass",
		"hint": "Pan around the High Sierra crest: Mount Hoffmann northwest, Cathedral Peak and Echo Peaks north, Mount Lyell east, and Clouds Rest south. Hold a peak to name it.",
		"from": 300.0, "to": 548.0, "ground": "granite", "fore": "alpine", "alpine": true, "ridges": ["granite", "granite", "forest"],
		"floor_marks": [{"k": "lake", "b": 350.0, "d": 52, "w": 56, "h": 7}, {"k": "lake", "b": 22.0, "d": 34, "w": 30, "h": 4}],
		"density": [[300, 7], [318, 11], [358, 9], [372, 13], [408, 12], [445, 7], [475, 11], [512, 11], [536, 12], [548, 7]],
		"backdrop": [{"k": "high_sierra", "b": 442.0, "s": 1.0, "l": 0}, {"k": "high_sierra", "b": 524.0, "s": 0.85, "l": 0}],
		"targets": [
			{"id": "mt_hoffmann", "name": "Mount Hoffmann", "k": "mt_hoffmann", "l": 1, "s": 1.1, "bearing": 318, "stat": "10,850 ft", "mi": 5.4,
				"text": "The geographic heart of Yosemite. From its summit ridge on a clear morning you can see both Half Dome and the Cathedral Range."},
			{"id": "cathedral_peak", "name": "Cathedral Peak", "k": "cathedral_peak", "l": 2, "s": 1.2, "bearing": 12, "stat": "10,911 ft", "mi": 1.4,
				"text": "A granite spire towering straight over the lakes. John Muir stood alone on its narrow summit block in 1869, the first person known to climb it."},
			{"id": "echo_peaks", "name": "Echo Peaks", "k": "echo_peaks", "l": 2, "s": 1.15, "bearing": 48, "stat": "11,160 ft", "mi": 1.6,
				"text": "A serrated ridge of nine granite pinnacles east of Upper Cathedral Lake, sheltering late-summer snowfields in their north chutes."},
			{"id": "mt_lyell", "name": "Mount Lyell", "k": "mt_lyell", "l": 0, "s": 1.15, "bearing": 115, "stat": "13,114 ft", "mi": 10.6,
				"text": "The highest point in Yosemite National Park, holding the remnant ice of the Lyell Glacier at the head of the Tuolumne River."},
			{"id": "tenaya_peak", "name": "Tenaya Peak", "k": "tenaya_peak", "l": 1, "s": 1.1, "bearing": 152, "stat": "10,301 ft", "mi": 2.4,
				"text": "Polished granite slabs descending toward Tenaya Lake. Its northwest buttress is a classic alpine ridge climb."},
			{"id": "clouds_rest", "name": "Clouds Rest", "k": "clouds_rest", "l": 1, "s": 1.1, "bearing": 176, "stat": "9,926 ft", "mi": 5.8,
				"text": "A long knife-edge ridge rising more than a thousand feet higher than Half Dome, dividing Tenaya Canyon from Little Yosemite Valley."},
		],
	},
	"hetch_hetchy": {
		"title": "O'Shaughnessy Dam", "elevation": "3,800 ft", "vantage": "hetch_hetchy",
		"hint": "Pan east up the flooded granite canyon of Hetch Hetchy: Tueeulala and Wapama Falls on the north wall, Hetch Hetchy Dome ahead, and Kolana Rock across the water.",
		"from": 395.0, "to": 505.0, "ground": "reservoir", "fore": "dam", "tilt": 0.3, "ridges": "granite",
		"density": [[395, 10], [412, 14], [428, 14], [444, 14], [464, 12], [486, 14], [505, 10]],
		"backdrop": [{"k": "high_sierra", "b": 455.0, "s": 0.8, "l": 0}],
		"targets": [
			{"id": "tueeulala_fall", "name": "Tueeulala Fall", "k": "tueeulala_fall", "l": 2, "s": 1.0, "bearing": 52, "stat": "880 ft drop", "mi": 1.3, "ay": 0.25,
				"text": "A slender spring cascade drifting down the dark north cliff like smoke. By August its stream dries up, leaving only water streaks on the granite."},
			{"id": "wapama_falls", "name": "Wapama Falls", "k": "wapama_falls", "l": 2, "s": 1.15, "bearing": 68, "stat": "1,080 ft drop", "mi": 2.1, "ay": 0.25,
				"text": "Falls Creek plunges more than a thousand feet down stepped granite ledges and crashes under the footbridges straight into the reservoir."},
			{"id": "hetch_hetchy_dome", "name": "Hetch Hetchy Dome", "k": "hetch_hetchy_dome", "l": 1, "s": 1.1, "bearing": 84, "stat": "6,197 ft", "mi": 3.0,
				"text": "A high granite dome crowning the north rim above Wapama Falls, sculpted by the same Tuolumne glaciers that carved the Grand Canyon of the Tuolumne."},
			{"id": "rancheria_mountain", "name": "Rancheria Mountain", "k": "high_sierra", "l": 0, "s": 0.9, "bearing": 104, "stat": "8,864 ft", "mi": 6.4,
				"text": "A long forested ridge rising into Yosemite's quiet northern backcountry, where trails climb past Rancheria Falls toward Tiltill Valley and Lake Vernon."},
			{"id": "kolana_rock", "name": "Kolana Rock", "k": "kolana_rock", "l": 2, "s": 1.2, "bearing": 126, "stat": "5,772 ft", "mi": 1.9,
				"text": "A bold 1,900-foot granite monolith rising directly above the south shore, Hetch Hetchy's counterpart to Sentinel Rock and Cathedral Rocks."},
		],
	},
}

var view_id := "glacier_point"
var spec: Dictionary = {}
## Where the viewer is pointed (panorama x at the crosshair), how far it's
## tilted down (-0.75 up .. 1 down), and the magnification (an index into
## ZOOMS, and the scale on its way there).
var pan_x := 0.0
var tilt := 0.0
var zoom_index := 0
var zoom := 1.0
## The landmark in the crosshairs (an index into targets), or -1.
var focus := -1

var _start_bearing := 65.0
var _targets: Array[Dictionary] = []
var _anchors: Array[Vector2] = []
var _scale := PackedFloat32Array()
## The panorama's width, in pixels.
var _width := 0
var _hour := 12.0
var _pal: Dictionary = {}
var _weather: Dictionary = {}
var _ready_to_draw := false
var _task := -1
var _painted: Dictionary = {}
var _sky: Texture2D
var _layers: Array[Texture2D] = []
var _rim: Texture2D
## The layer pictures, kept to tell when a nearer ridge hides a landmark.
var _images: Array[Image] = []
var _falls: Array[Dictionary] = []
var _clouds: Array[Dictionary] = []
var _canvas: Control
var _picture: Control
var _lens: ColorRect
var _overlay: Control
var _mat: ShaderMaterial
var _time := 0.0
var _open := 0.0
var _closing := false
var _focus_pull := 1.0
var _vel := Vector2.ZERO
var _lock := 0.0
var _flash := 0.0
var _new_mark := 0.0
var _plaque_in := 0.0
var _dragging := false
## The view painted from the real terrain, when there is one for this
## viewpoint (assets/vistas/<id>, VistaPicture): its facts, and the picture.
## Without one the panorama is painted here, as before.
var _bake: Dictionary = {}
var _pic: VistaPicture
var _tilt_min := TILT_MIN
var _tilt_max := TILT_MAX

## The last panorama painted, kept so stepping up again is instant.
static var _cache_key := ""
static var _cache: Dictionary = {}


## [param view] is one of VIEWS; [param bearing] is where the viewer points
## when you step up to it.
func setup(view: String, bearing := 65.0) -> void:
	view_id = view
	_start_bearing = bearing


func _ready() -> void:
	layer = 28
	UiScale.layer(self)
	# (a VistaView hands over a panorama of its own)
	if spec.is_empty():
		spec = VIEWS.get(view_id, VIEWS.glacier_point)
	_bake = VistaPicture.facts(view_id)
	if not _bake.is_empty():
		spec = baked_spec(spec, _bake)
	_targets.clear()
	for t: Dictionary in spec.targets:
		_targets.append(t)
	_scale = make_scale(spec)
	_width = ceili(_scale[-1])
	pan_x = x_at(_start_bearing)
	_canvas = Control.new()
	_canvas.name = "Canvas"
	UiScale.fit(_canvas)
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_canvas)
	# back to front: the view, the lenses (which read the view), the readouts
	if not _bake.is_empty():
		_pic = VistaPicture.new()
		_pic.name = "Vista"
		UiScale.fit(_pic)
		_pic.show_view(view_id)
		_pic.visible = false
		_canvas.add_child(_pic)
	_picture = Control.new()
	_picture.name = "Picture"
	UiScale.fit(_picture)
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.draw.connect(_draw_picture)
	_canvas.add_child(_picture)
	_lens = ColorRect.new()
	_lens.name = "Lenses"
	UiScale.fit(_lens)
	_lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("left_center", LENS_LEFT)
	_mat.set_shader_parameter("right_center", LENS_RIGHT)
	_mat.set_shader_parameter("radius", LENS_RADIUS)
	_mat.set_shader_parameter("iris", 0.0)
	_mat.set_shader_parameter("blur", 1.0)
	_lens.material = _mat
	_canvas.add_child(_lens)
	_overlay = Control.new()
	_overlay.name = "Readouts"
	UiScale.fit(_overlay)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	_canvas.add_child(_overlay)
	_hour = GameClock.minutes / 60.0
	_weather = Weather.today()
	_pal = ClimbSky.palette(_hour)
	Sound.play("ui_open", -4.0, 0.0)
	if _pic:
		_pic.set_light(_hour, GameClock.season, _weather)
		# (after a VistaView has finished setting itself up)
		_finish_painting.call_deferred()
		return
	_start_painting()


func _exit_tree() -> void:
	# Don't leave a painter writing into a freed screen.
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


## [param view] as its painted picture has it: the panorama runs evenly from
## the picture's left edge to its right, and every target stands at its true
## bearing and distance from where the view was really taken.
static func baked_spec(view: Dictionary, bake: Dictionary) -> Dictionary:
	var out := view.duplicate(true)
	var d := VistaPicture.density_of(bake)
	out["from"] = float(bake.az0)
	out["to"] = float(bake.az1)
	out["wrap"] = float(bake.az1) - 360.0
	out["density"] = [[float(bake.az0), d], [float(bake.az1), d]]
	var anchors: Dictionary = bake.get("anchors", {})
	for t: Dictionary in out.targets:
		var a: Array = anchors.get(t.id, [])
		if a.size() >= 4:
			t["bearing"] = fposmod(float(a[3]), 360.0)
			t["mi"] = snappedf(float(a[2]) / 1609.34, 0.1)
	return out


# ------------------------------------------------------------------ bearings

## The panorama's scale: its x at every quarter degree from the view's
## "from" bearing, summed from its density.
static func make_scale(view: Dictionary) -> PackedFloat32Array:
	var knots: Array = view.density
	var out := PackedFloat32Array()
	var x := 0.0
	var b: float = view.from
	while b <= float(view.to) + 0.001:
		out.append(x)
		x += _density(knots, b + 0.125) * 0.25
		b += 0.25
	return out


static func _density(knots: Array, b: float) -> float:
	if b <= knots[0][0]:
		return knots[0][1]
	for i in knots.size() - 1:
		var a: Array = knots[i]
		var n: Array = knots[i + 1]
		if b <= n[0]:
			return lerpf(a[1], n[1], smoothstep(a[0], n[0], b))
	return knots[-1][1]


## Bearings east of north run on past 360, so the panorama's run from west
## round to the southeast is one rising line. (A view facing south, from east
## round to west, sets its "wrap" lower, so its bearings stay as they are.)
static func unwrap(bearing: float, wrap := 180.0) -> float:
	return bearing if bearing > wrap else bearing + 360.0


## The panorama x of [param bearing] on [param scale] (see make_scale).
static func scale_x(scale: PackedFloat32Array, view: Dictionary, bearing: float) -> float:
	var f := (unwrap(bearing, float(view.get("wrap", 180.0))) - float(view.from)) * 4.0
	var i := clampi(int(floorf(f)), 0, scale.size() - 2)
	return lerpf(scale[i], scale[i + 1], f - i)


## The panorama x where [param bearing] lies.
func x_at(bearing: float) -> float:
	return scale_x(_scale, spec, bearing)


## The bearing at panorama x [param x], 0..360.
func bearing_at(x: float) -> float:
	return fposmod(_unwrapped_bearing(x), 360.0)


func _unwrapped_bearing(x: float) -> float:
	var lo := 0
	var hi := _scale.size() - 1
	while hi - lo > 1:
		var mid := (lo + hi) / 2
		if _scale[mid] <= x:
			lo = mid
		else:
			hi = mid
	var f := (x - _scale[lo]) / maxf(_scale[hi] - _scale[lo], 0.001)
	return float(spec.from) + (lo + f) / 4.0


## "NE", "ESE"... for [param bearing].
static func compass_point(bearing: float) -> String:
	var names := ["N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE", "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW"]
	return names[int(roundf(fposmod(bearing, 360.0) / 22.5)) % 16]


# ------------------------------------------------------------------ painting

func _cache_id() -> String:
	return "%s:%.2f:%d:%s" % [view_id, snappedf(_hour, 0.25), GameClock.season, str(_weather)]


func _start_painting() -> void:
	if _cache_key == _cache_id() and not _cache.is_empty():
		_painted = _cache
		_finish_painting()
		return
	var pal := VistaArt.enrich(_pal, GameClock.season)
	var view: Dictionary = spec
	var hour := _hour
	var scale := _scale
	var cover: float = _weather.get("clouds", 0.3)
	_task = WorkerThreadPool.add_task(func() -> void:
		_painted = BinocularView.paint(view, pal, hour, scale, cover))


## Paints the panorama for [param view] under [param pal]: the sky, the three
## skyline layers and the floor, where each landmark's summit landed, and the
## falls to shimmer. Images only, so it can run on a worker thread.
static func paint(view: Dictionary, pal: Dictionary, hour: float, scale: PackedFloat32Array, cover := 0.3) -> Dictionary:
	if not pal.get("rich", false):
		pal = VistaArt.enrich(pal)
	var width := ceili(scale[-1])
	var specs: Array = []
	for b: Dictionary in view.get("backdrop", []):
		specs.append({"k": b.k, "x": roundi(scale_x(scale, view, b.b)), "s": b.get("s", 1.0), "l": b.get("l", 0)})
	var floor_x := 0
	for t: Dictionary in view.targets:
		if t.has("floor"):
			floor_x = roundi(scale_x(scale, view, t.bearing)) - int(view.get("village", 0))
		if not t.has("k"):
			continue
		# Stand the landmark so its summit (or its anchor) is at its bearing.
		var s: float = t.get("s", 1.0)
		var w := int(ClimbLandscape.LANDMARKS[t.k].w * s)
		var across: float = t.get("ax", ClimbLandscape.anchor_across(t.k, view.get("vantage", ""), true))
		var cx := scale_x(scale, view, t.bearing) - (across - 0.5) * w
		specs.append({"k": t.k, "x": roundi(cx), "s": s, "l": t.get("l", 1)})
	# things on the floor at their bearings (a lake, a meadow, a hotel)
	var marks: Array = []
	for m: Dictionary in view.get("floor_marks", []):
		var mark := m.duplicate()
		mark["x"] = roundi(scale_x(scale, view, m.b))
		marks.append(mark)
	var avoid := PackedFloat32Array()
	for t: Dictionary in view.targets:
		avoid.append(scale_x(scale, view, t.bearing))
	var profile := {"view": specs, "ground": view.get("ground", "valley_forest"), "floor_x": floor_x,
		"vantage": view.get("vantage", ""), "rich": true, "alpine": view.get("alpine", false), "floor_marks": marks}
	if view.has("ridges"):
		profile["ridges"] = view.ridges
	var land := ClimbLandscape.build(profile, pal, hash(view.title), width)
	var sky_x := func(b: float) -> float: return scale_x(scale, view, b)
	return {"land": land, "sky": paint_sky(pal, width, hour, sky_x, cover, hash(view.title)),
		"rim": VistaArt.rim(pal, width, view.get("fore", "pines"), hash(view.title) + 7, avoid)}


## The sky across the whole panorama (VistaArt.sky): deep bands down to a
## warm horizon, clouds standing along it, and the sun or moon where it
## really stands at [param hour] (it rises in the east and sets down the
## Valley to the west), with the Milky Way in the south at night.
static func paint_sky(pal: Dictionary, width: int, hour: float, x_of: Callable, cover := 0.3, seed_value := 7214) -> Image:
	var night_t := fposmod(hour - 20.5, 24.0) / 9.0
	var moon := Vector2i(int(x_of.call(100.0 + night_t * 170.0)), int(250 - sin(clampf(night_t, 0.0, 1.0) * PI) * 210))
	var day_t := clampf((hour - 5.5) / 15.0, 0.0, 1.0)
	var sun := Vector2i(int(x_of.call(75.0 + day_t * 210.0)), int(262 - sin(day_t * PI) * 300))
	return VistaArt.sky(pal, width, SKY_H, sun, moon, cover, seed_value, int(x_of.call(180.0)) - 380)


## Turns the painted images into textures, and works out where each target
## sits in the panorama.
func _finish_painting() -> void:
	if _pic:
		_anchors.clear()
		for t: Dictionary in _targets:
			var a := VistaPicture.anchor_of(_bake, t.id)
			_anchors.append(a if a != Vector2.INF else Vector2(x_at(t.bearing), VistaPicture.horizon_of(_bake)))
		_pic.visible = true
		_fit_tilt()
		_ready_to_draw = true
		Sound.play("climb_clip", -6.0, 0.02, 0.8)
		return
	_cache_key = _cache_id()
	_cache = _painted
	var land: Dictionary = _painted.land
	_sky = ImageTexture.create_from_image(_painted.sky)
	_layers.clear()
	var images: Array[Image] = []
	for l: Dictionary in land.layers:
		images.append(l.image)
		_layers.append(ImageTexture.create_from_image(l.image))
	_images = images
	_falls = land.falls
	_rim = ImageTexture.create_from_image(_painted.rim)
	var peaks := {}
	for p: Dictionary in land.peaks:
		peaks[p.k] = p
	_anchors.clear()
	for t: Dictionary in _targets:
		_anchors.append(_anchor_for(t, peaks, images))
	# Clouds: more of them on a cloudy day, low and heavy in a storm.
	_clouds.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(_cache_key)
	var cover: float = _weather.get("clouds", 0.3)
	var count := int(2 + cover * 12) * maxi(_width / 1200, 1)
	var cloud_pal := VistaArt.enrich(_pal)
	for i in count:
		var img := VistaArt.cloud(cloud_pal, 300 + i)
		_clouds.append({"tex": ImageTexture.create_from_image(img), "x": rng.randf_range(0.0, float(_width)),
			"y": rng.randf_range(-30.0, 60.0 + cover * 50.0), "speed": rng.randf_range(1.0, 3.0)})
	_ready_to_draw = true
	Sound.play("climb_clip", -6.0, 0.02, 0.8)


## Where target [param t]'s brackets go, in panorama-layer picture
## coordinates (x, y in its layer's image), plus its layer in z.
func _anchor_for(t: Dictionary, peaks: Dictionary, images: Array[Image]) -> Vector2:
	var x := x_at(t.bearing)
	if t.has("floor"):
		return Vector2(x, t.floor)
	if t.has("floor_river"):
		# On the river, which the floor painter lays along this curve.
		return Vector2(x, VistaArt.valley_river(int(x)) + 1)
	var key: String = t.get("k", t.get("on", ""))
	var peak: Dictionary = peaks.get(key, {})
	var l := layer_of(_targets.find(t))
	var from_y: int = peak.get("y", 0) if t.has("k") else 0
	var top_y := _column_top(images[l], int(x), from_y)
	var base: float = ClimbLandscape.LAYER_BASE[l] + 10 + ClimbLandscape.PAD
	return Vector2(x, lerpf(top_y, base, t.get("ay", 0.0)))


## The first solid pixel down column [param x] of [param im], from
## [param from_y] up a little (so a summit's own rim is found).
static func _column_top(im: Image, x: int, from_y: int) -> int:
	x = clampi(x, 0, im.get_width() - 1)
	for y in range(maxi(from_y - 4, 0), im.get_height()):
		if im.get_pixel(x, y).a > 0.5:
			return y
	return from_y


## The layer target [param i] is painted in (3 for the floor).
func layer_of(i: int) -> int:
	if _pic:
		return 1
	var t := _targets[i]
	if t.has("floor") or t.has("floor_river"):
		return 3
	if t.has("on"):
		for o: Dictionary in _targets:
			if o.get("k", "") == t.on:
				return o.get("l", 1)
	return t.get("l", 1)


# ------------------------------------------------------------------ the view

## Where layer [param l]'s picture sits in the panorama at the current tilt.
func layer_y(l: int) -> float:
	if _pic:
		return CAM_Y - VistaPicture.horizon_of(_bake) - tilt * BAKE_TILT
	return -ClimbLandscape.PAD + LAYER_DROP[l] - tilt * LAYER_TILT[l]


## Where the lip of the point sits in the panorama at the current tilt.
func rim_y() -> float:
	return RIM_Y - tilt * RIM_TILT


## True when target [param i] can be seen: in a lens, and not behind the
## Valley floor (for the peaks) or the lip you're leaning over.
func is_visible_target(i: int, margin := 6.0) -> bool:
	var s := anchor_on_screen(i)
	if not in_lens(s, margin):
		return false
	if _pic:
		return true
	var a := _anchors[i]
	var pano_y := a.y + layer_y(layer_of(i))
	if pano_y > rim_y() + 14.0:
		return false
	# Behind a nearer ridge, or the floor?
	var x := int(a.x)
	for near in range(layer_of(i) + 1, _images.size()):
		var y := int(pano_y - layer_y(near)) + 1
		var im := _images[near]
		if x >= 0 and x < im.get_width() and y >= 0 and y < im.get_height() and im.get_pixel(x, y).a > 0.5:
			return false
	return true


## Panorama point -> screen point, at the current pan, tilt and zoom.
func to_screen(p: Vector2) -> Vector2:
	return CENTER + (p - Vector2(pan_x, CAM_Y)) * zoom


## Target [param i]'s anchor on screen.
func anchor_on_screen(i: int) -> Vector2:
	var a := _anchors[i]
	return to_screen(Vector2(a.x, a.y + layer_y(layer_of(i))))


## True when [param p] (screen) is inside a lens, [param margin] in from its rim.
func in_lens(p: Vector2, margin := 0.0) -> bool:
	var r := LENS_RADIUS - margin
	return p.distance_to(LENS_LEFT) < r or p.distance_to(LENS_RIGHT) < r


func _process(delta: float) -> void:
	_time += delta
	if not _ready_to_draw:
		if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
			WorkerThreadPool.wait_for_task_completion(_task)
			_task = -1
			_finish_painting()
		elif _closing and _task < 0:
			finished.emit()
			queue_free()
		_overlay.queue_redraw()
		return
	if _closing:
		_open = maxf(_open - delta / (IRIS * 0.7), 0.0)
		if _open <= 0.0:
			finished.emit()
			queue_free()
	else:
		_open = minf(_open + delta / IRIS, 1.0)
		_steer(delta)
	_focus_pull = maxf(_focus_pull - delta * 1.6, 0.0)
	zoom = move_toward(zoom, _zoom_goal(), delta * 5.0)
	var zoom_blur := absf(zoom - _zoom_goal()) * 1.4
	var eased := 1.0 - pow(1.0 - _open, 3.0)
	_mat.set_shader_parameter("iris", eased)
	_mat.set_shader_parameter("blur", clampf(maxf(_focus_pull, zoom_blur) + absf(_vel.x) / 900.0, 0.0, 1.2))
	_clamp_view()
	_update_focus(delta)
	_flash = maxf(_flash - delta * 2.5, 0.0)
	_new_mark = maxf(_new_mark - delta, 0.0)
	_plaque_in = minf(_plaque_in + delta * 6.0, 1.0)
	_picture.queue_redraw()
	_overlay.queue_redraw()


## Pans and tilts with the stick or keys, with a little weight to it.
func _steer(delta: float) -> void:
	var want := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_up", "move_down"))
	if Input.is_action_pressed("run"):
		want.x *= 2.2
	var target := Vector2(want.x * PAN_SPEED / zoom, want.y * TILT_SPEED / zoom)
	_vel = _vel.lerp(target, clampf(delta * 9.0, 0.0, 1.0))
	if not _dragging:
		pan_x += _vel.x * delta
		tilt += _vel.y * delta


func _clamp_view() -> void:
	var half := _half_view() / zoom
	pan_x = clampf(pan_x, half, maxf(float(_width) - half, half))
	if _pic:
		_fit_tilt()
	tilt = clampf(tilt, _tilt_min, _tilt_max)


## How far either side of the crosshair the view shows, in screen pixels.
func _half_view() -> float:
	return LENS_RIGHT.x + LENS_RADIUS - CENTER.x


## The lowest the view shows, in screen pixels.
func _view_bottom() -> float:
	return CENTER.y + LENS_RADIUS


## How far a painted view can tip: down until its foot reaches the bottom of
## the glass, up until the level line is well down it.
func _fit_tilt() -> void:
	var size := VistaPicture.size_of(_bake)
	var below := size.y - VistaPicture.horizon_of(_bake)
	_tilt_max = (below - (_view_bottom() - CENTER.y) / zoom) / BAKE_TILT
	_tilt_min = minf(-0.55 / zoom, _tilt_max)
	# ... and up as far as the highest landmark (a wall close by stands high)
	for a in _anchors:
		_tilt_min = minf(_tilt_min, (a.y - VistaPicture.horizon_of(_bake)) / BAKE_TILT)
	# a picture whose land runs off its top (a wall right beside you) can't
	# be tipped past that edge: there's no more of the wall to show
	if _bake.get("top_land", false):
		var edge := ((CENTER.y - _view_top()) / zoom - VistaPicture.horizon_of(_bake)) / BAKE_TILT
		_tilt_min = minf(maxf(_tilt_min, edge), _tilt_max)


## The highest the view shows, in screen pixels.
func _view_top() -> float:
	return CENTER.y - LENS_RADIUS


## The magnification the view is easing toward.
func _zoom_goal() -> float:
	return ZOOMS[zoom_index]


## Points the viewer straight at target [param i].
func aim_at(i: int) -> void:
	var t := _targets[i]
	if _pic:
		pan_x = _anchors[i].x
		tilt = (_anchors[i].y - VistaPicture.horizon_of(_bake)) / BAKE_TILT
	else:
		pan_x = x_at(t.bearing)
		tilt = 0.75 if t.has("floor") or t.has("floor_river") else 0.0
	_clamp_view()


## Finds what's in the crosshairs and, held there, names it.
func _update_focus(delta: float) -> void:
	var best := -1
	var best_d := REACH
	for i in _targets.size():
		var s := anchor_on_screen(i)
		if not is_visible_target(i, 0.0 if _pic else 6.0) or absf(s.y - CENTER.y) > 90.0:
			continue
		var d := absf(s.x - CENTER.x) + absf(s.y - CENTER.y) * 0.15
		if _pic:
			# in a painted view the landmarks stand at their true heights too
			# (one below the lowest the glass tips counts when it's straight under)
			var dy := s.y - CENTER.y
			if dy > 0.0 and tilt >= _tilt_max - 0.001:
				dy = 0.0
			d = Vector2(s.x - CENTER.x, dy).length()
		if d < best_d:
			best_d = d
			best = i
	if best != focus:
		focus = best
		_lock = 0.0
		_plaque_in = 0.0
		if best >= 0:
			Sound.play("ui_move", -10.0, 0.02)
	if focus < 0 or is_spotted(focus):
		return
	# Hold steady: the lock only builds while you're not swinging past.
	if absf(_vel.x) < 40.0 / zoom:
		_lock += delta
	if _lock >= LOCK:
		spot(focus)


## True once target [param i] has been named.
func is_spotted(i: int) -> bool:
	return Park.spotted_peaks.has(_targets[i].id)


## Names target [param i]: it's added to the tally, with a flash and a chime.
func spot(i: int) -> void:
	if is_spotted(i):
		return
	Park.spotted_peaks[_targets[i].id] = true
	_flash = 1.0
	_new_mark = 2.5
	_plaque_in = 0.0
	Sound.play("pickup", -3.0, 0.0, 1.1)


## How many of this view's targets have been named.
func spotted_count() -> int:
	var n := 0
	for i in _targets.size():
		if is_spotted(i):
			n += 1
	return n


func close() -> void:
	if _closing:
		return
	_closing = true
	Sound.play("ui_close", -4.0, 0.0)


func _set_zoom(index: int) -> void:
	index = clampi(index, 0, ZOOMS.size() - 1)
	if index == zoom_index:
		return
	zoom_index = index
	Sound.play("climb_clip", -9.0, 0.03, 1.25 if index > 0 else 1.0)
	# Zooming in on something levels the view on it.
	if index > 0 and focus >= 0 and _pic:
		aim_at(focus)
	elif index > 0 and focus >= 0:
		var a := _anchors[focus]
		var l := layer_of(focus)
		var want: float = (a.y - ClimbLandscape.PAD + LAYER_DROP[l] - CAM_Y + 10.0) / LAYER_TILT[l]
		tilt = clampf(want, TILT_MIN, TILT_MAX) if l < 3 else tilt
		pan_x = lerpf(pan_x, a.x, 0.6)


func _input(event: InputEvent) -> void:
	if _closing:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()
	elif event is InputEventMouseButton:
		# before confirm: a left click is also "use", and would zoom and never drag
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_set_zoom(zoom_index + 1)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_zoom(zoom_index - 1)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _dragging:
		var motion := (event as InputEventMouseMotion).relative / UiScale.FACTOR
		pan_x -= motion.x / zoom
		tilt += motion.y / ((BAKE_TILT if _pic else LAYER_TILT[1]) * zoom)
		get_viewport().set_input_as_handled()
	elif MenuInput.confirm(event):
		get_viewport().set_input_as_handled()
		if _ready_to_draw:
			_set_zoom(0 if zoom_index > 0 else 1)


# ------------------------------------------------------------------ drawing

## The panorama: sky, clouds, the skyline layers back to front with their
## falls shimmering, birds, the weather, then the floor.
func _draw_picture() -> void:
	var c := _picture
	if _pic == null or not _ready_to_draw:
		c.draw_rect(Rect2(Vector2.ZERO, SCREEN), Color.BLACK)
	if not _ready_to_draw:
		return
	var origin := (CENTER - Vector2(pan_x, CAM_Y) * zoom).round()
	c.draw_set_transform(origin, 0.0, Vector2(zoom, zoom))
	if _pic:
		# the painted view is its own picture underneath: just what flies and falls
		_pic.set_camera(origin + Vector2(0.0, roundf(layer_y(0) * zoom)), zoom)
		_draw_birds(c)
		c.draw_set_transform(Vector2.ZERO)
		var wet: float = maxf(_weather.get("rain", 0.0), _weather.get("snow", 0.0))
		if wet > 0.0:
			_draw_precipitation(c, wet)
		return
	c.draw_texture(_sky, Vector2(0, roundf(SKY_TOP - tilt * SKY_TILT)))
	var night: bool = _pal.night
	var tint := Color(1, 1, 1, 0.92) if not night else Color(0.45, 0.48, 0.6, 0.55)
	var sky_y := SKY_TOP - tilt * SKY_TILT
	for cl: Dictionary in _clouds:
		var x := fposmod(cl.x + _time * cl.speed, float(_width) + 80.0) - 40.0
		c.draw_texture(cl.tex, Vector2(x, cl.y + sky_y + 80.0).round(), tint)
	var storm: float = maxf(_weather.get("rain", 0.0), _weather.get("snow", 0.0))
	var haze := ClimbLandscape._haze(_pal)
	for l in _layers.size():
		var y := roundf(layer_y(l))
		c.draw_texture(_layers[l], Vector2(0, y))
		_draw_shimmer(c, l, y)
		if l == 1:
			_draw_birds(c)
		if storm > 0.0 and l < 2:
			# Cloud down on the peaks: the far ones all but gone.
			var a: float = storm * (0.7 if l == 0 else 0.35)
			c.draw_rect(Rect2(0, y, float(_width), _layers[l].get_height()), Color(haze, a))
	c.draw_texture(_rim, Vector2(0, roundf(rim_y()) - VistaArt.HEAD))
	c.draw_set_transform(Vector2.ZERO)
	if storm > 0.0:
		_draw_precipitation(c, storm)


## Waterfalls shimmer, as on the wall.
func _draw_shimmer(c: CanvasItem, l: int, off: float) -> void:
	for f: Dictionary in _falls:
		if f.layer != l:
			continue
		for y in range(int(f.y0) + 2, int(f.y1), 3):
			if fmod(_time * 7.0 + y * 0.21, 3.0) < 1.0:
				var pos := Vector2(f.x + 1 + int(sin(_time * 3.0 + y * 0.3) * 1.2), y + off)
				c.draw_rect(Rect2(pos, Vector2(1, 2)), Color(0.961, 0.933, 0.878, 0.8))


## A pair of ravens riding the updraft off the cliff, by day.
func _draw_birds(c: CanvasItem) -> void:
	if _pal.night:
		return
	for i in 2:
		var t := _time * (0.05 + i * 0.013) + i * 0.47
		var x := pan_x + sin(t * TAU * 0.37 + i) * 150.0 + sin(t * 1.7) * 30.0
		var y := CAM_Y + 30.0 + cos(t * TAU * 0.29 + i * 2.0) * 22.0 - tilt * 60.0
		var flap := int(_time * (5.0 + i)) % 4 == 0
		var col := Color(0.08, 0.07, 0.1, 0.9)
		var p := Vector2(roundf(x), roundf(y))
		var tip := 1.0 if flap else -1.0
		# a raven: body, wings swept up in a glide, down on the beat
		c.draw_rect(Rect2(p + Vector2(-1, 0), Vector2(3, 1)), col)
		c.draw_rect(Rect2(p + Vector2(-3, tip), Vector2(2, 1)), col)
		c.draw_rect(Rect2(p + Vector2(2, tip), Vector2(2, 1)), col)
		c.draw_rect(Rect2(p + Vector2(0, 1), Vector2(1, 1)), col)


## Rain streaks or snowflakes across the glass.
func _draw_precipitation(c: CanvasItem, amount: float) -> void:
	var snow: bool = _weather.get("snow", 0.0) > 0.0
	var n := int(40 * amount)
	for i in n:
		var seed_x := float((i * 9301 + 49297) % 233280) / 233280.0
		var speed := (60.0 + (i % 5) * 18.0) if not snow else (14.0 + (i % 4) * 5.0)
		var x := fposmod(seed_x * 400.0 - _time * (12.0 if not snow else 6.0), 400.0) + 40.0
		var y := fposmod(float(i * 37 % 200) + _time * speed, 220.0) + 6.0
		if snow:
			x += sin(_time * 1.3 + i) * 3.0
			c.draw_rect(Rect2(roundf(x), roundf(y), 1, 1), Color(1, 1, 1, 0.75))
		else:
			c.draw_line(Vector2(x, y), Vector2(x - 2, y + 6), Color(0.85, 0.9, 1.0, 0.35))


## Everything read off the view: the crosshair, names on the skyline, the
## brackets round what's in the crosshairs, the compass, the dials at the
## sides and the plaque below.
func _draw_overlay() -> void:
	var c := _overlay
	var font := Settings.plain_font() # an instrument: its readouts keep their size
	if not _ready_to_draw:
		_center_text(c, font, "...", Vector2(240, 120), 10, DIM)
		return
	var shown := clampf((_open - 0.6) / 0.4, 0.0, 1.0)
	if shown <= 0.0:
		return
	c.modulate.a = shown
	_draw_crosshair(c)
	_draw_pins(c, font)
	if focus >= 0:
		_draw_brackets(c, font)
	_draw_compass(c, font)
	_draw_dials(c, font)
	_draw_plaque(c, font)


func _draw_crosshair(c: CanvasItem) -> void:
	var col := Color(PAPER, 0.55)
	var p := CENTER
	# four arms with a gap in the middle
	c.draw_rect(Rect2(p.x - 9, p.y, 6, 1), col)
	c.draw_rect(Rect2(p.x + 4, p.y, 6, 1), col)
	c.draw_rect(Rect2(p.x, p.y - 9, 1, 6), col)
	c.draw_rect(Rect2(p.x, p.y + 4, 1, 6), col)
	# A rangefinder scale along the horizontal.
	for k in range(-6, 7):
		if k == 0:
			continue
		var x := p.x + k * 14.0
		var tall := 3.0 if k % 2 == 0 else 1.0
		c.draw_rect(Rect2(x, p.y - floorf(tall / 2.0), 1, tall), FAINT)
	c.draw_rect(Rect2(p, Vector2(1, 1)), Color(GOLD, 0.8))


## A small mark and name on every landmark in sight; "?" for the ones the
## viewer hasn't named yet. Names that would overlap stack, or wait.
func _draw_pins(c: CanvasItem, font: Font) -> void:
	var taken: Array[Rect2] = []
	if focus >= 0:
		var fs := anchor_on_screen(focus)
		taken.append(Rect2(fs - Vector2(44, 36), Vector2(88, 44)))
	var order: Array[int] = []
	for i in _targets.size():
		order.append(i)
	# nearest first, so they get the low places
	order.sort_custom(func(a: int, b: int) -> bool: return layer_of(a) > layer_of(b))
	for i in order:
		if i == focus or not is_visible_target(i, 10.0):
			continue
		var s := anchor_on_screen(i).round()
		var known := is_spotted(i)
		var label: String = _targets[i].name if known else "?"
		var w := ceilf(font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x)
		var placed := false
		for lift in [14.0, 26.0, 38.0]:
			var r := Rect2(roundf(s.x - w / 2.0) - 3, s.y - lift - 9, w + 6, 11)
			var clear := true
			for o: Rect2 in taken:
				if o.grow(1.0).intersects(r):
					clear = false
					break
			if clear and in_lens(r.position + Vector2(0, 5), 2.0) and in_lens(r.end - Vector2(0, 5), 2.0):
				taken.append(r)
				var col := PAPER if known else GOLD
				# a leader down to the mark, then the tag
				c.draw_rect(Rect2(s.x, r.end.y, 1, s.y - r.end.y - 1), Color(col, 0.5))
				c.draw_rect(Rect2(s - Vector2(1, 1), Vector2(3, 3)), Color(INK, 0.75))
				c.draw_rect(Rect2(s, Vector2(1, 1)), col)
				c.draw_rect(r, Color(INK, 0.62))
				c.draw_rect(Rect2(r.position.x, r.end.y - 1, r.size.x, 1), Color(col, 0.35))
				_label(c, font, label, Vector2(r.position.x + 3, r.end.y - 3), 8, Color(col, 0.95))
				placed = true
				break
		if not placed:
			c.draw_rect(Rect2(s, Vector2(1, 1)), Color(PAPER, 0.6))


## Corner brackets round the landmark in the crosshairs. They close in as
## the lock builds, flash when it takes, and carry its name above.
func _draw_brackets(c: CanvasItem, font: Font) -> void:
	var s := anchor_on_screen(focus).round()
	var known := is_spotted(focus)
	var t := 1.0 if known else clampf(_lock / LOCK, 0.0, 1.0)
	var grow := 1.0 + (1.0 - t) * 0.6 + _flash * 0.15
	var half := Vector2(17, 12) * grow
	var box := Rect2(s - half + Vector2(0, 4), half * 2.0)
	var col := GOLD.lerp(Color.WHITE, _flash) if known else Color(PAPER, 0.5 + 0.5 * t)
	var arm := 5.0
	for corner in 4:
		var px := box.position.x if corner % 2 == 0 else box.end.x - 1
		var py := box.position.y if corner < 2 else box.end.y - 1
		var dx := 1.0 if corner % 2 == 0 else -1.0
		var dy := 1.0 if corner < 2 else -1.0
		c.draw_rect(Rect2(minf(px, px + dx * (arm - 1)), py, arm, 1).abs(), col)
		c.draw_rect(Rect2(px, minf(py, py + dy * (arm - 1)), 1, arm).abs(), col)
	if _flash > 0.0:
		c.draw_rect(box.grow(2.0 + (1.0 - _flash) * 6.0), Color(1, 0.95, 0.8, _flash * 0.5), false, 1.0)
	var label: String = _targets[focus].name if known else "Identifying"
	if not known:
		label += ".".repeat(int(_time * 3.0) % 4)
	var w := ceilf(font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x)
	if not known:
		w = ceilf(font.get_string_size("Identifying...", HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x)
	var tag := Rect2(roundf(s.x - w / 2.0) - 4, box.position.y - 17, w + 8, 14)
	if tag.position.y < 24.0 or not in_lens(tag.position, 0.0):
		tag.position.y = box.end.y + 3
	c.draw_rect(tag, Color(INK, 0.75))
	c.draw_rect(Rect2(tag.position.x, tag.end.y - 1, tag.size.x, 1), Color(col, 0.8))
	_label(c, font, label, Vector2(tag.position.x + 4, tag.end.y - 4), 10, GOLD if known else PAPER)


## The compass tape across the top: a tick for every degree (when there's
## room), numbers every ten, the points of the compass, and a caret over
## where the viewer points.
func _draw_compass(c: CanvasItem, font: Font) -> void:
	var y := 16.0
	var half := 106.0
	c.draw_rect(Rect2(CENTER.x - half, y, half * 2.0, 1), Color(DIM, 0.5))
	var b0 := floorf(_unwrapped_bearing(pan_x - half / zoom))
	var b1 := ceilf(_unwrapped_bearing(pan_x + half / zoom))
	var deg := b0
	while deg <= b1:
		var x := roundf(CENTER.x + (x_at(fposmod(deg, 360.0)) - pan_x) * zoom)
		var room := absf(CENTER.x + (x_at(fposmod(deg + 1.0, 360.0)) - pan_x) * zoom - x)
		var d := int(fposmod(deg, 360.0))
		if absf(x - CENTER.x) <= half:
			var fade := 1.0 - pow(absf(x - CENTER.x) / half, 4.0)
			if d % 45 == 0:
				c.draw_rect(Rect2(x, y - 5, 1, 5), Color(PAPER, fade))
				_center_text(c, font, compass_point(d), Vector2(x + 0.5, y - 7), 8, Color(GOLD if d % 90 == 0 else PAPER, fade))
			elif d % 10 == 0:
				c.draw_rect(Rect2(x, y - 4, 1, 4), Color(PAPER, 0.75 * fade))
				if room * 10.0 > 34.0:
					_center_text(c, font, str(d), Vector2(x + 0.5, y - 7), 8, Color(DIM, fade))
			elif d % 5 == 0:
				c.draw_rect(Rect2(x, y - 3, 1, 3), Color(DIM, 0.8 * fade))
			elif room >= 5.0:
				c.draw_rect(Rect2(x, y - 1, 1, 1), Color(DIM, 0.6 * fade))
		deg += 1.0
	# the caret
	c.draw_colored_polygon(PackedVector2Array([Vector2(CENTER.x - 3, y + 2), Vector2(CENTER.x + 4, y + 2), Vector2(CENTER.x + 0.5, y + 5.5)]), GOLD)


## The dials in the black at the sides: magnification, bearing and tilt at
## the left, the tally and the seeing at the right, and the controls.
func _draw_dials(c: CanvasItem, font: Font) -> void:
	var lx := 10.0
	_label(c, font, "POWER", Vector2(lx, 40), 8, DIM)
	_label(c, font, ZOOM_NAMES[zoom_index], Vector2(lx, 56), 16, GOLD)
	var bearing := bearing_at(pan_x)
	_label(c, font, "BEARING", Vector2(lx, 74), 8, DIM)
	_label(c, font, "%03d°  %s" % [int(roundf(bearing)) % 360, compass_point(bearing)], Vector2(lx, 86), 10, PAPER)
	# tilt: a little level with a bubble
	_label(c, font, "TILT", Vector2(lx, 102), 8, DIM)
	var gx := lx + 2.0
	var gy := 108.0
	c.draw_rect(Rect2(gx, gy, 3, 44), Color(DIM, 0.4))
	var mark := gy + (tilt - _tilt_min) / maxf(_tilt_max - _tilt_min, 0.001) * 41.0
	c.draw_rect(Rect2(gx - 2, roundf(mark), 7, 3), GOLD)
	if _tilt_min < 0.0 and _tilt_max > 0.0:
		c.draw_rect(Rect2(gx + 5, gy + (0.0 - _tilt_min) / (_tilt_max - _tilt_min) * 41.0 + 1, 3, 1), Color(PAPER, 0.6))
	_label(c, font, "rim" if tilt < lerpf(_tilt_min, _tilt_max, 0.7) else "floor", Vector2(gx + 11, roundf(mark) + 5), 8, Color(PAPER, 0.7))
	# controls
	var tree := get_tree()
	var hints := [
		[MenuInput.button(tree, "Arrows", "Stick"), "Look"],
		[MenuInput.button(tree, "E", "A"), "Zoom"],
		[MenuInput.button(tree, "Esc", "B"), "Leave"],
	]
	for k in hints.size():
		_label(c, font, hints[k][0], Vector2(lx, 172 + k * 11), 8, GOLD)
		_label(c, font, hints[k][1], Vector2(lx + 38, 172 + k * 11), 8, Color(PAPER, 0.8))
	# right: the tally, a dot for each landmark
	var rx := 408.0
	var total := _targets.size()
	var got := spotted_count()
	_label(c, font, "IDENTIFIED", Vector2(rx, 40), 8, DIM)
	_label(c, font, "%d / %d" % [got, total], Vector2(rx, 56), 16, GOLD)
	for i in total:
		var dot := Vector2(rx + (i % 6) * 9, 64 + (i / 6) * 9)
		c.draw_rect(Rect2(dot, Vector2(6, 6)), Color(DIM, 0.35))
		if is_spotted(i):
			var col := GOLD.lerp(Color.WHITE, _flash) if i == focus else GOLD
			c.draw_rect(Rect2(dot + Vector2(1, 1), Vector2(4, 4)), col)
	if got == total:
		_label(c, font, "Every one!", Vector2(rx, 122), 8, GOLD)
	_label(c, font, "SEEING", Vector2(rx, 150), 8, DIM)
	_label(c, font, seeing(), Vector2(rx, 162), 10, PAPER)
	_label(c, font, str(spec.title), Vector2(rx, 183), 8, Color(PAPER, 0.6))
	_label(c, font, str(spec.elevation), Vector2(rx, 194), 8, Color(PAPER, 0.6))
	_label(c, font, _clock_text(), Vector2(rx, 205), 8, Color(PAPER, 0.6))


## How clear the air is: what the plaque calls the day's visibility.
func seeing() -> String:
	if _weather.get("snow", 0.0) > 0.0:
		return "Snowing"
	if _weather.get("rain", 0.0) > 0.0:
		return "Rain"
	if _pal.night:
		return "Starlight"
	if _weather.get("clouds", 0.0) > 0.45:
		return "Fair"
	if _hour < 7.5 or _hour > 18.5:
		return "Low light"
	return "Excellent"


func _clock_text() -> String:
	var h := int(_hour) % 24
	var m := int(fposmod(_hour * 60.0, 60.0))
	return "%d:%02d %s" % [12 if h % 12 == 0 else h % 12, m, "AM" if h < 12 else "PM"]


## The brass plaque under the lenses: the name, its numbers, and a line
## about it, or what to do when nothing's in the crosshairs.
func _draw_plaque(c: CanvasItem, font: Font) -> void:
	var y := PLAQUE_Y
	c.draw_rect(Rect2(22, y, 436, 1), Color(GOLD, 0.35))
	c.draw_rect(Rect2(22, y + 1, 436, 1), Color(INK, 0.6))
	var a := 1.0 - pow(1.0 - _plaque_in, 2.0)
	var slide := (1.0 - a) * 4.0
	var known := focus >= 0 and is_spotted(focus)
	if focus >= 0 and known:
		var t: Dictionary = _targets[focus]
		_label(c, font, t.name, Vector2(26 + slide, y + 15), 10, Color(GOLD, a))
		var name_w := font.get_string_size(t.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		if _new_mark > 0.0:
			var blink := 1.0 if _new_mark > 0.6 else _new_mark / 0.6
			var bx := 32 + name_w + slide
			c.draw_rect(Rect2(bx, y + 6, 22, 11), Color(GOLD, 0.9 * blink))
			_label(c, font, "NEW", Vector2(bx + 3, y + 15), 8, Color(INK, blink))
		var stats := "%s   %s mi   %s %d°" % [t.stat, _miles(t.mi), compass_point(t.bearing), int(roundf(fposmod(float(t.bearing), 360.0))) % 360]
		var sw := font.get_string_size(stats, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		_label(c, font, stats, Vector2(454 - sw, y + 15), 8, Color(PAPER, 0.75 * a))
		c.draw_multiline_string(font, Vector2(26 + slide, y + 28), text_for(focus), HORIZONTAL_ALIGNMENT_LEFT, 428, 8, 2, Color(PAPER, a))
	elif focus >= 0:
		_label(c, font, "Hold steady...", Vector2(26, y + 15), 10, PAPER)
		var bar := Rect2(26, y + 24, 140, 3)
		c.draw_rect(bar, Color(DIM, 0.35))
		c.draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(_lock / LOCK, 0.0, 1.0), bar.size.y)), GOLD)
		_label(c, font, "Keep it in the crosshairs to name it.", Vector2(26, y + 40), 8, Color(PAPER, 0.7))
	else:
		_label(c, font, "%s  ·  %s" % [spec.title, spec.elevation], Vector2(26, y + 15), 10, Color(GOLD, 0.9))
		var hint: String = spec.get("hint", "Pan along the skyline, or tilt down to the Valley floor 3,200 feet below. Hold a peak or a waterfall in the crosshairs to name it.")
		if _pal.night:
			hint = "The peaks are dark shapes against the stars tonight. Hold one in the crosshairs to name it, or come back by daylight."
		c.draw_multiline_string(font, Vector2(26, y + 28), hint, HORIZONTAL_ALIGNMENT_LEFT, 428, 8, 2, Color(PAPER, 0.8))


## What the plaque says about target [param i], for the season.
func text_for(i: int) -> String:
	var t: Dictionary = _targets[i]
	match GameClock.season:
		GameClock.Season.FALL:
			return t.get("text_fall", t.text)
		GameClock.Season.WINTER:
			return t.get("text_winter", t.text)
	return t.text


static func _miles(mi: float) -> String:
	return ("%.1f" % mi).trim_suffix(".0") if mi < 10.0 else str(int(roundf(mi)))


func _label(c: CanvasItem, font: Font, text: String, at: Vector2, size: int, col: Color) -> void:
	c.draw_string(font, at.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _center_text(c: CanvasItem, font: Font, text: String, at: Vector2, size: int, col: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	c.draw_string(font, Vector2(roundf(at.x - w / 2.0), roundf(at.y)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
