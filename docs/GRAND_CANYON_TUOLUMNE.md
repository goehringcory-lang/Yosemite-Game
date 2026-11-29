# The Grand Canyon of the Tuolumne and Pate Valley

Two areas below Glen Aulin, both built by `tools/hubs/build_grand_canyon_tuolumne.gd`
(hub `tuolumne_meadows`). Rebuild with:

    GODOT=~/godot/godot tools/hubs/rebuild_grand_canyon_tuolumne.sh

then re-run `tools/discovery/list_places.tscn` and `tools/map/list_regions.tscn` if
markers, places or exits moved. Don't run the builder scene on its own: the rebuild
script migrates its 16px output onto the 32px grid.

Art: the falls and the waterwheels are painted natively at 32px by
`tools/hubs/tuolumne_canyon_water.py` (into `assets/sprites/tuolumne_canyon/water/`,
using Glen Aulin's cascade painter); the two steel trail signs by
`tools/hubs/tuolumne_canyon_art.gd`. Everything else reuses the Tuolumne and Glen
Aulin art.

## The upper canyon (`grand_canyon_tuolumne`)

About 7,800 down to 6,400 feet, 150 x 90 tiles. Walked straight on from Glen Aulin:
Glen Aulin's `ToGrandCanyon` exit (west edge, the glen trail's row) and our
`ToGlenAulin` (east edge) are a seam; `tests/seams_test` walks it. The canyon counts
120 minutes on the clock end to end (`Region.walk_minutes`).

North is at the top. The river runs north-west down a staircase of polished
granite, then bends west below Return Creek; the trail keeps to the north bank the
whole way (it never crosses the Tuolumne until Pate Valley):

- **The glen**: lodgepoles and sedge flats on both banks, the river idling. The
  south bank here stays open to Glen Aulin's; further down it is out of reach
  (a talus and cliff band, then the shaded, fir-covered south wall).
- **California Falls**: stepped cascades over a run of ledges; a pool and a little
  beach at the foot (fishing).
- **LeConte Falls**: a wide sheet fanning over a tilted apron, with one waterwheel.
- **Waterwheel Falls**: the long, straight, steep slide, the biggest of the three,
  with four waterwheels where it hits its grooves. The wheels
  (`scripts/world/waterwheel_plume.gd`) show only while the snowmelt runs high:
  full in late spring and early summer, fading through July, gone by late summer.
  The trail drops beside the brink in switchbacks to the flat below.
- **Return Creek** comes down from Virginia Canyon through a notch in the north wall,
  under its footbridge, to join just below Waterwheel; a backpackers' camp
  (`WaterwheelCamp`, wake spot `waterwheel_camp`) sits on the flat.
- **Cathedral Creek** falls down the south wall across the river near the west edge.
- A trail post (`PateValleyTrail`, 300 min, 10.5 mi) walks on down the canyon past
  Register Creek and over the ridge above Muir Gorge to Pate Valley.

Vegetation follows the drop: lodgepole in the glen, then Jeffrey pine (drawn as
ponderosa), white fir, and the first incense cedars and black oaks by Return Creek;
manzanita on the sunny north-side slabs.

## Pate Valley (`pate_valley`)

The canyon floor at about 4,400 feet, 84 x 52 tiles: hot, with dry grass, ponderosa,
incense cedar, black and canyon live oak, alders by the water, chaparral under the
north wall, tan granite walls streaked dark.

- The trail comes in on the north bank from the east (`CanyonTrail` post, 360 min up
  to `grand_canyon_tuolumne/pate_valley_trail`; arrivals at `canyon_trail`).
- At the junction (steel sign) the **Pleasant Valley trail** leaves north beside
  **Piute Creek** (a message at the map edge).
- **Two footbridges** carry the trail over the river's channels round an island,
  with a calm pool (fishing) and sand beaches; the backpackers' camp
  (`PateValleyCamp`, wake spot `camp`) is by the beach.
- On the south bank, west of the bridges, the **trail crew's summer camp** (canvas
  tents, bear box, woodpile).
- The trail switchbacks up the south wall in the south-west corner toward Morrison
  Creek, Harden Lake and White Wolf (`WhiteWolfTrail`).
- No trail goes on down the river (a message at the west edge).

The Native history of Pate Valley (rock art, grinding rocks) is left out on purpose:
it waits on tribal review, like the Native characters' lines.

## The link to White Wolf

Agreed with the White Wolf area's thread: their post `PateValleyTrail` goes to
`pate_valley/white_wolf_trail` (270 min, 9.5 mi, down); ours, `WhiteWolfTrail`, goes
to `white_wolf/pate_valley_trail` (360 min up, closed with the Tioga Road, as White
Wolf is on it). The builder lays our post as a trail door only when
`scenes/regions/white_wolf.tscn` exists. Both doors are in place now (hand-edited
into `pate_valley.tscn` and `white_wolf.tscn` when White Wolf merged; a rebuild of
either lays the same door).

## Registries

`Backcountry.REGIONS` (both), `HighCountry.REGIONS`, `Critters.HIGH_REGIONS` and
`Herbarium.HIGH_COUNTRY_AREAS` (the upper canyon), `Herbarium.FOOTHILL_AREAS` (Pate
Valley shares El Portal's flora group), and `Climate.ELEVATION` (7,000 and 4,400 ft,
so Pate Valley's snow and weather are its own, not Tuolumne's).

## Sources

- NPS, Soda Springs / Glen Aulin / Waterwheel Falls trailhead:
  https://www.nps.gov/places/000/soda-springs-glen-aulin-waterwheel-falls-trailhead.htm
  (California Falls 13 mi, LeConte 15, Waterwheel 18 round trip from the trailhead).
- Hiking Project, Grand Canyon of the Tuolumne:
  https://www.hikingproject.com/trail/7007570/grand-canyon-of-the-tuolumne-trail
- Wikipedia, Grand Canyon of the Tuolumne:
  https://en.wikipedia.org/wiki/Grand_Canyon_of_the_Tuolumne (Muir Gorge impassable,
  Waterwheel's circular plume at high water, chaparral and oak woodland on the floor).
- Backpackers Review trip report:
  https://backpackers-review.com/trip-reports/grand-canyon-tuolumne-yosemite/ (Register
  Creek, Muir Gorge climb, walls 4,000 ft above the river, Grand Mountain, Falls Ridge).
- Backcountry Emily: https://backcountryemily.com/grand-canyon-tuolumne/ (two
  footbridges at Pate Valley, rattlesnakes below 6,000 ft, heat).
- SoCal Hiker, White Wolf to Pate Valley:
  https://socalhiker.net/backpacking-day/day-one-white-wolf-campground-to-pate-valley/
  (Harden Lake, Morrison Creek, the summer work camp, bridges and beaches).
- The Road In Between: https://theroadinbetween.com/trips/grand-canyon-of-the-tuolumne-2/
  (the Return Creek bridge).
- Layout (river trend, the trail's bank, which side each creek joins, the look of
  each fall, vegetation by height) checked with Fable.
